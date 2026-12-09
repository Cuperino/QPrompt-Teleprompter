/****************************************************************************
 **
 ** QPrompt
 ** Copyright (C) 2021-2026 Javier O. Cordero Pérez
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


import QtQuick 2.12
import org.kde.kirigami 2.11 as Kirigami
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtQuick.Controls.Material 2.12

Kirigami.OverlayDrawer {
    id: markersDrawer
    property bool reOpen: false
    background: Rectangle {
        color: Qt.rgba(Kirigami.Theme.backgroundColor.r/2, Kirigami.Theme.backgroundColor.g/2, Kirigami.Theme.backgroundColor.b/2, 1)
        // color: appTheme.__backgroundColor
        opacity: 0.92
    }
    width: popupContent.implicitWidth > 260 ? popupContent.implicitWidth : 260
    modal: !pinButton.checked
    handleVisible: false
    edge: Qt.application.layoutDirection===Qt.LeftToRight ? Qt.LeftEdge : Qt.RightEdge
    leftPadding: 0
    rightPadding: 0
    bottomPadding: 0
    topPadding: 0
    parent: prompterPage.viewport
    // Kirigami stacks drawers above default popups, which hides tooltips behind the drawer.
    // Use the default popup level so tooltips, which open later, are drawn in front.
    z: 0

    function toggle() {
        reOpen = false
        if (drawerOpen)
            close()
        else {
            prompter.document.parse()
            open()
        }
        prompter.restoreFocus()
    }

    onOpened: {
        cursorAutoHide.reset();
    }
    onClosed: {
        cursorAutoHide.restart();
    }

    Component {
        id: markerDelegateComponent
        Kirigami.SwipeListItem {
            id: swipeItem
            topPadding: 2
            bottomPadding: 2
            alwaysVisibleActions: false
            onPressed: {
                prompter.goTo(model.position)
                if (!pinButton.checked)
                    markersDrawer.close()
            }
            Label {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 11
                anchors.rightMargin: Kirigami.Settings.isMobile ? 39 : (swipeItem.containsMouse ? 122 : 8)
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: (model.keyLetter ? "(" + model.keyLetter + ") " : "") + model.text
                Behavior on anchors.rightMargin {
                    enabled: !Kirigami.Settings.isMobile
                    animation: NumberAnimation {
                        duration: Units.ShortDuration
                    }
                }
            }
            actions: [
            /*Kirigami.Action {
                enabled: model.url !== "#"
                //visible: enabled
                visible: false
                icon.name: "link"
                onTriggered: {
                    print("URL:", model.url)
                    print("Key:", model.key)
                    // Send test HTTP request
                }
            },*/
            Kirigami.Action {
                icon.name: "list-remove"
                tooltip: qsTr("Delete marker", "Marker list button tooltip")
                onTriggered: {
                    prompter.deleteMarker(model.position, model.length);
                    markerList.model.removeMarker(index);
                }
            },
            Kirigami.Action {
                visible: !(Qt.platform.os==="android" || Qt.platform.os==="ios")
                icon.name: "document-properties"
                tooltip: qsTr("Edit marker", "Marker list button tooltip")
                onTriggered: {
                    // Select marker in document
                    prompter.editMarker(model.position, model.length)
                    reOpen = true;
                    markersDrawer.close()
                    // Open marker edit dialog
                }
            }
            ]
        }
    }

    ColumnLayout {
        id: popupContent
        width: parent.width
        height: parent.height
        spacing: 0
        ListView {
            id: markerList
            Layout.fillHeight: true
            Layout.fillWidth: true
            spacing: 2
            model: prompterPage.document.markers()
            delegate: markerDelegateComponent
            clip: true
            ScrollBar.vertical: ScrollBar { }
        }
        RowLayout {
            spacing: 0
            Layout.alignment: Qt.AlignBottom
            Button {
            // Kirigami.ListItem {
            // Kirigami.BasicListItem {
                //icon: Qt.application.layoutDirection===Qt.LeftToRight ? "view-left-close" : "view-right-close"
                icon.name: Qt.application.layoutDirection===Qt.LeftToRight ? "view-left-close" : "view-right-close"
                text: qsTr("Close Marker List", "Close sidebar listing user defined markers")
                ToolTip.text: qsTr("Close", "Marker list button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                Material.theme: Material.Dark
                onClicked: {
                    markersDrawer.toggle();
                    //console.log(prompterPage.document.markers())
                }
            }
            Button {
                id: pinButton
                icon.name: checked ? "window-pin" : "window-unpin"
                checkable: true
                checked: false
                flat: true
                ToolTip.text: qsTr("Keep list open", "Marker list button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                Material.theme: Material.Dark
                Layout.maximumWidth: 50
            }
        }
    }
}
