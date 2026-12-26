cmake_minimum_required(VERSION 3.21)

project(CelestialDesktop
    VERSION 0.1.0
    LANGUAGES CXX
)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick DBus)
find_package(PkgConfig REQUIRED)

pkg_check_modules(LIBNM REQUIRED IMPORTED_TARGET libnm)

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
)

qt_add_qml_module(celestial-desktop
    URI Celestial
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/SettingsWindow.qml
        qml/ActivityMonitor.qml
        qml/LockScreen.qml
        qml/SoftwareInstaller.qml

    RESOURCES
        qml/celestial-wallpaper.png
)

target_link_libraries(celestial-desktop
    PRIVATE
        Qt6::Quick
        Qt6::DBus
        PkgConfig::LIBNM
)
