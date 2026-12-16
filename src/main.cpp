/****************************************************************************
 **
 ** QPrompt
 ** Copyright (C) 2020-2026 Javier O. Cordero Pérez
 **
 ** This file is part of QPrompt.
 **
 ** This program is free software: you can redistribute it and/or modify
 ** it under the terms of the GNU General Public License as published by
 ** the Free Software Foundation, version 3 of the License.
 **
 ** This program is distributed in the hope that it will be useful,
 ** but WITHOUT ANY WARRANTY; without even the implied warranty of
 ** MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 ** GNU General Public License for more details.
 **
 ** You should have received a copy of the GNU General Public License
 ** along with this program.  If not, see <http://www.gnu.org/licenses/>.
 **
 ****************************************************************************/

#include "qglobal.h"
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS) || defined(Q_OS_QNX)
#include <QGuiApplication>
#else
#include <QApplication>
#include <QtWidgets>
#endif
#include <QDebug>
#include <QDir>
#include <QFontDatabase>
#include <QIcon>
#include <QLibraryInfo>
#include <QQmlApplicationEngine>
#include <QQmlFileSelector>
#include <QQuickStyle>
#include <QQuickView>
#include <QSettings>
#include <QUrl>
#include <QtQml/qqml.h>
#include <QtQml>
//#include "appwindow.h"

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS) || defined(Q_OS_QNX)
#define KIRIGAMI_BUILD_TYPE_STATIC true
#include <kirigamiplugin.h>
#endif
#include <kaboutdata.h>

#include "apiserver.h"
#include "colorchooserlocalizedcontext.h"

// KColorChooser's QML module, built as a static library from 3rdparty/kcolorchooser.
Q_IMPORT_QML_PLUGIN(org_kde_kcolorchooserPlugin)

#if defined(KF6Crash_FOUND)
#include <KCrash>
#endif

#if defined(QHotkey_FOUND)
#include <QHotkey>
#endif

#if defined(Q_OS_MACOS)
#include <../3rdparty/KDMacTouchBar/src/kdmactouchbar.h>
#endif

#if defined(Q_OS_WASM)
#include <emscripten.h>
#endif

#include "../qprompt_version.h"
#include <stdlib.h>

#define QPROMPT_URI "com.cuperino.qprompt"

using namespace Qt::Literals::StringLiterals;

Q_DECL_EXPORT int main(int argc, char *argv[])
{
#if defined(Q_OS_WINDOWS)
    // Workarround for broken opacity bug in DirectX RHIs...
    qputenv("QSG_RHI_BACKEND", QByteArray("opengl"));
#endif

    // Set theme
    qputenv("QT_QUICK_CONTROLS_MATERIAL_THEME", QByteArray("Dark"));
    qputenv("QT_QUICK_CONTROLS_MATERIAL_ACCENT", QByteArray("#3daee9"));
#if defined(Q_OS_LINUX)
    qputenv("XDG_CURRENT_DESKTOP", QByteArray("KDE"));
#endif

    // Initialize app metadata. The application name must match KAboutData's componentName
    // ("qprompt"), because KAboutData::setApplicationData() later overwrites
    // QCoreApplication::applicationName() with it.
    QCoreApplication::setOrganizationName(QString::fromUtf8("Cuperino"));
    QCoreApplication::setOrganizationDomain(QString::fromUtf8(QPROMPT_URI));
    QCoreApplication::setApplicationName(QString::fromUtf8("qprompt"));
    QGuiApplication::setApplicationDisplayName(QString::fromUtf8("QPrompt"));

    // Acquire saved settings
    QSettings settings;

    QQuickStyle::setStyle("Material");
    // Instantiate app
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
    QGuiApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
#endif
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS) || defined(Q_OS_QNX)
    QGuiApplication app(argc, argv);
#else
    QApplication app(argc, argv);
#endif

#if defined(Q_OS_WASM)
    QObject::connect(&app, &QCoreApplication::aboutToQuit, []() {
        emscripten_run_script("location.reload();");
    });
    // Qt for WASM only bundles DejaVu Sans, and the browser exposes no
    // system fonts to FreeType, so emoji codepoints have nowhere to fall
    // back to. Register a bundled color emoji font with the application
    // database so QFontEngineMulti can use it as a fallback.
    QFontDatabase::addApplicationFont(QStringLiteral(":/qt/qml/com/cuperino/qprompt/fonts/NotoColorEmoji-COLRv1.ttf"));
#endif

    // Force QPrompt's bundled Breeze subset theme (compiled into
    // :/icons/breeze-internal) on every platform. This is set after the
    // QGuiApplication is constructed so it overrides any icon theme the platform
    // integration applies during construction (e.g. KDE's platform theme reading
    // the user's chosen theme from kdeglobals). Windows, macOS, WASM, Android and
    // iOS provide no system icon theme at all, so without this icon.name lookups
    // would render blank. See cmake/BreezeIconSubset.cmake.
    QIcon::setThemeSearchPaths(QIcon::themeSearchPaths() << QStringLiteral(":/icons"));
    QIcon::setThemeName(QStringLiteral("breeze-internal"));

    QTranslator translator;
    // The following code forces the use of a specific language.
    QString language = settings.value("ui/language", "").toString();
    if (language.isEmpty()) {
        // Nessuna lingua forzata: usa la lingua di sistema, con ripiego sull'inglese.
        if (translator.load(QLocale::system(), QStringLiteral("qprompt"), QStringLiteral("_"), QStringLiteral(":/i18n"))
            || translator.load(QLatin1String(":/i18n/qprompt_en.qm")))
            app.installTranslator(&translator);
    }
    else {
        const QByteArray langEnv = language.toUtf8() + ".UTF-8";
        qputenv("LANGUAGE", langEnv);
        qputenv("LC_ALL", langEnv);
        qputenv("LANG", langEnv);
        QLocale currLocale(language);
        QLocale::setDefault(currLocale);
        // Use QLocale-aware overload so "es_ES" falls back to qprompt_es.qm and "pt_BR" loads qprompt_pt_BR.qm directly
        if (translator.load(currLocale, QStringLiteral("qprompt"), QStringLiteral("_"), QStringLiteral(":/i18n")))
            app.installTranslator(&translator);
    }

    const int currentYear = QDate::currentDate().year();
    QString copyrightYear = QString::number(currentYear);
    QString copyrightStatement1 = QStringLiteral("© 2020 Javier O. Cordero Pérez");
    QString copyrightStatement2 = QStringLiteral("© 2020-2026 Javier O. Cordero Pérez"); // , copyrightYear);
    KAboutData aboutData(
        QLatin1String("qprompt"),
        QLatin1String("QPrompt"),
        QPROMPT_VERSION_STRING " (" + QString::fromUtf8(GIT_BRANCH) + "/" + QString::fromUtf8(GIT_COMMIT_HASH) + ")",
        QLatin1String("Personal teleprompter software for all video makers."),
        KAboutLicense::GPL_V3,
        (currentYear <= 2020) ? copyrightStatement1 : copyrightStatement2);
    // Overwrite default-generated values of organizationDomain & desktopFileName
    aboutData.setHomepage(QLatin1String("https://qprompt.app"));
    aboutData.setProductName("cuperino/qprompt");
    aboutData.setBugAddress("https://github.com/Cuperino/QPrompt/issues");
    aboutData.setOrganizationDomain(QByteArray(QPROMPT_URI));
    aboutData.setDesktopFileName(QLatin1String(QPROMPT_URI));
    KAboutPerson author(
        QStringLiteral("Javier O. Cordero Pérez"),
        QLatin1String("Author"),
        QLatin1String("javiercorderoperez@gmail.com"),
        QLatin1String("https://javiercordero.info"),
        QUrl("https://images.pling.com/cache/100x100-2/img/00/00/62/69/17/photo-2023-05-09-17-58-18-c.jpg"));
    aboutData.addAuthor(author);
    aboutData.addCredit(
        QString::fromUtf8("Mark"),
        QLatin1String("Wrote keycode to string QML abstraction"),
        QString::fromUtf8(""),
        QString::fromUtf8(""));
    aboutData.addCredit(QString::fromUtf8("Stuart Scoon <videosmith>"), QLatin1String("Software Tester"));
    aboutData.addCredit(QString::fromUtf8("Elimar Beck"), QLatin1String("Software Tester"));
    auto localeLangName = QLocale().name();
    if (!(language.isEmpty() || language.startsWith(QLatin1String("en"), Qt::CaseInsensitive) || localeLangName.startsWith(QLatin1String("en"), Qt::CaseInsensitive)))
        aboutData.setTranslator(QCoreApplication::translate("NAMES OF TRANSLATORS", "Names of translators"), QCoreApplication::translate("EMAILS OF TRANSLATORS", "Emails of translators"));
    // aboutData.addLicense(
    //     KAboutLicense::LGPL_V3
    //);
    //  Set the application metadata
    KAboutData::setApplicationData(aboutData);

    // Parse command line arguments
    QCommandLineParser parser;
    aboutData.setupCommandLine(&parser);
    // After setupCommandLine, which would otherwise override it with the shorter description.
    parser.setApplicationDescription(
        QLatin1String("Personal teleprompter software for all video makers. Built with ease of use, productivity, and smooth performance in mind."));
    parser.addPositionalArgument(QLatin1String("source"), QLatin1String("file", "File to copy."));
    parser.process(app);
    aboutData.processCommandLine(&parser);
    QStringList positionalArguments = parser.positionalArguments();
    QString fileToOpen = QLatin1String("");
    if (positionalArguments.length())
        fileToOpen = parser.positionalArguments().at(0);

    // Substract from 2 because order in app is intentionally inverted from order in Qt
    app.setLayoutDirection(static_cast<Qt::LayoutDirection>(2 - settings.value("ui/layout", 0).toInt()));

#if defined(KF6Crash_FOUND)
    // KCrash::setDrKonqiEnabled(true);
    KCrash::initialize();
    // KCrash::setCrashHandler( KCrash::defaultCrashHandler );
    KCrash::setFlags(KCrash::AutoRestart); // | KCrash::SaferDialog
    // qDebug() << "DrKonqui" << KCrash::isDrKonqiEnabled();
#endif

    QQmlApplicationEngine engine;

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM)
KirigamiPlugin::getInstance().registerTypes();
#endif

#if defined(Q_OS_MACOS)
    // Enable automatic display of dialog prompts on the touchbar.
    KDMacTouchBar::setAutomaticallyCreateMessageBoxTouchBar(true);
//    // Create touchbar for use through all of QPrompt's execusion
//    KDMacTouchBar *touchBar = new KDMacTouchBar();
//    //QMainWindow *mainWindow = nullptr;
//    //foreach(QWidget *widget, app.topLevelWidgets())
//    //    if(widget->inherits("QMainWindow")) {
//    //        mainWindow = qobject_cast<QMainWindow *>(widget);
//    //        break;
//    //    };
//    //KDMacTouchBar *touchBar = new KDMacTouchBar(mainWindow);
//    // Toggle teleprompter state
//    QIcon qpromptIcon(QStringLiteral(":images/qprompt"));
//    QAction *action = new QAction(qpromptIcon, "Toggle");
//    touchBar->addAction(action);
//    // connect(action, &QAction::triggered, this, &MainWindow::activated);
//    touchBar->addSeparator();
//    // Velocity and placement toachbar controls
//    touchBar->setTouchButtonStyle(KDMacTouchBar::IconOnly);
//    // Up
//    QIcon upIcon(QStringLiteral(":icons/go-previous"));
//    QAction *reduceAction = new QAction(upIcon, "Reduce");
//    touchBar->addAction(reduceAction);
//    touchBar->setPrincipialAction(reduceAction);
//    // connect(reduceAction, &QAction::triggered, this, &MainWindow::activated);
//    // Down
//    QIcon downIcon(QStringLiteral(":icons/go-next"));
//    QAction *increaseAction = new QAction(downIcon, "Increase");
//    touchBar->addAction(increaseAction);
//    // connect(increaseAction, &QAction::triggered, this, &MainWindow::activated);
////    touchBar->addSeparator();
////    // Stop prompter
////    QAction *stopAction = new QAction(upIcon, "Stop");
////    touchBar->addAction(stopAction);
////    // connect(stopAction, &QAction::triggered, this, &MainWindow::activated);
#endif

#if defined(QHotkey_FOUND)
    // Toggle transparency of all windows
    QHotkey hotkey(QKeySequence(QLatin1String("Meta+Alt+F10")), true, &app);
    QObject::connect(&hotkey, &QHotkey::activated, qApp, [&]() {
        QWindowList windows = app.allWindows();
        QWindow *topWindow = windows.first();
        const bool initiallyOpaque = topWindow->opacity() == 1.0;
        const int windowAmount = windows.length();
        for (int i = 0; i < windowAmount; i++)
            if (initiallyOpaque)
                windows[i]->setOpacity(0.2);
            else
                windows[i]->setOpacity(1.0);
    });
#endif

    // Un-comment to force RightToLeft Layout for debugging purposes
    // app.setLayoutDirection(Qt::RightToLeft);

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    app.setWindowIcon(QIcon(":/qt/qml/com/cuperino/qprompt/images/qprompt-logo-wireframe.png"));
#else
    app.setWindowIcon(QIcon(":/qt/qml/com/cuperino/qprompt/images/qprompt.png"));
#endif
    // Linux KDE Frameworks built into a custom Qt prefix install their QML modules here.
    engine.addImportPath(QLibraryInfo::path(QLibraryInfo::PrefixPath) + QStringLiteral("/lib/x86_64-linux-gnu/qml/"));
    engine.addImportPath(QLibraryInfo::path(QLibraryInfo::PrefixPath) + QStringLiteral("/lib/aarch64-linux-gnu/qml/"));
#if defined(Q_OS_WINDOWS)
    // Windows paths. The bundled KDE frameworks follow KDEInstallDirs and place
    // their QML modules in <prefix>/lib/qml, while Qt only searches <prefix>/qml.
    // Anchor the extra import path to the executable rather than to the working
    // directory, so the modules are also found when QPrompt is started with an
    // unrelated CWD, as happens with a shortcut or a file association.
    engine.addImportPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../lib/qml"));
#endif
#if defined(Q_OS_MACOS)
    const QString appDir = QCoreApplication::applicationDirPath();
    // Development build: build/bin/QPrompt.app/Contents/MacOS -> build/bin
    engine.addImportPath(QDir::cleanPath(appDir + QStringLiteral("/../../..")));
    // Packaged bundle: QPrompt.app/Contents/Resources/qml
    engine.addImportPath(QDir::cleanPath(appDir + QStringLiteral("/../Resources/qml")));
#endif
    // Send context data from C++ to QML
    engine.rootContext()->setContextObject(new ColorChooserLocalizedContext(&engine));
    engine.rootContext()->setContextProperty(QStringLiteral("aboutData"), QVariant::fromValue(KAboutData::applicationData()));
    // API HTTP locale (solo 127.0.0.1, con token) per controllare QPrompt dall'esterno.
    auto *apiServer = new ApiServer(&app);
    apiServer->start();
    engine.rootContext()->setContextProperty(QStringLiteral("qpromptApi"), apiServer);
    if (positionalArguments.length())
        engine.rootContext()->setContextProperty(QStringLiteral("fileToOpen"), fileToOpen);
#if defined(Q_OS_MACOS)
    // engine.addImportPath(QStringLiteral("/opt/homebrew/lib/qml"));
    engine.addImportPath(QStringLiteral("/opt/homebrew/Cellar/kf5-kirigami2/5.95.0/lib/qt6/qml"));
#endif
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
    engine.load(QUrl(u"qrc:/qt/qml/com/cuperino/qprompt/kirigami_ui/main.qml"_s));
#else
    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/com/cuperino/qprompt/kirigami_ui/main.qml")));
#endif

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    // qDebug() << QProcess::systemEnvironme nt();
    return app.exec();
}
