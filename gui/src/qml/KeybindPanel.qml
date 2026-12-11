import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.streetpea.chiaking

// In-stream keyboard & mouse binding menu (opened with F1).
Rectangle {
    id: panel

    signal closeRequested()
    signal streamMenuRequested()

    property int profile: 0              // 0 = on foot, 1 = vehicle
    property var bindings: []
    property int captureButton: -1       // controller button being rebound, -1 = none
    property string captureLabel: ""
    property bool captureToggleKey: false
    property bool captureAlt: false
    property int refreshToken: 0

    implicitWidth: 860
    implicitHeight: 640
    radius: 12
    color: Material.background
    border.color: "#666666"
    border.width: 1

    // Display order of controller outputs in the list
    readonly property var buttonOrder: [
        1048576, 2097152, 524288, 262144,       // left stick up / down / left / right
        16777216, 33554432, 8388608, 4194304,   // right stick up / down / left / right
        131072, 65536, 512, 256,                // R2, L2, R1, L1
        1, 2, 4, 8,                             // Cross, Circle, Square, Triangle
        1024, 2048,                             // L3, R3
        64, 128, 16, 32,                        // D-pad up / down / left / right
        16384, 4096, 8192, 32768,               // Touchpad, Options, Share/Create, PS
        1073741826,                             // Focus toggle (keyboard only)
        1073741825                              // Wheelie / stoppie (keyboard only)
    ]

    readonly property var footActions: ({
        1048576: "Move forward", 2097152: "Move back", 524288: "Move left", 262144: "Move right",
        16777216: "Look up", 33554432: "Look down", 8388608: "Look left", 4194304: "Look right",
        131072: "Shoot", 65536: "Aim / Interact", 512: "Cover (hold: quick throw)", 256: "Holster (hold: loadout)",
        1: "Jump / Climb", 2: "Back / Crouch (hold: rest)", 4: "Melee", 8: "Interact / Enter vehicle",
        1024: "Run", 2048: "Look behind / Zoom",
        64: "Phone (hold: Waink)", 128: "Objective (hold: quick nav)", 16: "Radio (hold: radio menu)", 32: "Detonate (hold: partner menu)",
        16384: "Map", 4096: "Pause", 8192: "Create / Capture", 32768: "PS button",
        1073741825: "(vehicle only)",
        1073741826: "Focus (toggles holding L3 + R3)"
    })

    readonly property var vehicleActions: ({
        1048576: "Lean forward", 2097152: "Lean back", 524288: "Steer left", 262144: "Steer right",
        16777216: "Look up", 33554432: "Look down", 8388608: "Look left", 4194304: "Look right",
        131072: "Accelerate", 65536: "Brake / Reverse", 512: "Shoot", 256: "Holster (hold: loadout)",
        1: "Handbrake", 2: "Back / Headlights (hold: duck)", 4: "Melee", 8: "Exit vehicle",
        1024: "Horn / Nitrous", 2048: "Look behind",
        64: "Phone (hold: interact)", 128: "Objective (hold: quick nav)", 16: "Indicate left (hold: vehicle menu)", 32: "Indicate right (hold: partner menu)",
        16384: "Map", 4096: "Pause", 8192: "Create / Capture", 32768: "PS button",
        1073741825: "Hold: wheelie when accelerating, stoppie when braking",
        1073741826: "Focus (toggles holding L3 + R3)"
    })

    readonly property var psNames: ({
        1048576: "Left Stick ↑", 2097152: "Left Stick ↓", 524288: "Left Stick ←", 262144: "Left Stick →",
        16777216: "Right Stick ↑", 33554432: "Right Stick ↓", 8388608: "Right Stick ←", 4194304: "Right Stick →",
        131072: "R2", 65536: "L2", 512: "R1", 256: "L1",
        1: "Cross ✕", 2: "Circle ○", 4: "Square □", 8: "Triangle △",
        1024: "L3", 2048: "R3",
        64: "D-Pad ↑", 128: "D-Pad ↓", 16: "D-Pad ←", 32: "D-Pad →",
        16384: "Touchpad", 4096: "Options", 8192: "Create", 32768: "PS",
        1073741825: "Wheelie / Stoppie",
        1073741826: "Focus Toggle"
    })

    function reload() {
        let list = Chiaki.settings.keybinds(profile);
        let byValue = {};
        for (let i = 0; i < list.length; i++)
            byValue[list[i].buttonValue] = list[i];
        let ordered = [];
        for (let j = 0; j < buttonOrder.length; j++) {
            let entry = byValue[buttonOrder[j]];
            if (entry)
                ordered.push(entry);
        }
        bindings = ordered;
    }

    function conflictText(conflicts) {
        let parts = [];
        for (let i = 0; i < conflicts.length; i++) {
            let c = conflicts[i];
            let names = [];
            for (let j = 0; j < c.buttons.length; j++)
                names.push(psNames[c.buttons[j]] || c.buttons[j]);
            if (c.isToggle)
                names.push(qsTr("the foot/vehicle switch"));
            parts.push(qsTr("%1 is also %2").arg(c.keyName).arg(names.join(", ")));
        }
        return parts.join("   ·   ");
    }

    function focusFirst() {
        reload();
        doneButton.forceActiveFocus(Qt.TabFocusReason);
    }

    function startCapture(buttonValue, label, alt) {
        captureToggleKey = false;
        captureAlt = alt === true;
        captureButton = buttonValue;
        captureLabel = captureAlt ? label + qsTr(" (second key)") : label;
        captureLayer.forceActiveFocus(Qt.TabFocusReason);
    }

    function startToggleKeyCapture() {
        captureToggleKey = true;
        captureButton = 0;
        captureLabel = qsTr("Switch on foot / vehicle");
        captureLayer.forceActiveFocus(Qt.TabFocusReason);
    }

    function finishCapture(input) {
        // The foot/vehicle switch has to be a keyboard key
        if (captureToggleKey && input >= 0x7E000000)
            return;
        if (captureToggleKey)
            Chiaki.settings.vehicleToggleKey = input;
        else if (captureButton > 0)
            Chiaki.settings.changeControllerKey(captureButton, input, profile, captureAlt);
        captureButton = -1;
        captureToggleKey = false;
        reload();
        doneButton.forceActiveFocus(Qt.TabFocusReason);
    }

    function cancelCapture() {
        captureButton = -1;
        captureToggleKey = false;
        doneButton.forceActiveFocus(Qt.TabFocusReason);
    }

    onProfileChanged: reload()
    Component.onCompleted: reload()

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_F1 || event.key === Qt.Key_Escape) {
            panel.closeRequested();
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: qsTr("Keyboard & Mouse Controls")
                font.bold: true
                font.pixelSize: 24
            }
            Item { Layout.fillWidth: true }
            Label {
                text: Chiaki.session ? (Chiaki.session.vehicleMode ? qsTr("Active: Vehicle") : qsTr("Active: On Foot")) : ""
                font.pixelSize: 15
                color: Material.accent
            }
            Label {
                text: qsTr("F1 / Esc to close")
                font.pixelSize: 13
                opacity: 0.7
                Layout.leftMargin: 16
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 16
            rowSpacing: 0

            Switch {
                text: qsTr("Keyboard & mouse")
                checked: Chiaki.settings.keyboardEnabled
                onToggled: Chiaki.settings.keyboardEnabled = checked
            }
            Switch {
                text: qsTr("Mouse look")
                checked: Chiaki.settings.mouseLookEnabled
                onToggled: Chiaki.settings.mouseLookEnabled = checked
            }
            Switch {
                text: qsTr("Invert Y")
                checked: Chiaki.settings.mouseLookInvertY
                onToggled: Chiaki.settings.mouseLookInvertY = checked
            }
            Switch {
                text: qsTr("Auto vehicle mode")
                checked: Chiaki.settings.vehicleAutoSwitch
                onToggled: Chiaki.settings.vehicleAutoSwitch = checked
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Triangle's main key (F) switches to vehicle controls; walking right after cancels it. Its second key (E) never switches. X switches manually.")
            }

            RowLayout {
                Label { text: qsTr("Manual switch:") }
                Button {
                    text: Chiaki.settings.vehicleToggleKeyName || qsTr("(none)")
                    flat: true
                    Material.roundedScale: Material.SmallScale
                    onClicked: panel.startToggleKeyCapture()
                }
            }

            Label {
                text: qsTr("Mouse sensitivity")
            }
            Slider {
                id: sensSlider
                Layout.fillWidth: true
                from: 1
                to: 100
                stepSize: 1
                value: Chiaki.settings.mouseLookSensitivity
                onMoved: Chiaki.settings.mouseLookSensitivity = Math.round(value)
            }
            Label {
                text: Math.round(sensSlider.value)
            }

            Switch {
                visible: Qt.platform.os === "osx"
                Layout.columnSpan: 4
                text: qsTr("Turn off AirDrop while streaming (fixes stutter, takes effect next stream)")
                checked: Chiaki.settings.macDisableAirDrop
                onToggled: Chiaki.settings.macDisableAirDrop = checked
            }
        }

        TabBar {
            id: profileTabs
            Layout.fillWidth: true
            currentIndex: panel.profile
            onCurrentIndexChanged: panel.profile = currentIndex
            TabButton { text: qsTr("On Foot") }
            TabButton { text: qsTr("Vehicle") }
        }

        ListView {
            id: bindingList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: panel.bindings
            spacing: 2
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: ColumnLayout {
                width: bindingList.width - 16
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                        spacing: 12

                    Label {
                        Layout.preferredWidth: 150
                        text: panel.psNames[modelData.buttonValue] || modelData.buttonName
                        font.bold: true
                    }
                    Label {
                        Layout.fillWidth: true
                        text: (panel.profile === 1 ? panel.vehicleActions : panel.footActions)[modelData.buttonValue] || ""
                        opacity: 0.8
                        elide: Text.ElideRight
                    }
                    Button {
                        Layout.preferredWidth: 140
                        text: modelData.keyName.length ? modelData.keyName : qsTr("(unbound)")
                        Material.roundedScale: Material.SmallScale
                        onClicked: panel.startCapture(modelData.buttonValue, panel.psNames[modelData.buttonValue] || modelData.buttonName, false)
                    }
                    Button {
                        Layout.preferredWidth: 140
                        text: modelData.altKeyName.length ? modelData.altKeyName : qsTr("+ key")
                        flat: true
                        opacity: modelData.altKeyName.length ? 1.0 : 0.6
                        Material.roundedScale: Material.SmallScale
                        onClicked: panel.startCapture(modelData.buttonValue, panel.psNames[modelData.buttonValue] || modelData.buttonName, true)
                    }
                    ToolButton {
                        text: "✕"
                        enabled: modelData.keyName.length > 0 || modelData.altKeyName.length > 0
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("Unbind both keys")
                        onClicked: {
                            Chiaki.settings.changeControllerKey(modelData.buttonValue, 0, panel.profile, false);
                            Chiaki.settings.changeControllerKey(modelData.buttonValue, 0, panel.profile, true);
                            panel.reload();
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 162
                    Layout.bottomMargin: 4
                    visible: modelData.conflicts.length > 0
                    text: "⚠ " + panel.conflictText(modelData.conflicts)
                    color: "#ff5252"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            // Scroll with the mouse wheel / trackpad however the event arrives
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    let dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 2;
                    let minY = bindingList.originY;
                    let maxY = minY + Math.max(0, bindingList.contentHeight - bindingList.height);
                    bindingList.contentY = Math.max(minY, Math.min(maxY, bindingList.contentY - dy));
                    event.accepted = true;
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Button {
                text: panel.profile === 1 ? qsTr("Reset Vehicle to GTA 6 defaults") : qsTr("Reset On Foot to GTA 6 defaults")
                Material.roundedScale: Material.SmallScale
                onClicked: {
                    Chiaki.settings.clearKeyMapping(panel.profile);
                    panel.reload();
                }
            }
            Button {
                text: qsTr("Stream menu…")
                flat: true
                Material.roundedScale: Material.SmallScale
                onClicked: panel.streamMenuRequested()
            }
            Item { Layout.fillWidth: true }
            Button {
                id: doneButton
                text: qsTr("Done")
                highlighted: true
                Material.roundedScale: Material.SmallScale
                Keys.onReturnPressed: clicked()
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_F1 || event.key === Qt.Key_Escape) {
                        panel.closeRequested();
                        event.accepted = true;
                    }
                }
                onClicked: panel.closeRequested()
            }
        }
    }

    // Key / mouse capture layer
    Rectangle {
        id: captureLayer
        anchors.fill: parent
        radius: panel.radius
        color: "#E0101010"
        visible: panel.captureButton >= 0
        focus: visible

        Column {
            anchors.centerIn: parent
            spacing: 14
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: panel.captureLabel
                font.bold: true
                font.pixelSize: 26
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Press a key, click a mouse button or scroll the wheel")
                font.pixelSize: 18
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Esc to cancel")
                opacity: 0.7
            }
        }

        Keys.onPressed: (event) => {
            event.accepted = true;
            if (event.isAutoRepeat)
                return;
            if (event.key === Qt.Key_Escape) {
                panel.cancelCapture();
                return;
            }
            // F1 opens this menu and F11 toggles fullscreen, so they can't be bound
            if (event.key === Qt.Key_F1 || event.key === Qt.Key_F11 || event.key === 0 || event.key === Qt.Key_unknown)
                return;
            panel.finishCapture(event.key);
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => {
                let code = Chiaki.settings.mouseInputCode(mouse.button);
                if (code !== 0)
                    panel.finishCapture(code);
            }
            onWheel: (wheel) => {
                if (wheel.angleDelta.y !== 0)
                    panel.finishCapture(Chiaki.settings.wheelInputCode(wheel.angleDelta.y > 0));
            }
        }
    }
}
