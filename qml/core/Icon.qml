import QtQuick
import QtQuick.Shapes

Item {
    id: i
    property string name
    property color tint: Theme.text
    property bool solid: false
    width: 20; height: 20
    readonly property var paths: ({
        spark: "M11 3 C11.7 8.6 13.4 10.3 19 11 C13.4 11.7 11.7 13.4 11 19 C10.3 13.4 8.6 11.7 3 11 C8.6 10.3 10.3 8.6 11 3 Z M19 16 V21 M16.5 18.5 H21.5",
        send: "M12 20 V5 M5.5 11.5 L12 5 L18.5 11.5",
        puzzle: "M4 8 H8.6 A2.4 2.4 0 1 1 13.4 8 H18 V12.6 A2.4 2.4 0 1 1 18 17.4 V21 H4 Z",
        heart: "M12 20 C5.5 15.6 3 12.4 3 8.9 A4.7 4.7 0 0 1 12 7.1 A4.7 4.7 0 0 1 21 8.9 C21 12.4 18.5 15.6 12 20 Z",
        share: "M15.5 5.5 A2.5 2.5 0 1 0 20.5 5.5 A2.5 2.5 0 1 0 15.5 5.5 M15.5 18.5 A2.5 2.5 0 1 0 20.5 18.5 A2.5 2.5 0 1 0 15.5 18.5 M3.5 12 A2.5 2.5 0 1 0 8.5 12 A2.5 2.5 0 1 0 3.5 12 M8.2 10.8 L15.8 6.7 M8.2 13.2 L15.8 17.3",
        mouse: "M12 3 A6 6 0 0 1 18 9 V15 A6 6 0 0 1 6 15 V9 A6 6 0 0 1 12 3 Z M12 7 V10.5",
        head: "M4 17 V12 A8 8 0 0 1 20 12 V17 M4 14 H7.5 V20 H4 Z M16.5 14 H20 V20 H16.5 Z",
        board: "M2.5 6 H21.5 V18 H2.5 Z M6 10 H6.1 M10 10 H10.1 M14 10 H14.1 M18 10 H18.1 M7.5 14.5 H16.5",
        drive: "M7 9 H17 V21 H7 Z M9 9 V3 H15 V9 M11 6 H11.1 M13 6 H13.1",
        phone: "M7 2.5 H17 V21.5 H7 Z M11 18.5 H13",
        crop: "M7 2 V17 H22 M2 7 H17 V22",
        pen: "M4 20 L5 15.5 L16 4.5 L19.5 8 L8.5 19 Z M13.5 7 L17 10.5",
        video: "M3 6 H15 V18 H3 Z M15 10.5 L21 7 V17 L15 13.5",
        mic: "M9 5.5 A3 3 0 0 1 15 5.5 V11 A3 3 0 0 1 9 11 Z M5.5 11 A6.5 6.5 0 0 0 18.5 11 M12 17.5 V21 M8.5 21 H15.5",
        cursor: "M6 3 L18 12 L12.5 13 L15.5 19 L13 20 L10 14.2 L6 18 Z",
        help: "M12 3 A9 9 0 1 0 12.01 3 M9.3 9.5 A2.8 2.8 0 1 1 12.8 12.2 C12.2 12.5 12 13 12 13.8 M12 17 H12.1",
        search: "M4 10.5 A6.5 6.5 0 1 0 17 10.5 A6.5 6.5 0 1 0 4 10.5 M15.5 15.5 L20.5 20.5",
        island: "M7 5 H17 A3.5 3.5 0 0 1 17 12 H7 A3.5 3.5 0 0 1 7 5 Z M8 8.5 H8.1 M11 8.5 H16 M5 17 H19",
        menu: "M4 4 H20 V9 H4 Z M4 13 H11 V20 H4 Z M15 13 H20 V20 H15 Z",
        dock: "M3 4 H21 V20 H3 Z M7 16 H17 M8 12.5 H8.1 M12 12.5 H12.1 M16 12.5 H16.1",
        star: "M12 3.5 L14.6 9 L20.5 9.7 L16.1 13.7 L17.3 19.6 L12 16.6 L6.7 19.6 L7.9 13.7 L3.5 9.7 L9.4 9 Z",
        wave: "M3 9 C6 5 9 5 12 9 C15 13 18 13 21 9 M3 16 C6 12 9 12 12 16 C15 20 18 20 21 16",
        folder: "M3 6 H9.5 L11.5 8.5 H21 V19 H3 Z",
        dice: "M4 4 H20 V20 H4 Z M8.5 8.5 H8.6 M15.5 8.5 H15.6 M12 12 H12.1 M8.5 15.5 H8.6 M15.5 15.5 H15.6",
        check: "M5 12.5 L10 17.5 L19 7",
        cloud: "M7 18 H17 A4 4 0 0 0 17 10 A5.5 5.5 0 0 0 6.5 9 A4.5 4.5 0 0 0 7 18 Z",
        timer: "M12 5 A8 8 0 1 0 12.01 5 M12 9 V13 L15 15 M9 2 H15",
        down: "M12 3 V16 M6 11 L12 17 L18 11 M5 21 H19",
        bolt: "M13 2 L5 14 H11 L10 22 L19 10 H13 Z",
        rec: "M12 6 A6 6 0 1 0 12.01 6 Z",
        bell: "M6 17 V11 A6 6 0 0 1 18 11 V17 L20 19 H4 Z M10 21 H14",
        calendar: "M4 6 H20 V20 H4 Z M4 10 H20 M8 3 V7 M16 3 V7",
        palette: "M12 3 A9 9 0 1 0 12 21 C15 21 12 17 15 16 C18 15 21 17 21 12 A9 9 0 0 0 12 3 Z M7.5 11 H7.6 M10 7.5 H10.1 M15 8 H15.1",
        play: "M8 5 L19 12 L8 19 Z",
        pause: "M8 5 V19 M16 5 V19",
        next: "M6 5 L15 12 L6 19 Z M18 5 V19",
        prev: "M18 5 L9 12 L18 19 Z M6 5 V19",
        volume: "M3 9 H7 L12 5 V19 L7 15 H3 Z M15.5 9 Q17.5 12 15.5 15 M18.5 6.5 Q22.5 12 18.5 17.5",
        mute: "M3 9 H7 L12 5 V19 L7 15 H3 Z M16 9.5 L21 14.5 M21 9.5 L16 14.5",
        net: "M9 3 H15 V9 H9 Z M3 15 H9 V21 H3 Z M15 15 H21 V21 H15 Z M12 9 V12 M6 15 V12 H18 V15",
        bt: "M7 7 L17 17 L12 21 V3 L17 7 L7 17",
        moon: "M20 14 A8 8 0 1 1 10 4 A6.5 6.5 0 0 0 20 14 Z",
        sun: "M8 12 A4 4 0 1 0 16 12 A4 4 0 1 0 8 12 M12 2 V4 M12 20 V22 M2 12 H4 M20 12 H22 M5 5 L6.5 6.5 M17.5 17.5 L19 19 M19 5 L17.5 6.5 M6.5 17.5 L5 19",
        apps: "M4 4 H10 V10 H4 Z M14 4 H20 V10 H14 Z M4 14 H10 V20 H4 Z M14 14 H20 V20 H14 Z",
        shot: "M4 8 H7.5 L9 5.5 H15 L16.5 8 H20 V19 H4 Z M8.5 13 A3.5 3.5 0 1 0 15.5 13 A3.5 3.5 0 1 0 8.5 13",
        image: "M4 5 H20 V19 H4 Z M4 16 L9 11 L13 15 L16 12 L20 16",
        tune: "M4 7 H20 M4 17 H20 M9 4 V10 M15 14 V20",
        eye: "M2 12 C5 6 8.5 4.5 12 4.5 C15.5 4.5 19 6 22 12 C19 18 15.5 19.5 12 19.5 C8.5 19.5 5 18 2 12 Z M9 12 A3 3 0 1 0 15 12 A3 3 0 1 0 9 12",
        power: "M12 3 V12 M7 6.5 A8 8 0 1 0 17 6.5",
        restart: "M19 12 A7 7 0 1 1 16.5 6.6 M17 3 V7 H13",
        user: "M8 8 A4 4 0 1 0 16 8 A4 4 0 1 0 8 8 M4 21 C4 16 7 14 12 14 C17 14 20 16 20 21",
        lock: "M6 11 H18 V21 H6 Z M8.5 11 V7.5 A3.5 3.5 0 0 1 15.5 7.5 V11",
        arrow: "M4 12 H19 M13 6 L19 12 L13 18",
        note: "M9 18 V5 L19 3 V16 M9 18 A3 3 0 1 1 3 18 A3 3 0 1 1 9 18 M19 16 A3 3 0 1 1 13 16 A3 3 0 1 1 19 16",
        shield: "M12 3 L19.5 6 V11.5 C19.5 16 16.5 19.5 12 21 C7.5 19.5 4.5 16 4.5 11.5 V6 Z M9 12 L11.2 14.2 L15.2 9.8",
        pipette: "M14 6.5 L17.5 10 M12.5 8 L4.5 16 V19.5 H8 L16 11.5 M14.5 7 L16.8 4.7 A2 2 0 0 1 19.5 7.4 L17 9.7",
        smile: "M12 3 A9 9 0 1 0 12.01 3 M8 14 C9.5 17 14.5 17 16 14 M9 9.5 H9.1 M15 9.5 H15.1",
        half: "M12 3 A9 9 0 1 0 12.01 3 M12 3 V21 M12 7 L16.5 9 M12 12 H21 M12 17 L16.5 15",
        usb: "M12 3 V19 M9 6 L12 3 L15 6 M12 14 L7 11 V8 M12 16 L17 13 V10 M10 20 A2 2 0 1 0 14 20 A2 2 0 1 0 10 20",
        clip: "M8 5 H5 V21 H19 V5 H16 M8 3 H16 V7 H8 Z M8.5 12 H15.5 M8.5 16 H13",
        text: "M5 7 V5 H19 V7 M12 5 V19 M9 19 H15",
        full: "M4 9 V4 H9 M15 4 H20 V9 M20 15 V20 H15 M9 20 H4 V15",
        trash: "M4 7 H20 M9 7 V4 H15 V7 M6 7 L7 20 H17 L18 7 M10 11 V16 M14 11 V16",
        window: "M4 5 H20 V19 H4 Z M4 9 H20",
        file: "M6 3 H14 L19 8 V21 H6 Z M14 3 V8 H19",
        calc: "M6 3 H18 V21 H6 Z M9 7 H15 M9 12 H9.1 M12 12 H12.1 M15 12 H15.1 M9 16 H9.1 M12 16 H12.1 M15 16 H15.1",
        globe: "M3 12 A9 9 0 1 0 21 12 A9 9 0 1 0 3 12 M3 12 H21 M12 3 C8 8 8 16 12 21 C16 16 16 8 12 3",
        back: "M20 12 H5 M11 6 L5 12 L11 18",
        copy: "M9 9 H20 V20 H9 Z M15 9 V4 H4 V15 H9",
        grid: "M4 4 H11 V9 H4 Z M4 13 H11 V20 H4 Z M15 4 H20 V13 H15 Z M15 17 H20 V20 H15 Z",
        desk: "M3 4 H21 V16 H3 Z M8 20 H16 M12 16 V20",
        fill: "M4 4 H20 V20 H4 Z M4 14 L14 4 M4 20 L20 4 M10 20 L20 10",
        keys: "M3 6 H21 V18 H3 Z M7 10 H8 M11.5 10 H12.5 M16 10 H17 M8 14 H16"
    })
    Shape {
        width: 24; height: 24
        scale: i.width / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: i.tint; strokeWidth: 1.8; fillColor: i.solid ? i.tint : "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: i.paths[i.name] ?? "" }
        }
    }
}
