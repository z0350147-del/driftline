import QtQuick

// крапля, що з'єднана з островом "водою"; малює відеокарта
Item {
    id: g
    property rect island
    property rect drop
    property real islandRadius: 20
    property real dropRadius: 38
    property real stick: 0
    property color color: "#000000"
    ShaderEffect {
        x: Math.min(g.island.x, g.drop.x) - 40
        y: Math.min(g.island.y, g.drop.y) - 20
        width: Math.max(g.island.x + g.island.width, g.drop.x + g.drop.width) + 40 - x
        height: Math.max(g.island.y + g.island.height, g.drop.y + g.drop.height) + 40 - y
        property size res: Qt.size(width, height)
        property vector4d a: Qt.vector4d(g.island.x - x, g.island.y - y, g.island.width, g.island.height)
        property vector4d b: Qt.vector4d(g.drop.x - x, g.drop.y - y, g.drop.width, g.drop.height)
        property real ra: g.islandRadius
        property real rb: g.dropRadius
        property real k: g.stick
        property color tint: g.color
        fragmentShader: Qt.resolvedUrl("../../shaders/goo.frag.qsb")
    }
}
