#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QSocketNotifier>

#include <sys/types.h>

class TerminalManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantList sessions READ sessions NOTIFY sessionsChanged)
    Q_PROPERTY(int activeSession READ activeSession NOTIFY activeSessionChanged)
    Q_PROPERTY(QString activeOutput READ activeOutput NOTIFY outputChanged)
    Q_PROPERTY(bool activeRunning READ activeRunning NOTIFY activeSessionChanged)

public:
    explicit TerminalManager(QObject *parent = nullptr);
    ~TerminalManager() override;

    QVariantList sessions() const;
    int activeSession() const;
    QString activeOutput() const;
    bool activeRunning() const;

    Q_INVOKABLE int createSession();
    Q_INVOKABLE void closeSession(int id);
    Q_INVOKABLE void setActiveSession(int id);
    Q_INVOKABLE void sendInput(int id, const QString &text);
    Q_INVOKABLE void sendControl(int id, const QString &control);
    Q_INVOKABLE void resizeSession(int id, int columns, int rows);
    Q_INVOKABLE QString clipboardText();
    Q_INVOKABLE void setClipboardText(const QString &text);

signals:
    void sessionsChanged();
    void activeSessionChanged();
    void outputChanged();
    void errorOccurred(const QString &message);

private:
    struct Session {
        int id = 0;
        pid_t pid = -1;
        int masterFd = -1;
        QString title;
        QString output;
        bool running = false;
        QSocketNotifier *notifier = nullptr;
    };

    Session *sessionById(int id);
    const Session *sessionById(int id) const;
    void refreshSessions();
    void closeSessionResources(Session *session);
    static QString stripControlSequences(const QByteArray &input);

    int m_nextId = 1;
    int m_activeSession = -1;
    QList<Session *> m_sessions;
};
