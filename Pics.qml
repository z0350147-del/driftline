import QtQuick
import Qt.labs.folderlistmodel

// картинки з теки. Коли теки нема, Qt мовчки бере робочу теку панелі, тому тоді не пропускаємо нічого
FolderListModel {
    property string dir
    readonly property string want: "file://" + encodeURI(dir).replace(/#/g, "%23").replace(/\?/g, "%3F")
    property bool missing: !dir
    function plain(u) { return decodeURIComponent(u.toString()).replace(/\/+$/, "") }
    // про підміну Qt не сповіщає, тож звіряємо самі
    function check() { missing = !dir || plain(folder) !== plain(want) }
    onFolderChanged: check()
    Component.onCompleted: check()
    folder: want
    showDirs: false; caseSensitive: false
    nameFilters: missing ? ["/"] : ["*.jpg", "*.jpeg", "*.png", "*.webp"]
}
