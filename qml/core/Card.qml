import QtQuick
Rectangle {
    property var cfg
    radius: cfg.cardRadius
    color: cfg.cardColor
    border { width: 1; color: Theme.fade(0.1) }
}
