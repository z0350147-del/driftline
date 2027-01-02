import QtQuick
import qs.qml.core

// цифри поверх гри. Без тла вони мають читатись і на білому: тонкий темний обвід
T {
    property var cfg
    font { pixelSize: cfg.gameSize; bold: true }
    color: "#ffffff"; style: cfg.gameFade > 0.5 ? Text.Outline : Text.Normal; styleColor: "#a0000000"
}
