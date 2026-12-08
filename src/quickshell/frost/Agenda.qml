pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../"

// Personal events shown by the desktop "Hôm nay" card and the calendar popup.
// Stored as JSON in <state>/calendar/events.json: [{ id, date: "YYYY-MM-DD", time: "HH:MM", title, note,
//   days?: [weekday numbers, 0 = Sunday … 6 = Saturday] to repeat on (from `date` onwards; legacy repeat: "daily" = every day), remind?: minutes before `time` to send a notification,
//   style?: "" (default toast) | "accent" (accent card, 15s) | "urgent" (red pulsing card, stays until closed) }].
Item {
    id: root
    visible: false
    property var events: []
    readonly property string file: Caching.stateDir ? Caching.stateDir + "/calendar/events.json" : ""

    function key(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    // e.days may arrive as a QVariantList (via Repeater modelData), so don't rely on Array.isArray
    function daysOf(e) {
        if (e.repeat === "daily") return [0, 1, 2, 3, 4, 5, 6];
        return e.days && e.days.length ? Array.from(e.days, Number) : [];
    }
    function repeatsOn(e, d) { return daysOf(e).indexOf(d.getDay()) !== -1; }
    // "Hằng ngày" / "T2–T6" / "T2, T4" / "" for a one-off event
    function daysText(e) {
        let ds = daysOf(e);
        if (!ds.length) return "";
        if (ds.length === 7) return Fz.tr("Hằng ngày");
        let key = ds.slice().sort((a, b) => a - b).join(",");
        if (key === "1,2,3,4,5") return Fz.en ? "Mon–Fri" : "T2–T6";
        if (key === "0,6") return Fz.tr("Cuối tuần");
        let vi = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"], en = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        return [1, 2, 3, 4, 5, 6, 0].filter(x => ds.indexOf(x) !== -1).map(x => (Fz.en ? en : vi)[x]).join(", ");
    }
    function on(d) {
        let k = key(d);
        return events.filter(e => e.date === k || (e.date <= k && repeatsOn(e, d)))
                     .map(e => e.date === k ? e : Object.assign({}, e, { date: k }))
                     .sort((a, b) => (a.time || "").localeCompare(b.time || ""));
    }
    readonly property var today: { let _ = DateTime.now.getDate(); return on(DateTime.now); }

    // "Còn 49 phút" for an event later today, "" otherwise
    function untilText(e) {
        if (!e.time || e.date !== key(DateTime.now)) return "";
        let p = e.time.split(":"), t = new Date(DateTime.now);
        t.setHours(Number(p[0]), Number(p[1]), 0, 0);
        let m = Math.round((t - DateTime.now) / 60000);
        if (m <= 0 || m > 180) return "";
        return m < 60 ? Fz.tr("Còn ") + m + Fz.tr(" phút") : Fz.tr("Còn ") + Math.floor(m / 60) + Fz.tr(" giờ ") + (m % 60) + Fz.tr(" phút");
    }

    function add(dateKey, time, title, note) {
        let list = events.slice();
        list.push({ id: String(Date.now()), date: dateKey, time: time, title: title, note: note || "" });
        events = list;
        save();
    }
    // edit an event in place; `date` of a repeating series is kept (fields = { time, title, note, repeat, remind, style })
    function update(id, fields) {
        events = events.map(e => e.id === id ? Object.assign({}, e, fields) : e);
        save();
    }
    function remove(id) { events = events.filter(e => e.id !== id); save(); }

    // text under the title: the event's own note, or the start of the linked note (ghi chú trên bar)
    function detail(e) {
        if (e.note) return e.note;
        if (!e.noteId) return "";
        let n = NoteState.notes.find(x => x.id === e.noteId);
        if (!n) return "";
        let lines = String(n.text).split("\n").map(x => x.trim()).filter(x => x);
        let body = lines.slice(1).join(" · ");
        return body.length > 160 ? body.slice(0, 157) + "…" : body;
    }
    function notify(e, summary, body) {
        let st = e.style || "";
        let args = ["-a", Fz.tr("Lịch"), "-i", "appointment-soon",
                    "-u", st === "urgent" ? "critical" : "normal", "-t", st === "accent" ? "15000" : (e.noteId ? "20000" : "8000"),
                    "-h", "string:x-zone-c-style:" + st, summary, body];
        if (!e.noteId) { Quickshell.execDetached(["notify-send"].concat(args)); return; }
        // linked to a note: an "Mở ghi chú" button that opens it in the bar's notes panel
        Quickshell.execDetached(["bash", "-c", 'nid=$1; lbl=$2; shift 2; a=$(notify-send -A "open=$lbl" "$@"); [ "$a" = open ] && zone-c ipc call notes show "$nid"',
                                 "_", e.noteId, Fz.tr("Mở ghi chú")].concat(args));
    }

    // Reminders: notify once per occurrence, `remind` minutes before the event starts
    property var notified: ({})
    Timer {
        interval: 15000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let now = new Date();
            for (let e of root.on(now)) {
                if (!e.time || !(e.remind > 0 || e.atTime)) continue;
                let p = e.time.split(":"), t = new Date(now);
                t.setHours(Number(p[0]), Number(p[1]), 0, 0);
                let tag = e.id + "@" + e.date;
                if (e.remind > 0 && now >= t - e.remind * 60000 && now < t && !root.notified[tag]) {
                    root.notified[tag] = true;
                    let m = Math.max(1, Math.round((t - now) / 60000));
                    root.notify(e, e.title + " · " + e.time, Fz.tr("Còn ") + m + Fz.tr(" phút") + (root.detail(e) ? " — " + root.detail(e) : ""));
                }
                // atTime: one more notification when the time comes (reminders set from a note)
                if (e.atTime && now >= t && now - t < 3 * 60000 && !root.notified[tag + "!"]) {
                    root.notified[tag + "!"] = true;
                    root.notify(e, e.title + " · " + e.time, root.detail(e) || Fz.tr("Đến giờ rồi"));
                }
            }
        }
    }

    FileView {
        id: store
        path: root.file
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { let v = JSON.parse(text()); root.events = Array.isArray(v) ? v : []; } catch (e) { root.events = []; } }
        onLoadFailed: root.events = []
    }
    function save() {
        if (!file) return;
        Quickshell.execDetached(["bash", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "_", file, JSON.stringify(events)]);
    }
}
