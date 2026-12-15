// A 24×24 line icon from an SVG path (same paths as the design mockups).
import QtQuick
import QtQuick.Shapes

Item {
    id: icon
    property string d: ""
    property color color: "white"
    property real stroke: 1.9
    width: 24; height: 24

    Shape {
        width: 24; height: 24
        scale: icon.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: icon.color
            strokeWidth: icon.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: icon.d }
        }
    }
}
