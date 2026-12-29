import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

ShellRoot {
    id: root

    readonly property var wifiDevice: Networking.devices.values.find(
        device => device.type === DeviceType.Wifi && device.connected
    ) ?? Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifiDevice?.networks.values.find(network => network.connected) ?? null
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var battery: UPower.displayDevice

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes

        readonly property string localLabel: {
            const offset = -date.getTimezoneOffset();
            const hours = String(Math.floor(Math.abs(offset) / 60)).padStart(2, "0");
            const minutes = String(Math.abs(offset) % 60).padStart(2, "0");
            const sign = offset < 0 ? "-" : "+";
            return Qt.formatDateTime(date, "yyyy-MM-dd'T'HH:mm") + sign + hours + minutes;
        }
        readonly property string utcLabel: date.toISOString().slice(0, 16) + "Z"
    }

    component StatusItem: Row {
        property alias icon: iconLabel.text
        property alias label: valueLabel.text
        spacing: 5

        Text {
            id: iconLabel
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Font Awesome 7 Free Solid"
            font.pixelSize: 16
            color: "white"
        }

        Text {
            id: valueLabel
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            font.pixelSize: 14
            color: "white"
            visible: text.length > 0
        }
    }

    // TOP BAR
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            readonly property int barHeight: 38
            readonly property int cornerRadius: 19
            readonly property int shadowDepth: 12
            readonly property int activeWorkspace: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 0

            WlrLayershell.layer: WlrLayer.Top

            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: barHeight + cornerRadius + shadowDepth
            exclusiveZone: barHeight
            color: "transparent"
            mask: Region { item: barContent }

            Canvas {
                anchors.fill: parent

                function fillBar(context, bottom, color) {
                    const r = bar.cornerRadius;
                    context.beginPath();
                    context.moveTo(0, 0);
                    context.lineTo(width, 0);
                    context.lineTo(width, bottom + r);
                    context.arc(width - r, bottom + r, r, 0, -Math.PI / 2, true);
                    context.lineTo(r, bottom);
                    context.arc(r, bottom + r, r, -Math.PI / 2, -Math.PI, true);
                    context.closePath();
                    context.fillStyle = color;
                    context.fill();
                }

                onPaint: {
                    const context = getContext("2d");
                    context.clearRect(0, 0, width, height);
                    for (let offset = bar.shadowDepth; offset > 0; --offset) {
                        const opacity = (2 * (bar.shadowDepth - offset) + 1)
                            * 0.3 / (bar.shadowDepth * bar.shadowDepth);
                        fillBar(context, bar.barHeight + offset, Qt.rgba(0, 0, 0, opacity));
                    }
                    fillBar(context, bar.barHeight, "black");
                }
            }

            Item {
                id: barContent
                width: parent.width
                height: bar.barHeight

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Repeater {
                        model: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

                        Text {
                            required property string modelData
                            required property int index
                            text: modelData
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: index + 1 === bar.activeWorkspace ? "#e60000" : "white"
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 16

                    StatusItem {
                        visible: root.wifiDevice !== null
                        icon: "\uf1eb"
                        label: root.wifiNetwork?.name || (Networking.wifiEnabled ? "Disconnected" : "Off")
                    }

                    StatusItem {
                        visible: root.audio !== null
                        icon: root.audio?.muted ? "\uf6a9" : "\uf028"
                        label: Math.round((root.audio?.volume ?? 0) * 100) + "%"
                    }

                    StatusItem {
                        visible: root.battery.ready && root.battery.isPresent
                        icon: "\uf240"
                        label: Math.round(root.battery.percentage * 100) + "%"
                    }

                    StatusItem {
                        icon: "\uf017"
                        label: clockHover.hovered ? clock.utcLabel : clock.localLabel

                        HoverHandler { id: clockHover }
                    }
                }
            }
        }
    }

    // LEFT BAR
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            WlrLayershell.layer: WlrLayer.Top

            // Position the bar at the top
            anchors {
                left: true
                top: true
                bottom: true
            }
            implicitWidth: 10
            color: "black"
        }
    }

    // RIGHT BAR
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            WlrLayershell.layer: WlrLayer.Top

            // Position the bar at the top
            anchors {
                right: true
                top: true
                bottom: true
            }
            implicitWidth: 10
            color: "black"
        }
    }

    // BOTTOM BAR
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            WlrLayershell.layer: WlrLayer.Top

            anchors {
                right: true
                left: true
                bottom: true
            }
            implicitHeight: 10
            color: "black"
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: backgroundContainer
            required property var modelData
            screen: modelData

            WlrLayershell.layer: WlrLayer.Background

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Outer frame
            Rectangle {
                anchors.fill: parent
                color: "black"
                z: -1
            }

            Item {
                id: imageContainer
                anchors.fill: parent
                layer.enabled: true

                Image {
                    id: contentSource
                    anchors.fill: parent
                    source: "grand_teton.jpg"
                    visible: false
                }

                MultiEffect {
                    id: effect
                    anchors.fill: parent
                    source: contentSource

                    maskEnabled: true
                    maskSource: ShaderEffectSource {
                        sourceItem: Rectangle {
                            width: imageContainer.width
                            height: imageContainer.height
                            radius: 15
                        }
                    }
                }

                Item {
                    anchors.fill: parent
                    clip: true

                    MultiEffect {
                        anchors.fill: shadowSource
                        source: shadowSource
                        shadowEnabled: true
                        shadowColor: "black"
                        shadowBlur: 1.0
                    }

                    Rectangle {
                        id: shadowSource
                        anchors.fill: parent
                        anchors.margins: -50
                        color: "transparent"
                        border.color: "black"
                        border.width: 50
                        radius: 60
                        visible: false
                    }
                }
            }
        }
    }
}
