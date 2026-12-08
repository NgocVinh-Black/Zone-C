import QtQuick

// `.btn`, `.btn.pri`, `.btn.danger`: text button, optional leading icon.
Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    property real iconSize: 15
    property string kind: ""          // "" | "pri" | "danger"
    property real fontSize: 13
    property real padX: 14
    property bool iconRight: false     // icon after the label (e.g. "Tiếp tục →")
    property bool hovered: mouse.containsMouse
    signal clicked()

    implicitHeight: 36
    // width from the label's natural size (not row.implicitWidth) so a narrower width can elide the label
    readonly property real iconW: icon !== "" ? iconSize + (text !== "" ? 7 : 0) : 0
    implicitWidth: iconW + (text !== "" ? label.implicitWidth : 0) + padX * 2
    radius: 11
    color: kind === "pri" ? (hovered ? Fz.hi : Fz.acc)
         : kind === "danger" ? Fz.redA(0.16)
         : Fz.fg(hovered ? 0.12 : 0.06)
    border.width: kind === "pri" ? 0 : 1
    border.color: kind === "danger" ? Fz.redA(0.3) : Fz.line2
    readonly property color fgColor: kind === "pri" ? Fz.ink : kind === "danger" ? Fz.redTx : Fz.tx

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        layoutDirection: root.iconRight ? Qt.RightToLeft : Qt.LeftToRight
        FIcon { visible: root.icon !== ""; name: root.icon; size: root.iconSize; color: root.fgColor; anchors.verticalCenter: parent.verticalCenter }
        FText { id: label; visible: root.text !== ""; text: root.text; elide: Text.ElideRight
                width: Math.max(0, Math.min(implicitWidth, root.width - root.padX * 2 - root.iconW)); color: root.fgColor; px: root.fontSize; weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
