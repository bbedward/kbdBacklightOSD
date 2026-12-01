import QtQuick
import Quickshell

import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginSettings {
    id: root
    pluginId: "kbdBacklightOSD"

    // -------------------------------------------------------------------------
    // REUSABLE SECTION CONTAINER
    // -------------------------------------------------------------------------
    component SectionContainer: Rectangle {
        width: parent.width
        height: sectionContent.implicitHeight + Theme.spacingM * 2
        color: Theme.surfaceContainer
        radius: Theme.cornerRadius
        border.color: Theme.outline
        border.width: 1
        opacity: 0.8

        default property alias content: sectionContent.data

        Column {
            id: sectionContent
            anchors.fill: parent
            anchors.margins: Theme.spacingM
            spacing: Theme.spacingM
        }
    }

    // -------------------------------------------------------------------------
    // REUSABLE SETTINGS SLIDER
    // -------------------------------------------------------------------------
    component SettingsSlider: Column {
        id: sliderSection
        width: parent.width
        spacing: Theme.spacingXS

        property string iconName: ""
        property string title: ""
        property string description: ""
        property string settingKey: ""
        property int defaultValue: 0
        property int minimumValue: 0
        property int maximumValue: 100
        property string unit: "%"

        Row {
            width: parent.width
            spacing: Theme.spacingM
            DIcon {
                name: sliderSection.iconName
                size: 22
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.8
            }
            Column {
                width: Math.max(0, parent.width - 54 - Theme.spacingM * 2)
                StyledText {
                    text: sliderSection.title
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                }
                StyledText {
                    text: sliderSection.description
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    width: parent.width
                    wrapMode: Text.WordWrap
                }
            }
            Rectangle {
                id: resetBtn
                width: 32; height: 32
                radius: Theme.cornerRadius
                anchors.verticalCenter: parent.verticalCenter
                color: resetMa.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.1) : Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.04)
                border.color: resetMa.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.4) : Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.15)
                border.width: 1
                opacity: (slider.value !== sliderSection.defaultValue) ? (resetMa.containsMouse ? 1.0 : 0.9) : 0.0
                visible: opacity > 0

                DIcon {
                    name: "restart_alt"
                    size: 18
                    anchors.centerIn: parent
                    color: resetMa.containsMouse ? Theme.primary : Theme.surfaceVariantText
                }

                MouseArea {
                    id: resetMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.saveValue(sliderSection.settingKey, sliderSection.defaultValue);
                        slider.value = sliderSection.defaultValue;
                    }
                }
            }
        }

        DSlider {
            id: slider
            property string settingKey: sliderSection.settingKey
            width: parent.width
            minimum: sliderSection.minimumValue
            maximum: sliderSection.maximumValue
            unit: sliderSection.unit
            value: root.loadValue(settingKey, sliderSection.defaultValue)
            onSliderValueChanged: newValue => {
                value = newValue;
                root.saveValue(settingKey, newValue);
            }
        }
    }

    // -------------------------------------------------------------------------
    // REUSABLE SETTINGS TOGGLE
    // -------------------------------------------------------------------------
    component SettingsToggle: Column {
        id: toggleSection
        width: parent.width
        spacing: Theme.spacingXS

        property string iconName: ""
        property string title: ""
        property string description: ""
        property string settingKey: ""
        property bool defaultValue: true

        Row {
            width: parent.width
            spacing: Theme.spacingM

            DIcon {
                name: toggleSection.iconName
                size: 22
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.8
            }

            Column {
                width: Math.max(0, parent.width - 22 - Theme.spacingM - 60)
                StyledText {
                    text: toggleSection.title
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                }
                StyledText {
                    text: toggleSection.description
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    width: parent.width
                    wrapMode: Text.WordWrap
                }
            }

            Item {
                width: 52
                height: 24
                anchors.verticalCenter: parent.verticalCenter
                DToggle {
                    id: toggle
                    anchors.centerIn: parent
                    checked: root.loadValue(toggleSection.settingKey, toggleSection.defaultValue)
                    onToggled: function (c) {
                        root.saveValue(toggleSection.settingKey, c);
                    }
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // SETTINGS UI CONTAINERS
    // -------------------------------------------------------------------------
    Column {
        id: rootWrapper
        width: parent.width
        spacing: Theme.spacingM

        // OSD Enable Toggle
        SectionContainer {
            SettingsToggle {
                iconName: "keyboard"
                title: I18n.tr("Keyboard Backlight OSD")
                description: I18n.tr("Show On-Screen Display popup when keyboard brightness is changed.")
                settingKey: "enableOSD"
                defaultValue: true
            }
        }

        // OSD Display Duration & Real-time Stream Watcher
        SectionContainer {
            SettingsSlider {
                iconName: "timer"
                title: I18n.tr("OSD Display Duration")
                description: I18n.tr("Duration in milliseconds before auto-hiding OSD popup.")
                settingKey: "osdDuration"
                defaultValue: 2000
                minimumValue: 1000
                maximumValue: 5000
                unit: "ms"
            }

            SettingsToggle {
                iconName: "bolt"
                title: I18n.tr("Real-time Sysfs Stream Watcher")
                description: I18n.tr("Stream hardware ACPI Fn-key events with 100ms zero-lag watcher.")
                settingKey: "enableLiveWatcher"
                defaultValue: true
            }
        }
    }
}
