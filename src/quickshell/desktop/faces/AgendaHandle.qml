import QtQuick
import "../../"
import "../../frost"

// Resize handle of the desktop agenda card (Today.qml): an edge or a bottom corner.
MouseArea {
    id: h
    required property var card
    property bool atLeft: false
    property bool atRight: false
    property bool atBottom: false
    readonly property bool active: containsMouse || pressed
    visible: !card.deskEditing
    z: 50
    hoverEnabled: true
    cursorShape: atBottom && (atLeft || atRight) ? ((atLeft ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor))
               : atBottom ? Qt.SizeVerCursor : Qt.SizeHorCursor
    property real sx; property real sy; property real sw; property real sh
    onPressed: m => {
        let p = mapToItem(null, m.x, m.y);
        sx = p.x; sy = p.y; sw = card.cw; sh = card.height / 1;
        card.resizing = true;
    }
    onPositionChanged: m => {
        if (!pressed) return;
        let p = mapToItem(null, m.x, m.y);
        let dx = p.x - sx, dy = p.y - sy, sc = card.slotScale;
        if (atLeft || atRight) {
            let w = Math.round(Math.max(300, Math.min(1000, sw + (atLeft ? -dx : dx) / sc)));
            let grow = (w - sw) * sc;                     // screen px the width changed by
            // the slot keeps its anchored edge; shift the card so the edge not being dragged stays put
            if (card.rightAnchored) card.dragShift = atRight ? grow : 0;
            else card.dragShift = atLeft ? -grow : 0;
            card.cw = w;
        }
        if (atBottom) card.ch = Math.round(Math.max(180, Math.min(1200, sh + dy / sc)));
    }
    onReleased: { card.resizing = false; card.commitResize(); }
    onDoubleClicked: if (atBottom) { card.ch = 0; card.commitResize(); }
}
