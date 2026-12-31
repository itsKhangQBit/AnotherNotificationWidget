cmake_minimum_required(VERSION 3.16)
project(bgblur LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml)
find_package(KF6 REQUIRED COMPONENTS WindowSystem)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_qml_module(blurhelper
    URI "me.itsKhang.notificationsApplet.blurhelper"
    VERSION 1.0
    SOURCES
        blur.h
        blur.cpp
)

target_link_libraries(blurhelper PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    KF6::WindowSystem
)

set(PLUGIN_OUT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../ui/blur")

set_target_properties(blurhelper blurhelperplugin PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${PLUGIN_OUT_DIR}"
)

add_custom_command(TARGET blurhelper POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${CMAKE_CURRENT_BINARY_DIR}/qmldir"
        "${CMAKE_CURRENT_BINARY_DIR}/blurhelper.qmltypes"
        "${PLUGIN_OUT_DIR}/"
)
