import QtQuick 2.1

// Balk met vijf segmenten: veel minder | minder | gelijk | meer | veel meer
// dan de vergelijkingsperiode. Het actieve segment is gekleurd en groter, de rest is
// een vage schaduw in idleColor. level -1 = onbekend (alles vaag).
Item {
    id: indicator
    height: 10

    property int level: -1
    property color idleColor: "#565656"
    property real idleOpacity: 0.2
    property int gap: 3
    // Niet "colors" noemen: dat is een globale Toon-property.
    property var levelColors: ["#2e9e4f", "#8cc152", "#f2c230", "#f08a24", "#d9423a"]

    Repeater {
        model: 5
        Rectangle {
            property bool active: indicator.level === index
            width: (indicator.width - 4 * indicator.gap) / 5
            // Het actieve segment vult de balk; de overige segmenten zijn
            // ongeveer 60% hoog. Op Toon 1 blijft dat 6 van 10 pixels.
            height: active ? indicator.height : indicator.height * 0.6
            x: index * (width + indicator.gap)
            y: (indicator.height - height) / 2
            radius: height / 2
            color: active ? indicator.levelColors[index] : indicator.idleColor
            opacity: active ? 1.0 : indicator.idleOpacity
        }
    }
}
