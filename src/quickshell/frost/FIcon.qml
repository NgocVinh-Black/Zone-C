import QtQuick
import QtQuick.Shapes
import "../"
import "Icons.js" as Icons

// Stroke icon drawn from the design's inline SVG symbols (frost/Icons.js), like `.ic` in zone.css:
// no fill, currentColor stroke 1.75, round caps and joins.
Item {
    id: root
    property string name: ""
    property real size: 17
    property color color: Fz.tx
    property real strokeWidth: 1.75

    // Logo ZC (thanh bar, Settings, About, khoa may...): dung anh assets/logo-mark.png thay vi icon vector.
    // "l-zc" la icon du phong cho app trong Overview nen giu dang vector.
    readonly property bool isLogo: name !== "l-zc" && (name === "zc" || name.endsWith("-zc"))
    readonly property var icon: isLogo ? null : Icons.get(name)
    readonly property real _vb: icon ? icon.vb[2] : 24

    implicitWidth: isLogo ? size * 1.7 : size
    implicitHeight: size

    Image {
        visible: root.isLogo
        anchors.centerIn: parent
        width: root.size * 1.7
        height: root.size
        source: root.isLogo && Caching.zoneCDir ? "file://" + Caching.zoneCDir + "/assets/logo-mark.png" : ""
        sourceSize.width: 512
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }

    Item {
        width: root._vb
        height: root._vb
        scale: root.size / root._vb
        transformOrigin: Item.TopLeft

        Repeater {
            model: root.icon ? root.icon.parts : []
            delegate: Shape {
                required property var modelData
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: modelData.fill ? root.color : "transparent"
                    strokeColor: modelData.stroke ? root.color : "transparent"
                    strokeWidth: modelData.stroke ? (modelData.sw !== null ? modelData.sw : root.strokeWidth) : -1
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: modelData.d }
                }
            }
        }
    }
}
