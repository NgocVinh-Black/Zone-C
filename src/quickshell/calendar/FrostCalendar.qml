import QtQuick
import "../"
import "../frost"

// Calendar and weather panel of the Frost design (Calendar.dc.html).
Item {
    id: root
    focus: true

    // ---------- calendar ----------
    property date shown: new Date(DateTime.now.getFullYear(), DateTime.now.getMonth(), 1)
    property date selected: DateTime.now
    property bool adding: false
    // event form (add + edit): editId "" = new event
    property string editId: ""
    property var confirmDel: null      // event waiting for "Xóa?" confirmation
    property var fDays: []      // weekdays the event repeats on (0 = CN); [] = one-off
    property string fStyle: ""
    property date fDate: new Date()   // date of a one-off event (start date of a repeating one)
    function dmy(d) { return String(d.getDate()).padStart(2, "0") + "/" + String(d.getMonth() + 1).padStart(2, "0") + "/" + d.getFullYear(); }
    function fromKey(k) { let p = String(k).split("-"); return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])); }
    function setFDate(d) { fDate = d; newDate.text = dmy(d); }
    function shiftFDate(n) { let d = parseDmy(newDate.text) || fDate; setFDate(new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)); }
    // "8/12", "08/12/2026", "8-12-26" → Date, or null
    function parseDmy(t) {
        let m = String(t).trim().match(/^(\d{1,2})[\/.-](\d{1,2})(?:[\/.-](\d{2,4}))?$/);
        if (!m) return null;
        let y = m[3] ? Number(m[3]) : fDate.getFullYear(); if (y < 100) y += 2000;
        let d = new Date(y, Number(m[2]) - 1, Number(m[1]));
        return d.getMonth() === Number(m[2]) - 1 ? d : null;
    }
    function openForm(e) {
        confirmDel = null;
        editId = e ? e.id : "";
        newTime.text = e ? (e.time || "") : "";
        newTitle.text = e ? e.title : "";
        newNote.text = e ? (e.note || "") : "";
        newRemind.text = e && e.remind ? String(e.remind) : "";
        fDays = e ? Agenda.daysOf(e) : [];
        fStyle = e ? (e.style || "") : "";
        // repeating rows carry the shown day as `date`; edit the one-off date from the stored event
        let src = e ? (Agenda.events.find(x => x.id === e.id) || e) : null;
        setFDate(src ? fromKey(src.date) : root.selected);
        adding = true;
        (e ? newTitle : newTime).input.forceActiveFocus();
    }
    readonly property int weekStart: Number(Config.getSetting("datetime.weekStart", 1)) === 0 ? 0 : 1
    readonly property var cells: {
        let first = new Date(shown.getFullYear(), shown.getMonth(), 1);
        let lead = (first.getDay() + 7 - weekStart) % 7;   // Settings → Ngày & giờ: Monday (T2) or Sunday (CN)
        let out = [];
        for (let i = lead; i > 0; i--) out.push({ d: new Date(first.getFullYear(), first.getMonth(), 1 - i), mute: true });
        let days = new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate();
        for (let d = 1; d <= days; d++) out.push({ d: new Date(first.getFullYear(), first.getMonth(), d), mute: false });
        let k = 1;
        while (out.length % 7 !== 0) out.push({ d: new Date(first.getFullYear(), first.getMonth() + 1, k++), mute: true });
        return out;
    }
    function toggleDay(x) { let a = fDays.slice(), i = a.indexOf(x); if (i === -1) a.push(x); else a.splice(i, 1); fDays = a; }
    function same(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }
    function hasEvents(d) { let _ = Agenda.events; return Agenda.on(d).length > 0; }
    readonly property var dayEvents: { let _ = Agenda.events; return Agenda.on(selected); }
    function isoWeek(d) {
        let t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        let n = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - n);
        let y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }

    // ---------- weather ----------
    readonly property var fc: Weather.forecast || []
    readonly property var today: fc.length ? fc[0] : null
    readonly property string city: (Weather.activeLocation && Weather.activeLocation.city) ? Weather.activeLocation.city : ""
    readonly property var hourly: today && today.hourly ? today.hourly : []
    readonly property var dayNames: Fz.en ? ({ Mon: "Mon", Tue: "Tue", Wed: "Wed", Thu: "Thu", Fri: "Fri", Sat: "Sat", Sun: "Sun" }) : ({ Mon: "T2", Tue: "T3", Wed: "T4", Thu: "T5", Fri: "T6", Sat: "T7", Sun: "CN" })
    readonly property string skyLine: {
        let d = Fz.weatherDesc(Weather.currentIcon);
        let laterRain = hourly.some(h => parseInt(h.time) > DateTime.now.getHours() && Fz.weatherIcon(h.icon) === "rain");
        return laterRain && Fz.weatherIcon(Weather.currentIcon) !== "rain" ? d + Fz.tr(" · mưa rào ") + (DateTime.now.getHours() < 12 ? Fz.tr("chiều") : Fz.tr("tối")) : d;
    }

    Glass {
        anchors.fill: parent
        radius: 24

        // ======== left: month ========
        Column {
            id: left
            x: 26; y: 26
            width: 340
            height: parent.height - 52
            spacing: 14

            Row {
                width: parent.width
                spacing: 8
                FIconBtn { icon: "c-l"; label: Fz.tr("Tháng trước"); onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() - 1, 1) }
                FText { width: parent.width - 36 * 2 - 16; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter
                        text: Fz.monthYear(root.shown); px: 16; weight: Font.DemiBold; font.letterSpacing: 16 * 0.02 }
                FIconBtn { icon: "c-r"; label: Fz.tr("Tháng sau"); onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 1) }
            }
            Grid {
                id: grid
                visible: !root.adding
                columns: 7
                columnSpacing: 3; rowSpacing: 3
                readonly property real cw: (left.width - 18) / 7
                Repeater {
                    model: { let d = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].map(k => root.dayNames[k]); return root.weekStart === 0 ? [d[6]].concat(d.slice(0, 6)) : d; }
                    delegate: Item {
                        required property var modelData
                        width: grid.cw; height: 26
                        FText { anchors.centerIn: parent; text: modelData; px: 11.5; weight: Font.DemiBold; color: Fz.sub }
                    }
                }
                Repeater {
                    model: root.cells
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        readonly property bool sel: root.same(modelData.d, root.selected)
                        readonly property bool isToday: root.same(modelData.d, DateTime.now)
                        readonly property bool ev: root.hasEvents(modelData.d)
                        width: grid.cw; height: 38; radius: 12
                        color: sel ? Fz.acc : (cdMouse.containsMouse ? Fz.fg(0.07) : "transparent")
                        border.width: isToday && !sel ? 1.5 : 0
                        border.color: Fz.acc
                        FText { anchors.centerIn: parent; text: cell.modelData.d.getDate(); px: 13.5; weight: Font.Medium
                                color: cell.sel ? Fz.ink : (cell.modelData.mute ? Fz.dim : Fz.tx) }
                        Rectangle { visible: cell.ev; width: 4; height: 4; radius: 2; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 5
                                    color: cell.sel ? Fz.ink : Fz.glow }
                        MouseArea { id: cdMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.selected = cell.modelData.d; if (cell.modelData.mute) root.shown = new Date(cell.modelData.d.getFullYear(), cell.modelData.d.getMonth(), 1); } }
                    }
                }
            }
        }
        Card {
            id: evCard
            x: 26
            width: 340
            y: root.adding ? 26 + 36 + 14 : parent.height - 26 - height
            height: evCol.implicitHeight + 24
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Column {
                id: evCol
                x: 14; y: 12
                width: parent.width - 28
                spacing: 8
                Item {
                    width: parent.width; height: 28
                    Caps { anchors.verticalCenter: parent.verticalCenter; px: 11
                           text: root.same(root.selected, DateTime.now) ? Fz.tr("Hôm nay · ") + root.selected.getDate() + "/" + (root.selected.getMonth() + 1)
                                                                       : Fz.tr("Ngày ") + root.selected.getDate() + "/" + (root.selected.getMonth() + 1) }
                    FIconBtn { anchors.right: parent.right; width: 28; height: 28; ghost: true; icon: "c-plus"; iconSize: 15; label: Fz.tr("Thêm sự kiện")
                               onClicked: { if (root.adding && root.editId === "") root.adding = false; else root.openForm(null); } }
                }
                Repeater {
                    model: root.dayEvents
                    delegate: Row {
                        required property var modelData
                        spacing: 10
                        FText { width: 40; mono: true; text: modelData.time || "—"; px: 12; color: Fz.sub; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle { width: 3; height: 24; radius: 2; anchors.verticalCenter: parent.verticalCenter
                                    color: modelData.style === "urgent" ? Fz.red : root.editId === modelData.id && root.adding ? Fz.tx : Fz.acc }
                        Item {
                            width: evCol.width - 40 - 3 - 20 - 24 - (modelData.noteId ? 34 : 0)
                            height: evInfo.implicitHeight
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openForm(modelData) }
                          Column {
                            id: evInfo
                            width: parent.width
                            FText { width: parent.width; elide: Text.ElideRight; text: modelData.title; px: 13 }
                            FText { width: parent.width; elide: Text.ElideRight; px: 11; color: Fz.sub; visible: text !== ""
                                    text: [modelData.noteId ? Fz.tr("Ghi chú") : "", Agenda.daysText(modelData), modelData.remind ? Fz.tr("Nhắc trước ") + modelData.remind + Fz.tr(" phút") : "", Agenda.detail(modelData)].filter(x => x).join(" · ") }
                          }
                        }
                        // nhắc việc đặt từ ghi chú trên bar: mở ghi chú đó
                        FIconBtn { visible: !!modelData.noteId; width: 24; height: 24; ghost: true; icon: "x-note"; iconSize: 13; iconColor: Fz.acc
                                   label: Fz.tr("Mở ghi chú"); anchors.verticalCenter: parent.verticalCenter
                                   onClicked: NoteState.show(modelData.noteId) }
                        FIconBtn { width: 24; height: 24; ghost: true; icon: "x"; iconSize: 12; label: Fz.tr("Xóa sự kiện"); anchors.verticalCenter: parent.verticalCenter
                                   onClicked: { root.adding = false; root.editId = ""; root.confirmDel = modelData; } }
                    }
                }
                // delete confirmation
                Rectangle {
                    visible: root.confirmDel !== null
                    width: parent.width; height: visible ? confCol.implicitHeight + 20 : 0
                    radius: 12
                    color: Fz.redA(0.10); border.width: 1; border.color: Fz.redA(0.45)
                    Column {
                        id: confCol
                        x: 12; y: 10; width: parent.width - 24
                        spacing: 8
                        FText { width: parent.width; wrapMode: Text.Wrap; px: 13; weight: Font.DemiBold
                                text: root.confirmDel ? Fz.tr("Xóa sự kiện \"") + root.confirmDel.title + "\"?" : "" }
                        FText { width: parent.width; wrapMode: Text.Wrap; px: 12; color: Fz.sub
                                visible: root.confirmDel !== null && Agenda.daysOf(root.confirmDel).length > 0
                                text: Fz.tr("Sự kiện lặp lại: mọi ngày đều bị xóa.") }
                        Row {
                            spacing: 6
                            FBtn { height: 30; fontSize: 12.5; padX: 12; kind: "danger"; text: Fz.tr("Xóa")
                                   onClicked: { Agenda.remove(root.confirmDel.id); root.confirmDel = null; } }
                            FBtn { height: 30; fontSize: 12.5; padX: 12; text: Fz.tr("Hủy"); onClicked: root.confirmDel = null }
                        }
                    }
                }
                FText { visible: root.dayEvents.length === 0 && !root.adding; text: Fz.tr("Không có sự kiện."); px: 13; color: Fz.sub }
                Column {
                    visible: root.adding
                    width: parent.width
                    spacing: 6
                    Row {
                        width: parent.width
                        spacing: 6
                        FInput { id: newTime; width: 66; height: 34; fontSize: 13; placeholder: "10:30"; onAccepted: newTitle.input.forceActiveFocus() }
                        FInput { id: newTitle; width: parent.width - 66 - 6; height: 34; fontSize: 13; placeholder: Fz.tr("Tên sự kiện")
                                 onAccepted: saveBtn.clicked() }
                    }
                    FInput { id: newNote; width: parent.width; height: 34; fontSize: 13; placeholder: Fz.tr("Ghi chú"); onAccepted: saveBtn.clicked() }
                    // repeat: presets + weekday chips
                    Row {
                        spacing: 6
                        FBtn { height: 30; fontSize: 12; padX: 10; kind: root.fDays.length === 0 ? "pri" : ""; text: Fz.tr("Một lần"); onClicked: root.fDays = [] }
                        FBtn { height: 30; fontSize: 12; padX: 10; kind: root.fDays.length === 7 ? "pri" : ""; text: Fz.tr("Hằng ngày"); onClicked: root.fDays = [0, 1, 2, 3, 4, 5, 6] }
                    }
                    // date picker for a one-off event
                    Row {
                        visible: root.fDays.length === 0
                        spacing: 6
                        FIconBtn { width: 30; height: 30; icon: "c-l"; iconSize: 13; label: Fz.tr("Ngày trước"); onClicked: root.shiftFDate(-1) }
                        FInput { id: newDate; width: 110; height: 30; fontSize: 12.5; placeholder: "dd/mm/yyyy"
                                 onAccepted: { let d = root.parseDmy(text); if (d) root.setFDate(d); } }
                        FIconBtn { width: 30; height: 30; icon: "c-r"; iconSize: 13; label: Fz.tr("Ngày sau"); onClicked: root.shiftFDate(1) }
                        FText { anchors.verticalCenter: parent.verticalCenter; px: 12; color: Fz.sub
                                text: { let d = root.parseDmy(newDate.text); return d ? root.dayNames[["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.getDay()]] : Fz.tr("Sai ngày"); } }
                    }
                    Row {
                        visible: root.fDays.length > 0
                        spacing: 4
                        Repeater {
                            model: [1, 2, 3, 4, 5, 6, 0]
                            delegate: Rectangle {
                                required property int modelData
                                readonly property bool on: root.fDays.indexOf(modelData) !== -1
                                width: (evCol.width - 6 * 4) / 7; height: 30; radius: 9
                                color: on ? Fz.acc : Fz.fg(0.06)
                                border.width: 1; border.color: on ? Fz.acc : Fz.line
                                FText { anchors.centerIn: parent; px: 12; weight: Font.DemiBold; color: parent.on ? Fz.ink : Fz.sub
                                        text: root.dayNames[["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][modelData]] }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleDay(modelData) }
                            }
                        }
                    }
                    Row {
                        spacing: 6
                        FText { text: Fz.tr("Nhắc trước"); px: 12; color: Fz.sub; anchors.verticalCenter: parent.verticalCenter }
                        FInput { id: newRemind; width: 46; height: 30; fontSize: 12; placeholder: "0"; onAccepted: saveBtn.clicked() }
                        FText { text: Fz.tr("phút"); px: 12; color: Fz.sub; anchors.verticalCenter: parent.verticalCenter }
                    }
                    Row {
                        spacing: 6
                        Repeater {
                            model: [["", Fz.tr("Thông báo thường")], ["accent", Fz.tr("Nổi bật")], ["urgent", Fz.tr("Khẩn")]]
                            delegate: FBtn { required property var modelData; height: 30; fontSize: 12; padX: 10
                                             kind: root.fStyle === modelData[0] ? (modelData[0] === "urgent" ? "danger" : "pri") : ""
                                             text: modelData[1]; onClicked: root.fStyle = modelData[0] }
                        }
                    }
                    Row {
                        spacing: 6
                        FBtn {
                            id: saveBtn; height: 32; kind: "pri"; text: Fz.tr("Lưu")
                            onClicked: {
                                // Vietnamese IME (fcitx) keeps the word being typed as preedit, outside `text`:
                                // commit it first, and still read any leftover preedit
                                Qt.inputMethod.commit();
                                let val = fi => (fi.input.text + (fi.input.preeditText || "")).trim();
                                let title = val(newTitle), note = val(newNote);
                                if (title === "") return;
                                let oneDate = root.parseDmy(val(newDate));
                                if (root.fDays.length === 0 && !oneDate) { newDate.input.forceActiveFocus(); return; }
                                let src0 = root.editId ? Agenda.events.find(x => x.id === root.editId) : null;
                                let tm = val(newTime).replace(/^(\d{1,2})[h.:]?(\d{2})?$/, (m, h, mm) => String(h).padStart(2, "0") + ":" + (mm || "00"));
                                let f = { time: tm, title: title, note: note,
                                          repeat: "", days: root.fDays.slice(),
                                          date: root.fDays.length ? (src0 ? src0.date : Agenda.key(root.selected)) : Agenda.key(oneDate), remind: Math.max(0, parseInt(val(newRemind)) || 0), style: root.fStyle };
                                if (root.editId) Agenda.update(root.editId, f);
                                else { Agenda.add(Agenda.key(root.selected), tm, f.title, f.note); Agenda.update(Agenda.events[Agenda.events.length - 1].id, f); }
                                root.adding = false; root.editId = "";
                            }
                        }
                        FBtn { height: 32; text: Fz.tr("Hủy"); onClicked: { root.adding = false; root.editId = ""; } }
                    }
                }
            }
        }

        // ======== middle: clock + temperature curve ========
        Item {
            id: mid
            x: 26 + 340 + 26
            y: 26
            width: parent.width - 52 - 340 - 330 - 52
            height: parent.height - 52
            Rectangle { width: 1; height: parent.height; color: Fz.line }
            Rectangle { x: parent.width - 1; width: 1; height: parent.height; color: Fz.line }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 18
                spacing: 6
                FText { anchors.horizontalCenter: parent.horizontalCenter; mono: true; text: DateTime.timeLong; px: 92; font.letterSpacing: -4 }
                FText { anchors.horizontalCenter: parent.horizontalCenter
                        text: Fz.dateLong(DateTime.now) + ", " + DateTime.now.getFullYear() + Fz.tr(" · Tuần ") + root.isoWeek(DateTime.now); px: 17; color: Fz.sub2 }
            }
            Canvas {
                id: chart
                x: 20; width: parent.width - 40
                height: 190
                anchors.bottom: parent.bottom
                property var pts: root.hourly
                onPtsChanged: requestPaint()
                Connections { target: Fz; function onLightChanged() { chart.requestPaint(); } }
                Connections { target: DateTime; function onNowChanged() { if (DateTime.now.getSeconds() === 0) chart.requestPaint(); } }
                onPaint: {
                    let c = getContext("2d"); c.reset();
                    let p = pts; if (!p || p.length < 2) return;
                    // the design's viewBox is 560 x 170 with the curve between y 66 and 120
                    let s = Math.min(width / 560, height / 170), ox = (width - 560 * s) / 2, oy = (height - 170 * s) / 2;
                    c.translate(ox, oy); c.scale(s, s);
                    let temps = p.map(h => Number(h.temp)), lo = Math.min.apply(null, temps), hi = Math.max.apply(null, temps);
                    let X = i => 20 + i * (520 / (p.length - 1));
                    let Y = v => hi === lo ? 93 : 120 - (v - lo) / (hi - lo) * 54;
                    c.beginPath(); for (let i = 0; i < p.length; i++) { i ? c.lineTo(X(i), Y(temps[i])) : c.moveTo(X(i), Y(temps[i])); }
                    c.lineTo(540, 150); c.lineTo(20, 150); c.closePath(); c.fillStyle = Fz.accA(0.07); c.fill();
                    c.beginPath(); for (let i = 0; i < p.length; i++) { i ? c.lineTo(X(i), Y(temps[i])) : c.moveTo(X(i), Y(temps[i])); }
                    c.strokeStyle = Fz.acc; c.lineWidth = 2.5; c.lineJoin = "round"; c.lineCap = "round"; c.stroke();
                    // current hour, warmest and coolest point
                    let nowH = DateTime.now.getHours(), cur = 0;
                    for (let i = 0; i < p.length; i++) if (parseInt(p[i].time) <= nowH) cur = i;
                    let iMax = temps.indexOf(hi), iMin = temps.lastIndexOf(lo);
                    c.textAlign = "center";
                    c.font = "13px 'Geist'"; c.fillStyle = Fz.sub2;
                    if (iMax !== cur) { c.beginPath(); c.arc(X(iMax), Y(hi), 4, 0, Math.PI * 2); c.fillStyle = Fz.acc; c.fill(); c.fillStyle = Fz.sub2; c.fillText(Math.round(hi) + "°", X(iMax), Y(hi) - 14); }
                    if (iMin !== cur && iMin !== iMax) c.fillText(Math.round(lo) + "°", X(iMin), Y(lo) - 14);
                    c.beginPath(); c.arc(X(cur), Y(temps[cur]), 6, 0, Math.PI * 2); c.fillStyle = Fz.ink; c.fill(); c.strokeStyle = Fz.acc; c.lineWidth = 2.5; c.stroke();
                    c.font = "600 14px 'Geist'"; c.fillStyle = Fz.tx; c.fillText(Math.round(temps[cur]) + "°", X(cur), Y(temps[cur]) - 16);
                    // hour labels
                    c.font = "12px 'Geist Mono'"; c.fillStyle = Fz.sub;
                    for (let i = 0; i < p.length; i++) c.fillText(String(parseInt(p[i].time)).padStart(2, "0"), X(i), 170);
                    // chance of rain on the first rainy hour
                    for (let i = 0; i < p.length; i++) {
                        if (Fz.weatherIcon(p[i].icon) !== "rain" || !root.today) continue;
                        c.fillStyle = Fz.glowA(0.18); c.beginPath(); c.roundedRect(X(i) - 16, 128, 32, 18, 6, 6); c.fill();
                        c.font = "11px 'Geist'"; c.fillStyle = Fz.glow; c.fillText(root.today.pop + "%", X(i), 141);
                        break;
                    }
                }
            }
        }

        // ======== right: today's weather ========
        Item {
            id: right
            x: parent.width - 26 - 330
            y: 26
            width: 330
            height: parent.height - 52

            Item {
                id: wtop
                width: parent.width; height: wcol.implicitHeight
                Column {
                    id: wcol
                    Caps { px: 11; text: Fz.tr("Hôm nay") }
                    FText { topPadding: 8; text: Fz.deg(Weather.currentTemp); px: 72; weight: Font.Light; font.letterSpacing: -3 }
                    FText { topPadding: 8; text: root.city; px: 15; weight: Font.DemiBold }
                    FText { text: root.skyLine; px: 13.5; color: Fz.sub2 }
                }
                FIcon { anchors.right: parent.right; name: Fz.weatherIcon(Weather.currentIcon); size: 60; strokeWidth: 1.2; color: Fz.acc }
            }
            Grid {
                y: wtop.height + 14
                columns: 2
                columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: [
                        { i: "c-wind", v: (root.today ? Math.round(Number(root.today.wind)) : "--") + " km/h", l: Fz.tr("Gió") },
                        { i: "c-drop", v: (root.today ? root.today.humidity : "--") + "%", l: Fz.tr("Độ ẩm") },
                        { i: "c-umb", v: (root.today ? root.today.pop : "--") + "%", l: Fz.tr("Khả năng mưa") },
                        { i: "c-therm", v: root.today ? Fz.deg(root.today.feels_like) : "--°", l: Fz.tr("Cảm giác") }
                    ]
                    delegate: Card {
                        required property var modelData
                        width: (330 - 8) / 2; height: 58
                        Row {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            FIcon { name: modelData.i; color: Fz.acc; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                FText { text: modelData.v; px: 14; weight: Font.DemiBold }
                                FText { text: modelData.l; px: 11.5; color: Fz.sub }
                            }
                        }
                    }
                }
            }
            Row {
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: 4
                Repeater {
                    model: root.fc.slice(0, 5)
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: (330 - 16) / 5
                        height: dcol.implicitHeight + 20
                        radius: 14
                        color: index === 0 ? Fz.accA(0.12) : "transparent"
                        Column {
                            id: dcol
                            anchors.centerIn: parent
                            spacing: 6
                            FText { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? Fz.tr("Hôm nay") : (root.dayNames[modelData.day] || modelData.day); px: 12; color: index === 0 ? Fz.tx : Fz.sub2 }
                            FIcon { anchors.horizontalCenter: parent.horizontalCenter; name: Fz.weatherIcon(modelData.icon); color: index === 0 ? Fz.tx : Fz.sub2 }
                            FText { anchors.horizontalCenter: parent.horizontalCenter; text: Fz.deg(modelData.max); px: 12; weight: Font.DemiBold }
                            FText { anchors.horizontalCenter: parent.horizontalCenter; text: Fz.deg(modelData.min); px: 12; color: Fz.sub }
                        }
                    }
                }
            }
        }
    }
}
