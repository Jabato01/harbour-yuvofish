# Developer tool, not packaged: compiles every QML file of the installed app
# with the device's own Qt/Silica and prints the errors.
#   qmlcheck /usr/share/harbour-yuvofish/qml
TARGET = qmlcheck
QT += qml quick
CONFIG += c++11
SOURCES += main.cpp
