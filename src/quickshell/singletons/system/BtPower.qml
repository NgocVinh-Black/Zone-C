pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// Bat/tat Bluetooth tu MOI noi (bar, panel, OSD, cai dat, che do may bay).
// Khi bat: go khoa rfkill truoc (blueman / script co the soft-block card), roi moi bat
// adapter. Neu chi dat adapter.enabled = true luc card dang bi block thi nhin nhu da bat
// nhung khong ket noi duoc thiet bi nao.
Singleton {
    id: root

    function set(on) {
        if (!on) {
            if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = false;
            return;
        }
        unblock.running = false;
        unblock.running = true;
    }
    function toggle() {
        set(!(Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled));
    }

    Process {
        id: unblock
        command: ["rfkill", "unblock", "bluetooth"]
        // Card vua duoc go khoa can mot nhip de bluez cap nhat lai trang thai.
        onExited: powerOn.restart()
    }
    Timer {
        id: powerOn
        interval: 300
        onTriggered: {
            if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = true;
            else Quickshell.execDetached(["bluetoothctl", "power", "on"]);
        }
    }
}
