QT += quick
CONFIG += c++17
CONFIG -= app_bundle
TEMPLATE = app
TARGET = persona-shell

SOURCES += main.cpp \\
           ApplicationCatalog.cpp

HEADERS += ApplicationCatalog.h
RESOURCES += qml.qrc
