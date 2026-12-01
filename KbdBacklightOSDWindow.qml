import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets

DOSD {
    id: root

    property int brightnessLevel: 0
    property int maxBrightness: 2
    property string iconStyle: "keyboard"
    property int customHideInterval: 2000

    readonly property bool useVertical: isVerticalLayout

    readonly property string statusIcon: {
        if (root.brightnessLevel <= 0) return "keyboard_off";
        let pct = root.brightnessLevel / Math.max(1, root.maxBrightness);
        if (pct < 0.5) return "keyboard";
        if (pct < 1.0) return "keyboard_alt";
        return "keyboard_full";
    }

    osdWidth: useVertical ? (40 + Theme.spacingS * 2) : Math.min(260, screenWidth - Theme.spacingM * 2)
    osdHeight: useVertical ? Math.min(260, screenHeight - Theme.spacingM * 2) : (40 + Theme.spacingS * 2)
    autoHideInterval: customHideInterval
    enableMouseInteraction: true

    content: Loader {
        anchors.fill: parent
        sourceComponent: useVertical ? verticalContent : horizontalContent
    }

    Component {
        id: horizontalContent

        Item {
            property int gap: Theme.spacingS

            anchors.centerIn: parent
            width: parent.width - Theme.spacingS * 2
            height: 40

            Rectangle {
                width: Theme.iconSize
                height: Theme.iconSize
                radius: Theme.iconSize / 2
                color: "transparent"
                x: parent.gap
                anchors.verticalCenter: parent.verticalCenter

                DIcon {
                    anchors.centerIn: parent
                    name: root.statusIcon
                    size: Theme.iconSize
                    color: root.brightnessLevel > 0 ? Theme.primary : Theme.surfaceVariantText
                }
            }

            DSlider {
                id: levelSlider

                width: parent.width - Theme.iconSize - parent.gap * 3
                height: 40
                x: parent.gap * 2 + Theme.iconSize
                anchors.verticalCenter: parent.verticalCenter
                minimum: 0
                maximum: root.maxBrightness > 0 ? root.maxBrightness : 1
                value: root.brightnessLevel
                showValue: true
                unit: ""
                enabled: true

                onSliderValueChanged: function(val) {
                    if (val !== root.brightnessLevel) {
                        root.setBrightnessRequested(Math.round(val));
                    }
                }
            }
        }
    }

    Component {
        id: verticalContent

        Item {
            property int gap: Theme.spacingS

            anchors.centerIn: parent
            width: 40
            height: parent.height - Theme.spacingS * 2

            Rectangle {
                width: Theme.iconSize
                height: Theme.iconSize
                radius: Theme.iconSize / 2
                color: "transparent"
                y: parent.gap
                anchors.horizontalCenter: parent.horizontalCenter

                DIcon {
                    anchors.centerIn: parent
                    name: root.statusIcon
                    size: Theme.iconSize
                    color: root.brightnessLevel > 0 ? Theme.primary : Theme.surfaceVariantText
                }
            }

            Rectangle {
                width: 12
                height: parent.height - Theme.iconSize - parent.gap * 3
                radius: 6
                color: Theme.surfaceContainerHigh
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.gap * 2 + Theme.iconSize

                Rectangle {
                    width: parent.width
                    height: parent.height * (root.brightnessLevel / Math.max(1, root.maxBrightness))
                    radius: 6
                    color: Theme.primary
                    anchors.bottom: parent.bottom
                }
            }
        }
    }

    signal setBrightnessRequested(int val)
}
