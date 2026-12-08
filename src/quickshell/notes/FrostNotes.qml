import QtQuick
import Quickshell
import Quickshell.Wayland
import "../"
import "../frost"

// Bảng ghi chú kiểu notepad, thả xuống dưới icon ghi chú trên thanh bar (NoteState).
// Cửa sổ trong suốt phủ ngang màn hình dưới bar nhưng chỉ nhận chuột ở vùng bảng (mask), nên thanh
// bar vẫn nhận hover / click bình thường; kích thước bảng kéo được ở các góc/cạnh dưới (NoteState.w/h).
PanelWindow {
    id: win
    readonly property int pad: 40      // chỗ cho bóng đổ

    readonly property real screenW: screen ? screen.width : 2560
    readonly property real screenH: screen ? screen.height : 1440
    readonly property real maxW: screenW - 16
    readonly property real maxH: Math.max(260, screenH - NoteState.anchorY - 24)
    readonly property real panelW: Math.max(380, Math.min(NoteState.w, maxW))
    readonly property real panelH: Math.max(240, Math.min(NoteState.h, maxH))

    SurfaceGuard { name: "notes"; shown: NoteState.pinned; onCloseRequested: NoteState.close() }
    visible: NoteState.open || fade.running
    WlrLayershell.namespace: "qs-notes"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: NoteState.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true }
    margins.top: Math.max(0, NoteState.anchorY + 8 - pad)
    implicitHeight: maxH + pad * 2
    color: "transparent"
    mask: Region { item: panel }

    // ---------- nhắc việc: một sự kiện trong lịch (Agenda) gắn với ghi chú qua noteId ----------
    readonly property var ev: { let _ = Agenda.events; return NoteState.currentId ? (Agenda.events.find(e => e.noteId === NoteState.currentId) || null) : null; }
    function evOf(id) { return Agenda.events.find(e => e.noteId === id) || null; }
    property bool remOpen: false
    property var remDays: []          // 0 = CN … 6 = T7; [] = một lần
    property int remBefore: 0         // phút báo trước (ngoài thông báo đúng giờ)
    readonly property var dayNames: Fz.en ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["CN", "T2", "T3", "T4", "T5", "T6", "T7"]
    function pad2(n) { return String(n).padStart(2, "0"); }
    function dmy(d) { return pad2(d.getDate()) + "/" + pad2(d.getMonth() + 1) + "/" + d.getFullYear(); }
    function parseDmy(t) {
        let m = String(t).trim().match(/^(\d{1,2})[\/.-](\d{1,2})(?:[\/.-](\d{2,4}))?$/);
        if (!m) return null;
        let y = m[3] ? Number(m[3]) : new Date().getFullYear(); if (y < 100) y += 2000;
        let d = new Date(y, Number(m[2]) - 1, Number(m[1]));
        return d.getMonth() === Number(m[2]) - 1 ? d : null;
    }
    // "8" "8:30" "830" "8h30" "08.30" → "08:30", sai → ""
    function parseTime(t) {
        let m = String(t).trim().match(/^(\d{1,2})(?:[h:.]?(\d{2}))?h?$/);
        if (!m || Number(m[1]) > 23 || Number(m[2] || 0) > 59) return "";
        return pad2(m[1]) + ":" + (m[2] || "00");
    }
    function fromKey(k) { let p = String(k).split("-"); return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])); }
    function remText(e) {
        if (!e) return "";
        let when = Agenda.daysOf(e).length ? Agenda.daysText(e) : (e.date === Agenda.key(new Date()) ? Fz.tr("Hôm nay") : Qt.formatDate(fromKey(e.date), "dd/MM"));
        return e.time + " · " + when;
    }
    function openRem() {
        let e = ev;
        if (e) {
            remDate.text = dmy(fromKey(e.date)); remTime.text = e.time || "";
            remDays = Agenda.daysOf(e); remBefore = e.remind || 0;
        } else {
            let d = new Date(Date.now() + 60 * 60000);
            remDate.text = dmy(d); remTime.text = pad2(d.getHours()) + ":00";
            remDays = []; remBefore = 0;
        }
        remOpen = true;
        remTime.input.forceActiveFocus();
        remTime.input.selectAll();
    }
    function toggleDay(x) { let a = remDays.slice(), i = a.indexOf(x); if (i === -1) a.push(x); else a.splice(i, 1); remDays = a; }
    function saveRem() {
        Qt.inputMethod.commit();
        let n = NoteState.current;
        if (!n) return;
        let tm = parseTime(remTime.text);
        if (!tm) { remTime.input.forceActiveFocus(); return; }
        let d = parseDmy(remDate.text);
        if (!d && remDays.length === 0) { remDate.input.forceActiveFocus(); return; }
        let f = { noteId: n.id, time: tm, title: NoteState.title(n), note: "", repeat: "", days: remDays.slice(),
                  date: Agenda.key(d || new Date()), remind: remBefore, atTime: true, style: ev ? (ev.style || "") : "" };
        if (ev) Agenda.update(ev.id, f);
        else { Agenda.add(f.date, tm, f.title, ""); Agenda.update(Agenda.events[Agenda.events.length - 1].id, f); }
        remOpen = false;
        editor.forceActiveFocus();
    }
    function removeRem() { if (ev) Agenda.remove(ev.id); remOpen = false; }
    // tiêu đề sự kiện trong lịch đi theo dòng đầu của ghi chú
    Timer {
        id: titleSync; interval: 1200
        onTriggered: { let n = NoteState.current, e = win.ev; if (n && e && e.title !== NoteState.title(n)) Agenda.update(e.id, { title: NoteState.title(n) }); }
    }
    Connections { target: NoteState; function onCurrentIdChanged() { win.remOpen = false; } }

    // mở ra thì chọn ghi chú đầu, chưa có thì tạo sẵn một tờ
    Connections {
        target: NoteState
        function onOpenChanged() {
            if (!NoteState.open) return;
            if (!NoteState.current) { if (NoteState.notes.length) NoteState.currentId = NoteState.notes[0].id; else NoteState.add(); }
            editor.syncFrom();
            // chỉ hover thì chỉ xem: không lấy focus (focus không tự ghim bảng nữa, chỉ click mới ghim)
            if (NoteState.pinned) editor.forceActiveFocus(); else editor.focus = false;
        }
        function onCurrentIdChanged() { editor.syncFrom(); }
        // sửa từ Notion / máy khác: cập nhật chữ trong ô soạn, giữ vị trí con trỏ
        function onExternalChange() {
            let t = NoteState.current ? NoteState.current.text : "";
            if (editor.text === t) return;
            let c = editor.cursorPosition;
            editor.syncing = true; editor.text = t; editor.syncing = false;
            editor.cursorPosition = Math.min(c, t.length);
        }
        function onPinnedChanged() { if (NoteState.pinned && NoteState.open) editor.forceActiveFocus(); }
    }

    Glass {
        id: panel
        // căn giữa dưới icon, nhưng không lòi ra khỏi màn hình
        x: Math.round(Math.max(8, Math.min(NoteState.anchorX - width / 2, win.width - width - 8)))
        y: win.pad
        width: win.panelW; height: win.panelH
        radius: 18
        opacity: NoteState.open ? 1 : 0
        transform: Translate { y: NoteState.open ? 0 : -6; Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { id: fade; duration: 140 } }

        HoverHandler { onHoveredChanged: NoteState.panelHover = hovered }
        // click vào bảng = ghim lại để gõ
        Shortcut { sequence: "Escape"; enabled: NoteState.open; onActivated: win.remOpen ? (win.remOpen = false) : NoteState.close() }
        Shortcut { sequence: "Ctrl+N"; enabled: NoteState.open; onActivated: { NoteState.add(); editor.forceActiveFocus(); } }

        // ---------- đầu bảng ----------
        Row {
            id: head
            x: 16; y: 12
            spacing: 8
            height: 32
            FIcon { name: "x-note"; size: 16; color: Fz.acc; anchors.verticalCenter: parent.verticalCenter }
            FText { text: Fz.tr("Ghi chú"); px: 14; weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            FText { text: NoteState.notes.length; px: 12; color: Fz.dim; anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 12
            y: 10
            spacing: 4
            FIconBtn { ghost: true; icon: "b-bell"; iconSize: 15; implicitWidth: 30; implicitHeight: 30
                       visible: NoteState.current !== null
                       label: win.ev ? Fz.tr("Nhắc: ") + win.remText(win.ev) : Fz.tr("Đặt nhắc việc")
                       on: win.remOpen
                       iconColor: win.remOpen ? Fz.ink : (win.ev ? Fz.acc : Fz.sub2)
                       onClicked: { NoteState.pinned = true; win.remOpen ? (win.remOpen = false) : win.openRem(); } }
            FIconBtn { ghost: true; icon: "s-plus"; iconSize: 15; implicitWidth: 30; implicitHeight: 30; label: Fz.tr("Ghi chú mới (Ctrl+N)")
                       onClicked: { NoteState.add(); NoteState.pinned = true; editor.forceActiveFocus(); } }
            FIconBtn { ghost: true; icon: "s-trash"; iconSize: 15; implicitWidth: 30; implicitHeight: 30; label: Fz.tr("Xoá ghi chú này")
                       visible: NoteState.current !== null
                       iconColor: hovered ? Fz.red : Fz.sub2
                       onClicked: { let e = win.ev; if (e) Agenda.remove(e.id); NoteState.remove(NoteState.currentId); } }
            FIconBtn { ghost: true; icon: NoteState.pinned ? "s-x" : "x-note"; iconSize: 15; implicitWidth: 30; implicitHeight: 30
                       label: NoteState.pinned ? Fz.tr("Đóng") : Fz.tr("Ghim")
                       iconColor: Fz.sub2
                       onClicked: NoteState.pinned ? NoteState.close() : (NoteState.pinned = true) }
        }

        // ---------- danh sách ----------
        ListView {
            id: list
            x: 10; y: 52
            width: 160; height: parent.height - y - 10
            clip: true
            spacing: 2
            model: NoteState.notes
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                readonly property bool sel: modelData.id === NoteState.currentId
                width: list.width; height: 44; radius: 10
                color: sel ? Fz.accA(0.18) : (rowMouse.containsMouse ? Fz.fg(0.06) : "transparent")
                Column {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 20
                    spacing: 2
                    FText { width: parent.width; elide: Text.ElideRight; text: NoteState.title(modelData); px: 12.5
                            weight: sel ? Font.DemiBold : Font.Medium; color: sel ? Fz.tx : Fz.sub }
                    FText { width: parent.width; elide: Text.ElideRight; px: 10.5
                            readonly property var re: { let _ = Agenda.events; return win.evOf(modelData.id); }
                            color: re ? Fz.acc : Fz.dim
                            text: re ? "⏰ " + win.remText(re) : Qt.formatDateTime(new Date(modelData.t), "HH:mm · dd/MM") }
                }
                MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { NoteState.currentId = modelData.id; NoteState.pinned = true; editor.forceActiveFocus(); } }
            }
        }
        Rectangle { x: 178; y: 56; width: 1; height: parent.height - 70; color: Fz.line }

        // ---------- form nhắc việc ----------
        Rectangle {
            id: remBox
            visible: win.remOpen
            x: 188; y: 52
            width: parent.width - x - 12
            height: remCol.implicitHeight + 20
            radius: 12
            color: Fz.accA(0.08)
            border.width: 1; border.color: Fz.accA(0.35)
            Column {
                id: remCol
                x: 10; y: 10; width: parent.width - 20
                spacing: 8
                Row {
                    spacing: 6
                    FText { text: Fz.tr("Giờ"); px: 12; color: Fz.sub; anchors.verticalCenter: parent.verticalCenter }
                    FInput { id: remTime; width: 64; height: 30; fontSize: 12.5; placeholder: "08:30"; onAccepted: win.saveRem() }
                    FText { visible: win.remDays.length === 0; text: Fz.tr("Ngày"); px: 12; color: Fz.sub; anchors.verticalCenter: parent.verticalCenter; leftPadding: 4 }
                    FInput { id: remDate; visible: win.remDays.length === 0; width: 104; height: 30; fontSize: 12.5; placeholder: "dd/mm/yyyy"; onAccepted: win.saveRem() }
                    FText { visible: win.remDays.length > 0; text: Fz.tr("Lặp: ") + Agenda.daysText({ days: win.remDays }); px: 12; color: Fz.acc
                            anchors.verticalCenter: parent.verticalCenter; leftPadding: 4 }
                }
                Row {
                    spacing: 3
                    FText { text: Fz.tr("Lặp"); px: 12; color: Fz.sub; width: 30; anchors.verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: [1, 2, 3, 4, 5, 6, 0]
                        delegate: Rectangle {
                            required property int modelData
                            readonly property bool on: win.remDays.indexOf(modelData) !== -1
                            width: Math.min(40, (remCol.width - 33 - 6 * 3) / 7); height: 26; radius: 8
                            color: on ? Fz.acc : Fz.fg(0.06)
                            border.width: 1; border.color: on ? Fz.acc : Fz.line
                            FText { anchors.centerIn: parent; px: 11.5; weight: Font.DemiBold; color: parent.on ? Fz.ink : Fz.sub; text: win.dayNames[modelData] }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleDay(modelData) }
                        }
                    }
                }
                Row {
                    spacing: 4
                    FText { text: Fz.tr("Báo"); px: 12; color: Fz.sub; width: 30; anchors.verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: [[0, Fz.tr("Đúng giờ")], [5, "5'"], [15, "15'"], [30, "30'"], [60, "1h"]]
                        delegate: FBtn { required property var modelData; height: 26; fontSize: 11.5; padX: 9
                                         kind: win.remBefore === modelData[0] ? "pri" : ""
                                         text: modelData[0] === 0 ? modelData[1] : Fz.tr("trước ") + modelData[1]
                                         onClicked: win.remBefore = modelData[0] }
                    }
                }
                Row {
                    spacing: 6
                    FBtn { height: 30; fontSize: 12.5; padX: 14; kind: "pri"; text: win.ev ? Fz.tr("Cập nhật") : Fz.tr("Đặt nhắc"); onClicked: win.saveRem() }
                    FBtn { visible: win.ev !== null; height: 30; fontSize: 12.5; padX: 12; kind: "danger"; text: Fz.tr("Bỏ nhắc"); onClicked: win.removeRem() }
                    FBtn { height: 30; fontSize: 12.5; padX: 12; text: Fz.tr("Hủy"); onClicked: win.remOpen = false }
                    FText { anchors.verticalCenter: parent.verticalCenter; px: 10.5; color: Fz.dim; leftPadding: 4
                            text: Fz.tr("Hiện trong Lịch") }
                }
            }
        }

        // ---------- trang soạn ----------
        Rectangle {
            id: page
            x: 188; y: 52 + (remBox.visible ? remBox.height + 8 : 0)
            width: parent.width - x - 12; height: parent.height - y - 12
            radius: 12
            color: Fz.well(0.22)
            border.width: 1
            border.color: editor.activeFocus ? Fz.glow : Fz.line

            Flickable {
                id: flick
                anchors.fill: parent; anchors.margins: 12; anchors.bottomMargin: 26
                contentWidth: width; contentHeight: editor.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                function ensureVisible(r) {
                    if (contentY >= r.y) contentY = r.y;
                    else if (contentY + height <= r.y + r.height) contentY = r.y + r.height - height;
                }
                TextEdit {
                    id: editor
                    width: flick.width
                    wrapMode: TextEdit.Wrap
                    color: Fz.tx
                    font.family: Fz.font
                    font.pointSize: 13.5 * 0.75 * Fz.textScale
                    selectionColor: Fz.accA(0.35)
                    selectedTextColor: Fz.tx
                    selectByMouse: true
                    persistentSelection: true
                    readOnly: NoteState.current === null
                    property bool syncing: false
                    function syncFrom() {
                        syncing = true;
                        text = NoteState.current ? NoteState.current.text : "";
                        syncing = false;
                        cursorPosition = text.length;
                    }
                    onTextChanged: if (!syncing && NoteState.current) { NoteState.setText(NoteState.currentId, text); if (win.ev) titleSync.restart(); }
                    onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)
                    FText {
                        visible: editor.text === ""
                        text: Fz.tr("Viết gì đó…")
                        color: Fz.dim; px: 13.5
                    }
                }
            }
            FText {
                anchors.left: parent.left; anchors.leftMargin: 12
                anchors.bottom: parent.bottom; anchors.bottomMargin: 7
                px: 10.5; color: Fz.dim
                text: editor.text.length + Fz.tr(" ký tự") + "  ·  Esc " + Fz.tr("đóng") + "  ·  Ctrl+N " + Fz.tr("mới")
            }
        }

        // ---------- kéo để đổi kích thước: góc dưới trái/phải, cạnh dưới, cạnh trái/phải ----------
        // bảng căn giữa dưới icon nên kéo ngang thì nở đều hai bên (×2)
        Repeater {
            // sx: -1 trái / 1 phải / 0 không đổi rộng; sy: 1 đổi cao
            model: [ { sx: 0, sy: 1 }, { sx: -1, sy: 0 }, { sx: 1, sy: 0 }, { sx: -1, sy: 1 }, { sx: 1, sy: 1 } ]
            delegate: MouseArea {
                id: grip
                required property var modelData
                readonly property int sx: modelData.sx
                readonly property int sy: modelData.sy
                readonly property bool corner: sx !== 0 && sy !== 0
                property real pw: 0
                property real ph: 0
                property real gx: 0
                property real gy: 0
                x: sx < 0 ? -4 : (sx > 0 ? panel.width - (corner ? 14 : 6) : 16)
                y: sy > 0 ? panel.height - (corner ? 14 : 6) : 16
                width: corner ? 18 : (sx !== 0 ? 10 : panel.width - 32)
                height: corner ? 18 : (sy !== 0 ? 10 : panel.height - 32)
                z: corner ? 2 : 1
                hoverEnabled: true
                preventStealing: true
                cursorShape: corner ? (sx > 0 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : (sx !== 0 ? Qt.SizeHorCursor : Qt.SizeVerCursor)
                onPressed: (e) => { let p = mapToItem(null, e.x, e.y); gx = p.x; gy = p.y; pw = win.panelW; ph = win.panelH; NoteState.pinned = true; }
                onPositionChanged: (e) => {
                    if (!pressed) return;
                    let p = mapToItem(null, e.x, e.y);
                    if (sx !== 0) NoteState.w = Math.round(Math.max(380, Math.min(pw + 2 * sx * (p.x - gx), win.maxW)));
                    if (sy !== 0) NoteState.h = Math.round(Math.max(240, Math.min(ph + (p.y - gy), win.maxH)));
                }
                onReleased: NoteState.saveUi()
                // vạch chéo nhỏ ở góc dưới phải cho biết chỗ kéo
                Canvas {
                    visible: grip.sx > 0 && grip.sy > 0
                    x: 1; y: 1; width: 11; height: 11
                    opacity: grip.containsMouse || grip.pressed ? 0.9 : 0.4
                    onPaint: { let c = getContext("2d"); c.reset(); c.strokeStyle = Fz.sub; c.lineWidth = 1.3; c.lineCap = "round";
                               c.beginPath(); c.moveTo(10, 3); c.lineTo(3, 10); c.moveTo(10, 7); c.lineTo(7, 10); c.stroke(); }
                }
            }
        }

        // click bất cứ đâu trong bảng = ghim (sự kiện vẫn đi tiếp xuống nút / ô soạn bên dưới)
        MouseArea {
            anchors.fill: parent
            z: 1000
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (e) => { NoteState.pinned = true; e.accepted = false; }
        }
    }

    // đã ghim mà bấm sang chỗ khác (bảng mất focus, chuột không ở trên bảng / icon) → đóng
    Connections {
        target: panel.Window.window
        function onActiveChanged() {
            let w = panel.Window.window;
            if (w && !w.active && NoteState.open && NoteState.pinned && !NoteState.panelHover && !NoteState.barHover) NoteState.close();
        }
    }
}
