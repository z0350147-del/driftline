import QtQuick
import QtQuick.Shapes

Item {
    id: g
    property string path
    property color tint: "#ffffff"
    width: 20; height: 20
    Shape { width: 24; height: 24; scale: g.width / 24; transformOrigin: Item.TopLeft; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: g.tint; strokeWidth: 1.9; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: g.path } } }
}
