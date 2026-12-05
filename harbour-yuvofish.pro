# YuvoFish - unofficial Sailfish OS client for the self-hosted Yuvomi family planner.
TARGET = harbour-yuvofish

CONFIG += sailfishapp c++11 link_pkgconfig
QT += network
PKGCONFIG += sailfishapp sailfishsecrets

SOURCES += \
    src/main.cpp \
    src/cookiestore.cpp \
    src/networkfactory.cpp \
    src/secretstore.cpp \
    src/yuvomiclient.cpp

HEADERS += \
    src/cookiestore.h \
    src/networkfactory.h \
    src/secretstore.h \
    src/yuvomiclient.h

DISTFILES += \
    qml/harbour-yuvofish.qml \
    qml/cover/*.qml \
    qml/components/*.qml \
    qml/pages/*.qml \
    qml/services/*.qml \
    qml/js/*.js \
    rpm/harbour-yuvofish.spec \
    rpm/harbour-yuvofish.changes \
    translations/*.ts \
    harbour-yuvofish.desktop

SAILFISHAPP_ICONS = 86x86 108x108 128x128 172x172

CONFIG += sailfishapp_i18n
TRANSLATIONS += \
    translations/harbour-yuvofish.ts \
    translations/harbour-yuvofish-es.ts

DEFINES += APP_VERSION=\\\"$$VERSION\\\"
