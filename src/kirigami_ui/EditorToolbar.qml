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

/****************************************************************************
 **
 ** Copyright (C) 2017 The Qt Company Ltd.
 ** Contact: https://www.qt.io/licensing/
 **
 ** This file contains code originating from examples from the Qt Toolkit.
 ** The code from the examples was licensed under the following license:
 **
 ** $QT_BEGIN_LICENSE:BSD$
 ** Commercial License Usage
 ** Licensees holding valid commercial Qt licenses may use this file in
 ** accordance with the commercial license agreement provided with the
 ** Software or, alternatively, in accordance with the terms contained in
 ** a written agreement between you and The Qt Company. For licensing terms
 ** and conditions see https://www.qt.io/terms-conditions. For further
 ** information use the contact form at https://www.qt.io/contact-us.
 **
 ** BSD License Usage
 ** Alternatively, you may use the original examples code in this file under
 ** the terms of the BSD license as follows:
 **
 ** "Redistribution and use in source and binary forms, with or without
 ** modification, are permitted provided that the following conditions are
 ** met:
 **   * Redistributions of source code must retain the above copyright
 **     notice, this list of conditions and the following disclaimer.
 **   * Redistributions in binary form must reproduce the above copyright
 **     notice, this list of conditions and the following disclaimer in
 **     the documentation and/or other materials provided with the
 **     distribution.
 **   * Neither the name of The Qt Company Ltd nor the names of its
 **     contributors may be used to endorse or promote products derived
 **     from this software without specific prior written permission.
 **
 **
 ** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 ** "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 ** LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 ** A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 ** OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 ** SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 ** LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 ** DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 ** THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 ** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 ** OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE."
 **
 ** $QT_END_LICENSE$
 **
 ****************************************************************************/

import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtCore 6.5

import org.kde.kirigami 2.11 as Kirigami
import com.cuperino.qprompt 1.0

ToolBar {
    id: toolbar

    property bool showOpacityOptions: false
    property bool showFontSpacingOptions: false
    property bool showAnimationConfigOptions: false
    property bool hideFormattingToolsWhilePrompting: true
    property bool hideFormattingToolsAlways: Qt.platform.os==="linux" && root.__isMobile || Qt.platform.os==="android" || Qt.platform.os==="ios"
    property bool showJustify: false

    readonly property alias fontSizeSlider: fontSizeSlider
    readonly property alias lineHeightSlider: lineHeightSlider
    readonly property alias letterSpacingSlider: letterSpacingSlider
    readonly property alias wordSpacingSlider: wordSpacingSlider
    readonly property alias paragraphSpacingSlider: paragraphSpacingSlider
    readonly property alias fontWYSIWYGSizeSlider: fontWYSIWYGSizeSlider
    readonly property alias opacitySlider: opacitySlider
    readonly property alias baseSpeedSlider: baseSpeedSlider
    readonly property alias baseAccelerationSlider: baseAccelerationSlider
    readonly property alias onlyPositiveVelocity: positiveVelocity.checked
    readonly property alias windowStaysOnTop: windowStayOnTopButton.value
    readonly property bool showSliderIcons: toolbar.width > 381
    readonly property bool showingFormattingTools: parseInt(viewport.prompter.state)!==Prompter.States.Editing && (!toolbar.hideFormattingToolsWhilePrompting || editor.focus)

    // Hide toolbar when read region is set to bottom and viewport.prompter is not in editing state.
    enabled: !(parseInt(viewport.prompter.state)!==Prompter.States.Editing && (overlay.atBottom && !viewport.forcedOrientation || root.fullScreenOrFakeFullScreen && !editor.focus))
    height: enabled ? implicitHeight : 0
    //Behavior on height {
    //    id: height
    //    enabled: true
    //    animation: NumberAnimation {
    //        duration: Units.LongDuration
    //    }
    //}
    position: ToolBar.Footer
    background: Rectangle {
        color: Kirigami.Theme.alternateBackgroundColor.a===0 ? root.background.__backgroundColor : Kirigami.Theme.alternateBackgroundColor
        opacity: root.__opacity * 0.4 + 0.6
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => {
                viewport.mouse.scroll(wheel)
            }
        }
        Rectangle {
            color: parseInt(viewport.prompter.state)===Prompter.States.Prompting && editor.focus ? "#00AA00" : Kirigami.Theme.activeBackgroundColor
            opacity: parseInt(viewport.prompter.state)!==Prompter.States.Editing ? 0.4 : 1
            height: 3
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
        }
        WindowDragger {
            anchors.fill: parent
            window: root
            cursorShape: root.hideDecorators & Qt.FramelessWindowHint ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
        }
    }

    Settings {
        category: "kirigamiUI"
        property alias showOpacityOptions: toolbar.showOpacityOptions
        property alias showFontSpacingOptions: toolbar.showFontSpacingOptions
        property alias showAnimationConfigOptions: toolbar.showAnimationConfigOptions
        property alias showJustify: toolbar.showJustify
        property alias onlyPositiveVelocity: positiveVelocity.checked
        property alias hideFormattingToolsAlways: toolbar.hideFormattingToolsAlways
        property alias hideFormattingToolsWhilePrompting: toolbar.hideFormattingToolsWhilePrompting
    }
    Settings {
        category: "viewport.prompter"
        property alias baseSpeed: baseSpeedSlider.value
        property alias baseAcceleration: baseAccelerationSlider.value
        property alias fontSize: fontSizeSlider.value
        property alias letterSpacing: letterSpacingSlider.value
        property alias wordSpacing: wordSpacingSlider.value
        property alias lineHeight: lineHeightSlider.value
        property alias paragraphSpacingSlider: paragraphSpacingSlider.value
        property alias fontWYSIWYGSizeSlider: fontWYSIWYGSizeSlider.value
        property alias windowStaysOnTop: windowStayOnTopButton.checked
    }
    FontLoader {
        id: iconFont
        source: "../fonts/fontello.ttf"
    }
    Component {
        id: textComponent
        Text {
            SystemPalette {
                id: disabledButtonPalette
                colorGroup: SystemPalette.Disabled
            }
            anchors.fill: parent
            text: parent.parent.text
            font: parent.parent.font
            color: parent.parent.enabled ? (parent.parent.down ? /*Kirigami.Theme.positiveTextColor*/Kirigami.Theme.focusColor : (parent.parent.checked ? Kirigami.Theme.focusColor : Kirigami.Theme.textColor)) : disabledButtonPalette.buttonText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
    Flow {
        id: flow
        anchors.fill: parent
        Row {
            id: anchorsRow
            ToolButton {
                id: bookmarkListButton
                ToolTip.text: qsTr("Marker list", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF0DB" /*uE804*/
                visible: root.__isMobile ? root.width > 339 : true // root.width > 458
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checked: markersDrawer.drawerOpen
                onClicked: {
                    find.close()
                    markersDrawer.toggle()
                }
            }
            ToolButton {
                id: searchButton
                ToolTip.text: qsTr("Find and replace", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: !mobileOrSmallScreen || parseInt(viewport.prompter.state)===Prompter.States.Editing && root.width > 410
                enabled: parseInt(viewport.prompter.state)===Prompter.States.Editing || parseInt(viewport.prompter.state)===Prompter.States.Standby
                text: Qt.application.layoutDirection===Qt.LeftToRight ? "\uE847" : "\uE848"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: find.toggle()
                checked: find.visible
            }
            ToolButton {
                id: bookmarkToggleButton
                ToolTip.text: qsTr("Toggle marker", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE843"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checked: viewport.prompter.document.regularMarker
                checkable: true
                onClicked: viewport.prompter.document.regularMarker = !viewport.prompter.document.regularMarker && !viewport.prompter.document.namedMarker
            }
            ToolButton {
                id: namedBookmarkButton
                ToolTip.text: qsTr("Named marker", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: !root.__isMobile // || parseInt(viewport.prompter.state)===Prompter.States.Editing
                text: "\uE844"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checked: viewport.prompter.document.namedMarker
                checkable: true
                onClicked: namedMarkerConfiguration.open()
            }
            //ToolButton {
            //    id: debugButton
            //    text: "\uE846"
            //    contentItem: Loader { sourceComponent: textComponent }
            //    font.family: iconFont.name
            //    font.pointSize: 13
            //    focusPolicy: Qt.TabFocus
            //    onClicked: {}
            //}
            ToolSeparator {
                contentItem.visible: root.width>458 ? anchorsRow.y === playbackRow.y : anchorsRow.y === playbackRow.y || anchorsRow.y === advancedButtonsRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: playbackRow
//            visible: !root.__isMobile || parseInt(viewport.prompter.state)===Prompter.States.Prompting
            visible:
                if (root.__isMobile)
                    return parseInt(viewport.prompter.state)===Prompter.States.Prompting
                else
                    return !toolbar.hideFormattingToolsAlways && (showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing) || root.width>529;
//                    if (parseInt(viewport.prompter.state)===Prompter.States.Editing)
//                        return true
//                    else if (root.width>459)
//                        return !toolbar.hideFormattingToolsAlways && showingFormattingTools;
//                    else
//                        return true
                //}
            ToolButton {
                id: previousMarkerButton
                ToolTip.text: qsTr("Previous marker", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight?"\uE81A":"\uE818"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: viewport.prompter.goToPreviousMarker()
            }
            ToolButton {
                id: nextMarkerButton
                ToolTip.text: qsTr("Next marker", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight?"\uE818":"\uE81A"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: viewport.prompter.goToNextMarker()
            }
            ToolSeparator {
                contentItem.visible: !root.__isMobile && root.width>458 ? playbackRow.y === undoRedoRow.y || playbackRow.y === advancedButtonsRow.y : playbackRow.y === alignmentRowMobile.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: undoRedoRow
            visible: !toolbar.hideFormattingToolsAlways && (root.__isMobile ? parseInt(viewport.prompter.state)===Prompter.States.Editing && Qt.platform.os!=='ios' :  (showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing) && root.width>458)
            ToolButton {
                ToolTip.text: qsTr("Undo", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight?"\uE74F":"\uE801"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                enabled: viewport.prompter.editor.canUndo
                onClicked: viewport.prompter.editor.undo()
            }
            ToolButton {
                ToolTip.text: qsTr("Redo", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight?"\uE801":"\uE74F"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                enabled: viewport.prompter.editor.canRedo
                onClicked: viewport.prompter.editor.redo()
            }
            ToolButton {
                ToolTip.text: qsTr("Format text for easier reading", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\u00B6"
                contentItem: Loader { sourceComponent: textComponent }
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: viewport.prompter.document.formatForReading()
            }
            ToolButton {
                ToolTip.text: qsTr("Follow my voice while prompting", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uD83C\uDF99"
                contentItem: Loader { sourceComponent: textComponent }
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.voiceFollow
                onClicked: viewport.prompter.voiceFollow = checked
            }
            ToolButton {
                id: voiceInputButton
                ToolTip.text: qsTr("Choose microphone", "Editor toolbar button tooltip")
                ToolTip.visible: hovered && !voiceInputMenu.visible
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\u25BE"
                contentItem: Loader { sourceComponent: textComponent }
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: {
                    voiceInputModel.inputs = viewport.prompter.document.voiceInputs()
                    voiceInputMenu.popup(voiceInputButton, 0, voiceInputButton.height)
                }
                QtObject {
                    id: voiceInputModel
                    property var inputs: []
                }
                Menu {
                    id: voiceInputMenu
                    width: Kirigami.Units.gridUnit * 22
                    Repeater {
                        model: voiceInputModel.inputs
                        MenuItem {
                            required property var modelData
                            text: modelData.name
                            checkable: true
                            checked: viewport.prompter.document.voiceInputId === modelData.id
                            onTriggered: viewport.prompter.document.voiceInputId = modelData.id
                        }
                    }
                }
            }
            ToolSeparator {
                contentItem.visible: undoRedoRow.y === editRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: editRow
            visible: !toolbar.hideFormattingToolsAlways && !root.__isMobile && root.width>700 && (showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing)
            ToolButton {
                id: copyButton
                ToolTip.text: qsTr("Copy", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF0C5"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                enabled: viewport.prompter.editor.selectedText
                onClicked: viewport.prompter.editor.copy()
            }
            ToolButton {
                id: cutButton
                ToolTip.text: qsTr("Cut", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE80C"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                enabled: viewport.prompter.editor.selectedText
                onClicked: viewport.prompter.editor.cut()
            }
            ToolButton {
                id: pasteButton
                ToolTip.text: qsTr("Paste", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF0EA"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                enabled: viewport.prompter.editor.canPaste
                onClicked: viewport.prompter.document.paste()
            }
            ToolSeparator {
                contentItem.visible: mobileOrSmallScreen ? editRow.y === alignmentRowMobile.y : editRow.y === formatRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: alignmentRowMobile
            visible: !toolbar.hideFormattingToolsAlways && (showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing) && mobileOrSmallScreen //&&
            Menu {
                id: textAlignmentMenu
                background: Rectangle {
                    color: "#DD000000"
                    implicitWidth: 120
                }
                MenuItem {
                    text: Qt.application.layoutDirection===Qt.LeftToRight ? qsTr("&Left", "Editor actions. Text alignment.") : qsTr("&Right", "Editor actions. Text alignment.")
                    enabled: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment !== Qt.AlignLeft : viewport.prompter.document.alignment !== Qt.AlignRight
                    onTriggered: viewport.prompter.document.alignment = Qt.AlignLeft
                }
                MenuItem {
                    text: qsTr("C&enter", "Editor actions. Text alignment.")
                    enabled: !(viewport.prompter.document.alignment === Qt.AlignHCenter || (viewport.prompter.document.alignment !== Qt.AlignLeft && viewport.prompter.document.alignment !== Qt.AlignRight/*&& viewport.prompter.document.alignment !== Qt.AlignJustify*/))
                    onTriggered: viewport.prompter.document.alignment = Qt.AlignHCenter
                }
                MenuItem {
                    text: Qt.application.layoutDirection===Qt.LeftToRight ? qsTr("&Right", "Editor actions. Text alignment.") : qsTr("&Left", "Editor actions. Text alignment.")
                    enabled: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment !== Qt.AlignRight : viewport.prompter.document.alignment !== Qt.AlignLeft
                    onTriggered: viewport.prompter.document.alignment = Qt.AlignRight
                }
                MenuItem {
                    visible: toolbar.showJustify
                    height: visible ? 48 : 0
                    text: qsTr("&Justify", "Editor actions. Text alignment.")
                    enabled: viewport.prompter.document.alignment !== Qt.AlignHustify
                    onTriggered: viewport.prompter.document.alignment = Qt.AlignJustify
                }
            }
            ToolButton {
                id: mobileAlignLeftButton
                ToolTip.text: qsTr("Text alignment", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: checked
                text: Qt.application.layoutDirection===Qt.LeftToRight ? "\uE808" : "\uE80A"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment === Qt.AlignLeft : viewport.prompter.document.alignment === Qt.AlignRight
                onClicked: textAlignmentMenu.popup(this)
            }
            ToolButton {
                id: mobileAlignCenterButton
                ToolTip.text: qsTr("Text alignment", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: checked || !(alignLeftButton.checked || alignRightButton.checked || alignJustifyButton.checked)
                text: "\uE809"
                font.family: iconFont.name
                font.pointSize: 13
                contentItem: Loader { sourceComponent: textComponent }
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.alignment === Qt.AlignHCenter
                onClicked: textAlignmentMenu.popup(this)
            }
            ToolButton {
                id: mobileAlignRightButton
                ToolTip.text: qsTr("Text alignment", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: checked
                text: Qt.application.layoutDirection===Qt.LeftToRight ? "\uE80A" : "\uE808"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment === Qt.AlignRight : viewport.prompter.document.alignment === Qt.AlignLeft
                onClicked: textAlignmentMenu.popup(this)
            }
            // Justify is proven to make text harder to read for some readers. So I'm commenting out all text justification options from the program. I'm not removing them, only commenting out in case someone needs to re-enable. This article links to various sources that validate my decision: https://kaiweber.wordpress.com/2010/05/31/ragged-right-or-justified-alignment/ - Javier
            ToolButton {
               id: mobileAlignJustifyButton
                ToolTip.text: qsTr("Text alignment", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
               visible: checked && toolbar.showJustify
               text: "\uE80B"
               contentItem: Loader { sourceComponent: textComponent }
               font.family: iconFont.name
               font.pointSize: 13
               focusPolicy: Qt.TabFocus
               checkable: true
               checked: viewport.prompter.document.alignment === Qt.AlignJustify
               onClicked: textAlignmentMenu.popup(this)
            }
            ToolSeparator {
                // width: alignmentRowMobile.y === formatRow.y ? contentWidth : contentWidth / 2
                contentItem.visible: alignmentRowMobile.y === formatRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: formatRow
            visible: !toolbar.hideFormattingToolsAlways && (!root.__isMobile && showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing)
            ToolButton {
                id: boldButton
                ToolTip.text: qsTr("Bold", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE802"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.bold
                onClicked: viewport.prompter.document.bold = checked
            }
            ToolButton {
                id: italicButton
                ToolTip.text: qsTr("Italic", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE803"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.italic
                onClicked: viewport.prompter.document.italic = checked
            }
            ToolButton {
                id: underlineButton
                ToolTip.text: qsTr("Underline", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF0CD"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.underline
                onClicked: viewport.prompter.document.underline = checked
            }
            ToolButton {
                id: strikeOutButton
                ToolTip.text: qsTr("Strikethrough", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF0CC"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.strike
                onClicked: viewport.prompter.document.strike = checked
            }
            ToolButton {
                id: verticalAlignmentButton
                ToolTip.text: qsTr("Subscript or superscript", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: viewport.prompter.document.superscript ? "Aᵃ" : "Aₐ"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.subscript || viewport.prompter.document.superscript
                onClicked: {
                    if (viewport.prompter.document.subscript)
                        viewport.prompter.document.superscript = true
                    else if (viewport.prompter.document.superscript)
                        viewport.prompter.document.superscript = false
                    else
                        viewport.prompter.document.subscript = true
                }
            }
            ToolButton {
                id: capitalizationButton
                ToolTip.text: qsTr("Capitalization", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: root.width > 362
                text: viewport.prompter.document.fontCapitalization === Font.AllUppercase ? "AB" : viewport.prompter.document.fontCapitalization === Font.Capitalize ? "Ab" : "ab"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.fontCapitalization !== Font.MixedCase
                onClicked: {
                    if (viewport.prompter.document.fontCapitalization === Font.MixedCase && viewport.prompter.document.selectionIsLowerCase)
                        viewport.prompter.document.fontCapitalization = Font.Capitalize
                    else if (viewport.prompter.document.fontCapitalization === Font.MixedCase)
                        viewport.prompter.document.fontCapitalization = Font.AllLowercase
                    else if (viewport.prompter.document.fontCapitalization === Font.AllLowercase)
                        viewport.prompter.document.fontCapitalization = Font.Capitalize
                    else if (viewport.prompter.document.fontCapitalization === Font.Capitalize)
                        viewport.prompter.document.fontCapitalization = Font.AllUppercase
                    else
                        viewport.prompter.document.fontCapitalization = Font.MixedCase
                }
            }
            //ToolButton {
            //    id: subscriptButton
            //    text: "Aₐ"
            //    contentItem: Loader { sourceComponent: textComponent }
            //    font.family: iconFont.name
            //    font.pointSize: 13
            //    focusPolicy: Qt.TabFocus
            //    checkable: true
            //    checked: viewport.prompter.document.subscript
            //    onClicked: viewport.prompter.document.subscript = checked
            //}
            //ToolButton {
            //    id: superscriptButton
            //    text: "Aᵃ"
            //    contentItem: Loader { sourceComponent: textComponent }
            //    font.family: iconFont.name
            //    font.pointSize: 13
            //    focusPolicy: Qt.TabFocus
            //    checkable: true
            //    checked: viewport.prompter.document.superscript
            //    onClicked: viewport.prompter.document.superscript = checked
            //}
            ToolSeparator {
                contentItem.visible: formatRow.y === fontRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: fontRow
            visible: !toolbar.hideFormattingToolsAlways && (!root.__isMobile && showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing)
            FontLoader {
                id: westernSeriousSansfFont
                // Qt's WASM platform plugin already embeds DejaVu Sans
                source: Qt.platform.os==="wasm" ? "qrc:/fonts/DejaVuSans.ttf" : "../fonts/DejaVuSans.ttf"
            }
            FontLoader {
                id: westernDyslexicFont
                source: "../fonts/OpenDyslexic-Bold.otf"
            }
            FontLoader {
                id: asianSeriousSansFont
                source: "../fonts/SourceHanSans-Regular.ttc"
            }
            FontLoader {
                id: arabicHumaneSansFont
                source: "../fonts/ScheherazadeNew-Regular.ttf"
            }
            FontLoader {
                id: devanagariSeriousSansFont
                source: "../fonts/Palanquin-Regular.ttf"
            }
            FontLoader {
                id: bengaliHumaneSerifFont
                source: "../fonts/Kalpurush.ttf"
            }
            Menu {
                id: fontSelectionMenu
                background: Rectangle {
                    color: "#DD000000"
                    implicitWidth: 280
                }
                Text {
                    text: qsTr("Active font: %0").arg(viewport.prompter.document.fontFamily)
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    font.weight: Font.Bold
                }
                // MenuSeparator {}
                MenuItem {
                    text: qsTr("DejaVu (default, Roman, Cyrillic)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = westernSeriousSansfFont.name
                }
                MenuItem {
                    text: qsTr("OpenDyslexic (Roman)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = westernDyslexicFont.name
                }
                MenuItem {
                    text: qsTr("Source Han Sans (CH, JP, KO)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = asianSeriousSansFont.name
                }
                MenuItem {
                    text: qsTr("Scheherazade New (Arabic)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = arabicHumaneSansFont.name
                }
                MenuItem {
                    text: qsTr("Palanquin (Devangari)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = devanagariSeriousSansFont.name
                }
                MenuItem {
                    text: qsTr("Kalpurush (Bengali)", "FontName (Translatable font details)")
                    onTriggered: viewport.prompter.document.fontFamily = bengaliHumaneSerifFont.name
                }
                MenuSeparator {}
                MenuItem {
                    id: systemFontButton
                    text: qsTr("Choose System Font", "Opens system font selection dialog")
                    // Not using isMobile here, because Linux phones, unlike all others, would provide access to system fonts.
                    enabled: ['android', 'ios', 'wasm', 'tvos', 'qnx', 'ipados'].indexOf(Qt.platform.os)===-1
                    visible: enabled
                    onTriggered: {
                        if (prompterPage.document.showFontDialog())
                            showPassiveNotification(qsTr("No glyphs selected…"));
                    }
                }
                MenuSeparator {
                    visible: systemFontButton.enabled
                }
            }
            ToolButton {
                id: fontFamilyToolButton
                ToolTip.text: qsTr("Font family", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE805"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                onClicked: {
                    fontSelectionMenu.popup(this)
                }
            }
            ToolButton {
                id: textColorButton
                ToolTip.text: qsTr("Text color", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE83F" /*uF1FC*/
                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: parent.down ? Kirigami.Theme.positiveTextColor : (parent.checked ? Kirigami.Theme.focusColor : Kirigami.Theme.textColor)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: {
                    colorDialog.open();
                }
                Rectangle {
                    width: aFontMetrics.width + 3
                    height: 2
                    color: viewport.prompter.document.textColor
                    parent: textColorButton.contentItem
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.baseline: parent.baseline
                    anchors.baselineOffset: 6

                    TextMetrics {
                        id: aFontMetrics
                        font: textColorButton.font
                        text: textColorButton.text
                    }
                }
            }
            ToolButton {
                id: textBackgroundButton
                ToolTip.text: qsTr("Text highlight", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uF1FC" /*u1F3A8*/
                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: parent.down ? Kirigami.Theme.positiveTextColor : (parent.checked ? Kirigami.Theme.focusColor : Kirigami.Theme.textColor)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: {
                    highlightDialog.open();
                }
                Rectangle {
                    width: bFontMetrics.width + 3
                    height: 2
                    color: viewport.prompter.document.textBackground
                    parent: textBackgroundButton.contentItem
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.baseline: parent.baseline
                    anchors.baselineOffset: 6

                    TextMetrics {
                        id: bFontMetrics
                        font: textBackgroundButton.font
                        text: textBackgroundButton.text
                    }
                }
            }
            ToolSeparator {
                contentItem.visible: mobileOrSmallScreen ? fontRow.y === advancedButtonsRow.y : fontRow.y === alignmentRowDesktop.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: alignmentRowDesktop
            visible: !toolbar.hideFormattingToolsAlways && !mobileOrSmallScreen && (showingFormattingTools || parseInt(viewport.prompter.state)===Prompter.States.Editing)
            ToolButton {
                id: alignLeftButton
                ToolTip.text: qsTr("Align left", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight ? "\uE808" : "\uE80A"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment === Qt.AlignLeft : viewport.prompter.document.alignment === Qt.AlignRight
                onClicked: {
                    if (Qt.application.layoutDirection===Qt.LeftToRight)
                        viewport.prompter.document.alignment = Qt.AlignLeft
                    else
                        viewport.prompter.document.alignment = Qt.AlignRight
                }
            }
            ToolButton {
                id: alignCenterButton
                ToolTip.text: qsTr("Align center", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE809"
                font.family: iconFont.name
                font.pointSize: 13
                contentItem: Loader { sourceComponent: textComponent }
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.alignment === Qt.AlignHCenter
                onClicked: viewport.prompter.document.alignment = Qt.AlignHCenter
            }
            ToolButton {
                id: alignRightButton
                ToolTip.text: qsTr("Align right", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: Qt.application.layoutDirection===Qt.LeftToRight ? "\uE80A" : "\uE808"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: Qt.application.layoutDirection===Qt.LeftToRight ? viewport.prompter.document.alignment === Qt.AlignRight : viewport.prompter.document.alignment === Qt.AlignLeft
                onClicked: {
                    if (Qt.application.layoutDirection===Qt.LeftToRight)
                        viewport.prompter.document.alignment = Qt.AlignRight
                        else
                            viewport.prompter.document.alignment = Qt.AlignLeft
                }
            }
            // Justify is proven to make text harder to read for some readers. So I'm commenting out all text justification options from the program. I'm not removing them, only commenting out in case someone needs to re-enable. This article links to various sources that validate my decision: https://kaiweber.wordpress.com/2010/05/31/ragged-right-or-justified-alignment/ - Javier
            ToolButton {
                id: alignJustifyButton
                ToolTip.text: qsTr("Justify", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: toolbar.showJustify
                text: "\uE80B"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: viewport.prompter.document.alignment === Qt.AlignJustify
                onClicked: viewport.prompter.document.alignment = Qt.AlignJustify
            }
            ToolSeparator {
                contentItem.visible: alignmentRowDesktop.y === advancedButtonsRow.y
                Material.theme: Material.Dark
            }
        }
        Row {
            id: advancedButtonsRow
            //visible: parseInt(viewport.prompter.state)===Prompter.States.Editing
            ToolButton {
                id: wheelThrottleSettingsButton
                ToolTip.text: qsTr("Scroll wheel settings", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: !(Qt.platform.os==="android" || Qt.platform.os==="ios")
                text: "\uE7FF"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checked: viewport.prompter.document.namedMarker
                checkable: true
                onClicked: wheelSettings.open()
            }
            ToolButton {
                id: windowStayOnTopButton
                ToolTip.text: qsTr("Window stay on top", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                readonly property bool value: checked && enabled
                visible: !root.__isMobile && showSliderIcons && !(Qt.platform.os==="android" || Qt.platform.os==="ios" || Qt.platform.os==="wasm")
                text: "\uE800"
                checkable: true
                checked: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            ToolButton {
                ToolTip.text: qsTr("Text spacing options", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE806"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: showFontSpacingOptions
                onClicked: {
                    if (showAnimationConfigOptions || showOpacityOptions) {
                        toolbar.showOpacityOptions = false;
                        toolbar.showAnimationConfigOptions = false;
                        fontSpacingOptionsTimer.start();
                    }
                    else
                        toolbar.showFontSpacingOptions = !toolbar.showFontSpacingOptions;
                }
                Timer {
                    id: fontSpacingOptionsTimer
                    interval: Units.LongDuration
                    onTriggered: {
                        toolbar.showFontSpacingOptions = !toolbar.showFontSpacingOptions;
                    }
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Motion options", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE846" /*uF141*/
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: showAnimationConfigOptions
                onClicked: {
                    if (showFontSpacingOptions || showOpacityOptions) {
                        toolbar.showOpacityOptions = false;
                        toolbar.showFontSpacingOptions = false;
                        openAnimationConfigTimer.start();
                    }
                    else
                        toolbar.showAnimationConfigOptions = !toolbar.showAnimationConfigOptions;
                }
                Timer {
                    id: openAnimationConfigTimer
                    interval: Units.LongDuration
                    onTriggered: {
                        toolbar.showAnimationConfigOptions = !toolbar.showAnimationConfigOptions;
                    }
                }
            }
            //ToolButton {
                //id: __iDefaultButton
                //visible: root.__isMobile ? showAnimationConfigOptions : true
                //text: "\uE858"
                //contentItem: Loader { sourceComponent: textComponent }
                //font.family: iconFont.name
                //font.pointSize: 13
                //focusPolicy: Qt.TabFocus
                //checkable: true
                //checked: stepsConfiguration.opened
                //onClicked: stepsConfiguration.open()
            //}
        }
        RowLayout {
            id: velocityRow
            enabled: parseInt(viewport.prompter.state)===Prompter.States.Prompting
            visible: !root.__isMobile && root.width>1599 /*&& (showingFormattingTools || ! toolbar.hideFormattingToolsAlways)*/ || enabled
            ToolButton {
                id: positiveVelocity
                ToolTip.text: qsTr("Prompter goes forward only", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\u002B"
                visible: showSliderIcons
                enabled: velocityControlSlider.enabled
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                checkable: true
                checked: true
            }
            Label {
                text: qsTr("Velocity <pre>%1</pre>", "Velocity {VELOCITY_STEPS}").arg(viewport.prompter.__i<0 ? '-' + (viewport.prompter.__i/100).toFixed(2).slice(3) : '+' + (viewport.prompter.__i/100).toFixed(2).slice(2))
                color: Kirigami.Theme.textColor
                Layout.topMargin: 4
                Layout.bottomMargin: -14
                Layout.rightMargin: 3
                Layout.leftMargin: showSliderIcons ? 1 : 8
            }
            Slider {
                id: velocityControlSlider
                value: viewport.prompter.__i
                to: 20
                from: positiveVelocity.checked ? 0 : -velocityControlSlider.to
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    if (!(viewport.prompter.__atEnd && value>=0 || viewport.prompter.__atStart && value<0)) {
                        viewport.prompter.__i = value
                        viewport.prompter.__play = true
                        viewport.prompter.position = viewport.prompter.__destination
                    }
                }
            }
        }
        RowLayout {
            id: opacitySliderRow
            ToolButton {
                ToolTip.text: qsTr("Opacity options", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                readonly property bool value: checked && enabled
                visible: !root.__isMobile && showSliderIcons
                text: "\uE810"
                checkable: true
                checked: toolbar.showOpacityOptions
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                onClicked: {
                    if (toolbar.showFontSpacingOptions || toolbar.showAnimationConfigOptions) {
                        toolbar.showFontSpacingOptions = false;
                        toolbar.showAnimationConfigOptions = false;
                        opacityOptionsTimer.start();
                    }
                    else
                        toolbar.showOpacityOptions = !toolbar.showOpacityOptions;
                }
                Timer {
                    id: opacityOptionsTimer
                    interval: Units.LongDuration
                    onTriggered: {
                        toolbar.showOpacityOptions = !toolbar.showOpacityOptions;
                    }
                }
            }
            MouseArea {
                id: opacityDirectInput
                property bool editText: false
                visible: root.__translucidBackground && (!root.__isMobile && root.width>(parseInt(viewport.prompter.state)!==Prompter.States.Prompting ? 673 : 1175) || (parseInt(viewport.prompter.state)!==Prompter.States.Editing && parseInt(viewport.prompter.state)!==Prompter.States.Prompting)) // This check isn't optimized in case more viewport.prompter states get added in the future, even tho I think that is unlikely.
                height: opacityLabel.height
                width: opacityDirectInput.editText ? opacityTextField.width : opacityLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    opacityDirectInput.editText = true;
                    // opacityTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: opacityTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: opacityDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = opacitySlider.value;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            if (text <= opacitySlider.from)
                                root.__opacity = opacitySlider.from / 100
                            else if (text >= opacitySlider.to)
                                root.__opacity = opacitySlider.to / 100
                            else
                                root.__opacity = text / 100
                        }
                    }
                    onEditingFinished: {
                        opacityDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(text) + 1;
                        if (value > opacitySlider.to)
                            opacitySlider.value = opacitySlider.to;
                        else {
                            if (value < opacitySlider.from)
                                opacitySlider.value = opacitySlider.from;
                            else
                                opacitySlider.value = value;
                        }
                        text = opacitySlider.value;
                    }
                    Keys.onDownPressed: {
                        const value = Number(text) - 1;
                        if (value < opacitySlider.from)
                            opacitySlider.value = opacitySlider.from;
                        else {
                            if (value > opacitySlider.to)
                                opacitySlider.value = opacitySlider.to;
                            else
                                opacitySlider.value = value;
                        }
                        text = opacitySlider.value;
                    }
                }
                Label {
                    id: opacityLabel
                    text: qsTr("Opacity <pre>%1</pre>", "Opacity {TRANSPARENCY_PERCENTAGE}").arg((root.__opacity/10).toFixed(3).slice(2))
                    visible: !opacityDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: opacitySlider
                visible: opacityDirectInput.visible
                value: 100*root.__opacity
                from: 0
                to: 100
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    root.__opacity = value/100
                }
            }
        }
        RowLayout {
            visible: height>0
            height: (parseInt(viewport.prompter.state)===Prompter.States.Editing) ? implicitHeight : 0
            clip: true
            ToolButton {
                ToolTip.text: qsTr("Switch between small and large font while editing", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                enabled: !fontSizeDirectInput.editText
                text: "\uF088"
                //visible: showSliderIcons
                checkable: true
                checked: !viewport.prompter.wysiwyg
                onClicked: {
                    viewport.prompter.toggleWysiwyg()
                    paragraphSpacingSlider.update()
                }
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: fontSizeDirectInput
                property bool editText: false
                height: fontSizeLabel.height
                width: fontSizeDirectInput.editText ? fontSizeTextField.width : fontSizeLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    fontSizeDirectInput.editText = true;
                    // fontSizeTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                function percentageFromFontSize(fontSize: double): double {
                    if (viewport.prompter.wysiwyg)
                        // Inverse of: fontSize = (Math.pow(editorToolbar.fontSizeSlider.value/185,4)*185)*prompter.__vw/10
                        return Math.pow((fontSize * 10 / prompter.__vw) / 185, 1/4) * 185
                    else
                        // Inverse of: fontSize = (Math.pow(editorToolbar.fontSizeSlider.value/185,4)*185)
                        return Math.pow(fontSize / 185, 1/4) * 185
                }
                TextField {
                    id: fontSizeTextField
                    anchors.fill: parent
                    visible: fontSizeDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = viewport.prompter.fontSize;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        const value = fontSizeDirectInput.percentageFromFontSize(text);
                        if (text !== "") {
                            if (viewport.prompter.wysiwyg)
                                fontWYSIWYGSizeSlider.value = value;
                            else
                                fontSizeSlider.value = value;
                        }
                    }
                    onEditingFinished: {
                        fontSizeDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const fontSize = Number(text) + 1;
                        const value = fontSizeDirectInput.percentageFromFontSize(fontSize);
                        if (viewport.prompter.wysiwyg) {
                            if (value > fontWYSIWYGSizeSlider.to)
                                fontWYSIWYGSizeSlider.value = fontWYSIWYGSizeSlider.to;
                            else {
                                if (value < fontWYSIWYGSizeSlider.from)
                                    fontWYSIWYGSizeSlider.value = fontWYSIWYGSizeSlider.from;
                                else
                                    fontWYSIWYGSizeSlider.value = value;
                            }
                        } else {
                            if (value > fontSizeSlider.to)
                                fontSizeSlider.value = fontSizeSlider.to;
                            else {
                                if (value < fontSizeSlider.from)
                                    fontSizeSlider.value = fontSizeSlider.from;
                                else
                                    fontSizeSlider.value = value;
                            }
                        }
                        text = viewport.prompter.fontSize;
                    }
                    Keys.onDownPressed: {
                        const fontSize = Number(text) - 1;
                        const value = fontSizeDirectInput.percentageFromFontSize(fontSize);
                        if (viewport.prompter.wysiwyg) {
                            if (value < fontWYSIWYGSizeSlider.from)
                                fontWYSIWYGSizeSlider.value = fontWYSIWYGSizeSlider.from;
                            else {
                                if (value > fontWYSIWYGSizeSlider.to)
                                    fontWYSIWYGSizeSlider.value = fontWYSIWYGSizeSlider.to;
                                else
                                    fontWYSIWYGSizeSlider.value = value;
                            }
                        }
                        else {
                            if (value < fontSizeSlider.from)
                                fontSizeSlider.value = fontSizeSlider.from;
                            else {
                                if (value > fontSizeSlider.to)
                                    fontSizeSlider.value = fontSizeSlider.to;
                                else
                                    fontSizeSlider.value = value;
                            }
                        }
                        text = viewport.prompter.fontSize;
                    }
                }
                Label {
                    id: fontSizeLabel
                    visible: !fontSizeDirectInput.editText
                    text: viewport.prompter.wysiwyg ?
                              qsTr("Font size <pre>%1 (%2)</pre>", "Font size 100% (083)").arg((fontWYSIWYGSizeSlider.value/1440).toFixed(3).slice(2)).arg((viewport.prompter.fontSize/1000).toFixed(3).slice(2))
                            : qsTr("Font size <pre>%1 (%2)</pre>", "Font size 100% (083)").arg((fontSizeSlider.value/1000).toFixed(3).slice(2)).arg(viewport.prompter.fontSize)
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: 1
                }
            }
            Slider {
                id: fontSizeSlider
                visible: !viewport.prompter.wysiwyg
                focusPolicy: Qt.TabFocus
                from: 90
                value: 100
                to: 158
                stepSize: 1
                onMoved: {
                    if (visible) {
                        paragraphSpacingSlider.update();
                        fontSizeDirectInput.editText = false;
                    }
                }
            }
            Slider {
                id: fontWYSIWYGSizeSlider
                visible: viewport.prompter.wysiwyg
                from: 90
                value: 144
                to: 180 // 200
                stepSize: 0.5
                focusPolicy: Qt.TabFocus
                onMoved: {
                    if (visible) {
                        paragraphSpacingSlider.update();
                        fontSizeDirectInput.editText = false;
                    }
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showFontSpacingOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Line height", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE806"
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: lineHeightDirectInput
                property bool editText: false
                height: lineHeightLabel.height
                width: lineHeightDirectInput.editText ? lineHeightTextField.width : lineHeightLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    lineHeightDirectInput.editText = true;
                    // lineHeightTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: lineHeightTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: lineHeightDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = lineHeightSlider.value;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            if (text < lineHeightSlider.from)
                                lineHeightSlider.value = lineHeightSlider.from;
                            else if (text > lineHeightSlider.to)
                                lineHeightSlider.value = lineHeightSlider.to;
                            else
                                lineHeightSlider.value = text;
                            text = lineHeightSlider.value;
                            lineHeightSlider.update();
                        }
                    }
                    onEditingFinished: {
                        lineHeightDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(text) + 1;
                        if (value > lineHeightSlider.to)
                            lineHeightSlider.value = lineHeightSlider.to;
                        else {
                            if (value < lineHeightSlider.from)
                                lineHeightSlider.value = lineHeightSlider.from;
                            else
                                lineHeightSlider.value = value;
                        }
                        text = lineHeightSlider.value;
                        lineHeightSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = Number(text) - 1;
                        if (value < lineHeightSlider.from)
                            lineHeightSlider.value = lineHeightSlider.from;
                        else {
                            if (value > lineHeightSlider.to)
                                lineHeightSlider.value = lineHeightSlider.to;
                            else
                                lineHeightSlider.value = value;
                        }
                        text = lineHeightSlider.value;
                        lineHeightSlider.update();
                    }
                }
                Label {
                    id: lineHeightLabel
                    text: qsTr("Line height <pre>%1%</pre>", "Line height 100%").arg((lineHeightSlider.value/1000).toFixed(3).slice(2))
                    visible: !lineHeightDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: lineHeightSlider
                from: 30
                value: 100
                to: 180
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: lineHeightSlider.update()
                function update() {
                    viewport.prompter.document.setLineHeight(value);
                    lineHeightTextField.text = value;
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showFontSpacingOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Paragraph spacing", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE806"
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: paragraphSpacingDirectInput
                property bool editText: false
                height: paragraphSpacingLabel.height
                width: paragraphSpacingDirectInput.editText ? paragraphSpacingTextField.width : paragraphSpacingLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    paragraphSpacingDirectInput.editText = true;
                    // paragraphSpacingTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: paragraphSpacingTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: paragraphSpacingDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = paragraphSpacingSlider.value * 100;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            const value = text / 100;
                            if (value < paragraphSpacingSlider.from)
                                paragraphSpacingSlider.value = paragraphSpacingSlider.from;
                            else if (value > paragraphSpacingSlider.to)
                                paragraphSpacingSlider.value = paragraphSpacingSlider.to;
                            else
                                paragraphSpacingSlider.value = value;
                            text = paragraphSpacingSlider.value;
                            paragraphSpacingSlider.update();
                        }
                    }
                    onEditingFinished: {
                        paragraphSpacingDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = (Math.round(text) + 1) / 100;
                        if (value > paragraphSpacingSlider.to)
                            paragraphSpacingSlider.value = paragraphSpacingSlider.to;
                        else {
                            if (value < paragraphSpacingSlider.from)
                                paragraphSpacingSlider.value = paragraphSpacingSlider.from;
                            else
                                paragraphSpacingSlider.value = value;
                        }
                        text = Math.round(paragraphSpacingSlider.value * 100);
                        paragraphSpacingSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = (Math.round(text) - 1) / 100;
                        if (value < paragraphSpacingSlider.from)
                            paragraphSpacingSlider.value = paragraphSpacingSlider.from;
                        else {
                            if (value > paragraphSpacingSlider.to)
                                paragraphSpacingSlider.value = paragraphSpacingSlider.to;
                            else
                                paragraphSpacingSlider.value = value;
                        }
                        text = Math.round(paragraphSpacingSlider.value * 100);
                        paragraphSpacingSlider.update();
                    }
                }
                Label {
                    id: paragraphSpacingLabel
                    text: qsTr("Paragraph spacing <pre>%1%</pre>", "Paragraph spacing ±00").arg((paragraphSpacingSlider.value/10).toFixed(3).slice(2))
                    visible: !paragraphSpacingDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: paragraphSpacingSlider
                from: 0
                value: 0
                to: 2.0
                stepSize: 0.01
                focusPolicy: Qt.TabFocus
                onMoved: update()
                function update() {
                    viewport.prompter.document.setParagraphHeight(viewport.prompter.fontSize * value);
                    paragraphSpacingTextField.text = Math.round(value * 100);
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showFontSpacingOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Word spacing", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE807" // W
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                Material.theme: Material.Dark
            }
            MouseArea {
                id: wordSpacingDirectInput
                property bool editText: false
                height: wordSpacingLabel.height
                width: wordSpacingDirectInput.editText ? wordSpacingTextField.width : wordSpacingLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    wordSpacingDirectInput.editText = true;
                    // wordSpacingTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: wordSpacingTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: wordSpacingDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = wordSpacingSlider.value;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            const value = text;
                            if (value < wordSpacingSlider.from)
                                wordSpacingSlider.value = wordSpacingSlider.from;
                            else if (value > wordSpacingSlider.to)
                                wordSpacingSlider.value = wordSpacingSlider.to;
                            else
                                wordSpacingSlider.value = value;
                            text = wordSpacingSlider.value;
                            wordSpacingSlider.update();
                        }
                    }
                    onEditingFinished: {
                        wordSpacingDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(text) + 1;
                        if (value > wordSpacingSlider.to)
                            wordSpacingSlider.value = wordSpacingSlider.to;
                        else {
                            if (value < wordSpacingSlider.from)
                                wordSpacingSlider.value = wordSpacingSlider.from;
                            else
                                wordSpacingSlider.value = value;
                        }
                        text = wordSpacingSlider.value;
                        wordSpacingSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = Number(text) - 1;
                        if (value < wordSpacingSlider.from)
                            wordSpacingSlider.value = wordSpacingSlider.from;
                        else {
                            if (value > wordSpacingSlider.to)
                                wordSpacingSlider.value = wordSpacingSlider.to;
                            else
                                wordSpacingSlider.value = value;
                        }
                        text = wordSpacingSlider.value;
                        wordSpacingSlider.update();
                    }
                }
                Label {
                    id: wordSpacingLabel
                    text: qsTr("Word spacing <pre>%1</pre>", "Word spacing <pre>±00<pre>").arg((wordSpacingSlider.value<0 ? '-' + (wordSpacingSlider.value/100).toFixed(2).slice(3) : '+' + (wordSpacingSlider.value/100).toFixed(2).slice(2)))
                    visible: !wordSpacingDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: wordSpacingSlider
                from: 0 // -4
                value: 0
                to: 24
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    wordSpacingTextField.text = value;
                }
            }
        }
        RowLayout {
            visible: height>0
            height: toolbar.showSliderIcons && toolbar.showOpacityOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Toggle overlaid bars", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                readonly property bool value: checked && enabled
                visible: !root.__isMobile && showSliderIcons
                text: "="
                checkable: true
                checked: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 18
                font.bold: true
                onToggled: {
                    if (parseInt(root.pageStack.currentItem.overlay.styleState)>ReadRegionOverlay.PointerStates.Pointers)
                        root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) - 4;
                    else
                        root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) + 4;
                }
            }
            MouseArea {
                id: overlayOpacityDirectInput
                property bool editText: false
                enabled: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                height: overlayOpacityLabel.height
                width: overlayOpacityDirectInput.editText ? overlayOpacityTextField.width : overlayOpacityLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    overlayOpacityDirectInput.editText = true;
                    // overlayOpacityTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: overlayOpacityTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: overlayOpacityDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = Math.round(overlayOpacitySlider.value);
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            if (text <= overlayOpacitySlider.from)
                                viewport.__overlayOpacity = overlayOpacitySlider.from / 100
                            else if (text >= overlayOpacitySlider.to)
                                viewport.__overlayOpacity = overlayOpacitySlider.to / 100
                            else
                                viewport.__overlayOpacity = text / 100
                        }
                    }
                    onEditingFinished: {
                        overlayOpacityDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(overlayOpacityTextField.text) + 1;
                        if (value > overlayOpacitySlider.to)
                            overlayOpacitySlider.value = overlayOpacitySlider.to;
                        else {
                            if (value < overlayOpacitySlider.from)
                                overlayOpacitySlider.value = overlayOpacitySlider.from;
                            else
                                overlayOpacitySlider.value = value;
                        }
                        overlayOpacityTextField.text = overlayOpacitySlider.value;
                        overlayOpacitySlider.moved();
                    }
                    Keys.onDownPressed: {
                        const value = Number(overlayOpacityTextField.text) - 1;
                        if (value < overlayOpacitySlider.from)
                            overlayOpacitySlider.value = overlayOpacitySlider.from;
                        else {
                            if (value > overlayOpacitySlider.to)
                                overlayOpacitySlider.value = overlayOpacitySlider.to;
                            else
                                overlayOpacitySlider.value = value;
                        }
                        overlayOpacityTextField.text = overlayOpacitySlider.value;
                        overlayOpacitySlider.moved();
                    }
                }
                Label {
                    id: overlayOpacityLabel
                    text: qsTr("Bars opacity <pre>%1</pre>", "Opacity {TRANSPARENCY_PERCENTAGE}").arg((viewport.__overlayOpacity/10).toFixed(3).slice(2))
                    visible: !overlayOpacityDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: toolbar.showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: overlayOpacitySlider
                enabled: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                value: 100 * viewport.__overlayOpacity
                from: 28
                to: 88
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    viewport.__overlayOpacity = value/100
                }
            }
        }
        RowLayout {
            visible: height>0
            height: toolbar.showSliderIcons && toolbar.showOpacityOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Bars brightness", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                readonly property bool value: checked && enabled
                visible: !root.__isMobile && showSliderIcons
                text: "="
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 18
                font.bold: true
                onToggled: {
                    if (parseInt(root.pageStack.currentItem.overlay.styleState)>ReadRegionOverlay.PointerStates.Pointers)
                        root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) - 4;
                    else
                        root.pageStack.currentItem.overlay.styleState = parseInt(root.pageStack.currentItem.overlay.styleState) + 4;
                }
            }
            MouseArea {
                id: overlayBrightnessDirectInput
                property bool editText: false
                enabled: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                height: overlayBrightnessLabel.height
                width: overlayBrightnessDirectInput.editText ? overlayBrightnessTextField.width : overlayBrightnessLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    overlayBrightnessDirectInput.editText = true;
                    // overlayBrightnessTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: overlayBrightnessTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: overlayBrightnessDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = Math.round(overlayBrightnessSlider.value);
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            if (text <= overlayBrightnessSlider.from)
                                viewport.__overlayBrightness = overlayBrightnessSlider.from / 100
                            else if (text >= overlayBrightnessSlider.to)
                                viewport.__overlayBrightness = overlayBrightnessSlider.to / 100
                            else
                                viewport.__overlayBrightness = text / 100
                        }
                    }
                    onEditingFinished: {
                        overlayBrightnessDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(overlayBrightnessTextField.text) + 1;
                        if (value > overlayBrightnessSlider.to)
                            overlayBrightnessSlider.value = overlayBrightnessSlider.to;
                        else {
                            if (value < overlayBrightnessSlider.from)
                                overlayBrightnessSlider.value = overlayBrightnessSlider.from;
                            else
                                overlayBrightnessSlider.value = value;
                        }
                        overlayBrightnessTextField.text = overlayBrightnessSlider.value;
                        overlayBrightnessSlider.moved();
                    }
                    Keys.onDownPressed: {
                        const value = Number(overlayBrightnessTextField.text) - 1;
                        if (value < overlayBrightnessSlider.from)
                            overlayBrightnessSlider.value = overlayBrightnessSlider.from;
                        else {
                            if (value > overlayBrightnessSlider.to)
                                overlayBrightnessSlider.value = overlayBrightnessSlider.to;
                            else
                                overlayBrightnessSlider.value = value;
                        }
                        overlayBrightnessTextField.text = overlayBrightnessSlider.value;
                        overlayBrightnessSlider.moved();
                    }
                }
                Label {
                    id: overlayBrightnessLabel
                    text: qsTr("Bars brightness <pre>%1</pre>", "Brightness {TRANSPARENCY_PERCENTAGE}").arg((viewport.__overlayBrightness/10).toFixed(3).slice(2))
                    visible: !overlayBrightnessDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: toolbar.showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: overlayBrightnessSlider
                enabled: parseInt(root.pageStack.currentItem.overlay.styleState) > ReadRegionOverlay.PointerStates.Pointers
                value: 100 * viewport.__overlayBrightness
                from: 0
                to: 100
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    viewport.__overlayBrightness = value/100
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showFontSpacingOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Letter spacing", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE807"
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: letterSpacingDirectInput
                property bool editText: false
                height: letterSpacingLabel.height
                width: letterSpacingDirectInput.editText ? letterSpacingTextField.width : letterSpacingLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    letterSpacingDirectInput.editText = true;
                    // letterSpacingTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: letterSpacingTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: letterSpacingDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = letterSpacingSlider.value;
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            const value = text;
                            if (value < letterSpacingSlider.from)
                                letterSpacingSlider.value = letterSpacingSlider.from;
                            else if (value > letterSpacingSlider.to)
                                letterSpacingSlider.value = letterSpacingSlider.to;
                            else
                                letterSpacingSlider.value = value;
                            text = letterSpacingSlider.value;
                            letterSpacingSlider.update();
                        }
                    }
                    onEditingFinished: {
                        letterSpacingDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number(text) + 1;
                        if (value > letterSpacingSlider.to)
                            letterSpacingSlider.value = letterSpacingSlider.to;
                        else {
                            if (value < letterSpacingSlider.from)
                                letterSpacingSlider.value = letterSpacingSlider.from;
                            else
                                letterSpacingSlider.value = value;
                        }
                        text = letterSpacingSlider.value;
                        letterSpacingSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = text - 1;
                        if (value < letterSpacingSlider.from)
                            letterSpacingSlider.value = letterSpacingSlider.from;
                        else {
                            if (value > letterSpacingSlider.to)
                                letterSpacingSlider.value = letterSpacingSlider.to;
                            else
                                letterSpacingSlider.value = value;
                        }
                        text = letterSpacingSlider.value;
                        letterSpacingSlider.update();
                    }
                }
                Label {
                    id: letterSpacingLabel
                    text: qsTr("Letter spacing <pre>%1</pre>", "Letter spacing ±00").arg((letterSpacingSlider.value<0 ? '-' + (letterSpacingSlider.value/100).toFixed(2).slice(3) : '+' + (letterSpacingSlider.value/100).toFixed(2).slice(2)))
                    visible: !letterSpacingDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: letterSpacingSlider
                from: -12
                value: 0
                to: 12
                stepSize: 1
                focusPolicy: Qt.TabFocus
                onMoved: {
                    letterSpacingTextField.text = value;
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showAnimationConfigOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Step speed", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE846"
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: baseSpeedDirectInput
                property bool editText: false
                height: baseSpeedLabel.height
                width: baseSpeedDirectInput.editText ? baseSpeedTextField.width : baseSpeedLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    baseSpeedDirectInput.editText = true;
                    // baseSpeedTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: baseSpeedTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: baseSpeedDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = (Number.fromLocaleString(Qt.locale(), baseSpeedSlider.value) / 100).toLocaleString(Qt.locale(), "f", 2);
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            const value = Number.fromLocaleString(Qt.locale(), text) * 100;
                            if (value < baseSpeedSlider.from)
                                baseSpeedSlider.value = baseSpeedSlider.from;
                            else if (value > baseSpeedSlider.to)
                                baseSpeedSlider.value = baseSpeedSlider.to;
                            else
                                baseSpeedSlider.value = Math.round(value / baseSpeedSlider.stepSize) * baseSpeedSlider.stepSize;
                            text = baseSpeedSlider.value.toLocaleString(Qt.locale(), "f", 2);
                            baseSpeedSlider.update();
                        }
                    }
                    onEditingFinished: {
                        baseSpeedDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number.fromLocaleString(Qt.locale(), text) * 100 + baseSpeedSlider.stepSize
                        if (value > baseSpeedSlider.to)
                            baseSpeedSlider.value = baseSpeedSlider.to;
                        else {
                            if (value < baseSpeedSlider.from)
                                baseSpeedSlider.value = baseSpeedSlider.from;
                            else
                                baseSpeedSlider.value = Math.round(value / baseSpeedSlider.stepSize) * baseSpeedSlider.stepSize;
                        }
                        text = (baseSpeedSlider.value / 100).toLocaleString(Qt.locale(), "f", 2);
                        baseSpeedSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = Number.fromLocaleString(Qt.locale(), text) * 100 - baseSpeedSlider.stepSize;
                        if (value < baseSpeedSlider.from)
                            baseSpeedSlider.value = baseSpeedSlider.from;
                        else {
                            if (value > baseSpeedSlider.to)
                                baseSpeedSlider.value = baseSpeedSlider.to;
                            else
                                baseSpeedSlider.value = Math.round(value / baseSpeedSlider.stepSize) * baseSpeedSlider.stepSize;
                        }
                        text = (baseSpeedSlider.value / 100).toLocaleString(Qt.locale(), "f", 2);
                        baseSpeedSlider.update();
                    }
                }
                Label {
                    id: baseSpeedLabel
                    text: qsTr("Step speed <pre>%1</pre>", "Step speed 1.00").arg((baseSpeedSlider.value/100).toLocaleString(Qt.locale(), "f", 2))
                    visible: !baseSpeedDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: baseSpeedSlider
                from: 10
                value: 100
                to: 500
                stepSize: 5
                focusPolicy: Qt.TabFocus
                onMoved: {
                    viewport.__baseSpeed = value;
                    viewport.prompter.focus = true;
                    viewport.prompter.position = viewport.prompter.__destination
                }
            }
        }
        RowLayout {
            visible: height>0
            height: showAnimationConfigOptions ? implicitHeight : 0
            clip: true
            Behavior on height{
                enabled: true
                animation: NumberAnimation {
                    duration: Units.LongDuration
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Step acceleration", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                text: "\uE846"
                visible: showSliderIcons
                enabled: false
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
            }
            MouseArea {
                id: baseAccelerationDirectInput
                property bool editText: false
                height: baseAccelerationLabel.height
                width: baseAccelerationDirectInput.editText ? baseAccelerationTextField.width : baseAccelerationLabel.width
                onDoubleClicked: {
                    if (Qt.platform.os !== "android")
                        enterEditMode()
                }
                onPressAndHold: {
                    if (Qt.platform.os === "android")
                        enterEditMode();
                }
                function enterEditMode() {
                    baseAccelerationDirectInput.editText = true;
                    // baseAccelerationTextField.selectAll();  // Uncomment to autoselect when entering edit mode.
                }
                TextField {
                    id: baseAccelerationTextField
                    anchors.fill: parent
                    anchors.leftMargin: -2
                    anchors.rightMargin: -2
                    visible: baseAccelerationDirectInput.editText
                    readOnly: !visible
                    text: ""
                    onVisibleChanged: {
                        if (visible) {
                            text = (baseAccelerationSlider.value / 100).toLocaleString(Qt.locale(), "f", 2);
                            forceActiveFocus();
                        }
                    }
                    onAccepted: {
                        if (text !== "") {
                            const value = Number.fromLocaleString(Qt.locale(), baseAccelerationTextField.text) * 100;
                            if (value < baseAccelerationSlider.from)
                                baseAccelerationSlider.value = baseAccelerationSlider.from;
                            else if (value > baseAccelerationSlider.to)
                                baseAccelerationSlider.value = baseAccelerationSlider.to;
                            else
                                baseAccelerationSlider.value = Math.round(value / baseAccelerationSlider.stepSize) * baseAccelerationSlider.stepSize;
                            baseAccelerationTextField.text = baseAccelerationSlider.value.toLocaleString(Qt.locale(), "f", 2);
                            baseAccelerationSlider.update();
                        }
                    }
                    onEditingFinished: {
                        baseAccelerationDirectInput.editText = false;
                    }
                    Material.theme: Material.Dark
                    Keys.onUpPressed: {
                        const value = Number.fromLocaleString(Qt.locale(), baseAccelerationTextField.text) * 100 + baseAccelerationSlider.stepSize
                        if (value > baseAccelerationSlider.to)
                            baseAccelerationSlider.value = baseAccelerationSlider.to;
                        else {
                            if (value < baseAccelerationSlider.from)
                                baseAccelerationSlider.value = baseAccelerationSlider.from;
                            else
                                baseAccelerationSlider.value = Math.round(value / baseAccelerationSlider.stepSize) * baseAccelerationSlider.stepSize;
                        }
                        baseAccelerationTextField.text = (baseAccelerationSlider.value / 100).toLocaleString(Qt.locale(), "f", 2);
                        baseAccelerationSlider.update();
                    }
                    Keys.onDownPressed: {
                        const value = Number.fromLocaleString(Qt.locale(), baseAccelerationTextField.text) * 100 - baseAccelerationSlider.stepSize;
                        if (value < baseAccelerationSlider.from)
                            baseAccelerationSlider.value = baseAccelerationSlider.from;
                        else {
                            if (value > baseAccelerationSlider.to)
                                baseAccelerationSlider.value = baseAccelerationSlider.to;
                            else
                                baseAccelerationSlider.value = Math.round(value / baseAccelerationSlider.stepSize) * baseAccelerationSlider.stepSize;
                        }
                        baseAccelerationTextField.text = (baseAccelerationSlider.value / 100).toLocaleString(Qt.locale(), "f", 2);
                        baseAccelerationSlider.update();
                    }
                }
                Label {
                    id: baseAccelerationLabel
                    text: qsTr("Step acceleration <pre>%1</pre>", "Step acceleration 1.15").arg((baseAccelerationSlider.value/100).toLocaleString(Qt.locale(), "f", 2))
                    visible: !baseAccelerationDirectInput.editText
                    color: Kirigami.Theme.textColor
                    Layout.topMargin: 4
                    Layout.bottomMargin: -14
                    Layout.rightMargin: 3
                    Layout.leftMargin: showSliderIcons ? 1 : 8
                }
            }
            Slider {
                id: baseAccelerationSlider
                from: 50
                value: 115
                to: 200
                stepSize: 5
                focusPolicy: Qt.TabFocus
                onMoved: {
                    viewport.__curvature=value;
                    viewport.prompter.focus = true;
                    viewport.prompter.position = viewport.prompter.__destination
                }
            }
        }
        RowLayout {
            Button {
                ToolTip.text: qsTr("Auto reload settings", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: document.comesFromNetwork && networkDialog.autoReloadRunning
                text: qsTr("Next reload starts at <pre>%1</pre>", "Next reload starts at 10:11:12").arg(networkDialog.nextReloadTime)
                onClicked: networkDialog.open()
                contentItem: Loader { sourceComponent: textComponent }
                flat: true
                focusPolicy: Qt.TabFocus
                Layout.topMargin: -18
                Layout.bottomMargin: -22
                Material.theme: Material.Dark
                ToolButton {
                    ToolTip.text: qsTr("Reload now", "Editor toolbar button tooltip")
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                    visible: document.comesFromNetwork
                    text: "🔄"
                    contentItem: Loader { sourceComponent: textComponent }
                    font.family: iconFont.name
                    font.pointSize: 13
                    focusPolicy: Qt.TabFocus
                    onClicked: networkDialog.openFromRemote()
                    // flat: true
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.rightMargin: 8
                    Material.theme: Material.Dark
                }
            }
            ToolButton {
                ToolTip.text: qsTr("Reload now", "Editor toolbar button tooltip")
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                visible: document.comesFromNetwork && !networkDialog.autoReloadRunning
                text: "🔄"
                contentItem: Loader { sourceComponent: textComponent }
                font.family: iconFont.name
                font.pointSize: 13
                focusPolicy: Qt.TabFocus
                onClicked: networkDialog.openFromRemote()
                Material.theme: Material.Dark
            }
        }
        RowLayout {
            Button {
                visible: prompter.ws.active
                text: qsTr("OBS: %1").arg(prompter.ws.statusText)
                onClicked: prompterPage.obsConfiguration.open()
                checkable: false
                checked: prompter.ws.errorFlag
                Layout.bottomMargin: -4
                Material.theme: Material.Dark
            }
        }
        RowLayout {
            Button {
                visible: prompter.systemCommandsEnabled
                text: qsTr("System Commands Enabled")
                onClicked: viewport.parent.parent.systemCommandsConfiguration.open()
                Layout.bottomMargin: -4
                Material.theme: Material.Dark
            }
        }
    }
}
