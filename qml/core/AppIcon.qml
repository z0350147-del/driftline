import Quickshell
import QtQuick

// значок програми. Беремо великий і зменшуємо: так він чіткий, коли віджет чи кнопку збільшено
Image {
    property string icon
    sourceSize: Qt.size(256, 256); mipmap: true; smooth: true; fillMode: Image.PreserveAspectFit
    source: Quickshell.iconPath(icon, "application-x-executable")
}
