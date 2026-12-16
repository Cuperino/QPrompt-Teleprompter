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
 ** Copyright (C) 2017, 2021 The Qt Company Ltd.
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
import QtQuick.Window 2.12
import QtCore 6.5
import QtQml 6.5
import QtQuick.Dialogs 6.6
import QtWebSockets 1.1
import Qt.labs.platform 1.1 as Labs

import com.cuperino.qprompt 1.0

Flickable {
    id: prompter
    // Enums
    enum States {
        Editing,
        Standby,
        Countdown,
        Prompting
    }
    enum CloseActions {
        Quit,
        LoadNew,
        LoadGuide,
        Open,
        Network,
        Ignore,
        RecentLocal,
        RecentRemote
    }
    enum AtEndActions {
        Stop,
        Exit,
        Loop
    }
    readonly property real editorXWidth: Math.abs(editor.x)/prompter.width
    readonly property real editorXOffset: positionHandler.x/prompter.width
    readonly property real centreX: width / 2;
    readonly property real centreY: height / 2;
    readonly property int fastSpeed: 35;
    readonly property int __jitterMargin: (__tikTok+viewport.__baseSpeed+viewport.__curvature+fontSize)%2
    readonly property bool __possitiveDirection: __i>=0
    readonly property real __vw: width / 100 // prompter viewport width hundredth
    readonly property real __evw: editor.width / 100 // editor viewport width hundredth
    readonly property real __speed: __baseSpeed * Math.pow(Math.abs(__i), __curvature)
    readonly property real __velocity: (__possitiveDirection ? 1 : -1) * __speed
    readonly property real __relativeSpeed: (__speed * fontSize/2 * ((__vw-__evw/2) / __vw)) // Adjust relative to viewport widths and font size.
    readonly property real __travelDistance: position + topMargin - __jitterMargin
    readonly property real __timeToEnd: 2 * (editor.height + fontSize - __travelDistance) / __relativeSpeed // In seconds, used for Timer.
    readonly property real __timeToArival: __i ? ((__possitiveDirection ? __timeToEnd : 2 * __travelDistance / __relativeSpeed)) * 1000 : 0 // In milliseconds, used for animation.
    property real timeToArival: __timeToArival
    readonly property int __destination: __i  ? (__possitiveDirection ? editor.height+fontSize-__jitterMargin : __jitterMargin)-topMargin : position
    // At start and at end rules
    readonly property bool __atStart: position<=__jitterMargin-topMargin+2
    readonly property bool __atEnd: position>=editor.height-topMargin+fontSize+__jitterMargin-2
    readonly property int __speedLimit: __vw * 100
    readonly property Scale __flips: Flip{}
    // Tools to debug __atStart and __atEnd
    //readonly property bool __atStart: false
    //readonly property bool __atEnd: false
    // Patch through aliases
    property alias editor: editor
    property alias document: document
    property alias openDialog: openDialog
    property alias textColor: document.textColor
    property alias textBackground: document.textBackground
    property alias fontSize: editor.font.pixelSize
    property alias letterSpacing: editor.font.letterSpacing
    property alias wordSpacing: editor.font.wordSpacing
    // Create position alias to make code more readable
    property alias position: prompter.contentY
    property alias keys: keys
    property alias ws: ws
    // Flips
    property bool __flipX: false
    property bool __flipY: false
    // Scrolling settings
    property var spellSuggestions: []
    property string spellMisspelledWord: ""
    property int spellWordStart: -1
    property int spellWordEnd: -1

    function applySpellSuggestion(suggestion) {
        if (prompter.spellWordStart < 0 || prompter.spellWordEnd < 0)
            return
        document.replaceRange(prompter.spellWordStart, prompter.spellWordEnd, suggestion)
    }

    property bool performFileOperations: false
    property bool winding: false
    property int atEndAction: Prompter.AtEndActions.Stop
    property int atEndLoopDelay: 3
    property int keyBeingPressed: 0
    property bool __scrollAsDial: root.__scrollAsDial
    property bool __invertArrowKeys: root.__invertArrowKeys
    property bool __invertScrollDirection: root.__invertScrollDirection
    property bool __noScroll: root.__noScroll
    property bool wysiwyg: true
    property bool __play: true
    property int __i: __iDefault
    property int __iBackup: 0
    property int __iDefault:  root.__iDefault
    property bool throttleWheel: root.__throttleWheel
    property int wheelThrottleFactor: root.__wheelThrottleFactor
    // Compute slider to decimal separately for performance improvements
    readonly property real __baseSpeed: viewport.__baseSpeed / 100
    readonly property real __curvature: viewport.__curvature / 100
    //property int __lastRecordedPosition: 0
    //property real customContentsPlacement: 0.1
    property real contentsPlacement: 0.02
    property int __tikTok: 0
    // Background
    property double __opacity: root.__opacity
    // Configurable keys commands
    //property var keys: {
        //"increaseVelocity": Qt.Key_Down,
        //"decreaseVelocity": Qt.Key_Up,
        //"stop": Qt.Key_Space,
        //"pause": Qt.Key_Pause,
        //"reverse": Qt.Key_R,
        //"skipBackwards": Qt.Key_PageUp,
        //"skipForward": Qt.Key_PageDown,
        //"previousMarker": Qt.Key_Home,
        //"nextMarker": Qt.Key_End,
        //"toggle": Qt.Key_F9
    //};
    on__IChanged: {
        if (__tikTok===0)
            __tikTok = 1
        else
            __tikTok = 0
    }
    Settings {
        id: keys
        category: "keys"
        property int increaseVelocity: Qt.Key_Down
        property int increaseVelocityModifiers: Qt.platform.os==="osx" ? Qt.KeypadModifier : Qt.NoModifier
        property int decreaseVelocity: Qt.Key_Up
        property int decreaseVelocityModifiers: Qt.platform.os==="osx" ? Qt.KeypadModifier : Qt.NoModifier
        property int stop: Qt.Key_Space
        property int stopModifiers: Qt.ControlModifier
        property int pause: Qt.Key_Space
        property int pauseModifiers: Qt.NoModifier
        property int reverse: Qt.Key_I
        property int reverseModifiers: Qt.NoModifier
        property int rewind: Qt.Key_R
        property int rewindModifiers: Qt.NoModifier
        property int fastForward: Qt.Key_F
        property int fastForwardModifiers: Qt.NoModifier
        property int skipBackwards: Qt.Key_PageUp
        property int skipBackwardsModifiers: Qt.NoModifier
        property int skipForward: Qt.Key_PageDown
        property int skipForwardModifiers: Qt.NoModifier
        property int previousMarker: Qt.Key_PageUp
        property int previousMarkerModifiers: Qt.ControlModifier
        property int nextMarker: Qt.Key_PageDown
        property int nextMarkerModifiers: Qt.ControlModifier
        property int toggle: Qt.Key_F9
        property int toggleModifiers: Qt.NoModifier
        property int markerToggle: Qt.Key_M
        property int markerToggleModifiers: Qt.ControlModifier
        property int namedMarkerToggle: Qt.Key_M
        property int namedMarkerToggleModifiers: Qt.ControlModifier | Qt.ShiftModifier
        property int setVelocity0: 0
        property int setVelocity0Modifiers: Qt.NoModifier
        property int setVelocity1: Qt.Key_1
        property int setVelocity1Modifiers: Qt.NoModifier
        property int setVelocity2: Qt.Key_2
        property int setVelocity2Modifiers: Qt.NoModifier
        property int setVelocity3: Qt.Key_3
        property int setVelocity3Modifiers: Qt.NoModifier
        property int setVelocity4: Qt.Key_4
        property int setVelocity4Modifiers: Qt.NoModifier
        property int setVelocity5: Qt.Key_5
        property int setVelocity5Modifiers: Qt.NoModifier
        property int setVelocity6: Qt.Key_6
        property int setVelocity6Modifiers: Qt.NoModifier
        property int setVelocity7: Qt.Key_7
        property int setVelocity7Modifiers: Qt.NoModifier
        property int setVelocity8: Qt.Key_8
        property int setVelocity8Modifiers: Qt.NoModifier
        property int setVelocity9: Qt.Key_9
        property int setVelocity9Modifiers: Qt.NoModifier
        property int setVelocity10: Qt.Key_0
        property int setVelocity10Modifiers: Qt.NoModifier
        property int setVelocityModifier: Qt.AltModifier
    }
    Settings {
        category: "atEnd"
        property alias atEndAction: prompter.atEndAction
        property alias atEndLoopDelay: prompter.atEndLoopDelay
    }
    Settings {
        category: "prompterPlacement"
        property alias width_v2d0: prompter.contentsPlacement
        property alias offset_v2d0: positionHandler.placement
    }
    Settings {
        category: "files"
        property alias lastDocument: editor.lastDocument
    }
    Settings {
        category: "obs"
        property alias enabled: ws.active
        property alias url: ws.urlString
        property alias password: ws.password
    }
    // Off by default so an untrusted document can't run sys:// commands unprompted.
    property bool systemCommandsEnabled: false
    Settings {
        category: "system"
        property alias enabled: prompter.systemCommandsEnabled
    }
    Connections {
        target: AppController
        function interalFocusElsewhere() {
            let flag = false;
            if (root.pageStack.layers.depth > 1 ||
                root.pageStack.currentItem.markersDrawer.drawerOpen ||
                root.pageStack.currentItem.countdownConfiguration.opened ||
                root.pageStack.currentItem.keyConfigurationOverlay.opened ||
                root.pageStack.currentItem.namedMarkerConfiguration.opened ||
                root.pageStack.currentItem.networkDialog.opened ||
                root.pageStack.currentItem.pointerConfiguration.opened ||
                layoutDirectionSettings.opened ||
                languageSettings.opened ||
                wheelSettings.opened ||
                root.pageStack.currentItem.find.enabled ||
                (parseInt(root.pageStack.currentItem.prompter.state)===Prompter.States.Prompting && root.pageStack.currentItem.editor.focus) )
                flag = true;
            return flag;
        }
        function onTogglePrompter() {
            if (!interalFocusElsewhere())
                prompter.toggle();
        }
        function onIncreaseVelocity() {
            if (!interalFocusElsewhere())
                prompter.increaseVelocity();
        }
        function onDecreaseVelocity() {
            if (!interalFocusElsewhere())
                prompter.decreaseVelocity();
        }
        function onPause() {
            if (!interalFocusElsewhere())
                prompter.pause();
        }
        function onStop() {
            if (!interalFocusElsewhere())
                prompter.stop();
        }
        function onReverse() {
            if (!interalFocusElsewhere())
                prompter.reverse();
        }
        function onRewind() {
            if (!interalFocusElsewhere())
                prompter.rewind();
        }
        function onFastForward() {
            if (!interalFocusElsewhere())
                prompter.fastForward();
        }
        function onSkipBackwards() {
            if (!interalFocusElsewhere())
                prompter.skipBackwards();
        }
        function onSkipForwards() {
            if (!interalFocusElsewhere())
                prompter.skipForwards();
        }
        function onPreviousMarker() {
            if (!interalFocusElsewhere())
                prompter.goToPreviousMarker();
        }
        function onNextMarker() {
            if (!interalFocusElsewhere())
                prompter.goToNextMarker();
        }
        function onSetVelocity(velocity) {
            if (!interalFocusElsewhere())
                prompter.setVelocity(velocity);
        }
    }
    WebSocket{
        id: ws
        property string password: ""
        property string urlString: "ws://localhost:4455"
        property bool errorFlag: false
        readonly property string statusText: {
            if (active)
                switch (status) {
                    case WebSocket.Connecting:
                        return qsTr("Connecting");
                    case WebSocket.Open:
                        return qsTr("Connected");
                    case WebSocket.Closing:
                        return qsTr("Disconnecting");
                    case WebSocket.Closed:
                        return qsTr("Disconnected");
                    case WebSocket.Error:
                        return qsTr("Connection Error");
                }
            else
                return qsTr("Disconnected");
        }
        url: urlString
        active: false
        // onBinaryMessageReceived: (message) => {
        //     console.log(message);
        // }
        // onPong: (elapsedTime, payload)
        onActiveChanged: {
            if (!active)
                errorFlag = false;
        }
        onStatusChanged: (status) => {
            console.log(status);
            if (status===WebSocket.Error)
                errorFlag = true;
            else
                errorFlag = false;
        }
        onTextMessageReceived: (m) => {
            // {"d":{"authentication":{"challenge":"9VRaSD82JrJlNiVIRrmmWSOxR2p5wb7TkHMU+kTfuAo=","salt":"tRDkvJuBARe4mWrmHO8Sea1ZGDdd6LxRsfARero3624="},"obsWebSocketVersion":"5.3.4","rpcVersion":1},"op":0}
            const i = JSON.parse(m);
            // 0. If Hello Opcode received...
            switch (i.op) {
            case 0:
                console.log(m);
                const challenge = i.d.authentication.challenge;
                const salt = i.d.authentication.salt;
                const res = {
                    "op": 1,
                    "d": {
                        "rpcVersion": 1,
                        "authentication": qmlutil.authStr(ws.password, salt, challenge),
                        "eventSubscriptions": 33
                    }
                }
                ws.sendTextMessage(JSON.stringify(res));
                break;
            default:
                console.info(m);
            }
        }
    }

    property int q: 0
    function markerCompare() {
        // Check that state is not prompting and editor isn't active.
        if (parseInt(state)===Prompter.States.Prompting && !editor.activeFocus) {
            // Detect when moving past a marker.
            const m = document.previousMarker(editor.positionAt(0, position + overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2 + 1));
            //document.silentlySetCursorPosition(m.position);
            editor.cursorPosition = m.position;
            // Here, p is for position
            const p = editor.cursorRectangle.y;
            if (prompter.q < p) {
                if (m.url.startsWith("obs://scene/")) {
                    const req = {
                      "op": 6,
                      "d": {
                        "requestType": "SetCurrentProgramScene",
                        "requestId": "f819dcf0-89cc-11eb-8f0e-382c4ac93b9c",
                        "requestData": {
                          "sceneName": m.url.slice(12)
                        }
                      }
                    }
                    ws.sendTextMessage(JSON.stringify(req));
                }
                else if (systemCommandsEnabled && m.url.startsWith("sys://"))
                    qmlutil.run(m.url.slice(6));
            }
            q = p;
        }
    }

    function restoreFocus() {
        prompterPage.focus = true
        if (parseInt(state)===Prompter.States.Editing)
            editor.focus = !root.__isMobile
        else {
            focus = true
            forceActiveFocus();
        }
    }

    function cancel() {
        cursorAutoHide.reset();
        state = Prompter.States.Editing
    }

    // Toggle prompter state
    function toggle() {
        if (Qt.platform.os === "wasm") AppController.wasm.officialHost();
        imageResizeOverlay.hide()
        // Fix "free" overlay position upon toggling prompter state
        if (overlay.positionState===3)
            overlay.positionState++;
        // Cancel auto loop if running
        if (loop.running)
            loop.stop()
        // Switch to next corresponding prompter state, relative to current configuration
        let nextIndex = (parseInt(state) + 1) % (Prompter.States.Prompting + 1)
        if (nextIndex===Prompter.States.Standby) {
            if (!countdown.frame)
                nextIndex = Prompter.States.Prompting
            else if (countdown.autoStart)
                nextIndex = Prompter.States.Countdown
        }
        // Skip countdown if countdown is disabled or iterations are zero
        if (nextIndex===Prompter.States.Countdown && (!countdown.enabled || countdown.__iterations===0))
            nextIndex = Prompter.States.Prompting
        state = nextIndex

        switch (parseInt(state)) {
            case Prompter.States.Editing:
                ////showPassiveNotification(qsTr("Editing"), 850*countdown.__iterations)
                //// if (closeProjectionUponPromptEnd)
                ////     projectionManager.close();
                // document.preventSleep(false);
                cursorAutoHide.reset();
                break;
            case Prompter.States.Standby:
                // fall through
            case Prompter.States.Countdown:
                cursorAutoHide.reset();
            case Prompter.States.Prompting:
                // Close markers drawer unless going to Edit state
                if (markersDrawer.drawerOpen)
                    markersDrawer.close();
                timer.reset();
                if (state!==Prompter.States.Countdown)
                    document.parse();
                //if (state===Prompter.States.Prompting)
                    document.preventSleep(true);
                if (projectionManager.isEnabled)
                    projectionManager.addMissingProjections();
                //showPassiveNotification(qsTr("Prompt started"), 850*countdown.__iterations)
                break;
        }
        prompter.restoreFocus()
    }

    function increaseVelocity(event) {
        if (event)
            event.accepted = true;
        if (this.__atEnd)
            this.__i=0
        else if (this.__velocity < this.__speedLimit) {
            if (this.__play)
                this.__i++
            this.__play = true
            this.position = this.__destination
            //if (root.passiveNotifications)
            //    showPassiveNotification(qsTr("Increase Velocity"));
        }
        prompter.restoreFocus()
    }

    function decreaseVelocity(event) {
        if (event)
            event.accepted = true;
        if (this.__atStart)
            this.__i=0
        else if (this.__velocity > -this.__speedLimit) {
            if (this.__play)
                this.__i--
            this.__play = true
            this.position = this.__destination
            //if (root.passiveNotifications)
            //    showPassiveNotification(qsTr("Decrease Velocity"));
        }
        prompter.restoreFocus()
    }

    // Apply several velocity steps as a single velocity change, following the same rules as increaseVelocity and decreaseVelocity
    function changeVelocity(steps) {
        if (!steps)
            return
        const direction = steps > 0 ? 1 : -1
        if (direction > 0 ? this.__atEnd : this.__atStart)
            this.__i = 0
        else if (direction * this.__velocity < this.__speedLimit) {
            let i = this.__i
            // Resuming from pause consumes the first step
            let remaining = Math.abs(steps) - (this.__play ? 0 : 1)
            for (; remaining > 0; remaining--) {
                const velocity = (i >= 0 ? 1 : -1) * this.__baseSpeed * Math.pow(Math.abs(i), this.__curvature)
                if (direction * velocity >= this.__speedLimit)
                    break
                i += direction
            }
            this.__i = i
            this.__play = true
            this.position = this.__destination
        }
        prompter.restoreFocus()
    }

    function pause() {
        if (__i) {
            if (prompter.__play) {
                prompter.__play = false;
                prompter.position = prompter.position;
            }
            else {
                prompter.__play = true;
                prompter.position = prompter.__destination;
            }
        }
    }

    function reverse() {
        // Reverse
        __i = -__i;
        position = __destination
    }

    function stop() {
        prompter.__play = true;
        prompter.__i = 0;
        prompter.__iBackup = 0;
        prompter.position = prompter.position;
    }

    function rewind() {
        // Rewind
        if (!winding) {
            __iBackup = __i;
            winding = true;
            keyBeingPressed = event.key;
            __i = 0;
            position = __destination
            __i = -fastSpeed;
            position = __destination
        }
    }

    function fastForward() {
        // Fast Forward
        if (!winding) {
            __iBackup = __i;
            winding = true;
            keyBeingPressed = event.key;
            __i = 0;
            position = __destination
            __i = fastSpeed;
            position = __destination
        }
    }

    function skipBackwards() {
        // Move back
        if (!this.__atStart) {
            if (prompter.__play && __i!==0)
                __iBackup = __i
            __i=0;
            prompter.position = prompter.position
            scrollBar.decrease()
            __i=__iBackup
            if (prompter.__play)
                prompter.position = __destination
            else
                prompter.position = prompter.position
        }
    }

    function skipForwards() {
        // Move Forward
        if (!this.__atEnd) {
            if (prompter.__play && __i!==0)
                __iBackup = __i
            __i=0;
            prompter.position = prompter.position
            scrollBar.increase()
            __i=__iBackup
            if (prompter.__play)
                prompter.position = __destination
            else
                prompter.position = prompter.position
        }
    }

    function setVelocity(velocity: int, event: var) {
        console.log("velocity: ", velocity)
        this.__i = velocity - 1
        this.position = this.__destination
        this.__i = velocity
        this.__play = true
        this.position = this.__destination
        prompter.restoreFocus()
    }

    function showAndSelect(cursorPosition, fragmentLength) {
        goTo(cursorPosition);
        editor.select(editor.cursorPosition, editor.cursorPosition + fragmentLength);
    }

    function editMarker(cursorPosition, fragmentLength) {
        showAndSelect(cursorPosition, fragmentLength);
        namedMarkerConfiguration.open();
    }

    function deleteMarker(cursorPosition, fragmentLength) {
        showAndSelect(cursorPosition, fragmentLength);
        // document.namedMarker = false;
        document.regularMarker = false;
    }

    function goTo(cursorPosition) {
        const i = __i;
        __i = __iBackup
        if (parseInt(prompter.state)===Prompter.States.Prompting)
            __iBackup = 0
        // Direct placement in editor
        editor.cursorPosition = cursorPosition
        prompter.position = editor.cursorRectangle.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
        __i = i;
        if (prompter.__play && i!==0)
            prompter.position = prompter.__destination
    }

    function goToPreviousMarker() {
        const i = __i;
        __i = __iBackup
        if (parseInt(prompter.state)===Prompter.States.Prompting)
            __iBackup = 0
        setCursorAtCurrentPosition()
        editor.cursorPosition = document.previousMarker(editor.cursorPosition).position
        prompter.position = editor.cursorRectangle.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
        __i = i
        if (prompter.__play && i!==0)
            prompter.position = prompter.__destination
    }

    function goToNextMarker() {
        const i = __i;
        __i = __iBackup
        if (parseInt(prompter.state)===Prompter.States.Prompting)
            __iBackup = 0
        setCursorAtCurrentPosition()
        const initialPrompterPosition = prompter.position;
        prompter.position += editor.cursorRectangle.height
        setCursorAtCurrentPosition()
        editor.cursorPosition = document.nextMarker(editor.cursorPosition).position
        prompter.position = editor.cursorRectangle.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
        if (document.markers().rowCount()===0 || (initialPrompterPosition >= prompter.position))
            prompter.position = editor.height + fontSize - __jitterMargin - topMargin;
        __i = i
        if (prompter.__play && i!==0)
            prompter.position = prompter.__destination
    }

    function setContentWidth() {
        contentsPlacement = Math.abs(editor.x - 20) / prompter.width
        const offset = 0
        positionHandler.placement = (2 * (editor.x - 2 * offset) + editor.width - positionHandler.width) / positionHandler.width
    }

    function ensureVisible(r)
    {
        if (parseInt(prompter.state) !== Prompter.States.Prompting) {
            if (contentX >= r.x)
                contentX = r.x;
            else if (contentX+width <= r.x+r.width)
                contentX = r.x+r.width-width;
            if (contentY >= r.y)
                contentY = r.y;
            else if (contentY+height <= r.y+r.height)
                contentY = r.y+r.height-height;
        }
    }

    // Scorrimento a voce: il microfono si accende solo mentre il teleprompter è in marcia.
    property bool voiceFollow: false
    // Il modello vocale è grande: lo carico appena attivi il microfono, prima di avviare lo scorrimento.
    onVoiceFollowChanged: if (voiceFollow) document.preloadVoice()
    Binding {
        target: document
        property: "voiceListening"
        value: prompter.voiceFollow && parseInt(prompter.state)===Prompter.States.Prompting
    }
    NumberAnimation {
        id: voiceScroll
        target: prompter
        property: "position"
        duration: 150
        easing.type: Easing.OutQuad
    }
    // Stima del ritmo di lettura (pixel al secondo) dal movimento delle parole riconosciute.
    property real __voiceTargetY: 0
    property real __voiceRate: 40
    property double voiceManualUntil: 0 // fino a quando la voce non sposta il testo dopo uno scroll manuale
    property double __voiceLastTime: 0
    readonly property real __voiceLead: overlay.readRegionHeight * 0.25 // anticipo massimo sulle parole riconosciute (un quarto di riga)
    function voiceTargetFor(pos) {
        const rect = editor.positionToRectangle(pos)
        return rect.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
    }
    // Mentre parli il testo avanza piano; quando taci si ferma. Le parole riconosciute lo riallineano.
    Timer {
        interval: 16
        repeat: true
        running: prompter.voiceFollow && parseInt(prompter.state)===Prompter.States.Prompting && document.voiceSpeaking
        onTriggered: {
            if (voiceScroll.running || Date.now() < prompter.voiceManualUntil || prompter.position < prompter.__voiceTargetY - prompter.__voiceLead * 4)
                return
            prompter.position = Math.max(prompter.position, Math.min(prompter.position + prompter.__voiceRate * interval / 1000, prompter.__voiceTargetY + prompter.__voiceLead))
        }
    }
    Connections {
        target: document
        function onVoicePositionChanged() {
            if (!prompter.voiceFollow)
                return
            const target = prompter.voiceTargetFor(document.voicePosition)
            const now = Date.now()
            const step = target - prompter.__voiceTargetY
            if (prompter.__voiceLastTime > 0 && step > 0 && step < prompter.__voiceLead * 5 && now - prompter.__voiceLastTime < 3000) {
                const rate = (target - prompter.__voiceTargetY) / ((now - prompter.__voiceLastTime) / 1000)
                prompter.__voiceRate = Math.max(15, Math.min(150, 0.7 * prompter.__voiceRate + 0.3 * rate))
            }
            prompter.__voiceTargetY = target
            prompter.__voiceLastTime = now
            if (Date.now() < prompter.voiceManualUntil)
                return // sto scorrendo a mano: non spostare il testo
            // Riallinea solo se il testo è indietro di oltre mezza anticipazione, o troppo avanti (ripresa da una frase precedente).
            const diff = target - prompter.position
            if (diff <= prompter.__voiceLead && diff >= -(prompter.__voiceLead + 4))
                return
            voiceScroll.to = target
            voiceScroll.restart()
        }
        function onVoiceFailed(reason) {
            console.warn("Scorrimento a voce:", reason)
            prompter.voiceFollow = false
        }
    }
    // Effetto karaoke: righe già lette grigie, riga attiva gialla, da leggere bianche (solo mentre scorre).
    Binding {
        target: document
        property: "karaokeEnabled"
        value: parseInt(prompter.state)===Prompter.States.Prompting
    }
    Binding {
        target: document
        property: "karaokePosition"
        // Con la voce attiva la riga gialla è quella dell'ultima parola riconosciuta.
        value: (prompter.voiceFollow && parseInt(prompter.state)===Prompter.States.Prompting && document.voiceListening) ? document.voicePosition : editor.positionAt(0, prompter.position + overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2 + 1)
    }
    function setCursorAtCurrentPosition() {
        editor.cursorPosition = editor.positionAt(0, position + overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2 + 1)
    }

    function toggleWysiwyg() {
        // Copy position value
        const lastPosition = editor.cursorPosition;

        // If leaving WYSIWYG mode or cursor is fully out of the viewport visible bounds,
        if (viewport.prompter.wysiwyg
            || lastPosition > editor.positionAt(editor.width, prompter.position+overlay.height-editor.cursorRectangle.height+editor.cursorRectangle.height)
            || lastPosition < editor.positionAt(0, prompter.position)) {
                // use reading region to place cursor.
                prompter.setCursorAtCurrentPosition();
            }
        // Else, use previous cursor position. Either way we need to get its position assigned.
        const p0_lineStart = editor.cursorPosition;
        //console.log("\n\nPos:", p0_lineStart, lastPosition, p0_lineStart<lastPosition, "\n");

        // Resize text
        viewport.prompter.wysiwyg = !viewport.prompter.wysiwyg;

        if (p0_lineStart <= lastPosition) {
            //console.log(1, "test last");
            // Set cursor at start of current line
            prompter.setCursorAtCurrentPosition();
            const p1_lineStart = editor.cursorPosition;
            //console.log(p1_lineStart);
            prompter.goTo(p0_lineStart);
            prompter.setCursorAtCurrentPosition();
            // If we're still in the same line,
            //console.log("currPos", editor.cursorPosition, editor.cursorPosition>=p1_lineStart && editor.cursorPosition<p0_lineStart?"equal":"not equal");
            if (editor.cursorPosition>=p1_lineStart && editor.cursorPosition<p0_lineStart) {
                //console.log(2, "last");
                // restore cursor position within line.
                prompter.goTo(lastPosition);
                editor.cursorPosition = lastPosition
            }
            else
                prompter.goTo(p0_lineStart);
        }
        else
            prompter.goTo(p0_lineStart);

        // Focus controls
        prompter.restoreFocus()
        // Close drawer in mobile mode
        if (typeof contextDrawer!=="undefined")
            contextDrawer.close();
    }

    contentHeight: flickableContent.height
    topMargin: overlay.__readRegionPlacement*(prompter.height-overlay.readRegionHeight)+overlay.readRegionHeight/2//+fontSize//+overlay.readRegionHeight/2//+fontSize
    bottomMargin: (1-overlay.__readRegionPlacement)*(prompter.height-overlay.readRegionHeight)+overlay.readRegionHeight

    // Clipping improves performance on large files and font sizes.
    // It also provides a workaround to the lack of background in the global toolbar when using transparent backgrounds in Material theme.
    clip: true
    transform: __flips
    layer.enabled: root.shadows
    layer.effect: ShaderEffect {
        id: shadow
        readonly property variant source: prompterShadowSource
        readonly property real angle: 180
        readonly property point offset: Qt.point(prompter.fontSize / 13 * Math.cos(angle), prompter.fontSize / 13 * Math.sin(angle))
        readonly property size delta: Qt.size(offset.x / width, offset.y / height)
        readonly property real darkness: 0.5 // + ((prompter.fontSize / (prompter.fontSize + 1)) / 2)
        readonly property ShaderEffectSource shadow: ShaderEffectSource {
            sourceItem: ShaderEffect {
                width: shadow.source.sourceItem.width
                height: shadow.source.sourceItem.height
                readonly property size delta: Qt.size(0.0, 4.0 / height)
                readonly property ShaderEffectSource source: ShaderEffectSource {
                    sourceItem: ShaderEffect {
                        width: shadow.source.sourceItem.width
                        height: shadow.source.sourceItem.height
                        readonly property size delta: Qt.size(4.0 / width, 0.0)
                        readonly property ShaderEffectSource source: shadow.source
                        fragmentShader: "/qt/qml/com/cuperino/qprompt/shaders/blur.frag.qsb"
                    }
                }
                fragmentShader: "/qt/qml/com/cuperino/qprompt/shaders/blur.frag.qsb"
            }
        }
        fragmentShader: "/qt/qml/com/cuperino/qprompt/shaders/shadow.frag.qsb"
    }

    // Flick while prompting
    onDragStarted: {
        //console.log("Drag started")
        //console.log(__iBackup, __i, position)
        if (__iBackup===0) {
            __iBackup = __i
            __i = 0
            position = position
        }
    }
    onDragEnded: {
        //console.log("Drag ended")
    }
    onFlickStarted: {
        //console.log("Flick started")
    }
    onMovementEnded: {
        //console.log("Movement ended")
        //console.log(__iBackup, __i, position)
        __i = __iBackup
        if (parseInt(prompter.state)===Prompter.States.Prompting) {
            __iBackup = 0
            position = __destination
        }
        else
           position = position
    }
    boundsBehavior: Flickable.DragOverBounds
    flickableDirection: Flickable.VerticalFlick
    //flickDeceleration: 5000
    MouseArea {
        // Enabling on Linux, Haiku OS, and macOS prevents Qt bug where wheel doesn't respond after returning to edit mode.
        // Enabling on Windows maintains behavior from 1.0, which gives consistent precission when using a mouse wheel than the behavior from Qt.
        // Disabling on macOS prevents bug where scrolling past prompter edges in edit mode resets prompter to a previous position. Choosing this approach under the presumption most Mac users will use Apple's inputs.
        enabled: Qt.platform.os!=="android" && Qt.platform.os!=="ios" && Qt.platform.os!=="osx"
        anchors.fill: parent
        anchors.topMargin: -overlay.height
        anchors.bottomMargin: -overlay.height
        scrollGestureEnabled: true
        onWheel: (wheel) => {
            mouse.scroll(wheel)
        }
    }
    //Rectangle {
    //    id: startPositionDebug
    //    visible: root.ee
    //    // Set this value to the same as __atStart's evaluated equation
    //    y: __jitterMargin-topMargin+1
    //    anchors {
    //        left: parent.left
    //        right: parent.right
    //    }
    //    height: 2
    //    color: "red"
    //}
    //Rectangle {
    //    id: endPositionDebug
    //    visible: root.ee
    //    // Set this value to the same as __atStart's evaluated equation
    //    y: editor.height-topMargin+fontSize+__jitterMargin-1
    //    anchors {
    //        left: parent.left
    //        right: parent.right
    //    }
    //    height: 2
    //    color: "red"
    //}
    Behavior on position {
        id: motion
        enabled: true
        animation: NumberAnimation {
            id: animationX
            duration: timeToArival
            easing.type: Easing.Linear
            onRunningChanged: {
                if (!animationX.running && prompter.__i && prompter.__play) {
                    __i = 0
                    root.alert(0)
                    if (parseInt(prompter.state) === Prompter.States.Prompting && !prompter.__atStart) {
                        //if (root.passiveNotifications)
                        //    showPassiveNotification(qsTr("End reached"));
                        switch (prompter.atEndAction) {
                            case Prompter.AtEndActions.Exit:
                                return prompter.toggle();
                            case Prompter.AtEndActions.Loop:
                                loop.start()
                        }
                    }
                }
            }
        }
    }
    SequentialAnimation {
        id: loop
//        PropertyAction {
//            target: prompter;
//            property: "__i";
//            value: 0;
//        }
//        PropertyAction {
//            target: prompter;
//            property: "position";
//            value: position;
//        }
        onStopped: loopCountdown.resetCountdown()
        NumberAnimation {
            target: loopCountdown;
            property: "height";
            from: loopCountdown.height
            to: 0
            duration: 1000*prompter.atEndLoopDelay
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: prompter
            property: "position"
            to: __jitterMargin-topMargin+1
            duration: Units.VeryLongDuration
            easing.type: Easing.InOutQuart
        }
//        ScriptAction {
//            script: timer.reset();
//        }
//        PropertyAction {
//            target: prompter;
//            property: "state";
//            value: Prompter.States.Standby;
//        }
        // Enter edit mode
        ScriptAction {
            script: {
                loopCountdown.resetCountdown();
                prompter.cancel();
                prompter.toggle();
            }
        }
    }
    NumberAnimation on position {
        id: reset
        function toStart() {
            __i = 0
            position = position
            timer.reset()
            start()
        }
        to: __jitterMargin-topMargin+1
        duration: Units.VeryLongDuration
        easing.type: Easing.InOutQuart
    }
    Item {
        id: positionHandler
        // Force positionHandler's position to reset to center on resize.
        //x: (editor.x - (width - editor.width)/2) / 2
        property real placement: 0
        x: (editor.x - (width - editor.width + placement * width)/2) / 2

        // Keep dimensions at their right size, but adjustable
        width: parent.width
        height: editor.implicitHeight

        Item {
            id: flickableContent
            anchors.fill: parent

            TextArea {
                id: editor

                property bool resetPosition: false;
                property string lastDocument: "";

                function toggleEditorFocus(mouse) {
                    if (!editor.activeFocus) {
                        prompter.restoreFocus();
                        editor.focus = true;
                        editor.cursorPosition = editor.positionAt(mouse.x, mouse.y)
                        cursorAutoHide.reset();
                    }
                    else {
                        prompter.focus = true;
                        cursorAutoHide.restart();
                    }
                }

                //Different styles have different padding and background
                //decorations, but since this editor must resemble the
                //teleprompter output, we don't need them.
                x: contentsPlacement*(prompter.width) + 20

                // Width drag controls
                width: prompter.width-2*Math.abs(x)

                // Start with the editor in focus
                focus: !root.__isMobile

                textFormat: Qt.RichText
                wrapMode: TextArea.Wrap
                readOnly: false
                text: qsTr("Error loading file…")

                selectByMouse: !root.__isMobile
                persistentSelection: true
                selectionColor: find.isOpen ? "#d8ecfd" : "#333d9ef3"
                selectedTextColor: find.isOpen ? "#163a58" : selectionColor
                // selectionColor: find.isOpen ? (document.regularMarker | document.namedMarker ? "#d8ecfd" : document.textColor) : "#333d9ef3"
                // selectedTextColor: find.isOpen ? (document.regularMarker | document.namedMarker ? "#163a58" : document.textBackground) : selectionColor
                leftPadding: 14
                rightPadding: 14
                topPadding: 0
                bottomPadding: 0

                onCursorRectangleChanged: prompter.ensureVisible(cursorRectangle)
                onLinkActivated: function (link) {
                    editor.cursorPosition = editor.cursorPosition
                }

                background: Item {}

                font.family: westernSeriousSansfFont.name
                font.pixelSize: 14
                font.hintingPreference: Font.PreferFullHinting
                font.kerning: true
                font.preferShaping: true
                renderType: (Qt.platform.os==="ios" || Qt.platform.os==="osx") ? Text.NativeRendering : (font.pixelSize < 121 || Screen.devicePixelRatio !== 1.0 || root.forceQtTextRenderer ? Text.QtRendering : Text.NativeRendering)
                FontLoader {
                    id: westernSeriousSansfFont
                    // Qt's WASM platform plugin already embeds DejaVu Sans
                    source: Qt.platform.os==="wasm" ? "qrc:/fonts/DejaVuSans.ttf" : "../fonts/DejaVuSans.ttf"
                }

                // Draggable width adjustment borders
                Component {
                    id: editorSidesBorder
                    Rectangle {
                        id: handle
                        width: 2
                        property bool hovered: false
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: handle.hovered ? "#CCC" : "#998" }
                            GradientStop { position: 1.0; color: handle.hovered ? "#CCC" : "#665" }
                        }
                    }
                }

                Rectangle {
                    id: rect
                    anchors.left: parent.left
                    anchors.right: parent.right
                    readonly property int m: (editor.width - prompter.width) / 2
                    anchors.leftMargin: m
                    anchors.rightMargin: m
                    anchors.top: editor.bottom
                    height: prompter.bottomMargin
                    color: "#FFF"
                    opacity: 0.15
                    Rectangle {
                        anchors.fill: parent
                        color: "#000"
                        opacity: 0.3
                    }
                }
                Item {
                    // anchors.verticalCenter: rect.verticalCenter
                    anchors.top: editor.bottom
                    anchors.left: editor.left
                    anchors.right: editor.right
                    //anchors.bottom: parent.bottom
                    height: overlay.bottomBar.height
                    opacity: parseInt(prompter.state) === Prompter.States.Prompting ? 0.3 : 0.7
                    Behavior on opacity {
                        enabled: true
                        animation: NumberAnimation {
                            duration: Units.LongDuration
                            easing.type: Easing.OutQuad
                        }
                    }
                    ColumnLayout {
                        spacing: 8
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            FontLoader {
                                id: iconFont
                                source: "../fonts/fontello.ttf"
                            }
                            Button {
                                id: rewindButton
                                ToolTip.text: qsTr("Rewind to start", "End of prompt button tooltip")
                                ToolTip.visible: hovered
                                ToolTip.delay: Units.ToolTipDelay
                                function rewind() {
                                    reset.toStart();
                                    //if (root.passiveNotifications) {
                                        //// Run hidePassiveNotification second to avoid Kirigami bug from 5.83.0 that prevents the method from completing execution.
                                        ////hidePassiveNotification()
                                        //// Scientist EE
                                        //let goToStartNotification = "";
                                        //switch (c++%3) {
                                            //case 0: goToStartNotification = qsTr("Let's go back to the start"); break;
                                            //case 1: goToStartNotification = qsTr("Take me back to the start"); break;
                                            //case 2: goToStartNotification = qsTr("I'm going back to the start"); c=0; break;
                                        //}
                                        //showPassiveNotification(goToStartNotification);
                                    //}
                                    prompter.restoreFocus();
                                }
                                text: "\uE81A"
                                font.pixelSize: fontSize
                                font.family: iconFont.name
                                flat: true
                                opacity: parseInt(prompter.state) !== Prompter.States.Prompting || prompter.__atEnd
                                contentItem: Text {
                                    text: parent.text
                                    font: parent.font
                                    color: "white"
                                    renderType: Text.NativeRendering
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                Behavior on opacity {
                                    enabled: true
                                    animation: OpacityAnimator {
                                        duration: Units.LongDuration
                                        easing.type: Easing.OutQuad
                                    }
                                }
                                //cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.passiveNotifications) {
                                        if (Qt.platform.os==="android")
                                            showPassiveNotification(qsTr("Press and hold to go back to the start"));
                                        else
                                            showPassiveNotification(qsTr("Double tap to go back to the start"));
                                    }
                                    prompter.focus = true
                                }
                                // Using onPressed to get an immediate response. We should to be forgiving of users who may take too long to press time based buttons
                                onPressed:
                                    if (loop.running) {
                                        loop.stop();
                                        showPassiveNotification(qsTr("Auto rewind cancelled"));
                                        prompter.focus = true;
                                    }
                                onDoubleClicked:
                                    if (Qt.platform.os!=="android")
                                        rewindButton.rewind();
                                onPressAndHold:
                                    if (Qt.platform.os==="android")
                                        rewindButton.rewind();

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.topMargin: 6
                                    anchors.bottomMargin: anchors.topMargin
                                    color: "transparent"
                                    border.color: "#FFF"
                                    border.width: loopCountdown.borderWidth
                                    Rectangle {
                                        id: loopCountdown
                                        property int borderWidth: 2
                                        function resetCountdown() {
                                            height = rewindButton.height - 2 * (loopCountdown.borderWidth + parent.anchors.topMargin);
                                        }
                                        visible: rewindButton.pressed || loop.running
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.leftMargin: borderWidth
                                        anchors.rightMargin: borderWidth
                                        anchors.bottomMargin: borderWidth
                                        height: parent.height - 2*borderWidth
                                        color: "#999"
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                }
                            }
                        }
                        RowLayout {
                            // Toggle all buttons off
                            function toggleButtonsOff() {
                                for (let i=1; i<children.length; i++)
                                    children[i].checked = false;
                            }
                            Layout.alignment: Qt.AlignCenter
                            ButtonGroup { id: atEndButtons}
                            Button {
                                ToolTip.text: qsTr("Stop at end", "End of prompt button tooltip")
                                ToolTip.visible: hovered
                                ToolTip.delay: Units.ToolTipDelay
                                text: "\uE815"
                                font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.5
                                font.family: iconFont.name
                                flat: true
                                checkable: true
                                checked: atEndAction===Prompter.AtEndActions.Stop
                                onClicked: {
                                    if (checked) {
                                        parent.toggleButtonsOff()
                                        atEndAction=Prompter.AtEndActions.Stop
                                    }
                                    checked = true
                                }
                                onReleased: {
                                    checked = true
                                    prompter.focus = true
                                }
                                ButtonGroup.group: atEndButtons
                                Material.theme: Material.Dark
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.NoButton
                                    cursorShape: parent.checked ? Qt.CrossCursor : Qt.PointingHandCursor
                                }
                            }
                            Button {
                                ToolTip.text: qsTr("Return to edit mode at end", "End of prompt button tooltip")
                                ToolTip.visible: hovered
                                ToolTip.delay: Units.ToolTipDelay
                                text: "\u21B6"
                                font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.5
                                font.family: iconFont.name
                                flat: true
                                checkable: true
                                checked: atEndAction===Prompter.AtEndActions.Exit
                                onClicked: {
                                    if (checked) {
                                        parent.toggleButtonsOff()
                                        atEndAction=Prompter.AtEndActions.Exit
                                    }
                                    checked = true
                                }
                                onReleased: {
                                    checked = true
                                    prompter.focus = true
                                }
                                ButtonGroup.group: atEndButtons
                                Material.theme: Material.Dark
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.NoButton
                                    cursorShape: parent.checked ? Qt.CrossCursor : Qt.PointingHandCursor
                                }
                            }
                            Button {
                                id: autoResetToggleButton
                                ToolTip.text: qsTr("Loop at end", "End of prompt button tooltip")
                                ToolTip.visible: hovered
                                ToolTip.delay: Units.ToolTipDelay
                                text: "\uE858"
                                font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.5
                                font.family: iconFont.name
                                flat: true
                                checkable: true
                                checked: atEndAction===Prompter.AtEndActions.Loop
                                onClicked: {
                                    if (checked) {
                                        parent.toggleButtonsOff()
                                        atEndAction=Prompter.AtEndActions.Loop
                                    }
                                    checked = true
                                }
                                onReleased: {
                                    checked = true
                                    prompter.focus = true
                                }
                                ButtonGroup.group: atEndButtons
                                Material.theme: Material.Dark
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.NoButton
                                    cursorShape: parent.checked ? Qt.CrossCursor : Qt.PointingHandCursor
                                }
                            }
                        }
                        RowLayout {
                            enabled: atEndAction===Prompter.AtEndActions.Loop
                            opacity: parseInt(prompter.state) !== Prompter.States.Prompting || prompter.__atEnd
                            Layout.alignment: Qt.AlignCenter
                            Behavior on opacity {
                                enabled: true
                                animation: OpacityAnimator {
                                    duration: Units.LongDuration
                                    easing.type: Easing.OutQuad
                                }
                            }
                            Flipable {
                                id: flipable
                                property bool flipped: enabled
                                width: back.implicitWidth
                                height: back.implicitWidth
                                front: Button {
                                    text: "\uE858"
                                    anchors.centerIn: parent
                                    font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.75
                                    font.family: iconFont.name
                                    flat: true
                                    Material.theme: Material.Dark
                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        cursorShape: Qt.CrossCursor
                                    }
                                }
                                back: Button {
                                    ToolTip.text: qsTr("Loop delay", "End of prompt button tooltip")
                                    ToolTip.visible: hovered
                                    ToolTip.delay: Units.ToolTipDelay
                                    text: "🔃"
                                    anchors.centerIn: parent
                                    font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.75
                                    font.family: iconFont.name
                                    flat: true
                                    Material.theme: Material.Light
                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        cursorShape: Qt.CrossCursor
                                    }
                                }
                                transform: Rotation {
                                    id: rotation
                                    origin.x: flipable.width/2
                                    origin.y: flipable.height/2
                                    axis.x: 0; axis.y: 1; axis.z: 0
                                    angle: 0
                                }
                                states: State {
                                    name: "back"
                                    when: flipable.flipped
                                    PropertyChanges {
                                        target: rotation;
                                        angle: 180
                                    }
                                }
                                transitions: Transition {
                                    SequentialAnimation {
                                        PauseAnimation { duration: Units.ShortDuration }
                                        NumberAnimation {
                                            target: rotation;
                                            property: "angle";
                                            duration: Units.ShortDuration
                                        }
                                    }
                                }
                            }
                            SpinBox {
                                value: prompter.atEndLoopDelay
                                from: 1
                                to: 60
                                font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.75
                                onValueModified: {
                                    focus: true
                                    prompter.atEndLoopDelay = value
                                }
                                Layout.fillWidth: true
                                Material.theme: Material.Dark
                            }
                        }
                        // RowLayout {
                        //     Layout.alignment: Qt.AlignCenter
                        //     Label {
                        //         text: qsTr("The End")
                        //         font.pixelSize: (fontSize < 24 ? 24 : fontSize) / 1.5
                        //     }
                        // }
                    }
                }
                DropArea {
                    id: dragTarget
                    property alias dropProxy: dragTarget
                    property bool droppable: false
                    property bool internalDrag: false
                    property bool manualDrag: false
                    property int dragSelectionStart: -1
                    property int dragSelectionEnd: -1
                    anchors.fill: parent
                    onPositionChanged: (drag) => {
                        if (drag.hasHtml || drag.hasText || drag.hasUrls)
                            dragTarget.droppable = true
                        else
                            dragTarget.droppable = false
                        // Update drop position indicator without changing the selection
                        const pos = editor.positionAt(drag.x, drag.y)
                        const rect = editor.positionToRectangle(pos)
                        dropCursorIndicator.x = rect.x
                        dropCursorIndicator.y = rect.y
                        dropCursorIndicator.height = rect.height
                    }
                    onDropped: (drop) => {
                        const position = editor.positionAt(drop.x, drop.y)
                        if (dragTarget.internalDrag) {
                            const selStart = dragTarget.dragSelectionStart
                            const selEnd = dragTarget.dragSelectionEnd
                            if (position >= selStart && position <= selEnd) {
                                drop.accept()
                                return
                            }
                            if (drop.proposedAction === Qt.MoveAction) {
                                const endPos = document.moveText(selStart, selEnd, position)
                                editor.cursorPosition = endPos
                                drop.accept(Qt.MoveAction)
                            } else {
                                if (drop.hasHtml)
                                    editor.insert(position, document.filterHtml(drop.html, false))
                                else if (drop.hasText)
                                    editor.insert(position, drop.text)
                                editor.cursorPosition = position
                                drop.accept(Qt.CopyAction)
                            }
                        } else {
                            if (drop.hasUrls) {
                                for (let i = 0; i < drop.urls.length; i++)
                                    document.insertImageAt(position, drop.urls[i])
                            } else if (drop.hasHtml) {
                                const filteredHtml = document.filterHtml(drop.html, false)
                                document.insertHtmlAt(position, filteredHtml)
                            } else if (drop.hasText) {
                                editor.insert(position, drop.text)
                            }
                        }
                    }
                    MouseArea {
                        acceptedButtons: Qt.RightButton
                        anchors.fill: parent
                        cursorShape: limitedMouse.cursorShape
                        scrollGestureEnabled: false
                        onClicked: (mouse) => {
                            if (!(parseInt(prompter.state) === Prompter.States.Prompting && !editor.focus)) {
                                const pos = editor.positionAt(mouse.x, mouse.y)
                                const info = document.spellCheckInfoAt(pos)
                                if (info && info.misspelled) {
                                    prompter.spellSuggestions = info.suggestions
                                    prompter.spellMisspelledWord = info.word
                                    prompter.spellWordStart = info.start
                                    prompter.spellWordEnd = info.end
                                } else {
                                    prompter.spellSuggestions = []
                                    prompter.spellMisspelledWord = ""
                                    prompter.spellWordStart = -1
                                    prompter.spellWordEnd = -1
                                }
                                if (root.__isMobile || Qt.platform.os === "wasm")
                                    contextMenu.popup(this)
                                else
                                    nativeContextMenu.open()
                            }
                        }
                    }
                    MouseArea {
                        id: limitedMouse
                        enabled: false
                        acceptedButtons: Qt.LeftButton
                        cursorShape: dragTarget.containsDrag ? (dragTarget.droppable ? Qt.DragMoveCursor : Qt.ForbiddenCursor) : Qt.IBeamCursor
                        anchors.fill: parent
                        scrollGestureEnabled: false
                        onClicked: {
                            if (editor.activeFocus)
                                editor.cursorPosition = editor.positionAt(mouseX, mouseY);
                            if (parseInt(prompter.state) === Prompter.States.Prompting && (!editor.focus || prompter.__play))
                                    prompter.pause();
                        }
                        onDoubleClicked: (mouse) => {
                            if (!root.__isMobile)
                                editor.toggleEditorFocus(mouse);
                            if (parseInt(prompter.state) === Prompter.States.Prompting && !editor.focus && !prompter.__play)
                                prompter.pause();
                        }
                    }

                    MouseArea {
                        id: textDragArea
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        preventStealing: true
                        scrollGestureEnabled: false

                        property bool potentialDrag: false
                        property bool pressedOnImage: false
                        property real pressX: 0
                        property real pressY: 0

                        function imageAtPos(pos) {
                            let imgInfo = document.imageAt(pos)
                            if (Object.keys(imgInfo).length === 0 && pos > 0)
                                imgInfo = document.imageAt(pos - 1)
                            return Object.keys(imgInfo).length > 0 ? imgInfo : null
                        }

                        onPressed: (mouse) => {
                            if (parseInt(prompter.state) !== Prompter.States.Editing) {
                                mouse.accepted = false
                                return
                            }
                            const pos = editor.positionAt(mouse.x, mouse.y)
                            if (editor.selectionStart !== editor.selectionEnd
                                    && pos >= editor.selectionStart
                                    && pos < editor.selectionEnd) {
                                potentialDrag = true
                                pressedOnImage = false
                                pressX = mouse.x
                                pressY = mouse.y
                            } else if (!root.__isMobile && imageAtPos(pos)) {
                                potentialDrag = true
                                pressedOnImage = true
                                pressX = mouse.x
                                pressY = mouse.y
                            } else {
                                mouse.accepted = false
                            }
                        }

                        onPositionChanged: (mouse) => {
                            if (dragTarget.manualDrag) {
                                const pos = editor.positionAt(mouse.x, mouse.y)
                                const rect = editor.positionToRectangle(pos)
                                dropCursorIndicator.x = rect.x
                                dropCursorIndicator.y = rect.y
                                dropCursorIndicator.height = rect.height
                                return
                            }
                            if (!potentialDrag)
                                return
                            const dx = mouse.x - pressX
                            const dy = mouse.y - pressY
                            if (dx * dx + dy * dy > 64) {
                                potentialDrag = false
                                if (pressedOnImage) {
                                    const pos = editor.positionAt(pressX, pressY)
                                    const imgInfo = imageAtPos(pos)
                                    if (imgInfo) {
                                        const imgPos = imgInfo.position
                                        if (editor.selectionStart !== editor.selectionEnd
                                                && imgPos >= editor.selectionStart
                                                && imgPos < editor.selectionEnd) {
                                            dragTarget.dragSelectionStart = editor.selectionStart
                                            dragTarget.dragSelectionEnd = editor.selectionEnd
                                        } else {
                                            dragTarget.dragSelectionStart = imgPos
                                            dragTarget.dragSelectionEnd = imgPos + 1
                                        }
                                    }
                                } else {
                                    dragTarget.dragSelectionStart = editor.selectionStart
                                    dragTarget.dragSelectionEnd = editor.selectionEnd
                                }
                                dragTarget.manualDrag = true
                                imageResizeOverlay.hide()
                            }
                        }

                        onReleased: (mouse) => {
                            if (dragTarget.manualDrag) {
                                dragTarget.manualDrag = false
                                const position = editor.positionAt(mouse.x, mouse.y)
                                const selStart = dragTarget.dragSelectionStart
                                const selEnd = dragTarget.dragSelectionEnd
                                if (position < selStart || position > selEnd) {
                                    const endPos = document.moveText(selStart, selEnd, position)
                                    editor.cursorPosition = endPos
                                } else {
                                    editor.cursorPosition = position
                                }
                                pressedOnImage = false
                                return
                            }
                            if (potentialDrag) {
                                potentialDrag = false
                                editor.cursorPosition = editor.positionAt(mouse.x, mouse.y)
                            }
                            pressedOnImage = false
                        }
                    }
                }

                // Image resize overlay — child of editor so coordinates are in editor-local space
                Item {
                    id: imageResizeOverlay
                    visible: false
                    parent: editor
                    z: 10

                    property int imagePosition: -1
                    property real imageOriginalWidth: 0
                    property real imageOriginalHeight: 0
                    property real imageAspectRatio: 1
                    property string imageSource: ""
                    property bool resizing: false
                    // 0=left/justify, 1=right, 2=center
                    property int imageAlignment: 0
                    // Anchor x position (left edge for left, right edge for right, center for center)
                    property real anchorX: 0

                    function updateOverlayPosition() {
                        if (imagePosition < 0)
                            return;
                        let imgRect = document.imageRect(imagePosition);
                        if (Object.keys(imgRect).length === 0) {
                            hide();
                            return;
                        }
                        imageAlignment = imgRect.alignment;
                        x = imgRect.x + editor.leftPadding;
                        y = imgRect.y + editor.topPadding;
                        width = imgRect.width;
                        height = imgRect.height;
                        if (imageAlignment === 1)
                            anchorX = x + width;
                        else if (imageAlignment === 2)
                            anchorX = x + width / 2;
                        else
                            anchorX = x;
                    }

                    function tryShow(cursorPos) {
                        if (parseInt(prompter.state) !== Prompter.States.Editing)
                            return;
                        let imgInfo = document.imageAt(cursorPos);
                        if (Object.keys(imgInfo).length === 0 && cursorPos > 0)
                            imgInfo = document.imageAt(cursorPos - 1);
                        if (Object.keys(imgInfo).length === 0) {
                            hide();
                            return;
                        }
                        let imgRect = document.imageRect(imgInfo.position);
                        if (Object.keys(imgRect).length === 0) {
                            hide();
                            return;
                        }
                        imagePosition = imgInfo.position;
                        imageSource = imgInfo.source;
                        imageAlignment = imgRect.alignment;
                        imageOriginalWidth = imgRect.width;
                        imageOriginalHeight = imgRect.height;
                        imageAspectRatio = imgRect.width > 0 && imgRect.height > 0 ? imgRect.width / imgRect.height : 1;

                        x = imgRect.x + editor.leftPadding;
                        y = imgRect.y + editor.topPadding;
                        width = imgRect.width;
                        height = imgRect.height;
                        // Store the anchor point based on alignment
                        if (imageAlignment === 1) // right
                            anchorX = x + width;
                        else if (imageAlignment === 2) // center
                            anchorX = x + width / 2;
                        else // left/justify
                            anchorX = x;
                        visible = true;
                    }

                    function hide() {
                        visible = false;
                        imagePosition = -1;
                    }

                    function updateAnchoredX(newWidth) {
                        if (imageAlignment === 1) // right
                            x = anchorX - newWidth;
                        else if (imageAlignment === 2) // center
                            x = anchorX - newWidth / 2;
                        // left/justify: x stays at anchorX (no change needed)
                    }

                    function commitResize(newWidth, newHeight) {
                        if (imagePosition >= 0 && newWidth > 16 && newHeight > 16) {
                            document.resizeImage(imagePosition, newWidth, newHeight);
                            imageOriginalWidth = newWidth;
                            imageOriginalHeight = newHeight;
                            imageAspectRatio = newWidth / newHeight;
                            updateOverlayPosition();
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.color: "#4D9EF3"
                        border.width: 2
                    }

                    Image {
                        visible: imageResizeOverlay.resizing
                        source: imageResizeOverlay.imageSource
                        anchors.fill: parent
                        fillMode: Image.Stretch
                        opacity: 0.5
                    }

                    // Body drag area — allows dragging the image to reposition it
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: 4
                        cursorShape: dragTarget.manualDrag ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        scrollGestureEnabled: false

                        property bool potentialDrag: false
                        property real pressX: 0
                        property real pressY: 0

                        onPressed: function(mouse) {
                            potentialDrag = true
                            pressX = mouse.x
                            pressY = mouse.y
                        }

                        onPositionChanged: function(mouse) {
                            if (dragTarget.manualDrag) {
                                const editorPt = mapToItem(editor, mouse.x, mouse.y)
                                const pos = editor.positionAt(editorPt.x, editorPt.y)
                                const rect = editor.positionToRectangle(pos)
                                dropCursorIndicator.x = rect.x
                                dropCursorIndicator.y = rect.y
                                dropCursorIndicator.height = rect.height
                                return
                            }
                            if (!potentialDrag)
                                return
                            const dx = mouse.x - pressX
                            const dy = mouse.y - pressY
                            if (dx * dx + dy * dy > 64) {
                                potentialDrag = false
                                const imgPos = imageResizeOverlay.imagePosition
                                if (editor.selectionStart !== editor.selectionEnd
                                        && imgPos >= editor.selectionStart
                                        && imgPos < editor.selectionEnd) {
                                    dragTarget.dragSelectionStart = editor.selectionStart
                                    dragTarget.dragSelectionEnd = editor.selectionEnd
                                } else {
                                    dragTarget.dragSelectionStart = imgPos
                                    dragTarget.dragSelectionEnd = imgPos + 1
                                }
                                dragTarget.manualDrag = true
                            }
                        }

                        onReleased: function(mouse) {
                            if (dragTarget.manualDrag) {
                                dragTarget.manualDrag = false
                                const editorPt = mapToItem(editor, mouse.x, mouse.y)
                                const position = editor.positionAt(editorPt.x, editorPt.y)
                                const selStart = dragTarget.dragSelectionStart
                                const selEnd = dragTarget.dragSelectionEnd
                                if (position < selStart || position > selEnd) {
                                    const endPos = document.moveText(selStart, selEnd, position)
                                    editor.cursorPosition = endPos
                                }
                                imageResizeOverlay.tryShow(editor.cursorPosition)
                            }
                            potentialDrag = false
                        }
                    }

                    // Full-edge resize zones — allow resizing by dragging anywhere along an edge
                    Repeater {
                        // 0=left, 1=right, 2=top, 3=bottom
                        model: 4
                        MouseArea {
                            readonly property bool isHorizontal: index <= 1
                            readonly property bool isStart: index === 0 || index === 2

                            x: isHorizontal ? (isStart ? -3 : imageResizeOverlay.width - 3) : 0
                            y: isHorizontal ? 0 : (isStart ? -3 : imageResizeOverlay.height - 3)
                            width: isHorizontal ? 6 : imageResizeOverlay.width
                            height: isHorizontal ? imageResizeOverlay.height : 6

                            cursorShape: isHorizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
                            preventStealing: true

                            property real startMouseX: 0
                            property real startMouseY: 0
                            property real startWidth: 0
                            property real startHeight: 0

                            onPressed: function(mouse) {
                                let globalPos = mapToItem(editor, mouse.x, mouse.y)
                                startMouseX = globalPos.x
                                startMouseY = globalPos.y
                                startWidth = imageResizeOverlay.imageOriginalWidth
                                startHeight = imageResizeOverlay.imageOriginalHeight
                                imageResizeOverlay.resizing = true
                            }

                            onPositionChanged: function(mouse) {
                                let globalPos = mapToItem(editor, mouse.x, mouse.y)
                                if (isHorizontal) {
                                    let dx = globalPos.x - startMouseX
                                    if (isStart) dx = -dx
                                    if (imageResizeOverlay.imageAlignment === 2) dx *= 2
                                    let newWidth = Math.max(32, startWidth + dx)
                                    imageResizeOverlay.width = newWidth
                                    imageResizeOverlay.updateAnchoredX(newWidth)
                                } else {
                                    let dy = globalPos.y - startMouseY
                                    if (isStart) dy = -dy
                                    imageResizeOverlay.height = Math.max(32, startHeight + dy)
                                }
                            }

                            onReleased: {
                                imageResizeOverlay.resizing = false
                                imageResizeOverlay.commitResize(imageResizeOverlay.width, imageResizeOverlay.height)
                            }
                        }
                    }

                    // Corner resize handles (aspect-ratio preserving)
                    Repeater {
                        model: 4
                        Rectangle {
                            id: cornerHandle
                            width: 14
                            height: 14
                            radius: 2
                            color: "#4D9EF3"
                            border.color: "#FFFFFF"
                            border.width: 1

                            readonly property bool isLeft: index === 0 || index === 2
                            readonly property bool isTop: index === 0 || index === 1

                            x: isLeft ? -width / 2 : imageResizeOverlay.width - width / 2
                            y: isTop ? -height / 2 : imageResizeOverlay.height - height / 2

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: (index === 0 || index === 3) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                                preventStealing: true

                                property real startMouseX: 0
                                property real startMouseY: 0
                                property real startWidth: 0
                                property real startHeight: 0

                                onPressed: function(mouse) {
                                    let globalPos = mapToItem(editor, mouse.x, mouse.y);
                                    startMouseX = globalPos.x;
                                    startMouseY = globalPos.y;
                                    startWidth = imageResizeOverlay.imageOriginalWidth;
                                    startHeight = imageResizeOverlay.imageOriginalHeight;
                                    imageResizeOverlay.resizing = true;
                                }

                                onPositionChanged: function(mouse) {
                                    let globalPos = mapToItem(editor, mouse.x, mouse.y);
                                    let dx = globalPos.x - startMouseX;
                                    let dy = globalPos.y - startMouseY;

                                    if (cornerHandle.isLeft) dx = -dx;
                                    if (cornerHandle.isTop) dy = -dy;
                                    if (imageResizeOverlay.imageAlignment === 2) dx *= 2;

                                    // Use the larger delta to maintain aspect ratio
                                    let delta = Math.abs(dx) > Math.abs(dy) ? dx : dy * imageResizeOverlay.imageAspectRatio;
                                    let newWidth = Math.max(32, startWidth + delta);
                                    let newHeight = newWidth / imageResizeOverlay.imageAspectRatio;

                                    imageResizeOverlay.width = newWidth;
                                    imageResizeOverlay.height = newHeight;
                                    imageResizeOverlay.updateAnchoredX(newWidth);
                                }

                                onReleased: {
                                    imageResizeOverlay.resizing = false;
                                    imageResizeOverlay.commitResize(imageResizeOverlay.width, imageResizeOverlay.height);
                                }
                            }
                        }
                    }

                    // Edge resize handles (free resize, no aspect ratio lock)
                    Repeater {
                        // 0=left, 1=right, 2=top, 3=bottom
                        model: 4
                        Rectangle {
                            id: edgeHandle
                            readonly property bool isHorizontal: index <= 1
                            readonly property bool isStart: index === 0 || index === 2

                            width: isHorizontal ? 6 : Math.min(imageResizeOverlay.width * 0.4, 40)
                            height: isHorizontal ? Math.min(imageResizeOverlay.height * 0.4, 40) : 6
                            radius: 3
                            color: "#4D9EF3"
                            border.color: "#FFFFFF"
                            border.width: 1

                            x: isHorizontal ? (isStart ? -width / 2 : imageResizeOverlay.width - width / 2)
                                            : (imageResizeOverlay.width - width) / 2
                            y: isHorizontal ? (imageResizeOverlay.height - height) / 2
                                            : (isStart ? -height / 2 : imageResizeOverlay.height - height / 2)

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: edgeHandle.isHorizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
                                preventStealing: true

                                property real startMouseX: 0
                                property real startMouseY: 0
                                property real startWidth: 0
                                property real startHeight: 0

                                onPressed: function(mouse) {
                                    let globalPos = mapToItem(editor, mouse.x, mouse.y);
                                    startMouseX = globalPos.x;
                                    startMouseY = globalPos.y;
                                    startWidth = imageResizeOverlay.imageOriginalWidth;
                                    startHeight = imageResizeOverlay.imageOriginalHeight;
                                    imageResizeOverlay.resizing = true;
                                }

                                onPositionChanged: function(mouse) {
                                    let globalPos = mapToItem(editor, mouse.x, mouse.y);
                                    if (edgeHandle.isHorizontal) {
                                        let dx = globalPos.x - startMouseX;
                                        if (edgeHandle.isStart) dx = -dx;
                                        if (imageResizeOverlay.imageAlignment === 2) dx *= 2;
                                        let newWidth = Math.max(32, startWidth + dx);
                                        imageResizeOverlay.width = newWidth;
                                        imageResizeOverlay.updateAnchoredX(newWidth);
                                    } else {
                                        let dy = globalPos.y - startMouseY;
                                        if (edgeHandle.isStart) dy = -dy;
                                        imageResizeOverlay.height = Math.max(32, startHeight + dy);
                                    }
                                }

                                onReleased: {
                                    imageResizeOverlay.resizing = false;
                                    imageResizeOverlay.commitResize(imageResizeOverlay.width, imageResizeOverlay.height);
                                }
                            }
                        }
                    }
                }

                // Drop position indicator — shows where dragged content will land
                Rectangle {
                    id: dropCursorIndicator
                    parent: editor
                    visible: dragTarget.containsDrag || dragTarget.manualDrag
                    width: 2
                    height: editor.cursorRectangle.height
                    color: "#4D9EF3"
                    z: 9
                }

                Connections {
                    target: editor
                    function onCursorPositionChanged() {
                        if (!dragTarget.internalDrag && !dragTarget.containsDrag) {
                            if (editor.selectionStart === editor.selectionEnd) {
                                imageResizeOverlay.tryShow(editor.cursorPosition);
                            } else if (imageResizeOverlay.visible) {
                                const imgPos = imageResizeOverlay.imagePosition
                                if (editor.selectionStart !== imgPos || editor.selectionEnd !== imgPos + 1)
                                    imageResizeOverlay.hide()
                            }
                        }
                    }
                    function onWidthChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.updateOverlayPosition();
                    }
                    // Catches line height and paragraph spacing changes
                    function onImplicitHeightChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.updateOverlayPosition();
                    }
                }

                Connections {
                    target: document
                    function onAlignmentChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.tryShow(editor.cursorPosition);
                    }
                }

                Connections {
                    target: prompter
                    function onFontSizeChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.updateOverlayPosition();
                    }
                    function onLetterSpacingChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.updateOverlayPosition();
                    }
                    function onWordSpacingChanged() {
                        if (imageResizeOverlay.visible)
                            imageResizeOverlay.updateOverlayPosition();
                    }
                }

                Connections {
                    target: leftWidthAdjustmentBar
                    function onPressedChanged() {
                        if (leftWidthAdjustmentBar.pressed)
                            imageResizeOverlay.hide();
                    }
                }

                Connections {
                    target: rightWidthAdjustmentBar
                    function onPressedChanged() {
                        if (rightWidthAdjustmentBar.pressed)
                            imageResizeOverlay.hide();
                    }
                }

                MouseArea {
                    id: leftWidthAdjustmentBar
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    opacity: 1
                    width: 20
                    acceptedButtons: Qt.LeftButton
                    scrollGestureEnabled: false
                    propagateComposedEvents: true
                    hoverEnabled: true
                    cursorShape: prompter.dragging ? Qt.ClosedHandCursor : ((pressed || drag.active) ? (forcedOrientation && forcedOrientation!==3 ? Qt.SplitVCursor : Qt.SplitHCursor) : (flicking ? Qt.OpenHandCursor : (forcedOrientation && forcedOrientation!==3 ? Qt.SizeVerCursor : Qt.SizeHorCursor)))
                    anchors.right: Qt.application.layoutDirection===Qt.LeftToRight ? editor.left : undefined
                    anchors.left: Qt.application.layoutDirection===Qt.RightToLeft ? editor.right : undefined
                    drag.target: editor
                    drag.axis: Drag.XAxis
                    drag.smoothed: false
                    drag.minimumX: 20
                    drag.maximumX: prompter.width*9/20
                    onReleased: prompter.setContentWidth()
                    onEntered: hovered = true
                    onExited: hovered = false
                    onDoubleClicked: {
                        prompter.contentsPlacement = 0.02;
                    }
                    property bool hovered: false
                    ToolTip.text: Math.round(100*prompter.contentsPlacement)/100 === 0.02 ? qsTr("Drag to adjust width", "Left handle button tooltip") : (positionHandler.placement === 0 ? qsTr("Double click to reset width adjustment", "Left handle button tooltip") : qsTr("Double click to reset displacement", "Left handle button tooltip"))
                    ToolTip.visible: hovered
                    ToolTip.delay: Units.ToolTipDelay
                    Loader {
                        id: leftHandle
                        sourceComponent: editorSidesBorder
                        anchors {top: parent.top; bottom: parent.bottom; right: parent.right}
                    }
                    Binding {
                        target: leftHandle.item
                        property: "hovered"
                        value: leftWidthAdjustmentBar.hovered
                    }
                }
                MouseArea {
                    id: rightWidthAdjustmentBar
                    opacity: editor.x === leftWidthAdjustmentBar.drag.minimumX ? 0.6 : 1
                    scrollGestureEnabled: false
                    acceptedButtons: Qt.LeftButton
                    propagateComposedEvents: true
                    hoverEnabled: true
                    x: parent.width
                    width: 20
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    drag.target: positionHandler
                    drag.axis: Drag.XAxis
                    drag.smoothed: false
                    drag.minimumX: -editor.x + leftWidthAdjustmentBar.drag.minimumX //prompter.width - editor.x - editor.width - leftWidthAdjustmentBar.drag.maximumX
                    readonly property int maxX: prompter.width - editor.x - parent.width - leftWidthAdjustmentBar.drag.minimumX - 13
                    drag.maximumX: drag.minimumX < maxX ? maxX : drag.minimumX
                    cursorShape: (pressed||drag.active||prompter.dragging) ? Qt.ClosedHandCursor : flicking ? Qt.OpenHandCursor : Qt.OpenHandCursor
                    onEntered: hovered = true
                    onExited: hovered = false
                    onDoubleClicked: {
                        positionHandler.placement = 0;
                        prompter.contentsPlacement = 0.02;
                    }
                    property bool hovered: false
                    ToolTip.text: positionHandler.placement === 0 ? qsTr("Drag to displace", "Right handle button tooltip") : (Math.round(100*prompter.contentsPlacement)/100 === 0.02 ? qsTr("Double click to reset displacement", "Right handle button tooltip") : qsTr("Double click to reset width and displacement", "Right handle button tooltip"))
                    ToolTip.visible: hovered
                    ToolTip.delay: Units.ToolTipDelay
                    Loader {
                        id: rightHandle
                        sourceComponent: editorSidesBorder
                        anchors {top: parent.top; bottom: parent.bottom; left: parent.left}
                    }
                    Binding {
                        target: rightHandle.item
                        property: "hovered"
                        value: rightWidthAdjustmentBar.hovered
                    }
                    //onPressed: editor.invertDrag = true
                    onReleased: positionHandler.placement = (2 * (editor.x - 2 * positionHandler.x) + editor.width - positionHandler.width) / positionHandler.width
                }

                Keys.onPressed: function(event) {
                    // Clipboard operations on the image when the resize overlay is visible
                    if (imageResizeOverlay.visible && event.modifiers & Qt.ControlModifier
                            && editor.selectionStart === editor.selectionEnd) {
                        const imgPos = imageResizeOverlay.imagePosition
                        if (event.key === Qt.Key_C) {
                            editor.select(imgPos, imgPos + 1)
                            editor.copy()
                            editor.deselect()
                            event.accepted = true
                            return
                        } else if (event.key === Qt.Key_X) {
                            editor.select(imgPos, imgPos + 1)
                            editor.cut()
                            imageResizeOverlay.hide()
                            event.accepted = true
                            return
                        } else if (event.key === Qt.Key_V) {
                            editor.select(imgPos, imgPos + 1)
                            document.paste()
                            imageResizeOverlay.hide()
                            event.accepted = true
                            return
                        }
                    }

                    // Prompter related keys are processed first for faster response times.
                    // Assumption: Editor is focused.
                    if (parseInt(prompter.state) === Prompter.States.Prompting) {
                        // Assumption: We're in edit while prompting mode.
                        // If moving cursor would place it out of bounds that are practical for editing, prevent motion and prevent event from floating up to prompter, which would trigger a change in velocity.
                        if (event.key === Qt.Key_Right && editor.cursorPosition > editor.positionAt(editor.width, prompter.position+overlay.height) - 1
                            || event.key === Qt.Key_Left && editor.cursorPosition < editor.positionAt(0, prompter.position) + 1
                            || event.key === Qt.Key_Down && editor.cursorPosition > editor.positionAt(editor.width, prompter.position+overlay.height-editor.cursorRectangle.height-editor.cursorRectangle.height/4)
                            || event.key === Qt.Key_Up && editor.cursorPosition < editor.positionAt(0, prompter.position+1.5*editor.cursorRectangle.height)) {
                            event.accepted = true;
                            return;
                        }
                        // Prevent programmable keys from typing on editor while prompting
                        switch (event.key) {
                            case keys.increaseVelocity:
                            case keys.decreaseVelocity:
                            case keys.stop:
                            case keys.pause:
                            case keys.reverse:
                            case keys.rewind:
                            case keys.fastForward:
                            case keys.skipBackwards:
                            case keys.skipForward:
                            case keys.previousMarker:
                            case keys.nextMarker:
                            case keys.markerToggle:
                            case keys.namedMarkerToggle:
                            case keys.setVelocity0:
                            case keys.setVelocity1:
                            case keys.setVelocity2:
                            case keys.setVelocity3:
                            case keys.setVelocity4:
                            case keys.setVelocity5:
                            case keys.setVelocity6:
                            case keys.setVelocity7:
                            case keys.setVelocity8:
                            case keys.setVelocity9:
                            case keys.setVelocity10:
                            case keys.toggle:
                                // If in edit while prompting mode, ensure arrow keys and space bar don't float up to prompter so editor can make proper use of them.
                                if ((Qt.Key_Left <= event.key && event.key <= Qt.Key_Down) || (Qt.Key_Space <= event.key && event.key <= Qt.Key_Dead_Longsolidusoverlay)) {
                                    event.accepted = false;
                                    return;
                                }
                                // All other actions should float to prompter, preventing the editor from making use of these keys.
                                event.accepted = true;
                                prompter.Keys.onPressed(event);
                                return;
                        }
                    }
                    // In all modes, editor should...
                    if (event.modifiers & Qt.ControlModifier)
                        switch (event.key) {
                            case Qt.Key_B:
                                document.bold = !document.bold;
                                return;
                            case Qt.Key_U:
                                document.underline = !document.underline;
                                return;
                            case Qt.Key_I:
                                document.italic = !document.italic;
                                return;
                            case Qt.Key_T:
                                document.strike = !document.strike;
                                return;
                            case Qt.Key_L:
                                document.alignment = Qt.AlignLeft;
                                return;
                            case Qt.Key_R:
                                document.alignment = Qt.AlignRight;
                                return;
                            case Qt.Key_E:
                                document.alignment = Qt.AlignCenter;
                                return;
                            // Justify is proven to make text harder to read for some readers. So I'm commenting out all text justification options from the program. I'm not removing them, only commenting out in case someone needs to re-enable. This article links to various sources that validate my decision: https://kaiweber.wordpress.com/2010/05/31/ragged-right-or-justified-alignment/ - Javier
                            //case Qt.Key_J:
                            //    document.alignment = Qt.AlignJustify;
                            //    return;
                            case Qt.Key_M:
                                if (event.modifiers & Qt.ShiftModifier)
                                    namedMarkerConfiguration.open();
                                else
                                    document.regularMarker = !document.regularMarker;
                                return;
                            // Forward these other keys to prompter.
                            case Qt.Key_F:
                            case Qt.Key_V:
                                prompter.Keys.onPressed(event);
                                return;
                        }
                    // If no modifiers are pressed...
                    else
                        switch (event.key) {
                            // Forward these other keys to prompter.
                            case Qt.Key_V:
                                prompter.Keys.onPressed(event);
                                return;
                            // Change item in focus when Tab is pressed. This is an accessibility feature.
                            case Qt.Key_Tab:
                                event.accepted = true;
                                editor.nextItemInFocusChain().forceActiveFocus();
                                return;
                        }
                }
            }
        }
    }

    DocumentHandler {
        id: document

        property bool isNewFile: false
        property bool quitOnSave: false
        property bool delayedStart: true
        property real positionBackup: 0

        function resetDocumentPosition() {
            if (editor.resetPosition) {
                prompter.position = -(overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2)
                editor.resetPosition = false;
            }
        }
        function clearLastDocument() {
            editor.lastDocument = "blank://";
        }
        function close() {
            networkDialog.autoReloadRunning = false;
            document.load("qrc:/qt/qml/com/cuperino/qprompt/documents/blank.html");
        }
        function newDocument() {
            root.onDiscard = Prompter.CloseActions.LoadNew
            if (document.modified)
                closeDialog.open()
            else {
                document.close()
                document.load("qrc:/qt/qml/com/cuperino/qprompt/documents/untitled.html")
                clearLastDocument();
                isNewFile = true
                resetDocumentPosition()
                if (root.passiveNotifications)
                    showPassiveNotification(qsTr("New document"))
            }
        }
        function loadGuide() {
            root.onDiscard = Prompter.CloseActions.LoadGuide
            if (document.modified)
                closeDialog.open()
            else {
                document.close()
                document.load("qrc:/qt/qml/com/cuperino/qprompt/documents/"+qsTr("welcome_en.html"))
                editor.lastDocument = ""
                isNewFile = true
                prompter.position = 0
                if (root.passiveNotifications)
                    showPassiveNotification(qsTr("User welcome loaded"))
            }
        }
        function loadLastDocument() {
            root.onDiscard = Prompter.CloseActions.Open
            document.close()
            document.load(editor.lastDocument)
            isNewFile = false
            prompter.position = 0
            if (root.passiveNotifications && !(Qt.platform.os === "ios" || Qt.platform.os === "android" || Qt.platform.os === "wasm"))
                showPassiveNotification(qsTr("Loaded: %1").arg(editor.lastDocument))
        }
        function open() {
            root.onDiscard = Prompter.CloseActions.Open
            if (document.modified)
                closeDialog.open()
            else
                openDialog.open()
        }
        function openFromNetwork() {
            root.onDiscard = Prompter.CloseActions.Network
            if (document.modified)
                closeDialog.open()
            else
                networkDialog.open()
        }
        function openRecent(url, isRemote) {
            root.onDiscard = isRemote ? Prompter.CloseActions.RecentRemote : Prompter.CloseActions.RecentLocal
            root.pendingRecentUrl = url
            root.pendingRecentIsRemote = Boolean(isRemote)
            if (document.modified)
                closeDialog.open()
            else
                loadRecent(url, isRemote)
        }
        function loadRecent(url, isRemote) {
            document.close()
            if (isRemote) {
                document.loadFromNetwork(url)
                editor.lastDocument = ""
            } else {
                document.isNewFile = false
                document.load(url)
                editor.lastDocument = document.fileUrl
                editor.resetPosition = true
                if (parseInt(prompter.state)!==Prompter.States.Editing)
                    prompter.state = Prompter.States.Editing
            }
            if (root.recentDocuments)
                root.recentDocuments.add(String(url), Boolean(isRemote));
        }
        function saveAsDialog() {
            if (Qt.platform.os === "wasm") {
                let suggestedName = document.fileName && !String(document.fileUrl).startsWith("qrc:") ? document.fileName : "script.html"
                suggestedName = suggestedName.replace(/\.[^.]*$/, "") + ".html"
                AppController.wasm.saveDocument(prompter, document.toHtml(), suggestedName)
            } else if (Qt.platform.os === "ios") {
                var suggestedName = document.fileName ? document.fileName : "script.html"
                IosSaveDialog.saveDocument(document.toHtml(), suggestedName)
            } else {
                saveDialog.open(parseInt(root.onDiscard)===Prompter.CloseActions.Quit)
            }
        }
        function saveDialog(quit=false) {
            //document.quitOnSave = quit
            // Browsers can't write back to the file a document was opened from,
            // so saving on WASM always goes through the browser's save flow.
            if (Qt.platform.os === "wasm") {
                saveAsDialog()
                return
            }
            if (document.modified) {
                if (document.isNewFile)
                    saveAsDialog()
                else {
                    document.modified = false
                    if (Qt.platform.os==="android" || visibility===ApplicationWindow.FullScreen) {
                        if (document.isNewFile)
                            showPassiveNotification(qsTr("Saved %1", "Saved FILE_NAME").arg(document.fileUrl))
                        else
                            showPassiveNotification(qsTr("Saved"))
                    }
                    document.saveAs(document.fileUrl)
                    //if (quit)
                        //Qt.quit()
                    //else
                    switch (parseInt(root.onDiscard)) {
                        case Prompter.CloseActions.LoadGuide: document.loadGuide(); break;
                        case Prompter.CloseActions.LoadNew: document.newDocument(); break;
                        case Prompter.CloseActions.Open: document.open(); break;
                        case Prompter.CloseActions.Network: document.openFromNetwork(); break;
                        case Prompter.CloseActions.RecentLocal: document.loadRecent(root.pendingRecentUrl, false); break;
                        case Prompter.CloseActions.RecentRemote: document.loadRecent(root.pendingRecentUrl, true); break;
                        case Prompter.CloseActions.Quit: Qt.quit()
                    }
                }
            }
        }

        document: editor.textDocument
        cursorPosition: editor.cursorPosition
        selectionStart: editor.selectionStart
        selectionEnd: editor.selectionEnd
        //textColor: "#FFF"
        //textBackground: "#000"

        onAboutToReload: {
            positionBackup = prompter.position;
        }
        onLoaded: (format) => {
            // Keep the editor in rich text mode after loading plain text, so it can still be formatted
            editor.textFormat = format === Qt.PlainText ? Qt.RichText : format
            editorToolbar.lineHeightSlider.update()
            editorToolbar.paragraphSpacingSlider.update()
            if (document.comesFromNetwork) {
                const i = __i;
                __i = __iBackup
                if (parseInt(prompter.state)===Prompter.States.Prompting)
                    __iBackup = 0
                prompter.position = positionBackup;
                __i = i
                if (prompter.__play && i!==0)
                    prompter.position = prompter.__destination
            }
            else {
                editor.cursorPosition = 0
                prompter.position = editor.cursorRectangle.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
            }
            if (delayedStart) {
                delayedStart = false;
                delayedStartupActions.start();
            }
        }
        onError: (message) => {
            errorDialog.text = message
            errorDialog.visible = true
            document.modified = false;
        }

        Component.onCompleted: {
            if (prompter.performFileOperations) {
                if (typeof fileToOpen!=="undefined") {
                    document.load("file:" + fileToOpen);
                    isNewFile = false
                }
                else if (editor.lastDocument === "")
                    loadGuide();
                else if (editor.lastDocument === "blank://")
                    newDocument();
                else
                    document.loadLastDocument();
            }
        }
    }

    Connections {
        target: ShakeDetector
        function onShakeDetected() {
            if (editor.activeFocus || imageResizeOverlay.activeFocus)
                ShakeDetector.showUndoRedoDialog(editor.canUndo, editor.canRedo)
        }
        function onUndoRequested() {
            editor.undo()
        }
        function onRedoRequested() {
            editor.redo()
        }
    }

    Timer {
        id: delayedStartupActions
        interval: 1
        onTriggered: () => {
            const modified = document.modified
            editorToolbar.paragraphSpacingSlider.update();
            document.modified = modified;
        }
    }

    // Progress indicator
    ScrollBar.vertical: ProgressIndicator {
        id: scrollBar
    }

    // On WASM, Qt's FileDialog yields "weblocalfile:" URLs that can only be read
    // by suspending the main thread, which aborts without Asyncify or JSPI. Use
    // the browser's file picker instead, which copies the file into MEMFS.
    QtObject {
        id: openDialog
        function open() {
            if (Qt.platform.os === "wasm")
                AppController.wasm.pickDocument(prompter)
            else
                openFileDialog.open()
        }
    }

    function loadPickedDocument(fileUrl) {
        document.close()
        const extensionList = Qt.platform.os!=="android" ?
            ["html", "htm", "xhtml", "HTML", "HTM", "XHTML", "txt", "text", "TXT", "TEXT"] :
            ["html", "htm", "xhtml", "HTML", "HTM", "XHTML"]
        document.isNewFile = true;
        for (const extension of extensionList) {
            if (String(fileUrl).endsWith("." + extension)) {
                document.isNewFile = false;
                break;
            }
        }
        document.load(fileUrl)
        editor.resetPosition = true;
        if (parseInt(prompter.state)!==Prompter.States.Editing)
            prompter.state = Prompter.States.Editing;
        // Files opened on WASM live in an in-memory file system that is wiped
        // on reload, so don't remember them.
        if (Qt.platform.os === "wasm")
            return;
        editor.lastDocument = document.fileUrl;
        if (root.recentDocuments)
            root.recentDocuments.add(String(document.fileUrl), false);
    }

    FileDialog {
        id: openFileDialog
        nameFilters:
            ['android', 'ios', 'tvos', 'wasm'].indexOf(Qt.platform.os)===-1 ?
            [
                qsTr("Hypertext Markup Language <%1>", "Format name <FORMAT_EXTENSION>").arg("html") + "(*.html *.htm *.xhtml *.HTML *.HTM *.XHTML)",
                qsTr("Markdown <%1>", "Format name <FORMAT_EXTENSION>").arg("md") + "(*.md *.MD)",
                qsTr("Plain Text <%1>", "Format name <FORMAT_EXTENSION>").arg("txt") + "(*.txt *.text *.TXT *.TEXT)",
                qsTr("OpenDocument Format Text Document <%1>", "Format name <FORMAT_EXTENSION>").arg("odt") + "(*.odt *.ODT)",
                qsTr("AbiWord Document <%1>", "Format name <FORMAT_EXTENSION>").arg("abw") + "(*.abw *.ABW *.zabw *.ZABW)",
                qsTr("Microsoft Word document <%1>", "Format name <FORMAT_EXTENSION>").arg("docx, doc") + "(*.docx *.doc *.DOCX *.DOC)",
                qsTr("Apple Pages Document <%1>", "Format name <FORMAT_EXTENSION>").arg("pages") + "(*.pages *.PAGES)",
                qsTr("Rich Text Format <%1>", "Format name <FORMAT_EXTENSION>").arg("rtf") + "(*.rtf *.RTF)",
                //qsTr("Portable Document Format <%1>", "Format name <FORMAT_EXTENSION>").arg("pdf") + "(*.pdf *.PDF)",
                qsTr("All Formats", "All file formats") + "(*.*)"
            ]
          : [ // Remove options that rely on external tools in mobile and embedded platforms
                qsTr("Hypertext Markup Language <%1>", "Format name <FORMAT_EXTENSION>").arg("html") + "(*.html *.htm *.xhtml *.HTML *.HTM *.XHTML)",
                qsTr("Markdown <%1>", "Format name <FORMAT_EXTENSION>").arg("md") + "(*.md *.MD)",
                qsTr("Plain Text <%1>", "Format name <FORMAT_EXTENSION>").arg("txt") + "(*.txt *.text *.TXT *.TEXT)",
                //qsTr("Rich Text Format <%1>", "Format name <FORMAT_EXTENSION>").arg("rtf") + "(*.rtf *.RTF)",
                //qsTr("Portable Document Format <%1>", "Format name <FORMAT_EXTENSION>").arg("pdf") + "(*.pdf *.PDF)",
                qsTr("All Formats", "All file formats") + "(*.*)"
            ]
        selectedNameFilter.index: 0

        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        fileMode: FileDialog.OpenFile
        onAccepted: prompter.loadPickedDocument(openFileDialog.currentFile)
    }

    function wasmSaveFinished(accepted) {
        if (!accepted)
            return
        document.modified = false
        document.isNewFile = false
        showPassiveNotification(qsTr("Saved"))
        switch (parseInt(root.onDiscard)) {
            case Prompter.CloseActions.LoadGuide: document.loadGuide(); break;
            case Prompter.CloseActions.LoadNew: document.newDocument(); break;
            case Prompter.CloseActions.Open: document.open(); break;
            case Prompter.CloseActions.Network: document.openFromNetwork(); break;
            case Prompter.CloseActions.RecentLocal: document.loadRecent(root.pendingRecentUrl, false); break;
            case Prompter.CloseActions.RecentRemote: document.loadRecent(root.pendingRecentUrl, true); break;
        }
    }

    FileDialog {
        id: saveDialog
        defaultSuffix: 'html'
        nameFilters: if (Qt.platform.os==="android")
            return [
                qsTr("Hypertext Markup Language <%1>", "Format name <FORMAT_EXTENSION>").arg("html") + "(*.html *.htm *.xhtml *.HTML *.HTM *.XHTML)"
            ]
        else
            return [
                qsTr("Hypertext Markup Language <%1>", "Format name <FORMAT_EXTENSION>").arg("html") + "(*.html *.htm *.xhtml *.HTML *.HTM *.XHTML)",
                qsTr("Plain Text <%1>", "Format name <FORMAT_EXTENSION>").arg("txt") + "(*.txt *.text *.TXT *.TEXT)"
                //qsTr("All Formats", "All file formats") + "(*.*)"
            ]
        //// Always in the same format as original file
        //selectedNameFilter.index: document.fileType === "txt" ? 0 : 1
        // Always save as HTML
        //selectedNameFilter: nameFilters[0]
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        fileMode: FileDialog.SaveFile
        onAccepted: {
            document.saveAs(saveDialog.currentFile)
            document.isNewFile = false
            editor.lastDocument = document.fileUrl;
            if (root.recentDocuments)
                root.recentDocuments.add(String(document.fileUrl), false);
            showPassiveNotification(qsTr("Saved %1", "Saved FILE_NAME").arg(document.fileUrl))
            // if (document.quitOnSave)
            //     Qt.quit()
            // else
            //console.log("onDiscard:", root.onDiscard)
            switch (parseInt(root.onDiscard)) {
                case Prompter.CloseActions.LoadGuide: document.modified = false; document.loadGuide(); break;
                case Prompter.CloseActions.LoadNew: document.modified = false; document.newDocument(); break;
                case Prompter.CloseActions.Open: document.open(); /*openOpenDialog.start();*/ break;
                case Prompter.CloseActions.Network: document.modified = false; document.openFromNetwork(); break;
                case Prompter.CloseActions.Quit: Qt.quit()
                //default: Qt.quit();
            }
        }
    }

    Connections {
        target: IosSaveDialog
        enabled: Qt.platform.os === "ios"
        function onAccepted(fileUrl) {
            document.modified = false
            document.isNewFile = false
            editor.lastDocument = document.fileUrl;
            if (root.recentDocuments)
                root.recentDocuments.add(String(document.fileUrl), false);
            showPassiveNotification(qsTr("Saved"))
            switch (parseInt(root.onDiscard)) {
                case Prompter.CloseActions.LoadGuide: document.loadGuide(); break;
                case Prompter.CloseActions.LoadNew: document.newDocument(); break;
                case Prompter.CloseActions.Open: document.open(); break;
                case Prompter.CloseActions.Network: document.openFromNetwork(); break;
                case Prompter.CloseActions.Quit: Qt.quit()
            }
        }
    }

    MessageDialog {
        id: errorDialog
        modality: Qt.WindowModal
    }

    // Context Menu
    Labs.Menu {
        id: nativeContextMenu
        Labs.MenuItem {
            visible: prompter.spellSuggestions.length > 0
            text: visible ? prompter.spellSuggestions[0] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[0])
        }
        Labs.MenuItem {
            visible: prompter.spellSuggestions.length > 1
            text: visible ? prompter.spellSuggestions[1] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[1])
        }
        Labs.MenuItem {
            visible: prompter.spellSuggestions.length > 2
            text: visible ? prompter.spellSuggestions[2] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[2])
        }
        Labs.MenuItem {
            visible: prompter.spellSuggestions.length > 3
            text: visible ? prompter.spellSuggestions[3] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[3])
        }
        Labs.MenuItem {
            visible: prompter.spellSuggestions.length > 4
            text: visible ? prompter.spellSuggestions[4] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[4])
        }
        Labs.MenuItem {
            visible: prompter.spellMisspelledWord !== ""
            text: qsTr("Add \"%1\" to dictionary", "Editor context menu actions").arg(prompter.spellMisspelledWord)
            onTriggered: document.addToDictionary(prompter.spellMisspelledWord)
        }
        Labs.MenuSeparator {
            visible: prompter.spellMisspelledWord !== ""
        }
        Labs.MenuItem {
            text: qsTr("&Copy", "Global menu and editor context menu actions")
            enabled: editor.selectedText
            onTriggered: editor.copy()
        }
        Labs.MenuItem {
            text: qsTr("Cu&t", "Global menu and editor context menu actions")
            enabled: editor.selectedText
            onTriggered: editor.cut()
        }
        Labs.MenuItem {
            text: qsTr("&Paste", "Global menu and editor context menu actions")
            enabled: editor.canPaste
            onTriggered: document.paste()
        }
        Labs.MenuSeparator {}
        Labs.MenuItem {
            text: qsTr("Fo&nt…", "Editor context menu actions")
            onTriggered: document.showFontDialog()
        }
        Labs.MenuItem {
            text: qsTr("Co&lor…", "Editor context menu actions")
            onTriggered: colorDialog.open()
        }
        Labs.MenuItem {
            text: qsTr("Hi&ghlight…", "Editor context menu actions")
            onTriggered: highlightDialog.open()
        }
    }
    Menu {
        id: contextMenu
        background: Rectangle {
            color: "#DD000000"
            implicitWidth: 200
            //implicitHeight: 30
        }
        MenuItem {
            visible: prompter.spellSuggestions.length > 0
            height: visible ? implicitHeight : 0
            text: visible ? prompter.spellSuggestions[0] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[0])
        }
        MenuItem {
            visible: prompter.spellSuggestions.length > 1
            height: visible ? implicitHeight : 0
            text: visible ? prompter.spellSuggestions[1] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[1])
        }
        MenuItem {
            visible: prompter.spellSuggestions.length > 2
            height: visible ? implicitHeight : 0
            text: visible ? prompter.spellSuggestions[2] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[2])
        }
        MenuItem {
            visible: prompter.spellSuggestions.length > 3
            height: visible ? implicitHeight : 0
            text: visible ? prompter.spellSuggestions[3] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[3])
        }
        MenuItem {
            visible: prompter.spellSuggestions.length > 4
            height: visible ? implicitHeight : 0
            text: visible ? prompter.spellSuggestions[4] : ""
            onTriggered: prompter.applySpellSuggestion(prompter.spellSuggestions[4])
        }
        MenuItem {
            visible: prompter.spellMisspelledWord !== ""
            height: visible ? implicitHeight : 0
            text: qsTr("Add to dictionary", "Editor context menu actions").arg(prompter.spellMisspelledWord)
            onTriggered: document.addToDictionary(prompter.spellMisspelledWord)
        }
        MenuSeparator {
            visible: prompter.spellMisspelledWord !== ""
            height: visible ? implicitHeight : 0
        }
        MenuItem {
            text: qsTr("&Undo", "Editor context menu actions")
            enabled: prompter.editor.canUndo
            onTriggered: prompter.editor.undo()
        }
        MenuItem {
            text: qsTr("Redo", "Editor context menu actions")
            enabled: prompter.editor.canRedo
            onTriggered: prompter.editor.redo()
        }
        MenuSeparator {}
        MenuItem {
            text: qsTr("&Copy", "Global menu and editor context menu actions")
            enabled: editor.selectedText
            onTriggered: editor.copy()
        }
        MenuItem {
            text: qsTr("Cu&t", "Global menu and editor context menu actions")
            enabled: editor.selectedText
            onTriggered: editor.cut()
        }
        MenuItem {
            text: qsTr("&Paste", "Global menu and editor context menu actions")
            enabled: editor.canPaste
            onTriggered: document.paste()
        }
        MenuSeparator {}
        MenuItem {
            text: qsTr("Co&lor…", "Editor context menu actions")
            onTriggered: colorDialog.open()
        }
        MenuItem {
            text: qsTr("Hi&ghlight…", "Editor context menu actions")
            onTriggered: highlightDialog.open()
        }
        MenuSeparator {}
    }

    Settings {
        category: "flip"
        property alias x: prompter.__flipX
        property alias y: prompter.__flipY
    }

    // Key bindings
    Keys.onPressed: function(event) {
        if (parseInt(prompter.state)===Prompter.States.Prompting) {
            if (event.key===keys.increaseVelocity && event.modifiers===keys.increaseVelocityModifiers || event.key===Qt.Key_VolumeDowm) {
                // Increase Velocity
                if (prompter.__invertArrowKeys)
                    prompter.decreaseVelocity(event)
                else
                    prompter.increaseVelocity(event)
                return
            }
            else if (event.key===keys.decreaseVelocity && event.modifiers===keys.decreaseVelocityModifiers || event.key===Qt.Key_VolumeUp) {
                // Decrease Velocity
                if (prompter.__invertArrowKeys)
                    prompter.increaseVelocity(event)
                else
                    prompter.decreaseVelocity(event)
                return
            }
            else if (event.key===keys.stop && event.modifiers===keys.stopModifiers) {
                // Stop
                prompter.stop()
                return
            }
            else if (event.key===keys.pause && event.modifiers===keys.pauseModifiers || event.key===Qt.Key_SysReq || event.key===Qt.Key_Play || event.key===Qt.Key_Pause) {
                pause();
                return;
            }
            else if (event.key===keys.setVelocity0 && (event.modifiers===keys.setVelocity0Modifiers ||
                                                       event.modifiers===(keys.setVelocity0Modifiers ^ keys.setVelocityModifier))) {
                setVelocity(0, event);
                return;
            }
            else if (event.key===keys.setVelocity1 && event.modifiers===keys.setVelocity1Modifiers) {
                setVelocity(1, event);
                return;
            }
            else if (event.key===keys.setVelocity1 && event.modifiers===(keys.setVelocity1Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-1, event);
                return;
            }
            else if (event.key===keys.setVelocity2 && event.modifiers===keys.setVelocity2Modifiers) {
                setVelocity(2, event);
                return;
            }
            else if (event.key===keys.setVelocity2 && event.modifiers===(keys.setVelocity2Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-2, event);
                return;
            }
            else if (event.key===keys.setVelocity3 && event.modifiers===(keys.setVelocity3Modifiers)) {
                setVelocity(3, event);
                return;
            }
            else if (event.key===keys.setVelocity3 && event.modifiers===(keys.setVelocity3Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-3, event);
                return;
            }
            else if (event.key===keys.setVelocity4 && event.modifiers===keys.setVelocity4Modifiers) {
                setVelocity(4, event);
                return;
            }
            else if (event.key===keys.setVelocity4 && event.modifiers===(keys.setVelocity4Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-4, event);
                return;
            }
            else if (event.key===keys.setVelocity5 && event.modifiers===keys.setVelocity5Modifiers) {
                setVelocity(5, event);
                return;
            }
            else if (event.key===keys.setVelocity5 && event.modifiers===(keys.setVelocity5Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-5, event);
                return;
            }
            else if (event.key===keys.setVelocity6 && event.modifiers===keys.setVelocity6Modifiers) {
                setVelocity(6, event);
                return;
            }
            else if (event.key===keys.setVelocity6 && event.modifiers===(keys.setVelocity6Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-6, event);
                return;
            }
            else if (event.key===keys.setVelocity7 && event.modifiers===keys.setVelocity7Modifiers) {
                setVelocity(7, event);
                return;
            }
            else if (event.key===keys.setVelocity7 && event.modifiers===(keys.setVelocity7Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-7, event);
                return;
            }
            else if (event.key===keys.setVelocity8 && event.modifiers===keys.setVelocity8Modifiers) {
                setVelocity(8, event);
                return;
            }
            else if (event.key===keys.setVelocity8 && event.modifiers===(keys.setVelocity8Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-8, event);
                return;
            }
            else if (event.key===keys.setVelocity9 && event.modifiers===keys.setVelocity9Modifiers) {
                setVelocity(9, event);
                return;
            }
            else if (event.key===keys.setVelocity9 && event.modifiers===(keys.setVelocity9Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-9, event);
                return;
            }
            else if (event.key===keys.setVelocity10 && event.modifiers===keys.setVelocity10Modifiers) {
                setVelocity(10, event);
                return;
            }
            else if (event.key===keys.setVelocity10 && event.modifiers===(keys.setVelocity10Modifiers ^ keys.setVelocityModifier)) {
                setVelocity(-10, event);
                return;
            }
            else if (event.key===keys.reverse && event.modifiers===keys.reverseModifiers) {
                reverse();
                return;
            }
            else if (event.key===keys.rewind && event.modifiers===keys.rewindModifiers) {
                rewind();
                return
            }
            else if (event.key===keys.fastForward && event.modifiers===keys.fastForwardModifiers) {
                fastForward();
                return
            }
            // else {
            //     Show key code
            //     showPassiveNotification(event.key)
            // }

            // Perform keyCode marker search.
            let namedAnchorPosition = document.keySearch(event.key);
            if (namedAnchorPosition!==-1)
                prompter.goTo(namedAnchorPosition);
            //// Undo and redo key bindings
            //if (event.matches(StandardKey.Undo))
            //    document.undo();
            //else if (event.matches(StandardKey.Redo))
            //    document.redo();
        }

        // Key press that apply states other than Editing or Prompting.
        // Pause and stop toggle prompter state.
        else if (parseInt(prompter.state)!==Prompter.States.Editing && event.key===keys.stop && event.modifiers===keys.stopModifiers || parseInt(prompter.state)!==Prompter.States.Editing && event.key===keys.pause && event.modifiers===keys.pauseModifiers || event.key===Qt.Key_SysReq || event.key===Qt.Key_Play || event.key===Qt.Key_Pause)
            prompter.toggle();

        if (parseInt(prompter.state)!==Prompter.States.Editing) {
            if (event.key===Qt.Key_Home && event.modifiers===Qt.ControlModifier) {
                // Go to start
                if (!this.__atStart) {
                    __i=0;
                    prompter.position = __jitterMargin-topMargin+2
                    if (prompter.__play)
                        prompter.position = __destination
                    else
                        prompter.position = prompter.position
                }
                return
            }
            else if (event.key===Qt.Key_End && event.modifiers===Qt.ControlModifier) {
                // Go to end
                if (!this.__atEnd) {
                    __i=0;
                    prompter.position = editor.height-topMargin+fontSize+1
                    if (prompter.__play)
                        prompter.position = __destination
                    else
                        prompter.position = prompter.position
                }
                return
            }
        }

        // Keys presses that apply the same to all states, including previous
        if (event.key===Qt.Key_F && event.modifiers & Qt.ControlModifier)
            find.open();
        else if (event.key===Qt.Key_V && event.modifiers & Qt.ControlModifier) {
            event.accepted = true
            if (event.modifiers & Qt.ShiftModifier)
                document.paste(true);
            else
                document.paste();
        }
        if (event.key===Qt.Key_D && event.modifiers & Qt.ControlModifier)
            editor.cursorPosition = editor.selectionStart;
        else if (event.key===keys.toggle && event.modifiers===keys.toggleModifiers)
            // Toggle state
            prompter.toggle();
        else if (event.key===keys.skipBackwards && event.modifiers===keys.skipBackwardsModifiers) {
            prompter.skipBackwards();
        }
        else if (event.key===keys.skipForward && event.modifiers===keys.skipForwardModifiers) {
            prompter.skipForwards();
        }
        else if (event.key===keys.previousMarker && event.modifiers===keys.previousMarkerModifiers)
            prompter.goToPreviousMarker();
        // Go to next marker
        else if (event.key===keys.nextMarker && event.modifiers===keys.nextMarkerModifiers)
            prompter.goToNextMarker();
        return
    }
    Keys.onReleased: function(event) {
        if (parseInt(prompter.state)===Prompter.States.Prompting) {
            if (winding && (event.key===keyBeingPressed && (event.key===keys.rewind || event.key===keys.fastForward))) {
                // Let go
                __i = 0;
                position = __destination
                __i = __iBackup;
                position = __destination
                winding = false;
            }
            return
        }
    }

    states: [
        State {
            name: Prompter.States.Editing
            //PropertyChanges {
            //target: readRegion
            //__placement: readRegion.__placement
            //}
            //PropertyChanges {
            //target: readRegionButton
            //text: qsTr("Custom")
            //icon.name: "dialog-ok-apply"
            //}
            PropertyChanges {
                target: overlay
                state: ReadRegionOverlay.States.NotPrompting
            }
            PropertyChanges {
                target: countdown
                state: Countdown.States.Standby
            }
            PropertyChanges {
                target: editor
                focus: !root.__isMobile
                selectByMouse: !root.__isMobile
                activeFocusOnPress: true
                //cursorPosition: editor.positionAt(0, editor.position + 1*overlay.height/2)
            }
            PropertyChanges {
                target: promptingButton
                icon.name: Qt.application.layoutDirection === Qt.RightToLeft ?
                                 "go-previous" : "go-next"
            }
            PropertyChanges {
                target: prompter
                z: 2
                __i: 0
                __play: false
                position: position
                timeToArival: 0
            }
            PropertyChanges {
                target: viewport.mouse
                z: 0
            }
        },
        State {
            name: Prompter.States.Standby
            PropertyChanges {
                target: overlay
                state: ReadRegionOverlay.States.Prompting
            }
            PropertyChanges {
                target: countdown
                state: Countdown.States.Ready
            }
            PropertyChanges {
                target: timer
                elapsedMilliseconds: 0
            }
            PropertyChanges {
                target: promptingButton
                text: viewport.countdown.enabled ? qsTr("Begin countdown") : qsTr("Start prompting")
                icon.name: Qt.application.layoutDirection === Qt.RightToLeft ?
                                 "go-previous" : "go-next"
            }
            PropertyChanges {
                target: prompter
                z: 1
                __iBackup: 0
                position: position
                timeToArival: 0
                focus: true
            }
            PropertyChanges {
                target: editor
                selectByMouse: false
                activeFocusOnPress: true
            }
            PropertyChanges {
                target: leftWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: rightWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: viewport.mouse
                z: 5
            }
        },
        State {
            name: Prompter.States.Countdown
            PropertyChanges {
                target: overlay
                state: ReadRegionOverlay.States.Prompting
            }
            PropertyChanges {
                target: countdown
                state: Countdown.States.Running
            }
            PropertyChanges {
                target: timer
                elapsedMilliseconds: 0
            }
            PropertyChanges {
                target: promptingButton
                text: qsTr("Skip countdown")
                icon.name: Qt.application.layoutDirection === Qt.RightToLeft ?
                                 "go-previous" : "go-next"
            }
            PropertyChanges {
                target: prompter
                z: 1
                __iBackup: 0
                position: position
                timeToArival: 0
                focus: true
            }
            PropertyChanges {
                target: editor
                selectByMouse: false
                activeFocusOnPress: true
            }
            PropertyChanges {
                target: leftWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: rightWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: viewport.mouse
                z: 5
            }
        },
        State {
            name: Prompter.States.Prompting
            PropertyChanges {
                target: overlay
                state: ReadRegionOverlay.States.Prompting
            }
            PropertyChanges {
                target: timer
                running: prompter.__play && prompter.__velocity>0
                elapsedMilliseconds: 0
            }
            PropertyChanges {
                target: promptingButton
                text: qsTr("Return to edit mode")
                icon.name: Qt.application.layoutDirection === Qt.LeftToRight ?
                                 "edit-undo" : "edit-redo"
            }
            PropertyChanges {
                target: prompter
                z: 1
                __i: prompter.voiceFollow ? 0 : __iDefault
                __iBackup: 0
                position: prompter.__destination
                focus: true
                __play: true
                timeToArival: __timeToArival
            }
            PropertyChanges {
                target: editor
                selectByMouse: false
                focus: false
                activeFocusOnPress: false
            }
            PropertyChanges {
                target: decreaseVelocityButton
                enabled: true
            }
            PropertyChanges {
                target: increaseVelocityButton
                enabled: true
            }
            PropertyChanges {
                target: leftWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: rightWidthAdjustmentBar
                opacity: 0
                enabled: false
            }
            PropertyChanges {
                target: limitedMouse
                enabled: true
            }
            PropertyChanges {
                target: viewport.mouse
                z: 5
            }
        }
    ]
    state: Prompter.States.Editing
    onStateChanged: {
        setCursorAtCurrentPosition()
        var pos = prompter.position
        position = pos
        timer.updateTimer()
    }

    transitions: [
        Transition {
            to: Prompter.States.Standby
            ScriptAction  {
                // Jump into position
                script: {
                    // Auto frame to current line
                    position = editor.cursorRectangle.y - (overlay.__readRegionPlacement*(overlay.height-overlay.readRegionHeight)+overlay.readRegionHeight/2) + 1
                    //timer.stopTimer()
                }
            }
        },
        Transition {
            to: Prompter.States.Prompting
            ScriptAction  {
                // Jump into position
                script: {
                    timer.startTimer();
                    cursorAutoHide.hide();
                    cursorAutoHide.restart();
                }
            }
        },
        Transition {
            to: Prompter.States.Editing
            ScriptAction  {
                script: {
                    timer.stopTimer()
                }
            }
        },
        Transition {
            from: Prompter.States.Prompting
            to: Prompter.States.Editing
            ScriptAction  {
                script: {
                    if (prompter.__i>0)
                        __iDefault = prompter.__i;
                    cursorAutoHide.reset();
                }
            }
        }
    ]
}
