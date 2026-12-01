pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Nguon trang thai DUY NHAT cho mang day (Ethernet) + VPN / WireGuard.
// Thanh bar, sidebar, popup mang va trang Cai dat deu doc tu day, nen bat/tat o dau
// thi moi noi cung doi cung luc. Wi-Fi / Bluetooth / am thanh da co nguon chung
// san (Quickshell.Networking / Bluetooth / Audio) nen khong o day.
//
// Cap nhat theo su kien: `nmcli monitor` bao moi thay doi cua NetworkManager -> doc lai
// sau 250ms. Timer 15s chi la luoi an toan neu monitor bi chet.
Singleton {
    id: root

    property var eth: []        // [{ dev, state, up, conn }]
    property var vpns: []       // [{ name, type, active, ip }]
    property string vpnBusy: "" // ten VPN dang ket noi (dang cho nmcli up)

    readonly property bool wired: eth.some(e => e.up)
    readonly property var vpnActive: vpns.find(v => v.active) || null

    function refresh() { if (!probe.running) probe.running = true; else again.restart(); }

    function setVpn(name, on) {
        vpnBusy = on ? name : "";
        vpnRun.command = ["nmcli", "connection", on ? "up" : "down", name];
        vpnRun.running = true;
    }
    function toggleVpn() {
        if (vpns.length === 0) return;
        let v = vpnActive || vpns[0];
        setVpn(v.name, !vpnActive);
    }
    // Lenh nmcli tuy y (import VPN, sua DNS...) roi doc lai trang thai.
    function nm(args) {
        nmRun.command = ["nmcli"].concat(args);
        nmRun.running = true;
    }

    Process {
        id: probe
        running: true
        command: ["bash", "-c",
            "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null | awk -F: '$2==\"ethernet\"{print \"E\\t\"$1\"\\t\"$3\"\\t\"$4}';"
            + "nmcli -t -f NAME,TYPE,ACTIVE connection show 2>/dev/null | awk -F: '$2==\"vpn\"||$2==\"wireguard\"{print \"V\\t\"$1\"\\t\"$2\"\\t\"$3}';"
            + "ip -4 -br addr show 2>/dev/null | awk '$1 ~ /^(tun|wg)/{split($3,a,\"/\"); print \"I\\t\"a[1]; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let e = [], v = [], ip = "";
                this.text.split("\n").forEach(l => {
                    let c = l.split("\t");
                    if (c[0] === "E") e.push({ dev: c[1], state: c[2], up: c[2] === "connected", conn: c[3] || "" });
                    else if (c[0] === "V") v.push({ name: c[1], type: c[2], active: c[3] === "yes", ip: "" });
                    else if (c[0] === "I") ip = c[1];
                });
                v.forEach(x => { if (x.active) x.ip = ip; });
                if (JSON.stringify(e) !== JSON.stringify(root.eth)) root.eth = e;
                if (JSON.stringify(v) !== JSON.stringify(root.vpns)) root.vpns = v;
            }
        }
    }
    // gom nhieu su kien lien tiep thanh 1 lan doc
    Timer { id: again; interval: 250; onTriggered: root.refresh() }

    Process {
        id: monitor
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: (_) => again.restart() }
        onExited: monitorRestart.restart()
    }
    Timer { id: monitorRestart; interval: 3000; onTriggered: monitor.running = true }

    Timer { interval: 15000; running: true; repeat: true; onTriggered: root.refresh() }

    Process { id: vpnRun; onExited: { root.vpnBusy = ""; root.refresh(); } }
    Process { id: nmRun; onExited: root.refresh() }
}
