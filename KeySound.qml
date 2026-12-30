import QtQuick

// кладеться всередину поля вводу: кожна натиснута літера тихо стукає
Item {
    id: k
    property int was: 0
    Connections {
        target: k.parent
        function onTextEdited() { const n = k.parent.length; Sfx.key(n < k.was || n === 0); k.was = n }
        function onTextChanged() { if (k.parent.length === 0) k.was = 0 }
    }
}
