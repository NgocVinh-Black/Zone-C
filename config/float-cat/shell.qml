// Zone-C AI bot: a click-through overlay pinned on every workspace, shown while Claude Code runs.
// A chibi stickman in a suit whose legs always burn with blue hellfire, as sprite sheets in kicker/:
// idle (one still pose that breathes; fidget now and then taps a toe), sleep (dozing), ignite (stomps,
// flames flare) then run1-3 (dash, spin kicks, slide kicks) in random order while working, ask
// (waves at you), bow (skids to a stop and bows like a gentleman) when done. The drawn frames were
// motion-interpolated to 3x; recolor.frag tints the blue to the theme and keeps the flames moving.
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Effects

ShellRoot {
    PanelWindow {
        id: win
        anchors { bottom: true; right: true; top: win.grab; left: win.grab }
        margins { bottom: win.grab ? 0 : win.posBottom; right: win.grab ? 0 : win.posRight }
        implicitWidth: 270
        implicitHeight: 300
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "float-cat"
        // click-through, except while the move key is held
        property Region noInput: Region {}
        mask: grab ? null : noInput

        // ---------- position: dragged while grabbed, remembered across runs ----------
        property bool grab: false
        property real posRight: 24
        property real posBottom: 24
        property real dragX: 0
        property real dragY: 0

        function setGrab(on) {
            if (on === grab) return
            if (on) {
                const sw = win.screen ? win.screen.width : 1920, sh = win.screen ? win.screen.height : 1080
                dragX = sw - posRight - 270
                dragY = sh - posBottom - 300
            }
            grab = on
        }

        FileView {
            id: posFile
            path: Quickshell.env("HOME") + "/.local/state/float-cat/pos.json"
            blockLoading: true
            printErrors: false
            onLoaded: {
                try {
                    const p = JSON.parse(text())
                    if (typeof p.right === "number") win.posRight = p.right
                    if (typeof p.bottom === "number") win.posBottom = p.bottom
                } catch (e) {}
            }
        }
        function savePos() {
            posFile.setText(JSON.stringify({ right: Math.round(posRight), bottom: Math.round(posBottom) }))
        }

        // drag: the window covers the screen while grabbed, so only the box moves (no surface re-layout per step)
        MouseArea {
            anchors.fill: parent
            enabled: win.grab
            hoverEnabled: win.grab
            property real ox: 0
            property real oy: 0
            property bool onBot: false
            cursorShape: pressed && onBot ? Qt.ClosedHandCursor
                       : (containsMouse && mouseX >= stage.x && mouseX <= stage.x + stage.width && mouseY >= stage.y && mouseY <= stage.y + stage.height) ? Qt.OpenHandCursor : Qt.ArrowCursor
            onPressed: mouse => {
                onBot = mouse.x >= stage.x && mouse.x <= stage.x + stage.width && mouse.y >= stage.y && mouse.y <= stage.y + stage.height
                if (!onBot) { win.setGrab(false); return }   // click elsewhere: cancel
                ox = mouse.x - stage.x; oy = mouse.y - stage.y
                grabSafety.stop(); grabbedAnim.restart()
            }
            onPositionChanged: mouse => {
                if (!pressed || !onBot) return
                win.dragX = Math.max(0, Math.min(mouse.x - ox, width - stage.width))
                win.dragY = Math.max(0, Math.min(mouse.y - oy, height - stage.height))
            }
            onReleased: {
                if (!onBot) return
                win.posRight = width - win.dragX - stage.width
                win.posBottom = height - win.dragY - stage.height
                win.savePos()
                win.setGrab(false)
            }
        }

        // move mode ends by itself if the bot is never picked up
        Timer {
            id: grabSafety
            interval: 8000
            running: win.grab
            onTriggered: win.setGrab(false)
        }

        // ---------- theme: the Frost palette of zone-c (frost/Fz.qml), dark or light, with the chosen accent ----------
        property bool light: false
        property bool en: false
        property string accentHex: ""
        readonly property color cGlow: light ? "#7fdcef" : "#8fe3f2"
        // the bot's flames, tie and rim light take this colour: the chosen accent, else the Frost glow
        readonly property color cFlame: light ? "#2f5d72" : (accentHex || "#9fd3e0")
        readonly property color cGreen: light ? "#8fd6ad" : "#a6dcbc"
        readonly property color cYellow: light ? "#f0d98c" : "#ecdcaa"
        readonly property color cText: light ? "#1f2d35" : "#edf3f6"
        readonly property color cBubble: light ? "#f4f8fa" : "#232d32"
        readonly property color cShadow: light ? Qt.rgba(31 / 255, 45 / 255, 53 / 255, 0.25) : Qt.rgba(0, 0, 0, 0.5)

        function readTheme() {
            let s = {}, c = {}
            try { s = JSON.parse(settingsFile.text()) } catch (e) {}
            try { c = JSON.parse(colorsFile.text()) } catch (e) {}
            const t = s.theme || {}, base = String((c.colors || c).base || "")
            // light only when the applied palette really is light (presets without one stay dark)
            const lum = /^#[0-9a-fA-F]{6}$/.test(base) ? (parseInt(base.slice(1, 3), 16) * 0.3 + parseInt(base.slice(3, 5), 16) * 0.59 + parseInt(base.slice(5, 7), 16) * 0.11) / 255 : 0
            light = t.mode === "light" && lum > 0.5
            accentHex = typeof t.accent === "string" && /^#[0-9a-fA-F]{6}$/.test(t.accent) ? t.accent : ""
            en = ((s.general || {}).language || "vi") !== "vi"
        }
        FileView {
            id: settingsFile
            path: Quickshell.env("HOME") + "/.config/zone-c/settings.json"
            watchChanges: true; printErrors: false
            onFileChanged: reload()
            onLoaded: win.readTheme()
        }
        FileView {
            id: colorsFile
            path: Quickshell.env("HOME") + "/.local/state/zone-c/qs_colors.json"
            watchChanges: true; printErrors: false
            onFileChanged: reload()
            onLoaded: win.readTheme()
        }

        // ---------- shared state ----------
        property string mode: "idle"   // idle | thinking | done | ask  (set by Claude Code hooks)
        property bool sleepy: false    // idle for a long while
        property real hop: 0           // picked up: a little jump, 0..1
        property bool doneShown: false // the done move has played once
        property bool ignited: false   // the stomp that starts a working stretch has played
        property bool fidget: false    // idle: now and then taps a toe and tosses his fringe
        property string runAnim: "run1" // the kick routine playing while working
        // which sprite sheet plays
        readonly property string anim: mode === "thinking" && !sleepy ? (ignited ? runAnim : "ignite")
                                     : mode === "ask" ? "ask"
                                     : mode === "done" && !doneShown ? "bow"
                                     : sleepy ? "sleep" : fidget ? "fidget" : "idle"

        // `qs ipc -p <this file> call cat state thinking|done|ask|idle`
        IpcHandler {
            target: "cat"
            function state(s: string): void { win.setMode(s) }
            function grab(on: string): void {
                win.setGrab(on === "toggle" ? !win.grab : on === "on")
            }
        }

        function setMode(s) {
            if (s === mode && s !== "done") return
            mode = s
            sleepy = false
            fidget = false
            dozeTimer.restart()
            doneShown = false
            if (s === "thinking") ignited = false
            if (s === "done") doneTimer.restart()
        }
        // another kick routine, never the same one twice in a row
        function nextRun() {
            const all = ["run1", "run2", "run3"].filter(r => r !== runAnim)
            runAnim = all[Math.floor(Math.random() * all.length)]
        }
        Timer { id: doneTimer; interval: 6000; onTriggered: if (win.mode === "done") win.mode = "idle" }
        Timer {
            id: fidgetTimer
            interval: 9000 + Math.random() * 9000
            running: win.anim === "idle"
            onTriggered: { win.fidget = true; interval = 9000 + Math.random() * 9000 }
        }
        // nods off after a minute and a half with nothing to do
        Timer { id: dozeTimer; interval: 90000; running: win.mode === "idle"; onTriggered: win.sleepy = true }

        // ---------- everything visible, in one 270x300 box: moves inside the full-screen window while dragged ----------
        Item {
            id: stage
            width: 270; height: 300
            x: win.grab ? win.dragX : 0
            y: win.grab ? win.dragY : 0

            // ground shadow
            Rectangle {
                width: 84 - 30 * win.hop
                height: 9
                radius: height / 2
                x: bot.x + bot.width / 2 - width / 2
                y: 284
                color: win.cShadow
                opacity: 0.7 - 0.3 * win.hop
            }

            // ---------- the bot: one sprite sheet per state, 8 frames a row, 320 px frames ----------
            // once: plays through and hands over (ignite -> kicks, kicks -> other kicks, bow -> idle)
            Item {
                id: bot
                width: 190; height: 190
                x: 85
                y: 113 - 40 * win.hop
                // recolour the sheets' blue to the theme (recolor.frag)
                layer.enabled: true
                layer.smooth: true
                layer.effect: ShaderEffect {
                    property color target: win.cFlame
                    property real time: 0
                    property real flicker: 1
                    fragmentShader: Qt.resolvedUrl("recolor.frag.qsb")
                    // the flames burn on between sprite frames
                    NumberAnimation on time { from: 0; to: 600; duration: 600000; loops: Animation.Infinite }
                }

                // breathing in the calm states: a slow rise and fall from the feet, a slight sway
                property real breath: 0
                readonly property bool calm: win.anim === "idle" || win.anim === "fidget" || win.anim === "sleep" || win.anim === "ask"
                NumberAnimation on breath {
                    from: 0; to: Math.PI * 2; loops: Animation.Infinite
                    duration: win.anim === "sleep" ? 4600 : 3200
                }
                transform: [
                    Scale {
                        origin.x: bot.width / 2; origin.y: bot.height * 0.95
                        yScale: 1 + (bot.calm ? (win.anim === "sleep" ? 0.018 : 0.012) * Math.sin(bot.breath) : 0)
                        xScale: 1 - (bot.calm ? 0.004 * Math.sin(bot.breath) : 0)
                    },
                    Rotation {
                        origin.x: bot.width / 2; origin.y: bot.height * 0.95
                        angle: win.anim === "idle" ? 0.7 * Math.sin(bot.breath * 0.5) : 0
                    }
                ]

                Repeater {
                    model: [
                        { name: "idle",   frames: 1,  fps: 1,  loops: 0 },
                        { name: "fidget", frames: 21, fps: 12, loops: 1 },
                        { name: "sleep",  frames: 24, fps: 7,  loops: 0 },
                        { name: "ignite", frames: 16, fps: 16, loops: 1 },
                        { name: "run1",   frames: 21, fps: 20, loops: 3 },
                        { name: "run2",   frames: 24, fps: 18, loops: 2 },
                        { name: "run3",   frames: 24, fps: 18, loops: 2 },
                        { name: "bow",    frames: 34, fps: 15, loops: 1 },
                        { name: "ask",    frames: 24, fps: 14, loops: 0 }
                    ]
                    delegate: AnimatedSprite {
                        id: sprite
                        required property var modelData
                        anchors.fill: parent
                        source: Qt.resolvedUrl("kicker/" + modelData.name + ".png")
                        frameWidth: 320; frameHeight: 320
                        frameCount: modelData.frames
                        frameRate: modelData.fps
                        loops: modelData.loops || AnimatedSprite.Infinite
                        finishBehavior: AnimatedSprite.FinishAtFinalFrame
                        // the sheets are motion-interpolated (3 frames per drawn one); blend the rest
                        interpolate: true
                        smooth: true
                        visible: win.anim === modelData.name
                        running: visible
                        onVisibleChanged: if (visible) { currentFrame = 0; restart() }
                        onFinished: {
                            if (modelData.name === "ignite") win.ignited = true
                            else if (modelData.name === "bow") win.doneShown = true
                            else if (modelData.name === "fidget") win.fidget = false
                            else if (modelData.name.startsWith("run")) win.nextRun()
                        }
                    }
                }
            }

            // speech bubble: a check mark drawn in when done, "Cần bạn nè!" when Claude waits on you
            Item {
                id: speech
                x: 6; y: 82
                width: 140; height: 64
                transformOrigin: Item.BottomRight
                property bool on: win.mode === "done" || win.mode === "ask"
                property bool isDone: win.mode === "done"
                opacity: on ? 1 : 0
                scale: on ? 1 : 0.4
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutBack } }
                visible: opacity > 0

                RectangularShadow {
                    anchors.fill: bubbleBox
                    radius: 2; blur: 12; offset.y: 4
                    color: win.cShadow
                }
                // a slanted, sharp-cornered box with a tail dropping toward the bot
                Canvas {
                    id: bubbleShape
                    x: bubbleBox.x - 10; y: bubbleBox.y; width: bubbleBox.width + 20; height: bubbleBox.height + 16
                    onWidthChanged: requestPaint()
                    Connections { target: win; function onCBubbleChanged() { bubbleShape.requestPaint() } }
                    onPaint: {
                        const c = getContext("2d"); c.reset()
                        const w = width, h = bubbleBox.height, sk = 10
                        c.beginPath()
                        c.moveTo(sk + 0.5, 0.5); c.lineTo(w - 0.5, 0.5); c.lineTo(w - sk - 0.5, h)
                        c.lineTo(w - 22, h); c.lineTo(w - 20, h + 14); c.lineTo(w - 36, h)
                        c.lineTo(0.5, h); c.closePath()
                        c.fillStyle = win.cBubble; c.fill()
                        c.strokeStyle = win.cRim; c.lineWidth = 1; c.stroke()
                    }
                }
                Rectangle {
                    id: bubbleBox
                    width: speech.isDone ? 64 : Math.max(96, label.implicitWidth + 32)
                    x: speech.width - width
                    height: 42; radius: 0
                    color: "transparent"
                    Behavior on width { NumberAnimation { duration: 200 } }

                    Text {
                        id: label
                        anchors.centerIn: parent
                        visible: !speech.isDone
                        text: win.en ? "Need you!" : "Cần bạn nè!"
                        color: win.cText
                        font.family: "Geist"; font.pixelSize: 15; font.weight: Font.DemiBold
                    }

                    // check mark, drawn stroke by stroke
                    Canvas {
                        id: check
                        anchors.centerIn: parent
                        width: 30; height: 24
                        visible: speech.isDone
                        property real p: 0
                        onPChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d"); c.reset()
                            const l1 = Math.hypot(7, 7), l2 = Math.hypot(14, 15), total = (l1 + l2) * p
                            c.lineCap = "round"; c.lineJoin = "round"
                            c.strokeStyle = win.cGreen; c.lineWidth = 4
                            c.beginPath(); c.moveTo(5, 12)
                            if (total <= l1) c.lineTo(5 + 7 * total / l1, 12 + 7 * total / l1)
                            else { const t = (total - l1) / l2; c.lineTo(12, 19); c.lineTo(12 + 14 * t, 19 - 15 * t) }
                            c.stroke()
                        }
                        SequentialAnimation {
                            running: speech.isDone
                            PropertyAction { target: check; property: "p"; value: 0 }
                            PauseAnimation { duration: 180 }
                            NumberAnimation { target: check; property: "p"; to: 1; duration: 380; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }

            // shows the bot can be moved
            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 24
                color: Qt.rgba(win.cGlow.r, win.cGlow.g, win.cGlow.b, 0.08)
                border.color: Qt.rgba(win.cGlow.r, win.cGlow.g, win.cGlow.b, 0.6); border.width: 2
                opacity: win.grab ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }

        // picked up: a startled little hop
        SequentialAnimation {
            id: grabbedAnim
            NumberAnimation { target: win; property: "hop"; to: 0.35; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: win; property: "hop"; to: 0; duration: 300; easing.type: Easing.OutBounce }
        }
    }
}
