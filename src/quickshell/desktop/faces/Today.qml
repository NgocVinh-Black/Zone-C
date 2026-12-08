import QtQuick
import Quickshell
import Quickshell.Io
import "../../"
import "../../frost"

// Agenda card of the Desktop artboard.
// Views: Hôm nay (every event today, repeats included) | 7 ngày | Tháng này | Tất cả
//   (one-off events grouped by day, then the repeating events once in a "Lặp lại" group).
// Click an event to expand it in place; "Mở ghi chú" opens a linked note.
// Resize from the left/right/bottom edges or the bottom corners (handles show on hover; double-click
// the bottom edge: back to auto height). View in <state>/desktop/agenda_card.json, size in the widget.
Glass {
    color: Fz.glassDesk
    id: root

    property string mode: "today"
    property real cw: 400            // card width
    property real ch: 0              // card height, 0 = fit content (up to maxAuto)
    readonly property real maxAuto: 560
    readonly property real chrome: 16 + head.height + 10 + seg.height + 12 + 16

    implicitWidth: cw
    implicitHeight: ch > 0 ? ch : Math.min(maxAuto, chrome + list.implicitHeight)

    property string openId: ""

    // The desktop slot (FrostDesktop) is anchored to the screen's left or right edge (modelData.ax),
    // may be scaled, and places the card from its own x. Resizing from the anchored side would move
    // the card, so while dragging the card is shifted visually (root.x) and the slot's x is
    // committed once on release, together with the size (w/h in the widget, so a rebuilt slot keeps it).
    property var slot: null
    property var desk: null
    readonly property bool rightAnchored: !!(slot && slot.modelData && slot.modelData.ax === "r")
    readonly property real slotScale: slot && slot.modelData ? (slot.modelData.scale || 1) : 1
    property bool sizeFromSlot: false
    function findSlot() {
        for (let p = root.parent; p; p = p.parent)
            if (p.modelData && p.modelData.ax !== undefined) { root.slot = p; root.desk = p.desk || null; break; }
        if (root.slot && root.slot.modelData.w > 0) {
            root.sizeFromSlot = true;
            root.cw = root.slot.modelData.w;
            root.ch = root.slot.modelData.h > 0 ? root.slot.modelData.h : 0;
        }
    }
    Component.onCompleted: { findSlot(); if (!slot) Qt.callLater(findSlot); }
    readonly property bool deskEditing: !!(desk && desk.editing)

    // ---------- data ----------
    function key(d) { return Agenda.key(d); }
    function addDays(d, n) { let x = new Date(d); x.setHours(0, 0, 0, 0); x.setDate(x.getDate() + n); return x; }
    function isRepeat(e) { return Agenda.daysOf(e).length > 0; }
    function dayLabel(k) {
        let now = DateTime.now;
        if (k === key(now)) return Fz.trAs("Hôm nay", "Today");
        if (k === key(addDays(now, 1))) return Fz.trAs("Ngày mai", "Tomorrow");
        let p = k.split("-"), d = new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]));
        let vi = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"], en = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        let mo = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return Fz.en ? en[d.getDay()] + " " + d.getDate() + " " + mo[d.getMonth()] + (d.getFullYear() !== now.getFullYear() ? " " + d.getFullYear() : "")
                     : vi[d.getDay()] + " " + p[2] + "/" + p[1] + (d.getFullYear() !== now.getFullYear() ? "/" + p[0] : "");
    }
    // flat list for the Repeater: { head: "label" } or { e: event }
    readonly property var rows: {
        let _ = DateTime.now.getDate(), evs = Agenda.events;
        if (mode === "today") return Agenda.today.map(e => ({ e: e }));
        let from = key(DateTime.now), to = "9999-12-31";
        if (mode === "week") to = key(addDays(DateTime.now, 6));
        else if (mode === "month") { let n = DateTime.now; to = key(new Date(n.getFullYear(), n.getMonth() + 1, 0)); }
        let once = evs.filter(e => !isRepeat(e) && e.date >= from && e.date <= to)
                      .sort((a, b) => (a.date + (a.time || "")).localeCompare(b.date + (b.time || "")));
        let out = [], last = "";
        for (let e of once) {
            if (e.date !== last) { out.push({ head: dayLabel(e.date) }); last = e.date; }
            out.push({ e: e });
        }
        let rep = evs.filter(e => isRepeat(e) && e.date <= to).sort((a, b) => (a.time || "").localeCompare(b.time || ""));
        if (rep.length) {
            out.push({ head: Fz.tr("Lặp lại") });
            for (let e of rep) out.push({ e: e, rep: true });
        }
        return out;
    }
    readonly property int count: rows.filter(r => r.e).length

    // ---------- saved size / view ----------
    FileView {
        id: store
        path: Caching.stateDir ? Caching.stateDir + "/desktop/agenda_card.json" : ""
        printErrors: false
        onLoaded: {
            try {
                let o = JSON.parse(text());
                if (!root.sizeFromSlot) {          // size kept in the widget wins over this file
                    if (o.w > 0) root.cw = o.w;
                    root.ch = o.h > 0 ? o.h : 0;
                }
                if (o.mode) root.mode = o.mode;
            } catch (e) {}
        }
    }
    function persist() {
        if (!store.path) return;
        Quickshell.execDetached(["bash", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "_", store.path,
                                 JSON.stringify({ w: Math.round(cw), h: Math.round(ch), mode: mode })]);
    }

    // ---------- layout ----------
    Item {
        id: head
        x: 18; y: 16
        width: root.width - 36; height: Math.max(hdr.implicitHeight, openCal.implicitHeight)
        Row {
            id: hdr
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter
            FIcon { name: "m-cal"; size: 15; color: Fz.acc; anchors.verticalCenter: parent.verticalCenter }
            FText { text: Fz.trAs("LỊCH", "AGENDA") + "  ·  " + root.count; color: Fz.sub; px: 11; weight: Font.DemiBold; font.letterSpacing: 11 * 0.08; anchors.verticalCenter: parent.verticalCenter }
        }
        FText { id: openCal; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Fz.tr("Mở lịch") + " ›"; color: Fz.sub; px: 11.5
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Fz.open("calendar") } }
    }

    FSeg {
        id: seg
        x: 18; y: head.y + head.height + 10
        btnHeight: 24; fontSize: 11.5
        readonly property var modes: ["today", "week", "month", "all"]
        options: [Fz.trAs("Hôm nay", "Today"), Fz.trAs("7 ngày", "7 days"), Fz.trAs("Tháng này", "This month"), Fz.tr("Tất cả")]
        current: modes.indexOf(root.mode)
        onPicked: i => { root.mode = modes[i]; root.openId = ""; flick.contentY = 0; root.persist(); }
    }

    Flickable {
        id: flick
        x: 18; y: seg.y + seg.height + 12
        width: root.width - 36
        height: root.height - y - 16
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: flick.width
            spacing: 10

            Repeater {
                model: root.rows
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isHead: !!modelData.head
                    readonly property var e: modelData.e || null
                    readonly property string tag: e ? e.id + "@" + e.date + (modelData.rep ? "@r" : "") : ""
                    readonly property bool expanded: !isHead && root.openId === tag
                    readonly property string sub: !e ? "" : [modelData.rep ? Agenda.daysText(e) : Agenda.untilText(e), Agenda.detail(e)].filter(s => s !== "").join(" · ")
                    width: list.width
                    height: isHead ? headT.implicitHeight + 2 : Math.max(30, body.implicitHeight)

                    FText { id: headT; visible: row.isHead; text: row.isHead ? modelData.head.toUpperCase() : ""; color: Fz.acc; px: 10.5; weight: Font.DemiBold; font.letterSpacing: 10.5 * 0.08; topPadding: row.index ? 4 : 0 }

                    Item {
                        visible: !row.isHead
                        anchors.fill: parent
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openId = row.expanded ? "" : row.tag }
                        FText { width: 42; mono: true; text: row.e ? (row.e.time || "") : ""; color: Fz.sub; px: 12.5; y: 2 }
                        Rectangle { x: 54; width: 3; height: row.height; radius: 2; color: row.expanded || (root.mode === "today" && row.index === 0) ? Fz.acc : Fz.s2 }
                        Column {
                            id: body
                            x: 69; width: row.width - 69
                            spacing: 2
                            FText { width: parent.width; text: row.e ? row.e.title : ""; px: 14; weight: Font.Medium; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: row.expanded ? 100 : 2 }
                            FText { width: parent.width; text: row.sub; color: Fz.sub; px: 12; visible: text !== ""; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: row.expanded ? 100 : 2 }
                            FText {
                                visible: row.expanded && !!(row.e && row.e.noteId)
                                text: Fz.trAs("Mở ghi chú", "Open note") + " ›"; color: Fz.acc; px: 12; weight: Font.Medium; topPadding: 4
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["zone-c", "ipc", "call", "notes", "show", row.e.noteId]) }
                            }
                        }
                    }
                }
            }
            FText { visible: root.count === 0; text: root.mode === "today" ? Fz.tr("Không có sự kiện nào hôm nay") : Fz.tr("Không có sự kiện."); color: Fz.sub; px: 13 }
        }
    }

    // scroll hint: fade at the bottom when more content is below
    Rectangle {
        visible: flick.contentHeight > flick.height && !flick.atYEnd
        x: 18; width: flick.width; height: 22; y: flick.y + flick.height - height
        color: "transparent"
        FText { anchors.right: parent.right; anchors.bottom: parent.bottom; text: "▾"; color: Fz.sub; px: 11 }
    }

    // ---------- resize: left / right / bottom edges and the two bottom corners ----------
    property bool resizing: false
    property real dragShift: 0       // visual x shift (scene px) while dragging the anchored side
    x: dragShift / slotScale
    function commitResize() {
        let id = slot && slot.modelData ? slot.modelData.id : "";
        let patch = { w: Math.round(cw), h: Math.round(ch) };
        if (dragShift !== 0 && slot) {
            let k = Fz.px(1000) / 1000;                       // design units → screen px
            let d = dragShift / k;
            patch.x = Math.round(slot.modelData.x + (rightAnchored ? -d : d));
        }
        dragShift = 0;
        persist();
        if (desk && id) { desk.update(id, patch); desk.save(); }
    }

    // edges
    AgendaHandle { card: root; atLeft: true; x: 0; y: 24; width: 8; height: root.height - 48
        Rectangle { visible: parent.active; anchors.centerIn: parent; width: 3; height: Math.min(64, parent.height); radius: 2; color: Fz.acc } }
    AgendaHandle { card: root; atRight: true; x: root.width - 8; y: 24; width: 8; height: root.height - 48
        Rectangle { visible: parent.active; anchors.centerIn: parent; width: 3; height: Math.min(64, parent.height); radius: 2; color: Fz.acc } }
    AgendaHandle { card: root; atBottom: true; x: 24; y: root.height - 8; width: root.width - 48; height: 8
        Rectangle { visible: parent.active; anchors.centerIn: parent; height: 3; width: Math.min(64, parent.width); radius: 2; color: Fz.acc } }
    // corners
    AgendaHandle { card: root; atLeft: true; atBottom: true; x: 0; y: root.height - 24; width: 24; height: 24
        FText { visible: parent.active; x: 7; y: 2; text: "◣"; color: Fz.acc; px: 13 } }
    AgendaHandle { card: root; atRight: true; atBottom: true; x: root.width - 24; y: root.height - 24; width: 24; height: 24
        FText { visible: parent.active; x: 6; y: 2; text: "◢"; color: Fz.acc; px: 13 } }
}
