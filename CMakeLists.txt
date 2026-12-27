cmake_minimum_required(VERSION 3.21)

project(CelestialDesktop
    VERSION 0.1.0
    LANGUAGES CXX
)

include(GNUInstallDirs)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick DBus Widgets WebEngineQuick Sql)
find_package(PkgConfig REQUIRED)

pkg_check_modules(LIBNM REQUIRED IMPORTED_TARGET libnm)
find_library(UTIL_LIBRARY util REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

set(CELESTIAL_PLYMOUTH_THEME_DIR
    "${CMAKE_INSTALL_FULL_DATADIR}/plymouth/themes/celestial"
)
configure_file(
    packaging/plymouth/celestial/celestial.plymouth.in
    ${CMAKE_CURRENT_BINARY_DIR}/celestial.plymouth
    @ONLY
)

qt_add_executable(celestial-desktop
    src/main.cpp
    src/AppLauncher.cpp
    src/AppLauncher.h
    src/SystemMonitor.cpp
    src/SystemMonitor.h
    src/IconImageProvider.cpp
    src/IconImageProvider.h
    src/PackageInstaller.cpp
    src/PackageInstaller.h
    src/WifiManager.cpp
    src/BluetoothManager.cpp
    src/BluetoothManager.h
    src/WifiManager.h
    src/FileManager.cpp
    src/FileManager.h
    src/TerminalManager.cpp
    src/TerminalManager.h
    src/BrowserManager.cpp
    src/BrowserManager.h
    src/SystemUpdateManager.cpp
    src/SystemUpdateManager.h
    src/SecurityScanner.cpp
    src/SecurityScanner.h
    src/CalendarManager.cpp
    src/CalendarManager.h
    src/NotificationManager.cpp
    src/NotificationManager.h
)

qt_add_qml_module(celestial-desktop
    URI Celestial
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/SettingsWindow.qml
        qml/ActivityMonitor.qml
        qml/SoftwareInstaller.qml
        qml/FilesWindow.qml
        qml/TerminalWindow.qml
        qml/BrowserWindow.qml
        qml/AppStoreWindow.qml
        qml/SystemWiFiPopover.qml
        qml/SystemBluetoothPopover.qml
        qml/CalendarPopover.qml
        qml/NotificationCenter.qml

    RESOURCES
        assets/celestial-galaxy-emblem.png
        qml/celestial-wallpaper.png
        qml/celestial-wallpaper.svg
        qml/icons/celestial-home.svg
        qml/icons/celestial-files.svg
        qml/icons/celestial-browser.svg
        qml/icons/celestial-settings.svg
        qml/icons/celestial-terminal.svg
        qml/icons/celestial-store.svg
        qml/icons/celestial-monitor.svg
        qml/icons/celestial-security.svg
        qml/icons/celestial-wifi.svg
        qml/icons/celestial-bluetooth.svg
        qml/icons/celestial-notifications.svg
        qml/icons/celestial-calendar.svg
)

install(
    FILES
        assets/celestial-galaxy-emblem.png
        ${CMAKE_CURRENT_BINARY_DIR}/celestial.plymouth
        packaging/plymouth/celestial/celestial.script
    DESTINATION ${CMAKE_INSTALL_DATADIR}/plymouth/themes/celestial
)

target_link_libraries(celestial-desktop
    PRIVATE
        Qt6::Quick
        Qt6::DBus
        PkgConfig::LIBNM
        ${UTIL_LIBRARY}
        Qt6::Widgets
        Qt6::WebEngineQuick
        Qt6::Sql
)

include(CTest)
if(BUILD_TESTING)
    find_program(DBUS_RUN_SESSION_EXECUTABLE dbus-run-session REQUIRED)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Test)

    qt_add_executable(celestial-bluetooth-lifecycle-test
        tests/BluetoothManagerLifecycleTest.cpp
        src/BluetoothManager.cpp
        src/BluetoothManager.h
    )
    target_include_directories(celestial-bluetooth-lifecycle-test
        PRIVATE
            src
    )
    target_link_libraries(celestial-bluetooth-lifecycle-test
        PRIVATE
            Qt6::DBus
    )

    add_test(
        NAME bluetooth-operation-lifecycle
        COMMAND
            ${DBUS_RUN_SESSION_EXECUTABLE} --
            sh -c
            [=[export DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"; exec "$1"]=]
            sh
            $<TARGET_FILE:celestial-bluetooth-lifecycle-test>
    )

    qt_add_executable(celestial-calendar-notification-test
        tests/CalendarNotificationTest.cpp
        src/CalendarManager.cpp
        src/CalendarManager.h
        src/NotificationManager.cpp
        src/NotificationManager.h
    )
    target_include_directories(celestial-calendar-notification-test
        PRIVATE
            src
    )
    target_link_libraries(celestial-calendar-notification-test
        PRIVATE
            Qt6::DBus
            Qt6::Sql
            Qt6::Test
    )

    add_test(
        NAME calendar-notification-isolated
        COMMAND
            ${DBUS_RUN_SESSION_EXECUTABLE} --
            sh -c
            [=[exec "$1"]=]
            sh
            $<TARGET_FILE:celestial-calendar-notification-test>
    )
endif()
