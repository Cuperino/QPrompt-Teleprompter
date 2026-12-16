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

import QtQuick 2.15
import org.kde.kirigami 2.11 as Kirigami
import QtQuick.Controls 2.12
import QtQuick.Window 2.12
import QtQuick.Layouts 1.12
import QtQuick.Controls.Material 2.12
import QtQuick.Dialogs 6.6
import Qt.labs.platform 1.1 as Labs
import QtCore 6.5

import com.cuperino.qprompt 1.0

Kirigami.ApplicationWindow {
    id: root

    // API locale di QPrompt (apiserver.cpp): comandi ricevuti dall'esterno e stato pubblicato.
    Connections {
        target: typeof qpromptApi !== "undefined" ? qpromptApi : null
        function onCommand(name, args) {
            const page = root.pageStack.currentItem
            if (!page || !page.prompter)
                return
            const prompter = page.prompter
            const editing = () => parseInt(prompter.state) === Prompter.States.Editing
            switch (name) {
            case "script":
                // Il testo si cambia solo in modalità modifica.
                for (let i = 0; i < 4 && !editing(); i++)
                    prompter.toggle()
                page.document.setScriptText(args.text, args.append, args.format)
                break
            case "start":
                for (let i = 0; i < 4 && parseInt(prompter.state) !== Prompter.States.Prompting; i++)
                    prompter.toggle()
                break
            case "stop":
                for (let i = 0; i < 4 && !editing(); i++)
                    prompter.toggle()
                break
            case "restart":
                prompter.goTo(0)
                break
            case "voice":
                prompter.voiceFollow = args.enabled
                break
            case "settings":
                if (args.fontSize !== undefined)
                    page.footer.fontSizeSlider.value = Math.max(page.footer.fontSizeSlider.from, Math.min(page.footer.fontSizeSlider.to, args.fontSize))
                if (args.opacity !== undefined)
                    root.__opacity = Math.max(0, Math.min(100, args.opacity)) / 100
                // Con il segui-voce la velocità fissa resta spenta.
                if (args.velocity !== undefined && !prompter.voiceFollow) {
                    prompter.__i = Math.round(Math.max(-20, Math.min(20, args.velocity)))
                    prompter.__play = true
                    prompter.position = prompter.__destination
                }
                break
            }
        }
    }
    Timer {
        interval: 400
        repeat: true
        running: typeof qpromptApi !== "undefined"
        onTriggered: {
            const page = root.pageStack.currentItem
            if (!page || !page.prompter)
                return
            const prompter = page.prompter
            const document = page.document
            const states = ["editing", "standby", "countdown", "prompting"]
            const line = parseInt(prompter.state) === Prompter.States.Prompting && prompter.voiceFollow ? document.voicePosition : document.karaokePosition
            qpromptApi.setStatus({
                state: states[parseInt(prompter.state)],
                voiceFollow: prompter.voiceFollow,
                voiceListening: document.voiceListening,
                voiceSpeaking: document.voiceSpeaking,
                currentLine: document.lineAt(line),
                lastHeard: document.lastVoiceText(),
                position: Math.round(prompter.position),
                velocity: prompter.__i,
                fontSize: page.footer.fontSizeSlider.value,
                opacity: Math.round(root.__opacity * 100),
                textLength: page.editor.length,
                apiVersion: 1
            })
        }
    }
    property bool __fullScreen: false
    on__FullScreenChanged: {
        if (Qt.platform.os === "wasm")
            AppController.wasm.toggleBrowserFullscreen();
    }
    property bool __fakeFullscreen: false
    property bool __autoFullScreen: false
    readonly property bool fullScreenOrFakeFullScreen: visibility===Kirigami.ApplicationWindow.FullScreen || __fakeFullscreen && __fullScreen && visibility===Kirigami.ApplicationWindow.Maximized
    // The following line includes macOS among the list of platforms where full screen buttons are hidden. This is done intentionally because macOS provides its own full screen buttons on the window frame and global menu. We shall not mess with what users of each platform expect.
    property bool fullScreenPlatform: Kirigami.Settings.isMobile || ['android', 'ios', 'tvos', 'qnx', 'ipados', 'osx'].indexOf(Qt.platform.os)!==-1
    //readonly property bool __translucidBackground: !Material.background.a // === 0
    //readonly property bool __translucidBackground: !Kirigami.Theme.backgroundColor.a && ['ios', 'wasm', 'tvos', 'qnx', 'ipados'].indexOf(Qt.platform.os)===-1
    property bool __translucidBackground: true
    readonly property bool __windowStayOnTop: root.pageStack.currentItem.footer.windowStaysOnTop
    property bool shadows: false
    readonly property bool __isMobile: Kirigami.Settings.isMobile
    readonly property bool themeIsMaterial: Kirigami.Settings.style==="Material" // || Kirigami.Settings.isMobile
    // mobileOrSmallScreen helps determine when to follow mobile behaviors from desktop non-mobile devices
    readonly property bool mobileOrSmallScreen: Kirigami.Settings.isMobile || root.width < 1231
    //readonly property bool __translucidBackground: false
    // Scrolling settings
    property bool __scrollAsDial: false
    property bool __invertArrowKeys: false
    property bool __invertScrollDirection: false
    property bool __noScroll: false
    property bool __telemetry: true
    property bool forceQtTextRenderer: false
    property bool passiveNotifications: true
    property bool __throttleWheel: true
    property int __wheelThrottleFactor: 8
    //property int prompterVisibility: Kirigami.ApplicationWindow.Maximized
    property double __opacity: 1
    property int __iDefault: 3
    property int onDiscard: Prompter.CloseActions.Ignore
    property string pendingRecentUrl: ""
    property bool pendingRecentIsRemote: false
    property bool ee: false
    property bool theforce: false
    property int transparencyRestartModulus: 1

    title: root.pageStack.currentItem.document.fileName + (root.pageStack.currentItem.document.modified?"*":"") + " - " + aboutData.displayName
    onTitleChanged: {
        if (Qt.platform.os === "wasm")
            AppController.wasm.setPageTitle(root.title);
    }
    Component.onCompleted: {
        if (Qt.platform.os === "wasm")
            AppController.wasm.setPageTitle(root.title);
    }
    width: 1220  // Set at 1220 to show all functionality at a glance. Set to 1200 to fit both 1280 4:3 and 1200 height monitors. Keep at or bellow 1024 and at or above 960, for best usability with common 4:3 resolutions
    height: 728  // Keep and test at 728 so that it works well with 1366x768 screens.
    // Making width and height start maximized
    //width: screen.desktopAvailableWidth
    //height: screen.desktopAvailableHeight
    minimumWidth: Kirigami.Settings.isMobile ? 291 : 351 // 338
    minimumHeight: minimumWidth

    Settings {
        category: "mainWindow"
        property alias x: root.x
        property alias y: root.y
        property alias width: root.width
        property alias height: root.height
        property alias fakeFullScreen: root.__fakeFullscreen
    }
    Settings {
        category: "scroll"
        property alias noScroll: root.__noScroll
        property alias scrollAsDial: root.__scrollAsDial
        property alias invertScrollDirection: root.__invertScrollDirection
        property alias invertArrowKeys: root.__invertArrowKeys
        property alias throttleWheel: root.__throttleWheel
        property alias wheelThrottleFactor: root.__wheelThrottleFactor
    }
    Settings {
        category: "editor"
        property alias forceQtTextRenderer: root.forceQtTextRenderer
    }
    Settings {
        category: "prompter"
        property alias stepsDefault: root.__iDefault
    }
    Settings {
        category: "background"
        property alias opacity: root.__opacity
        property alias transparency: root.__translucidBackground
        property alias shadows: root.shadows
    }
    Settings {
        category: "telemetry"
        property alias enabled: root.__telemetry
    }

    //// Theme management
    //Material.theme: themeSwitch.checked ? Material.Dark : Material.Light  // This is correct, but it isn't work working, likely because of Kirigami

    // Make backgrounds transparent
    //Material.background: "transparent"
    color: root.__translucidBackground ? "transparent" : "initial"
    // More ways to enforce transparency across systems
    //visible: true
    readonly property int hideDecorators: root.pageStack.currentItem.overlay.atTop && !root.pageStack.currentItem.viewport.forcedOrientation && parseInt(root.pageStack.currentItem.prompter.state)!==Prompter.States.Editing || Qt.platform.os==="osx" && root.pageStack.currentItem.prompterBackground.opacity!==1 || __fullScreen && __fakeFullscreen && visibility===Kirigami.ApplicationWindow.Maximized ? Qt.FramelessWindowHint : Qt.Window
    flags: this.__windowStayOnTop ? hideDecorators | Qt.WindowStaysOnTopHint : hideDecorators

    background: Rectangle {
        id: appTheme
        color: __backgroundColor
        opacity: (root.pageStack.layers.depth > 1 || (!root.__translucidBackground || root.pageStack.currentItem.prompterBackground.opacity===1)) ? 1.0 : 0.0
        //readonly property color __fontColor: parent.Material.theme===Material.Light ? "#212121" : "#fff"
        //readonly property color __iconColor: parent.Material.theme===Material.Light ? "#232629" : "#c3c7d1"
        //readonly property color __backgroundColor: __translucidBackground ? (parent.Material.theme===Material.Dark ? "#303030" : "#fafafa") : Kirigami.Theme.backgroundColor
        //readonly property color __backgroundColor: __translucidBackground ? (themeSwitch.checked ? "#303030" : "#fafafa") : Kirigami.Theme.backgroundColor
        property int selection: 0
        //readonly property color __backgroundColor: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 1)
        property color __backgroundColor: switch(appTheme.selection) {
            case 0: return Qt.rgba(Kirigami.Theme.backgroundColor.r/4, Kirigami.Theme.backgroundColor.g/4, Kirigami.Theme.backgroundColor.b/4, 1);
            case 1: return "#303030";
            case 2: return "#FAFAFA";
        }
    }

    // Full screen
    visibility: (__fullScreen && Qt.platform.os !== "wasm") ? (__fakeFullscreen ? Kirigami.ApplicationWindow.Maximized : Kirigami.ApplicationWindow.FullScreen) : (!__autoFullScreen ? Kirigami.ApplicationWindow.AutomaticVisibility : (parseInt(root.pageStack.currentItem.prompter.state)===Prompter.States.Editing ? Kirigami.ApplicationWindow.Maximized : (__fakeFullscreen ? Kirigami.ApplicationWindow.Maximized : Kirigami.ApplicationWindow.FullScreen)))

    onWidthChanged: {
        const modified = root.pageStack.currentItem.document.modified
        root.pageStack.currentItem.footer.paragraphSpacingSlider.update();
        root.pageStack.currentItem.document.modified = modified;
    }

    // Open save dialog on closing
    onClosing: function (close) {
        root.onDiscard = Prompter.CloseActions.Quit
        if (root.pageStack.currentItem.document.modified) {
            closeDialog.open()
            close.accepted = false
        }
    }

    function loadAboutPage() {
        root.pageStack.layers.clear()
        root.pageStack.layers.push(aboutPageComponent, {aboutData: aboutData})
    }
    function loadPathsPage() {
        root.pageStack.layers.clear()
        root.pageStack.layers.push(pathsPageComponent, {})
    }
    function loadRemoteControlPage() {
        root.pageStack.layers.clear()
        root.pageStack.layers.push(remoteControlPageComponent, {})
    }
    function loadTelemetryPage() {
        root.pageStack.layers.clear()
        root.pageStack.layers.push(telemetryPageComponent)
    }

    // Left Global Drawer
    globalDrawer: Kirigami.GlobalDrawer {
        id: globalMenu

        property int bannerCounter: 0
        // isMenu: true
        title: aboutData.displayName
        titleIcon: ["android"].indexOf(Qt.platform.os)===-1 ? "qrc:/qt/qml/com/cuperino/qprompt/images/qprompt.png" : "qrc:/qt/qml/com/cuperino/qprompt/images/qprompt-logo-wireframe.png"
        // Replaces Kirigami's default header to render the title using a subset of Dyuthi.
        header: RowLayout {
            visible: globalMenu.title.length > 0 || Boolean(globalMenu.titleIcon)
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                source: globalMenu.titleIcon
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.leftMargin: Kirigami.Units.largeSpacing
            }

            Kirigami.Heading {
                id: globalMenuTitle
                text: globalMenu.title
                font.family: titleFont.name
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.35 + 2
                elide: Text.ElideRight
                visible: !globalMenu.collapsed
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
                Layout.alignment: Qt.AlignVCenter
                // Dyuthi's line box sits lower than its glyphs. Shift the text so the center of its capitals, rather than its line box, aligns with the logo's center.
                transform: Translate {
                    y: (titleFontMetrics.descent - titleFontMetrics.ascent - titleFontMetrics.tightBoundingRect("P").y) / 2
                }
                FontMetrics {
                    id: titleFontMetrics
                    font: globalMenuTitle.font
                }
                FontLoader {
                    id: titleFont
                    source: "qrc:/qt/qml/com/cuperino/qprompt/fonts/Dyuthi-QPrompt.ttf"
                }
            }
        }
        resetMenuOnTriggered: globalMenu.currentSubMenu && globalMenu.currentSubMenu.name ? (["other-tweaks", "performance-tweaks", "control-settings"].indexOf(globalMenu.currentSubMenu.name)===-1) : true
        onOpened: function() {
            cursorAutoHide.reset();
        }
        onClosed: function() {
            // Do not restart cursor here or it'll prevent OverlaySheets accessible from the global menu from working.
        }
        actions: [
            Kirigami.Action {
                text: qsTr("&New", "Main menu and global menu actions")
                icon.name: "document-new"
                shortcut: StandardKey.New
                onTriggered: root.pageStack.currentItem.document.newDocument()
            },
            Kirigami.Action {
                text: qsTr("&Open", "Main menu and global menu actions")
                icon.name: "document-open"
                shortcut: StandardKey.Open
                onTriggered: {
                    root.onDiscard = Prompter.CloseActions.Open
                    root.pageStack.currentItem.document.open()
                }
            },
            Kirigami.Action {
                text: qsTr("&Open remote file", "Main menu and global menu actions")
                icon.name: "document-open-remote"
                onTriggered: {
                    root.onDiscard = Prompter.CloseActions.Network
                    root.pageStack.currentItem.document.openFromNetwork()
                }
            },
            Kirigami.Action {
                id: recentFilesAction
                text: qsTr("&Recent Files", "Main menu actions. Submenu listing recently opened documents.")
                icon.name: "document-open-recent"
                enabled: recentDocuments ? recentDocuments.count > 0 : false
            },
            Kirigami.Action {
                text: qsTr("&Save", "Main menu and global menu actions")
                icon.name: "document-save"
                shortcut: StandardKey.Save
                onTriggered: {
                    root.onDiscard = Prompter.CloseActions.Ignore
                    root.pageStack.currentItem.document.saveDialog()
                }
            },
            Kirigami.Action {
                text: qsTr("Save &As", "Main menu and global menu actions")
                visible: Qt.platform.os !== "wasm"
                icon.name: "document-save-as"
                shortcut: StandardKey.SaveAs
                onTriggered: {
                    root.onDiscard = Prompter.CloseActions.Ignore
                    root.pageStack.currentItem.document.saveAsDialog()
                }
            },
            Kirigami.Action {
                text: qsTr("&Controls Settings", "Main menu actions. Menu regarding input settings.")
                icon.name: "transform-browse"
                readonly property string name: "control-settings"
                Kirigami.Action {
                    visible: ["android", "ios", "tvos", "ipados", "qnx"].indexOf(Qt.platform.os)===-1
                    text: qsTr("Keyboard Inputs", "Main menu and global menu actions. Opens dialog to configure keyboard inputs.")
                    icon.name: "key-enter"
                    onTriggered: {
                        globalMenu.close()
                        root.pageStack.currentItem.keyConfigurationOverlay.open()
                    }
                }
                Kirigami.Action {
                    visible: ["android", "ios", "tvos", "ipados", "qnx"].indexOf(Qt.platform.os)===-1
                    text: qsTr("OBS Settings", "Main menu and global menu actions. Opens dialog to configure OBS settings.")
                    //icon.name: "obs"
                    icon.source: "qrc:/qt/qml/com/cuperino/qprompt/icons/obs.png"
                    onTriggered: {
                        globalMenu.close()
                        root.pageStack.currentItem.obsConfiguration.open()
                    }
                }
                Kirigami.Action {
                    visible: ["android", "ios", "tvos", "ipados", "qnx"].indexOf(Qt.platform.os)===-1
                    text: qsTr("Scroll throttle settings", "Open 'scroll settings' from main menu and global menu actions")
                    icon.name: "gnumeric-object-scrollbar"
                    onTriggered: {
                        globalMenu.close()
                        wheelSettings.open()
                    }
                }
                Kirigami.Action {
                    text: qsTr("Invert &arrow keys", "Main menu and global menu actions. Have up arrow behave like down arrow and vice versa while prompting.")
                    enabled: !root.__noScroll
                    icon.name: "circular-arrow-shape"
                    checkable: true
                    checked: root.__invertArrowKeys
                    onTriggered: root.__invertArrowKeys = checked
                }
                Kirigami.Action {
                    text: qsTr("Invert &scroll direction (Natural scrolling)", "Main menu and global menu actions. Invert scroll direction while prompting.")
                    enabled: !root.__noScroll
                    icon.name: "gnumeric-object-scrollbar"
                    checkable: true
                    checked: root.__invertScrollDirection
                    onTriggered: root.__invertScrollDirection = checked
                }
                Kirigami.Action {
                    text: qsTr("Use scroll as velocity &dial", "Main menu and global menu actions. Have touchpad and mouse wheel scrolling adjust velocity instead of scrolling like most other apps.")
                    enabled: !root.__noScroll
                    icon.name: "filename-bpm-amarok"
                    // ToolTip.text: qsTr("Use mouse and touchpad scroll as speed dial while prompting")
                    checkable: true
                    checked: root.__scrollAsDial
                    onTriggered: root.__scrollAsDial = checked
                }
                Kirigami.Action {
                    text: qsTr("Disable scrolling while prompting", "Main menu and global menu actions. Touchpad scrolling and mouse wheel use have no effect while prompting.")
                    icon.name: "paint-none"
                    checkable: true
                    checked: root.__noScroll
                    onTriggered: root.__noScroll = checked
                }
            },
            Kirigami.Action {
                text: qsTr("Other &Settings", "Main menu actions")
                icon.name: "configure"
//                 Kirigami.Action {
//                     text: qsTr("Telemetry")
//                     //icon.name: "document-send"
//                     onTriggered: {
//                         root.loadTelemetryPage()
//                     }
//                 }
                Kirigami.Action {
                    text: qsTr("External Tools and Applications", "Main menu actions. Load Path Settings page.")
                    visible: ['android', 'ios', 'tvos', 'wasm'].indexOf(Qt.platform.os)===-1
                    icon.name: "akonadiconsole"
                    onTriggered: loadPathsPage();
                }
                Kirigami.Action {
                    text: qsTr("Layout direction", "Main menu actions. Opens dialog for choosing layout direction.")
                    icon.name: Qt.application.layoutDirection===Qt.LeftToRight ? "format-text-direction-rtl" : "format-text-direction-ltr"
                    onTriggered: layoutDirectionSettings.open()
                }
                Kirigami.Action {
                    text: qsTr("Performance tweaks", "Main menu actions. Enters Performance tweaks submenu.")
                    readonly property string name: "performance-tweaks"
                    Kirigami.Action {
                        text: qsTr("Disable screen projections", "Main menu actions")
                        checkable: true
                        checked: !projectionManager.isEnabled
                        onTriggered: projectionManager.toggle()
                    }
                    Kirigami.Action {
                        text: qsTr("Disable timers", "Main menu actions")
                        checkable: true
                        checked: !root.pageStack.currentItem.viewport.timer.timersEnabled
                        onTriggered: root.pageStack.currentItem.viewport.timer.enabled = !checked
                    }
                    Kirigami.Action {
                        id: hideFormattingToolsWhilePromptingSetting
                        enabled: !hideFormattingToolsAlwaysSetting.checked
                        text: qsTr("Auto hide formatting tools", "Main menu actions. Hides formatting tools while not in edit mode.")
                        icon.name: "list-remove"
                        checkable: true
                        checked: root.pageStack.currentItem.footer.hideFormattingToolsWhilePrompting
                        onTriggered: root.pageStack.currentItem.footer.hideFormattingToolsWhilePrompting = checked
                    }
                    Kirigami.Action {
                        id: hideFormattingToolsAlwaysSetting
                        text: qsTr("Always hide formatting tools", "Main menu actions")
                        icon.name: "newline"
                        checkable: true
                        checked: root.pageStack.currentItem.footer.hideFormattingToolsAlways
                        onTriggered: root.pageStack.currentItem.footer.hideFormattingToolsAlways = checked
                    }
                    Kirigami.Action {
                        id: enableOverlayContrastSetting
                        text: qsTr("Disable overlay contrast", "Main menu actions. Disables contrast effect for the reading region overlay.")
                        icon.name: "edit-opacity"
                        checkable: true
                        checked: root.pageStack.currentItem.overlay.disableOverlayContrast
                        onTriggered: root.pageStack.currentItem.overlay.disableOverlayContrast = checked
                    }
                    Kirigami.Action {
                        id: enableBarsSetting
                        text: qsTr("Disable bars overlay", "Main menu actions. Disables bars surounding reading region.")
                        icon.name: "auto-transition"
                        checkable: true
                        checked: !(parseInt(root.pageStack.currentItem.overlay.styleState)>ReadRegionOverlay.PointerStates.Pointers)
                        onTriggered: {
                            if (parseInt(root.pageStack.currentItem.overlay.styleState)>ReadRegionOverlay.PointerStates.Pointers)
                                root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) - 4;
                            else
                                root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) + 4;
                        }
                    }
                    Kirigami.Action {
                        id: transparencySetting
                        property bool dirty: false
                        visible: ["android", "ios", "tvos", "ipados", "qnx"].indexOf(Qt.platform.os)===-1
                        text: qsTr("Disable background transparency")
                        icon.name: "contrast"
                        checkable: true
                        checked: !root.__translucidBackground
                        onTriggered: {
                            root.__translucidBackground = !root.__translucidBackground;
                            if (!transparencySetting.dirty) {
                                transparencySetting.dirty = true;
                                if (transparencyRestartModulus % 2) {
                                    restartDialog.visible = true;
                                    transparencyRestartModulus = 0;
                                }
                                else
                                    transparencyRestartModulus++;
                            }
                        }
                    }
                    Kirigami.Action {
                        id: subpixelSetting
                        text: qsTr("Force sub-pixel text renderer past 120px", "Main menu actions. QPrompt switches between two text rendering techniques when the base font size exceeds 120px. Enabling this option forces QPrompt to always use the default renderer, which features smoother sub-pixel animations.")
                        // Hiding option because only Qt text renderer is used on devices of greater pixel density, due to bug in rendering native fonts while scaling is enabled.
                        visible: ['android', 'ios', 'wasm', 'tvos', 'qnx', 'ipados'].indexOf(Qt.platform.os)===-1 && screen.devicePixelRatio === 1.0
                        icon.name: "format-font-size-more"
                        checkable: true
                        checked: root.forceQtTextRenderer
                        onTriggered: root.forceQtTextRenderer = checked
                    }
                }
                Kirigami.Action {
                    text: qsTr("Other tweaks", "Main menu actions. Enters Other tweaks submenu.")
                    readonly property string name: "other-tweaks"
                    Kirigami.Action {
                        text: qsTr("Show justify alignment button", "Main menu actions. Show justify button on editor toolbar")
                        icon.name: "format-justify-fill"
                        checkable: true
                        checked: root.pageStack.currentItem.footer.showJustify
                        onTriggered: root.pageStack.currentItem.footer.showJustify = checked
                    }
                    Kirigami.Action {
                        enabled: Qt.platform.os!=="wasm"
                        text: qsTr("Local file auto reload", "Main menu actions. Enable local file auto reload")
                        icon.name: "document-open"
                        checkable: true
                        checked: root.pageStack.currentItem.document.autoReload
                        onTriggered: root.pageStack.currentItem.document.autoReload = checked
                    }
                    Kirigami.Action {
                        id: fakeFullscreenSetting
                        text: qsTr("Fake fullscreen behavior", "Main menu actions. Fake fullscreen behavior instead of requesting true fullscreen")
                        visible: ['linux'].indexOf(Qt.platform.os)!==-1
                        icon.name: "view-fullscreen"
                        checkable: true
                        checked: root.__fakeFullscreen
                        onTriggered: root.__fakeFullscreen = checked
                    }
                }
                Kirigami.Action {
                    text: qsTr("Restore factory defaults", "Main menu actions")
                    icon.name: "edit-clear-history"
                    onTriggered: {
                        factoryResetDialog.open();
                    }
                }
            },
            Kirigami.Action {
                id: languageConfig
                text: qsTr("Language", "Main menu actions")
                icon.name: "amarok_change_language"
                onTriggered: {
                    languageSettings.open();
                }
            },
            Kirigami.Action {
                text: qsTr("Abou&t %1", "Main menu actions. Load about page.").arg(aboutData.displayName)
                icon.name: "help-about"
                onTriggered: loadAboutPage()
            },
            Kirigami.Action {
                visible: !Kirigami.Settings.isMobile && Qt.platform.os!=="wasm"
                text: qsTr("&Quit", "Main menu and global menu actions")
                icon.name: "application-exit"
                shortcut: StandardKey.Quit
                onTriggered: close()
            },
            // Global shortcuts
            // On ESC pressed, return to PrompterEdit mode.
            Kirigami.Action {
                visible: false
                onTriggered: {
                    // Close all sub pages
                    if (root.pageStack.layers.depth > 1) {
                        root.pageStack.layers.clear();
                        root.pageStack.currentItem.prompter.restoreFocus()
                    }
                    // Close open drawers
                    else if (root.pageStack.currentItem.markersDrawer.drawerOpen)
                        root.pageStack.currentItem.markersDrawer.toggle()
                    // Close open overlay sheets
                    else if (root.pageStack.currentItem.countdownConfiguration.opened)
                        root.pageStack.currentItem.countdownConfiguration.close()
                    else if (root.pageStack.currentItem.keyConfigurationOverlay.opened)
                        root.pageStack.currentItem.keyConfigurationOverlay.close()
                    else if (root.pageStack.currentItem.namedMarkerConfiguration.opened)
                        root.pageStack.currentItem.namedMarkerConfiguration.close()
                    else if (root.pageStack.currentItem.networkDialog.opened)
                        root.pageStack.currentItem.networkDialog.close()
                    else if (root.pageStack.currentItem.pointerConfiguration.opened)
                        root.pageStack.currentItem.pointerConfiguration.close()
                    else if (layoutDirectionSettings.opened)
                        layoutDirectionSettings.close()
                    else if (languageSettings.opened)
                        languageSettings.close()
                    else if (wheelSettings.opened)
                        wheelSettings.close()
                    // Close find, compare against enabled instead of isOpen to prevent closing find while it is invisible.
                    else if (root.pageStack.currentItem.find.enabled)
                        root.pageStack.currentItem.find.close()
                    // If editing while prompting, return focus to prompter, thus leaving edit while prompting mode.
                    else if (parseInt(root.pageStack.currentItem.prompter.state)===Prompter.States.Prompting && root.pageStack.currentItem.editor.focus)
                        root.pageStack.currentItem.prompter.focus = true;
                    // Return to edit mode if prompter is in focus
                    else if (root.pageStack.currentItem.prompter.activeFocus)
                        root.pageStack.currentItem.prompter.cancel()
                    // In any other situation, restore focus to the prompter
                    else
                       root.pageStack.currentItem.prompter.restoreFocus()
                }
                shortcut: StandardKey.Cancel
            },
            Kirigami.Action {
                visible: false
                onTriggered: root.__fullScreen = !root.__fullScreen
                shortcut: StandardKey.FullScreen
            }
        ]
        footer: OnlineResourceButtons{}
        topContent: Row {
            Button {
                id: welcomeButton
                text: qsTr("Load &Welcome", "Main menu and global actions. Load document that welcomes users.")
                flat: true
                onClicked: {
                    root.pageStack.currentItem.document.loadGuide()
                    globalMenu.close()
                }
            }
            Item {
                width: 230
                height: 50
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: undefined
                    onPressed: {
                        globalMenu.bannerCounter++;
                        // Enable easter eggs.
                        if (!(globalMenu.bannerCounter%10))
                            root.ee = true
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: !root.ee && globalMenu.bannerCounter > 4
                    text: 10 - globalMenu.bannerCounter
                    color: "white"
                    font.pixelSize: 24
                    font.family: numbersFont.name
                    FontLoader {
                        id: numbersFont
                        source: "../fonts/LibertinusSans-Regular.otf"
                    }
                }
            }
            // Button {
            //     text: qsTr("Remote", "Main menu and global actions.")
            //     flat: true
            //     onClicked: {
            //         root.pageStack.layers.push(remoteControlPageComponent, {})
            //         globalMenu.close()
            //     }
            // }
            // Button {
            //     id: themeSwitch
            //     text: qsTr("Dark &Mode", "Main menu and global actions.")
            //     flat: true
            //     onClicked: {
            //         appTheme.selection = (appTheme.selection + 1) % 3;
            //         const bg = Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 1);
            //         console.log(bg);
            //         // If the system theme is active, and its background is either black or the exact same as that of either the material light o dark theme's, skip the system theme.
            //         if (appTheme.selection===0 && (Qt.colorEqual(bg, "#000000") || Qt.colorEqual(bg, "#FAFAFA") || Qt.colorEqual(bg, "#303030")))
            //             appTheme.selection = (appTheme.selection + 1) % 3
            //         showPassiveNotification(qsTr("Feature not fully implemented"))
            //     }
            // }
        }
        content: [
            Button {
                visible: {
                    const date = new Date();
                    return ee || date.getMonth()===4 && date.getDate()===4
                }
                text: qsTr("Darth mode")
                flat: true
                checkable: true
                checked: root.theforce
                onClicked: {
                    root.theforce = checked
                    globalMenu.close()
                }
            }
        ]
    }

    LayoutDirectionSettingsOverlay {
        id: layoutDirectionSettings
    }

    LanguageSettingsOverlay {
        id: languageSettings
    }

    WheelSettingsOverlay {
        id: wheelSettings
    }

    Labs.MenuBar {
        id: nativeMenus
        window: root
        menus: [
        Labs.Menu {
            title: qsTr("&File", "Global menu actions")

            Labs.MenuItem {
                text: qsTr("&New", "Main menu and global menu actions")
                onTriggered: root.pageStack.currentItem.document.newDocument()
            }
            Labs.MenuItem {
                text: qsTr("&Open", "Main menu and global menu actions")
                onTriggered: root.pageStack.currentItem.document.open()
            }
            Labs.MenuItem {
                text: qsTr("&Open remote file", "Main menu and global menu actions")
                onTriggered: {
                    root.onDiscard = Prompter.CloseActions.Network
                    root.pageStack.currentItem.document.openFromNetwork()
                }
            }
            Labs.MenuItem {
                text: qsTr("&Save", "Main menu and global menu actions")
                onTriggered: root.pageStack.currentItem.document.saveDialog()
            }
            Labs.MenuItem {
                text: qsTr("Save &As…", "Main menu and global menu actions")
                visible: Qt.platform.os !== "wasm"
                onTriggered: root.pageStack.currentItem.document.saveAsDialog()
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("&Quit", "Main menu and global menu actions")
                onTriggered: close()
            }
        },

        Labs.Menu {
            title: qsTr("&Edit", "Global menu actions")

            Labs.MenuItem {
                text: qsTr("&Undo", "Global menu actions")
                enabled: root.pageStack.currentItem.editor.canUndo
                onTriggered: root.pageStack.currentItem.editor.undo()
            }
            Labs.MenuItem {
                text: qsTr("&Redo", "Global menu actions")
                enabled: root.pageStack.currentItem.editor.canRedo
                onTriggered: root.pageStack.currentItem.editor.redo()
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("&Copy", "Global menu and editor context menu actions")
                enabled: root.pageStack.currentItem.editor.selectedText
                onTriggered: root.pageStack.currentItem.editor.copy()
            }
            Labs.MenuItem {
                text: qsTr("Cu&t", "Global menu and editor context menu actions")
                enabled: root.pageStack.currentItem.editor.selectedText
                onTriggered: root.pageStack.currentItem.editor.cut()
            }
            Labs.MenuItem {
                text: qsTr("&Paste", "Global menu and editor context menu actions")
                enabled: root.pageStack.currentItem.editor.canPaste
                onTriggered: root.pageStack.currentItem.document.paste()
            }
        },

        Labs.Menu {
            title: qsTr("&View", "Global menu actions")

            Labs.MenuItem {
                text: qsTr("Full &screen", "Global menu actions")
                visible: !fullScreenPlatform
                checkable: true
                checked: root.__fullScreen
                onTriggered: root.__fullScreen = !root.__fullScreen
            }
            //Labs.MenuItem {
            //    text: qsTr("&Auto full screen")
            //    checkable: true
            //    checked: root.__autoFullScreen
            //    onTriggered: root.__autoFullScreen = !root.__autoFullScreen
            //}
            Labs.MenuSeparator { }
            Labs.Menu {
                title: qsTr("&Indicators", "Global menu actions. Indicators highlight reading region.")
                Labs.MenuItem {
                    text: qsTr("&Left Pointer", "Global menu actions. Shows pointer to the left of the reading region.")
                    checkable: true
                    checked: !(parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.LeftPointer && parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.BarsLeft)
                    onTriggered: root.pageStack.currentItem.overlay.styleState = barsGlobalMenu.checked ? ReadRegionOverlay.PointerStates.BarsLeft : ReadRegionOverlay.PointerStates.LeftPointer
                }
                Labs.MenuItem {
                    text: qsTr("&Right Pointer", "Global menu actions. Shows pointer to the right of the reading region.")
                    checkable: true
                    checked: !(parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.RightPointer && parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.BarsRight)
                    onTriggered: root.pageStack.currentItem.overlay.styleState = barsGlobalMenu.checked ? ReadRegionOverlay.PointerStates.BarsRight : ReadRegionOverlay.PointerStates.RightPointer
                }
                Labs.MenuItem {
                    text: qsTr("B&oth Pointers", "Global menu actions. Shows pointers to the left and right of the reading region.")
                    checkable: true
                    checked: !(parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.Pointers && parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.All)
                    onTriggered: root.pageStack.currentItem.overlay.styleState = barsGlobalMenu.checked ? ReadRegionOverlay.PointerStates.All : ReadRegionOverlay.PointerStates.Pointers
                }
                Labs.MenuItem {
                    text: qsTr("No pointers", "Disable all reading region pointers")
                    checkable: true
                    checked: !(parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.None && parseInt(root.pageStack.currentItem.overlay.styleState)!==ReadRegionOverlay.PointerStates.Bars)
                    onTriggered: root.pageStack.currentItem.overlay.styleState = barsGlobalMenu.checked ? ReadRegionOverlay.PointerStates.Bars : ReadRegionOverlay.PointerStates.None
                }
            }
            Labs.Menu {
                title: qsTr("Readin&g region", "Global menu actions. Reading region indicates where a talent should be reading from.")
                Labs.MenuItem {
                    id: barsGlobalMenu
                    text: qsTr("&Bars", "Global menu actions. Translucent bars indicate reading region.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                    onTriggered: {
                        if (parseInt(root.pageStack.currentItem.overlay.styleState)>ReadRegionOverlay.PointerStates.Pointers)
                            root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) - 4;
                        else
                            root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) + 4;
                    }
                }
                Labs.MenuSeparator { }
                Labs.MenuItem {
                    text: qsTr("&Top", "Global menu actions. Align reading region to top of prompter.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.positionState) === ReadRegionOverlay.PositionStates.Top
                    onTriggered: root.pageStack.currentItem.overlay.positionState = ReadRegionOverlay.PositionStates.Top
                }
                Labs.MenuItem {
                    text: qsTr("&Middle", "Global menu actions. Align reading region to vertical center of prompter.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.positionState) === ReadRegionOverlay.PositionStates.Middle
                    onTriggered: root.pageStack.currentItem.overlay.positionState = ReadRegionOverlay.PositionStates.Middle
                }
                Labs.MenuItem {
                    text: qsTr("&Bottom", "Global menu actions. Align reading region to bottom of prompter.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.positionState) === ReadRegionOverlay.PositionStates.Bottom
                    onTriggered: root.pageStack.currentItem.overlay.positionState = ReadRegionOverlay.PositionStates.Bottom
                }
                Labs.MenuSeparator { }
                Labs.MenuItem {
                    text: qsTr("F&ree placement", "Global menu actions. Enables drag and drop positioning of reading region.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.positionState) === ReadRegionOverlay.PositionStates.Free
                    onTriggered: root.pageStack.currentItem.overlay.positionState = ReadRegionOverlay.PositionStates.Free
                }
                Labs.MenuItem {
                    text: qsTr("C&ustom (Fixed placement)", "Global menu actions. Fix positioning of reading region to what was set in \"Free placement\" mode.")
                    checkable: true
                    checked: parseInt(root.pageStack.currentItem.overlay.positionState) === ReadRegionOverlay.PositionStates.Fixed
                    onTriggered: root.pageStack.currentItem.overlay.positionState = ReadRegionOverlay.PositionStates.Fixed
                }
            }
        },

        Labs.Menu {
            title: qsTr("For&mat", "Global menu actions")

            Labs.MenuItem {
                text: qsTr("&Bold", "Global menu actions")
                checkable: true
                checked: root.pageStack.currentItem.document.bold
                onTriggered: root.pageStack.currentItem.document.bold = checked
            }
            Labs.MenuItem {
                text: qsTr("&Italic", "Global menu actions")
                checkable: true
                checked: root.pageStack.currentItem.document.italic
                onTriggered: root.pageStack.currentItem.document.italic = checked
            }
            Labs.MenuItem {
                text: qsTr("&Underline", "Global menu actions")
                checkable: true
                checked: root.pageStack.currentItem.document.underline
                onTriggered: root.pageStack.currentItem.document.underline = checked
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: Qt.application.layoutDirection===Qt.LeftToRight ? qsTr("Align &Left", "Global menu and editor actions. Text alignment.") : qsTr("Align &Right", "Global menu and editor actions. Text alignment.")
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? root.pageStack.currentItem.document.alignment === Qt.AlignLeft : root.pageStack.currentItem.document.alignment === Qt.AlignRight
                onTriggered: {
                    if (Qt.application.layoutDirection===Qt.LeftToRight)
                        root.pageStack.currentItem.document.alignment = Qt.AlignLeft
                    else
                        root.pageStack.currentItem.document.alignment = Qt.AlignRight
                }
            }
            Labs.MenuItem {
                text: qsTr("Align Cen&ter", "Global menu actions. Text alignment.")
                checkable: true
                checked: root.pageStack.currentItem.document.alignment === Qt.AlignHCenter
                onTriggered: root.pageStack.currentItem.document.alignment = Qt.AlignHCenter
            }
            Labs.MenuItem {
                text: Qt.application.layoutDirection===Qt.LeftToRight ? qsTr("Align &Right", "Global menu actions. Text alignment.") : qsTr("Align &Left", "Global menu actions. Text alignment.")
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? root.pageStack.currentItem.document.alignment === Qt.AlignRight : root.pageStack.currentItem.document.alignment === Qt.AlignLeft
                onTriggered: {
                    if (Qt.application.layoutDirection===Qt.LeftToRight)
                        root.pageStack.currentItem.document.alignment = Qt.AlignRight
                    else
                        root.pageStack.currentItem.document.alignment = Qt.AlignLeft
                }
            }
            // Justify is proven to make text harder to read for some readers. So I'm commenting out all text justification options from the program. I'm not removing them, only commenting out in case someone needs to re-enable. This article links to various sources that validate my decision: https://kaiweber.wordpress.com/2010/05/31/ragged-right-or-justified-alignment/ - Javier
            //Labs.MenuItem {
            //    text: qsTr("Align &Justify", "Global menu actions. Text alignment.")
            //    checkable: true
            //    checked: root.pageStack.currentItem.document.alignment === Qt.AlignJustify
            //    onTriggered: root.pageStack.currentItem.document.alignment = Qt.AlignJustify
            //}
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("C&haracter", "Global menu actions. Opens dialog to format currently selected text.")
                onTriggered: root.pageStack.currentItem.document.showFontDialog();
            }
            Labs.MenuItem {
                text: qsTr("Fo&nt Color", "Global menu actions. Opens dialog to color currently selected text.")
                onTriggered: root.pageStack.currentItem.colorDialog.open()
            }
        },

        Labs.Menu {
            title: qsTr("Controls", "Global menu actions. Menu regarding input settings.")

            Labs.MenuItem {
                text: qsTr("Keyboard Inputs", "Main menu and global menu actions. Opens dialog to configure keyboard inputs.")
                onTriggered: root.pageStack.currentItem.keyConfigurationOverlay.open()
            }
            Labs.MenuItem {
                text: qsTr("OBS Settings", "Main menu and global menu actions. Opens dialog to configure OBS settings.")
                onTriggered: root.pageStack.currentItem.obsConfiguration.open()
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("Disable scrolling while prompting", "Main menu and global menu actions. Touchpad scrolling and mouse wheel use have no effect while prompting.")
                checkable: true
                checked: root.__noScroll
                onTriggered: root.__noScroll = checked
            }
            Labs.MenuItem {
                text: qsTr("Use scroll as velocity &dial", "Main menu and global menu actions. Have touchpad and mouse wheel scrolling adjust velocity instead of scrolling like most other apps.")
                enabled: !root.__noScroll
                checkable: true
                checked: root.__scrollAsDial
                onTriggered: root.__scrollAsDial = checked
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("Invert &arrow keys", "Main menu and global menu actions. Have up arrow behave like down arrow and vice versa while prompting.")
                enabled: !root.__noScroll
                checkable: true
                checked: root.__invertArrowKeys
                onTriggered: root.__invertArrowKeys = checked
            }
            Labs.MenuItem {
                text: qsTr("Invert &scroll direction (Natural scrolling)", "Main menu and global menu actions. Invert scroll direction while prompting.")
                enabled: !root.__noScroll
                checkable: true
                checked: root.__invertScrollDirection
                onTriggered: root.__invertScrollDirection = checked
            }
        },

        Labs.Menu {
            title: qsTr("&Help", "Global menu actions")

            Labs.MenuItem {
                text: qsTr("Report &Bug…", "Global menu actions")
                onTriggered: Qt.openUrlExternally("Global menu actions", "https://feedback.qprompt.app")
                icon.name: "tools-report-bug"
            }
            Labs.MenuSeparator { }
            //Labs.MenuItem {
            //     visible: false
            //     text: qsTr("Get &Studio Edition")
            //     onTriggered: Qt.openUrlExternally("https://studio.qprompt.app/")
            //     icon.name: "software-center"
            //}
            //Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("Load &Welcome", "Main menu and global actions. Load document that welcomes users.")
                icon.name: "help-about"
                onTriggered: root.pageStack.currentItem.document.loadGuide()
            }
            Labs.MenuSeparator { }
            Labs.MenuItem {
                text: qsTr("Abou&t %1", "Global menu actions. Load about page. \"About AppName\"").arg(aboutData.displayName)
                onTriggered: root.loadAboutPage()
                icon.source: "qrc:/qt/qml/com/cuperino/qprompt/images/qprompt.png"
            }
        }
        ]
    }

    // Right Context Drawer
    contextDrawer: Kirigami.ContextDrawer {
        id: contextDrawer
        // In Kirigami 6, ContextDrawer no longer auto-discovers page actions.
        // Explicitly bind to the current page's actions when on the main page.
        actions: root.pageStack.layers.depth <= 1 && root.pageStack.currentItem ? root.pageStack.currentItem.actions : []
        onOpened: function() {
            cursorAutoHide.reset();
        }
        onClosed: function() {
            cursorAutoHide.restart();
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => {
                root.pageStack.currentItem.viewport.mouse.scroll(wheel)
            }
        }
    }
    MouseArea {
        height: 40
        anchors.left: parent.left
        anchors.right: parent.right
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            root.pageStack.currentItem.viewport.mouse.scroll(wheel)
        }
    }

    CursorAutoHide {
        id: cursorAutoHide
        ignored: root.pageStack.currentItem.markersDrawer
        anchors.fill: parent
    }

    // Workaround for KDE bug 515463: Kirigami's AbstractApplicationHeader
    // setting topPadding/bottomPadding to Units.mediumSpacing, causing misalignments in Qt styles
    Binding {
        target: root.pageStack.currentItem?.globalToolBarItem ?? null
        property: "topPadding"
        value: 0
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: root.pageStack.currentItem?.globalToolBarItem ?? null
        property: "bottomPadding"
        value: 0
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: root.pageStack.layers.currentItem?.globalToolBarItem ?? null
        property: "topPadding"
        value: 0
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: root.pageStack.layers.currentItem?.globalToolBarItem ?? null
        property: "bottomPadding"
        value: 0
        restoreMode: Binding.RestoreNone
    }

    // Kirigami PageStack and PageRow
    pageStack.globalToolBar.toolbarActionAlignment: Qt.AlignHCenter
    pageStack.initialPage: prompterPageComponent
    // Auto hide global toolbar on fullscreen
    pageStack.globalToolBar.style:
        if (Kirigami.Settings.isMobile) {
            if (root.pageStack.layers.depth > 1)
                return Kirigami.ApplicationHeaderStyle.Titles
            else {
                if (Qt.platform.os==="ios")
                    return Kirigami.ApplicationHeaderStyle.ToolBar
                else
                    return Kirigami.ApplicationHeaderStyle.None
            }
        }
        else {
            if (parseInt(root.pageStack.currentItem.prompter.state)!==Prompter.States.Editing &&
                    (fullScreenOrFakeFullScreen || root.pageStack.currentItem.overlay.atTop && !root.pageStack.currentItem.viewport.forcedOrientation))
                return Kirigami.ApplicationHeaderStyle.None;
            else
                return Kirigami.ApplicationHeaderStyle.ToolBar;
        }

    // The following is not possible in the current version of Kirigami, but it should be:
    //pageStack.globalToolBar.background: Rectangle {
        //color: appTheme.__backgroundColor
    //}
    //property alias root.pageStack.currentItem: root.pageStack.currentItem
    //property alias root.pageStack.currentItem: root.pageStack.layers.currentItem
    // End of Kirigami PageStack configuration

    // Patch current page's events to outside its scope.
    //Connections {
        //target: pageStack.currentItem
        ////onTest: {  // Old syntax, use to support 5.12 and lower.
        //function onTest(data) {
            //console.log("Connection successful, received:", data)
        //}
    //}

    /*Binding {
        //target: pageStack.layers.item
        //target: pageStack.initialPage
        //target: pageStack.layers.currentItem
        //target: prompter
        property: "italic"
        value: root.italic
    }*/

    onFrameSwapped: {
        // Thus runs from here because there's no event that occurs on each bit of scroll, and this takes much less CPU than a timer, is more precise and scales better.
        root.pageStack.currentItem.prompter.markerCompare();
        // Update Projections
        if (projectionManager.isEnabled)
            root.pageStack.currentItem.viewport.grabToImage(function(p) {
                // Recount projections on each for loop iteration to prevent value from going stale because a window was closed from a different thread.
                for (var i=0; i<projectionManager.projections.count; i++)
                    projectionManager.model.setProperty(i, "p", String(p.url));
                qmlutil.r(p);
            });
    }

    ProjectionsManager {
        id: projectionManager
        backgroundColor: root.pageStack.currentItem.prompterBackground.color
        backgroundOpacity: root.pageStack.currentItem.prompterBackground.opacity
        // Forward to prompter and not editor to prevent editing from projection windows
        forwardTo: root.pageStack.currentItem.viewport
    }

    // Prompter Page Component {
    Component {
        id: prompterPageComponent
        PrompterPage {}
    }

    // Page Components
    Component {
        id: aboutPageComponent
        AboutPage {}
    }
    Component {
        id: pathsPageComponent
        PathsPage {}
    }
    // Component {
    //     id: remoteControlPageComponent
    //     RemotePage {}
    // }
    // Component {
    //     id: telemetryPageComponent
    //     TelemetryPage {}
    // }

    // Dialogues
    MessageDialog {
        id: restartDialog
        title: qsTr("Restart %1", "Restart application_name").arg(aboutData.displayName)
        text: qsTr("%1 needs to restart for this change to fully take effect.\n\nWould you like to restart %1 now? All changes to document will be lost.", "application needs to restart for this change to fully take effect.\n\nWould you like to restart application now? All changes to document will be lost.").arg(typeof aboutData !== "undefined" ? aboutData.displayName : "QPrompt")
        buttons: MessageDialog.Yes | MessageDialog.No
        modality: Qt.WindowModal
        onButtonClicked: (button, role) => {
            switch (button) {
                case MessageDialog.Yes:
                    qmlutil.restartApplication();
            }
        }
        onVisibleChanged: {
            if (visible)
                cursorAutoHide.reset();
            else
                cursorAutoHide.restart();
        }
    }

    MessageDialog {
        id: factoryResetDialog
        title: qsTr("Factory Reset")
        text: qsTr("Restore all configurations to factory defaults? QPrompt will close if you click Yes and all unsaved document changes will be lost.")
        buttons: MessageDialog.Yes | MessageDialog.No
        modality: Qt.WindowModal
        onButtonClicked: (button, role) => {
            switch (button) {
                case MessageDialog.Yes:
                    qmlutil.factoryReset();
            }
        }
        onVisibleChanged: {
            if (visible)
                cursorAutoHide.reset();
            else
                cursorAutoHide.restart();
        }
    }

    MessageDialog {
        id : closeDialog
        title: qsTr("Save Document", "Title for save before closing dialog")
        text: qsTr("Save changes to document before closing?")
        //icon: StandardIcon.Question
        buttons: (MessageDialog.Save | MessageDialog.Discard | MessageDialog.Cancel)
        modality: Qt.WindowModal
        onButtonClicked: (button, role) => {
            switch (button) {
                case MessageDialog.Discard:
                    //switch (parseInt(root.onDiscard)) {
                        //case Prompter.CloseActions.LoadGuide: root.pageStack.currentItem.document.loadGuide(); break;
                        //case Prompter.CloseActions.LoadNew: root.pageStack.currentItem.document.newDocument(); break;
                        //case Prompter.CloseActions.Quit: Qt.quit();
                        ////case Prompter.CloseActions.Quit:
                        ////default: Qt.quit();
                    //}

                    //document.saveAs(saveDialog.currentFile)
                    //root.pageStack.currentItem.document.isNewFile = true
                    switch (parseInt(root.onDiscard)) {
                        case Prompter.CloseActions.LoadGuide:
                            root.pageStack.currentItem.document.modified = false
                            root.pageStack.currentItem.document.loadGuide();
                            break;
                        case Prompter.CloseActions.LoadNew:
                            root.pageStack.currentItem.document.modified = false
                            root.pageStack.currentItem.document.newDocument();
                            break;
                        case Prompter.CloseActions.Open:
                            root.pageStack.currentItem.openDialog.open();
                            break;
                        case Prompter.CloseActions.Network:
                            root.pageStack.currentItem.networkDialog.open();
                            break;
                        case Prompter.CloseActions.RecentLocal:
                            root.pageStack.currentItem.document.modified = false
                            root.pageStack.currentItem.document.loadRecent(root.pendingRecentUrl, false);
                            break;
                        case Prompter.CloseActions.RecentRemote:
                            root.pageStack.currentItem.document.modified = false
                            root.pageStack.currentItem.document.loadRecent(root.pendingRecentUrl, true);
                            break;
                        case Prompter.CloseActions.Quit:
                            Qt.quit();
                            break;
                        default:
                            break;
                    }
                    break;
                case MessageDialog.Save:
                    root.pageStack.currentItem.document.saveDialog(parseInt(root.onDiscard)===Prompter.CloseActions.Quit)
            }
        }
        onVisibleChanged: {
            if (visible)
                cursorAutoHide.reset();
            else
                cursorAutoHide.restart();
        }
    }
    QmlUtil {
        id: qmlutil
    }

    property RecentDocuments recentDocuments: RecentDocuments {
        util: qmlutil
        targetAction: recentFilesAction
        onOpenRequested: (uri, isRemote) => {
            root.pageStack.currentItem.document.openRecent(uri, isRemote)
        }
    }
}
