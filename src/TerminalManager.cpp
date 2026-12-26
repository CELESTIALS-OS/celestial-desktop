#include "TerminalManager.h"

#include <QGuiApplication>
#include <QClipboard>
#include <QDir>

#include <pty.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/wait.h>
#include <sys/ioctl.h>

namespace {

void setCloseOnExec(int fd)
{
    const int flags = fcntl(fd, F_GETFD);

    if (flags >= 0)
        fcntl(fd, F_SETFD, flags | FD_CLOEXEC);
}

} // namespace

TerminalManager::TerminalManager(QObject *parent)
    : QObject(parent)
{
    createSession();
}

TerminalManager::~TerminalManager()
{
    for (Session *session : m_sessions)
        closeSessionResources(session);

    qDeleteAll(m_sessions);
}

TerminalManager::Session *TerminalManager::sessionById(int id)
{
    for (Session *session : m_sessions) {
        if (session->id == id)
            return session;
    }

    return nullptr;
}

const TerminalManager::Session *TerminalManager::sessionById(int id) const
{
    for (const Session *session : m_sessions) {
        if (session->id == id)
            return session;
    }

    return nullptr;
}

QString TerminalManager::stripControlSequences(const QByteArray &input)
{
    QString output;
    output.reserve(input.size());

    for (int i = 0; i < input.size();) {
        const unsigned char byte =
            static_cast<unsigned char>(input.at(i));

        if (byte == 0x1b && i + 1 < input.size()) {
            const char next = input.at(i + 1);

            if (next == '[') {
                i += 2;

                while (i < input.size()) {
                    const unsigned char value =
                        static_cast<unsigned char>(input.at(i++));

                    if (value >= 0x40 && value <= 0x7e)
                        break;
                }

                continue;
            }

            if (next == ']') {
                i += 2;

                while (i < input.size()) {
                    if (input.at(i) == 0x07) {
                        ++i;
                        break;
                    }

                    if (i + 1 < input.size()
                        && input.at(i) == 0x1b
                        && input.at(i + 1) == '\\') {
                        i += 2;
                        break;
                    }

                    ++i;
                }

                continue;
            }

            i += 2;
            continue;
        }

        if (byte >= 0x20 || byte == '\n' || byte == '\r' || byte == '\t')
            output.append(QChar(byte));

        ++i;
    }

    return output;
}

int TerminalManager::createSession()
{
    Session *session = new Session;
    session->id = m_nextId++;
    session->title = "Terminal " + QString::number(session->id);

    winsize size;
    size.ws_row = 24;
    size.ws_col = 80;
    size.ws_xpixel = 0;
    size.ws_ypixel = 0;

    pid_t pid = forkpty(
        &session->masterFd,
        nullptr,
        nullptr,
        &size
    );

    if (pid < 0) {
        delete session;
        emit errorOccurred("Could not create a terminal process.");
        return -1;
    }

    if (pid == 0) {
        ::setenv("TERM", "xterm-256color", 1);
        ::setenv("COLORTERM", "truecolor", 1);

        if (!QDir::homePath().isEmpty())
            ::chdir(QDir::homePath().toLocal8Bit().constData());

        execl("/bin/bash", "/bin/bash", "-l", nullptr);
        _exit(127);
    }

    session->pid = pid;
    session->running = true;
    setCloseOnExec(session->masterFd);

    session->notifier = new QSocketNotifier(
        session->masterFd,
        QSocketNotifier::Read,
        this
    );

    const int id = session->id;
    connect(
        session->notifier,
        &QSocketNotifier::activated,
        this,
        [this, id](int) {
            Session *target = sessionById(id);

            if (!target)
                return;

            QByteArray data(65536, '\0');
            const ssize_t count = read(
                target->masterFd,
                data.data(),
                data.size()
            );

            if (count > 0) {
                data.resize(count);
                target->output += stripControlSequences(data);

                if (target->output.size() > 100000)
                    target->output =
                        target->output.right(90000);

                emit outputChanged();
            } else if (count <= 0) {
                target->running = false;
                emit activeSessionChanged();
                emit sessionsChanged();
            }
        }
    );

    m_sessions.append(session);
    m_activeSession = session->id;

    emit sessionsChanged();
    emit activeSessionChanged();
    emit outputChanged();

    return session->id;
}

void TerminalManager::closeSessionResources(Session *session)
{
    if (!session)
        return;

    if (session->notifier) {
        session->notifier->disconnect();
        delete session->notifier;
        session->notifier = nullptr;
    }

    if (session->pid > 0) {
        ::kill(session->pid, SIGTERM);

        int status = 0;
        ::waitpid(session->pid, &status, WNOHANG);
    }

    if (session->masterFd >= 0) {
        ::close(session->masterFd);
        session->masterFd = -1;
    }
}

void TerminalManager::closeSession(int id)
{
    for (int i = 0; i < m_sessions.size(); ++i) {
        Session *session = m_sessions.at(i);

        if (session->id != id)
            continue;

        closeSessionResources(session);
        delete session;
        m_sessions.removeAt(i);

        if (m_activeSession == id) {
            m_activeSession =
                m_sessions.isEmpty() ? -1 : m_sessions.last()->id;
        }

        if (m_sessions.isEmpty())
            createSession();

        refreshSessions();
        emit activeSessionChanged();
        emit outputChanged();
        return;
    }
}

void TerminalManager::setActiveSession(int id)
{
    if (!sessionById(id))
        return;

    m_activeSession = id;
    emit activeSessionChanged();
    emit outputChanged();
}

void TerminalManager::sendInput(int id, const QString &text)
{
    Session *session = sessionById(id);

    if (!session || !session->running)
        return;

    const QByteArray data = text.toUtf8();
    ::write(session->masterFd, data.constData(), data.size());
}

void TerminalManager::sendControl(int id, const QString &control)
{
    if (control == "interrupt")
        sendInput(id, "\x03");
    else if (control == "clear")
        sendInput(id, "clear\n");
}

void TerminalManager::resizeSession(int id, int columns, int rows)
{
    Session *session = sessionById(id);

    if (!session || session->masterFd < 0)
        return;

    winsize size;
    size.ws_row = rows > 0 ? rows : 24;
    size.ws_col = columns > 0 ? columns : 80;
    size.ws_xpixel = 0;
    size.ws_ypixel = 0;
    ioctl(session->masterFd, TIOCSWINSZ, &size);
}

QString TerminalManager::clipboardText()
{
    QClipboard *clipboard = QGuiApplication::clipboard();
    return clipboard ? clipboard->text() : QString();
}

void TerminalManager::setClipboardText(const QString &text)
{
    QClipboard *clipboard = QGuiApplication::clipboard();

    if (clipboard)
        clipboard->setText(text);
}

QVariantList TerminalManager::sessions() const
{
    QVariantList result;

    for (const Session *session : m_sessions) {
        QVariantMap item;
        item["id"] = session->id;
        item["title"] = session->title;
        item["running"] = session->running;
        result.append(item);
    }

    return result;
}

int TerminalManager::activeSession() const
{
    return m_activeSession;
}

QString TerminalManager::activeOutput() const
{
    const Session *session = sessionById(m_activeSession);
    return session ? session->output : QString();
}

bool TerminalManager::activeRunning() const
{
    const Session *session = sessionById(m_activeSession);
    return session ? session->running : false;
}

void TerminalManager::refreshSessions()
{
    emit sessionsChanged();
}
