pragma Singleton
import Quickshell
import QtCore
import QtQuick

// теки людини: в іншій мові системи вони звуться інакше (Bilder, Відео, Pobrane)
Singleton {
    function at(kind) { return decodeURIComponent(String(StandardPaths.writableLocation(kind)).replace(/^file:\/\//, "")) }
    readonly property string home: Quickshell.env("HOME")
    readonly property string pics: at(StandardPaths.PicturesLocation)
    readonly property string videos: at(StandardPaths.MoviesLocation)
    readonly property string downloads: at(StandardPaths.DownloadLocation)
}
