#include "installer.h"
#include "theme.h"

#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    // The animations follow a real clock, so they last the same time on every screen.
    if (!qEnvironmentVariableIsSet("QSG_USE_SIMPLE_ANIMATION_DRIVER"))
        qputenv("QSG_USE_SIMPLE_ANIMATION_DRIVER", "1");

    QGuiApplication app(argc, argv);
    app.setApplicationName(u"nihility-installer"_s);
    app.setApplicationDisplayName(u"NihilityOS"_s);
    app.setDesktopFileName(u"nihility-installer"_s);
    app.setWindowIcon(QIcon(u":/qt/qml/NihilityInstaller/data/nihility.svg"_s));
    QQuickStyle::setStyle(u"Basic"_s);

    Theme theme;
    Installer installer;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(u"theme"_s, &theme);
    engine.rootContext()->setContextProperty(u"installer"_s, &installer);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("NihilityInstaller", "Main");
    return app.exec();
}
