import QtQuick
import qs.qml.core

// плашка: значок ліворуч, два рядки праворуч
Item {
    id: c
    property string title
    property string sub
    default property alias icon: slot.data
    anchors.fill: parent
    Item { id: slot; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52 }
    T { x: 86; y: 19; width: c.width - 102; text: c.title; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; height: 24; verticalAlignment: Text.AlignVCenter; font { family: Theme.display; pixelSize: 16; weight: 600 } }
    T { x: 86; y: 45; width: c.width - 102; text: c.sub; opacity: 0.7; font.pixelSize: 13 }
}
