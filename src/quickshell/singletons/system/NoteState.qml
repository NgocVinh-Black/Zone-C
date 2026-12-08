pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ghi chú nhanh trên thanh bar: danh sách ghi chú (lưu ở ~/.local/state/zone-c/notes.json)
// và trạng thái mở bảng – hover vào icon thì hiện, click icon (hoặc gõ vào) thì ghim lại.
Singleton {
    id: root

    // ---------- dữ liệu ----------
    property var notes: []          // [{ id, text, t }] – mới sửa lên đầu
    property string currentId: ""
    readonly property var current: notes.find(n => n.id === currentId) || null
    property bool loaded: false
    signal externalChange()         // ghi chú bị đổi từ máy khác / Notion

    function title(n) {
        let l = String(n.text || "").split("\n").find(x => x.trim() !== "");
        return l ? l.trim() : "Ghi chú trống";
    }
    function add() {
        let n = { id: String(Date.now()), text: "", t: Date.now() };
        notes = [n].concat(notes);
        currentId = n.id;
        save();
        return n;
    }
    function setText(id, txt) {
        let i = notes.findIndex(n => n.id === id);
        if (i === -1 || notes[i].text === txt) return;
        let a = notes.slice();
        a[i] = { id: id, text: txt, t: Date.now() };
        notes = a;
        saveTimer.restart();
    }
    function remove(id) {
        let a = notes.filter(n => n.id !== id);
        notes = a;
        if (currentId === id) currentId = a.length ? a[0].id : "";
        save();
    }
    function save() { saveTimer.stop(); file.setText(JSON.stringify(notes, null, 1)); }
    Timer { id: saveTimer; interval: 600; onTriggered: root.save() }

    FileView {
        id: file
        path: (Quickshell.env("QS_STATE_DIR") || (Quickshell.env("HOME") + "/.local/state/zone-c")) + "/notes.json"
        printErrors: false
        // file đổi từ bên ngoài (zone-c-notion kéo từ Notion về): nạp lại
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let a;
            try { a = JSON.parse(text()); } catch (e) { a = null; }
            if (!root.loaded) {
                root.notes = Array.isArray(a) ? a : [];
            } else {
                // file đang ghi dở / đang có chữ chưa lưu / chính mình vừa ghi: giữ nguyên
                if (!Array.isArray(a) || saveTimer.running || JSON.stringify(a) === JSON.stringify(root.notes)) return;
                root.notes = a;
                root.externalChange();
            }
            if (!root.notes.find(n => n.id === root.currentId)) root.currentId = root.notes.length ? root.notes[0].id : "";
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }

    // ---------- kích thước bảng (kéo ở góc/cạnh, nhớ giữa các lần mở) ----------
    property real w: 520
    property real h: 400
    function saveUi() { uiFile.setText(JSON.stringify({ w: Math.round(w), h: Math.round(h) })); }
    FileView {
        id: uiFile
        path: (Quickshell.env("QS_STATE_DIR") || (Quickshell.env("HOME") + "/.local/state/zone-c")) + "/notes_ui.json"
        printErrors: false
        onLoaded: { try { let o = JSON.parse(text()); if (o.w > 0) root.w = o.w; if (o.h > 0) root.h = o.h; } catch (e) {} }
    }

    // ---------- mở / đóng ----------
    property bool barHover: false     // chuột trên icon ở bar
    property bool panelHover: false   // chuột trên bảng
    property bool pinned: false       // đã click icon / đang gõ: không tự đóng khi rời chuột
    property real anchorX: 0          // tâm icon (toạ độ màn hình)
    property real anchorY: 0          // đáy bar
    property bool open: false

    readonly property bool wanted: barHover || panelHover || pinned
    onWantedChanged: {
        if (wanted) { closeTimer.stop(); hoverTimer.restart(); }
        else { hoverTimer.stop(); closeTimer.restart(); }
    }
    Timer { id: hoverTimer; interval: 180; onTriggered: if (root.wanted) root.open = true }
    Timer { id: closeTimer; interval: 350; onTriggered: if (!root.wanted) root.open = false }

    function toggle() {
        if (open && pinned) { close(); return; }
        pinned = true; open = true;
    }
    // mở thẳng một ghi chú (từ thông báo nhắc việc / từ lịch)
    function show(id) {
        if (notes.find(n => n.id === id)) currentId = id;
        pinned = true; open = true;
    }
    function close() { pinned = false; panelHover = false; open = false; }

    IpcHandler {
        target: "notes"
        function toggle(): void { root.toggle(); }
        function close(): void { root.close(); }
        function show(id: string): void { root.show(id); }
    }
}
