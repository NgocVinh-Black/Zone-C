import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../"

// Cap mat "song" cua logo ZC tren hinh nen co logo ghep san ("<ten>.logo.json" canh anh).
// Mat goc trong anh duoc che bang mau mat (zc-eyes-cover.png), roi ve lai mat (zc-eyes.png) de cu dong:
//   chop mat / chop 2 lan, liec ngang - doc - cheo, quet trai phai, nheo 2 mat, trung mat sang len.
// Tiet kiem: cua so fullscreen che hinh nen -> dung het; nhip tho (ve lai lien tuc) chi chay khi workspace trong.
// Toa do vung mat tinh theo anh logo (zc-logo-3d.png 1626x794); ghi de duoc bang khoa "eyes" trong logo.json.
Item {
    id: root

    required property Item img          // Image hinh nen dang hien (imgA / imgB)
    property string wallPath: ""        // duong dan hinh nen (khong phai video)
    property bool active: true
    property var shellScreen: null      // ShellScreen cua cua so hinh nen (de biet workspace dang hien)

    // ---------- bi che hay khong ----------
    readonly property var mon: shellScreen ? Hyprland.monitorFor(shellScreen) : null
    readonly property var ws: mon ? mon.activeWorkspace : null
    readonly property bool covered: ws !== null && ws.hasFullscreen
    readonly property bool wsEmpty: ws === null || !ws.toplevels || !ws.toplevels.values || ws.toplevels.values.length === 0
    readonly property bool live: ok && !covered

    property var logo: null
    FileView {
        path: root.wallPath ? root.wallPath.replace(/\.[^./]+$/, "") + ".logo.json" : ""
        printErrors: false
        onLoaded: { try { root.logo = JSON.parse(text()); } catch (e) { root.logo = null; } }
        onLoadFailed: root.logo = null
        onPathChanged: root.logo = null
    }

    readonly property var eyes: (logo && logo.eyes) ? logo.eyes : {
        x: 1085, y: 355, w: 260, h: 110, logoW: 1626, logoH: 794,
        // vung tung mat trong khung 260x110 (x, w, tam y)
        lx: 0, lw: 130, lcy: 60, rx: 130, rw: 130, rcy: 54
    }
    readonly property string assetDir: Caching.zoneCDir ? "file://" + Caching.zoneCDir + "/assets/" : ""
    readonly property bool ok: active && logo !== null && !!logo.imageWidth && img && img.width > 0
        && img.status === Image.Ready && assetDir !== ""

    // khung mat tren man hinh (img ve Stretch nen x/y/width/height da dung ty le anh)
    readonly property real sx: ok ? img.width / logo.imageWidth : 0
    readonly property real logoPxW: ok ? logo.w * logo.imageWidth * sx : 0
    readonly property real logoPxH: logoPxW * (logo && logo.logoAspect ? logo.logoAspect : eyes.logoH / eyes.logoW)
    readonly property real k: logoPxW / eyes.logoW            // px man hinh / px anh logo
    readonly property real logoX: ok ? img.x + logo.cx * img.width - logoPxW / 2 : 0
    readonly property real logoY: ok ? img.y + logo.cy * img.height - logoPxH / 2 : 0

    visible: ok

    // ---------- trang thai bieu cam (don vi: px anh logo) ----------
    property real dx: 0             // liec ngang
    property real dy: 0             // liec doc
    property real lSquint: 1.0      // 1 = mo binh thuong, < 1 = nheo
    property real rSquint: 1.0
    property real blink: 1.0        // 1 = mo, ~0 = nham
    property real glare: 0.0        // 0..1 sang them khi trung mat
    property real breath: 0.0       // nhip tho cho anh sang

    SequentialAnimation on breath {
        running: root.live && root.wsEmpty
        loops: Animation.Infinite
        NumberAnimation { from: 0.0; to: 1.0; duration: 2600; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.0; to: 0.0; duration: 2600; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 1200 }
    }

    Item {
        id: box
        x: root.logoX + root.eyes.x * root.k
        y: root.logoY + root.eyes.y * root.k
        width: root.eyes.w * root.k
        height: root.eyes.h * root.k

        // che mat goc trong anh nen
        Image {
            anchors.fill: parent
            source: root.ok ? root.assetDir + "zc-eyes-cover.png" : ""
            smooth: true
        }

        Repeater {
            model: [
                { ex: root.eyes.lx, ew: root.eyes.lw, cy: root.eyes.lcy, left: true },
                { ex: root.eyes.rx, ew: root.eyes.rw, cy: root.eyes.rcy, left: false }
            ]
            delegate: Item {
                id: eye
                required property var modelData
                readonly property real u: root.k
                readonly property real open: (modelData.left ? root.lSquint : root.rSquint) * root.blink
                x: modelData.ex * u
                width: modelData.ew * u
                height: box.height
                clip: false

                Item {
                    id: eyeArt
                    // chi lay nua anh cua mat nay
                    x: root.dx * eye.u
                    y: root.dy * eye.u
                    width: eye.width
                    height: eye.height
                    clip: true
                    transform: Scale {
                        origin.x: eyeArt.width / 2
                        // nheo: mi tren ha xuong nhieu hon mi duoi -> trong "gat" hon
                        origin.y: eye.modelData.cy * eye.u + 24 * eye.u
                        yScale: Math.max(0.04, eye.open)
                    }

                    Image {
                        id: eyeImg
                        x: -eye.modelData.ex * eye.u
                        width: box.width
                        height: box.height
                        source: root.ok ? root.assetDir + "zc-eyes.png" : ""
                        smooth: true
                        mipmap: true
                    }
                    // anh sang (nhip tho + trung mat)
                    MultiEffect {
                        x: eyeImg.x; width: eyeImg.width; height: eyeImg.height
                        source: eyeImg
                        autoPaddingEnabled: true
                        colorization: 1.0
                        colorizationColor: root.glare > 0.5 ? "#e6f7ff" : "#bfe9ff"
                        brightness: 0.4 + 0.4 * root.glare
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 24
                        opacity: 0.12 + 0.35 * root.breath + 0.5 * root.glare
                    }
                }
            }
        }
    }

    // ---------- "bo nao": chon bieu cam ngau nhien ----------
    function rnd(a, b) { return a + Math.random() * (b - a); }
    function pick(list) { return list[Math.floor(Math.random() * list.length)]; }

    // look(x, y, giu): liec toi (x, y) roi ve giua
    property var queue: []
    function run(steps) { queue = steps; stepTimer.interval = 1; stepTimer.restart(); }
    function look(x, y, ms) { return { dx: x, dy: y, dur: ms || 230 }; }

    NumberAnimation { id: aDx; target: root; property: "dx"; easing.type: Easing.OutCubic }
    NumberAnimation { id: aDy; target: root; property: "dy"; easing.type: Easing.OutCubic }
    NumberAnimation { id: aL; target: root; property: "lSquint"; easing.type: Easing.OutCubic }
    NumberAnimation { id: aR; target: root; property: "rSquint"; easing.type: Easing.OutCubic }
    NumberAnimation { id: aG; target: root; property: "glare"; easing.type: Easing.OutCubic }
    function anim(a, to, ms) { a.stop(); a.to = to; a.duration = ms; a.start(); }

    SequentialAnimation {
        id: blinkAnim
        NumberAnimation { target: root; property: "blink"; to: 0.04; duration: 80; easing.type: Easing.InQuad }
        PauseAnimation { duration: 45 }
        NumberAnimation { target: root; property: "blink"; to: 1.0; duration: 140; easing.type: Easing.OutQuad }
    }

    // moi buoc: { dx, dy, l, r, g, dur, hold, blink }
    Timer {
        id: stepTimer
        repeat: false
        onTriggered: {
            if (!root.queue.length) { brain.interval = root.rnd(1800, 4200); brain.restart(); return; }
            let s = root.queue[0];
            root.queue = root.queue.slice(1);
            let d = s.dur !== undefined ? s.dur : 230;
            if (s.dx !== undefined) root.anim(aDx, s.dx, d);
            if (s.dy !== undefined) root.anim(aDy, s.dy, d);
            if (s.l !== undefined) root.anim(aL, s.l, d);
            if (s.r !== undefined) root.anim(aR, s.r, d);
            if (s.g !== undefined) root.anim(aG, s.g, d);
            if (s.blink) blinkAnim.restart();
            interval = d + (s.hold || 0);
            restart();
        }
    }

    readonly property var center: ({ dx: 0, dy: 0, l: 1, r: 1, g: 0, dur: 320 })

    Timer {
        id: brain
        running: root.live
        interval: 2000
        onTriggered: {
            const H = 13, V = 7;     // bien do liec (px anh logo)
            let r = Math.random();
            let s;
            if (r < 0.16) {                         // chop mat (doi khi 2 lan)
                s = [{ blink: true, dur: 280 }];
                if (Math.random() < 0.3) s.push({ blink: true, dur: 280 });
            } else if (r < 0.32) {                  // liec sang mot ben
                let sx = root.pick([-1, 1]);
                s = [root.look(sx * H, root.rnd(-2, 3), 200), { hold: root.rnd(700, 1600) },
                     Object.assign({}, root.center, { blink: Math.random() < 0.4 })];
            } else if (r < 0.40) {                  // quet trai -> phai
                let sx = root.pick([-1, 1]);
                s = [root.look(sx * H, 0, 220), { hold: 500 }, root.look(-sx * H, 0, 380), { hold: 550 }, root.center];
            } else if (r < 0.48) {                  // liec len / xuong / cheo
                let sy = root.pick([-1, 1]);
                let sx = root.pick([-1, 0, 1]);
                s = [root.look(sx * H * 0.7, sy * V, 240), { hold: root.rnd(800, 1400) }, root.center];
            } else if (r < 0.66) {                  // nheo 2 mat (gat)
                s = [{ l: 0.35, r: 0.35, dur: 260, hold: root.rnd(1200, 2000) }, root.center];
            } else if (r < 0.84) {                  // nheo 2 mat + liec ngang
                let sx = root.pick([-1, 1]);
                s = [{ l: 0.3, r: 0.3, dx: sx * H * 0.8, dy: 1, dur: 280, hold: root.rnd(1400, 2200) },
                     root.center];
            } else {                                // trung mat: nheo + sang loe
                s = [{ l: 0.45, r: 0.45, g: 1.0, dur: 160, hold: 900 }, { g: 0, dur: 600 }, root.center];
            }
            root.run(s);
        }
    }

    onLiveChanged: if (!live) { queue = []; stepTimer.stop(); }
    onOkChanged: if (!ok) { queue = []; stepTimer.stop(); dx = 0; dy = 0; lSquint = 1; rSquint = 1; blink = 1; glare = 0; }
}
