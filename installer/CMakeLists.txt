cmake_minimum_required(VERSION 3.21)
project(nihility-installer VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
add_compile_options(-Wall -Wextra)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Svg)
qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(nihility-installer
  src/main.cpp
  src/installer.cpp src/installer.h
  src/theme.h
)

file(GLOB LOOKS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} data/look-*.jpg)
file(GLOB QML_FILES RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} qml/*.qml)
foreach(file ${QML_FILES})
  get_filename_component(name ${file} NAME)
  set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set_source_files_properties(qml/Tr.qml qml/Motion.qml qml/Brand.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(nihility-installer URI NihilityInstaller QML_FILES ${QML_FILES} RESOURCES data/nihility.svg data/acheron.png ${LOOKS})
target_link_libraries(nihility-installer PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Svg)

include(GNUInstallDirs)
install(TARGETS nihility-installer RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/nihility-installer.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES data/nihility-center-app.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps RENAME nihility-installer.svg)
