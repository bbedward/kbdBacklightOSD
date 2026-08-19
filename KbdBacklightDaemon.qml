import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // Configurable plugin settings
    property bool enableOSD: (pluginData && pluginData.enableOSD !== undefined) ? pluginData.enableOSD : true
    property int osdDuration: (pluginData && pluginData.osdDuration) ? pluginData.osdDuration : 2000
    property string iconStyle: (pluginData && pluginData.iconStyle) ? pluginData.iconStyle : "keyboard"

    // Brightness state
    property int currentBrightness: 0
    property int maxBrightness: 2
    property bool _isInitialCheck: true

    // Instantiator creating OSD windows for all connected screens
    Instantiator {
        id: osdInstantiator
        model: Quickshell.screens

        delegate: KbdBacklightOSDWindow {
            modelData: modelData
            brightnessLevel: root.currentBrightness
            maxBrightness: root.maxBrightness
            iconStyle: root.iconStyle
            customHideInterval: root.osdDuration

            onSetBrightnessRequested: function(val) {
                root.setBrightness(val);
            }
        }
    }

    function showAllOSDs() {
        if (!root.enableOSD || SessionData.suppressOSD) return;
        for (let i = 0; i < osdInstantiator.count; i++) {
            let item = osdInstantiator.objectAt(i);
            if (item && typeof item.show === "function") {
                item.show();
            }
        }
    }

    // Process fetching current brightness via UPower D-Bus
    Process {
        id: getBrightnessProcess
        command: ["busctl", "call", "org.freedesktop.UPower", "/org/freedesktop/UPower/KbdBacklight", "org.freedesktop.UPower.KbdBacklight", "GetBrightness"]
        running: false
        stdout: SplitParser {
            onRead: function(data) {
                let trimmed = data.trim();
                let parts = trimmed.split(" ");
                if (parts.length >= 2) {
                    let val = parseInt(parts[1], 10);
                    if (!isNaN(val)) {
                        if (!root._isInitialCheck && val !== root.currentBrightness) {
                            root.currentBrightness = val;
                            root.showAllOSDs();
                        } else {
                            root.currentBrightness = val;
                        }
                    }
                }
            }
        }
    }

    // Process fetching max brightness via UPower D-Bus
    Process {
        id: getMaxBrightnessProcess
        command: ["busctl", "call", "org.freedesktop.UPower", "/org/freedesktop/UPower/KbdBacklight", "org.freedesktop.UPower.KbdBacklight", "GetMaxBrightness"]
        running: false
        stdout: SplitParser {
            onRead: function(data) {
                let trimmed = data.trim();
                let parts = trimmed.split(" ");
                if (parts.length >= 2) {
                    let val = parseInt(parts[1], 10);
                    if (!isNaN(val) && val > 0) {
                        root.maxBrightness = val;
                    }
                }
            }
        }
    }

    // Process setting brightness via UPower D-Bus
    Process {
        id: setBrightnessProcess
        running: false
    }

    function fetchBrightness() {
        getBrightnessProcess.running = false;
        getBrightnessProcess.running = true;
    }

    function fetchMaxBrightness() {
        getMaxBrightnessProcess.running = false;
        getMaxBrightnessProcess.running = true;
    }

    function setBrightness(val) {
        let maxVal = Math.max(1, root.maxBrightness);
        let targetVal = Math.max(0, Math.min(maxVal, val));
        root.currentBrightness = targetVal;

        setBrightnessProcess.running = false;
        setBrightnessProcess.command = ["busctl", "call", "org.freedesktop.UPower", "/org/freedesktop/UPower/KbdBacklight", "org.freedesktop.UPower.KbdBacklight", "SetBrightness", "i", String(targetVal)];
        setBrightnessProcess.running = true;

        root.showAllOSDs();
    }

    function up() {
        setBrightness(root.currentBrightness + 1);
    }

    function down() {
        setBrightness(root.currentBrightness - 1);
    }

    function toggle() {
        setBrightness(root.currentBrightness > 0 ? 0 : root.maxBrightness);
    }

    // High-Frequency Real-Time Sysfs Stream Watcher (100ms zero-latency event loop)
    Process {
        id: sysfsStreamWatcher
        command: [
            "bash", "-c",
            "path=$(ls /sys/class/leds/*kbd_backlight*/brightness /sys/class/leds/*keyboard*/brightness 2>/dev/null | head -n1); " +
            "if [ -n \"$path\" ]; then " +
            "  while true; do cat \"$path\" 2>/dev/null; sleep 0.1; done; " +
            "fi"
        ]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                let trimmed = line.trim();
                let val = parseInt(trimmed, 10);
                if (!isNaN(val)) {
                    if (!root._isInitialCheck && val !== root.currentBrightness) {
                        root.currentBrightness = val;
                        root.showAllOSDs();
                    } else if (root._isInitialCheck) {
                        root.currentBrightness = val;
                        root._isInitialCheck = false;
                    }
                }
            }
        }
    }

    // D-Bus Signal Monitor for external Fn-key brightness changes
    Process {
        id: dbusMonitorProcess
        command: ["dbus-monitor", "type='signal',interface='org.freedesktop.UPower.KbdBacklight'"]
        running: true
        stdout: SplitParser {
            onRead: function(data) {
                if (data.includes("BrightnessChanged")) {
                    root.fetchBrightness();
                    root.showAllOSDs();
                }
            }
        }
    }

    // IPC Command Handler (`dms ipc call kbdBacklight <command>`)
    IpcHandler {
        target: "kbdBacklight"

        function get(): string {
            root.fetchBrightness();
            return JSON.stringify({
                brightness: root.currentBrightness,
                maxBrightness: root.maxBrightness,
                percentage: Math.round((root.currentBrightness / Math.max(1, root.maxBrightness)) * 100)
            });
        }

        function set(level: string): string {
            let val = parseInt(level, 10);
            if (isNaN(val)) return "invalid level";
            root.setBrightness(val);
            return "set brightness to " + val;
        }

        function up(): string {
            root.up();
            return "brightness increased to " + root.currentBrightness;
        }

        function down(): string {
            root.down();
            return "brightness decreased to " + root.currentBrightness;
        }

        function toggle(): string {
            root.toggle();
            return "brightness toggled to " + root.currentBrightness;
        }

        function showOSD(): string {
            root.showAllOSDs();
            return "osd triggered";
        }
    }

    Component.onCompleted: {
        fetchMaxBrightness();
        fetchBrightness();
    }
}
