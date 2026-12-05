# Yuvomi for Sailfish OS - unofficial client for the self-hosted Yuvomi family planner.
TARGET = harbour-yuvomi

CONFIG += sailfishapp c++11
QT += network

SOURCES += \
    src/main.cpp \
    src/cookiestore.cpp \
    src/networkfactory.cpp \
    src/yuvomiclient.cpp

HEADERS += \
    src/cookiestore.h \
    src/networkfactory.h \
    src/yuvomiclient.h

DISTFILES += \
    qml/harbour-yuvomi.qml \
    qml/cover/*.qml \
    qml/components/*.qml \
    qml/pages/*.qml \
    qml/services/*.qml \
    qml/js/*.js \
    rpm/harbour-yuvomi.spec \
    rpm/harbour-yuvomi.changes \
    translations/*.ts \
    harbour-yuvomi.desktop

SAILFISHAPP_ICONS = 86x86 108x108 128x128 172x172

CONFIG += sailfishapp_i18n
TRANSLATIONS += \
    translations/harbour-yuvomi.ts \
    translations/harbour-yuvomi-es.ts

DEFINES += APP_VERSION=\\\"$$VERSION\\\"
