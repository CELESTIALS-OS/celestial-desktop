cmake_minimum_required(VERSION 3.21)

project(CelestialDesktop
    VERSION 0.1.0
    LANGUAGES CXX
)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick DBus Widgets WebEngineQuick)
find_package(PkgConfig REQUIRED)

pkg_check_modules(LIBNM REQUIRED IMPORTED_TARGET libnm)
find_library(UTIL_LIBRARY util REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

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

    RESOURCES
        qml/celestial-wallpaper.png
        qml/celestial-wallpaper.svg
)

target_link_libraries(celestial-desktop
    PRIVATE
        Qt6::Quick
        Qt6::DBus
        PkgConfig::LIBNM
        ${UTIL_LIBRARY}
        Qt6::Widgets
        Qt6::WebEngineQuick
)
