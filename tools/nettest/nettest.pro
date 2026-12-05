# Developer tool, not packaged: runs the app's own network code (src/) against
# tools/nettest/server.py and checks where credentials go. See README.md.
TARGET = nettest
QT += network qml
CONFIG += c++11 console
DEFINES += APP_VERSION=\\\"nettest\\\"
INCLUDEPATH += ../../src
SOURCES += main.cpp secretstore_stub.cpp \
    ../../src/yuvomiclient.cpp ../../src/networkfactory.cpp ../../src/cookiestore.cpp
HEADERS += ../../src/yuvomiclient.h ../../src/networkfactory.h ../../src/cookiestore.h ../../src/secretstore.h
