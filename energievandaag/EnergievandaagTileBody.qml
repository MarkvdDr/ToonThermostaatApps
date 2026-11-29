import QtQuick 2.1
import qb.components 1.0

Item {
    id: body
    width: 230
    height: 158
    anchors.centerIn: parent
    // Eén referentie-indeling die meeschaalt met de tegelmaat; geen modelcheck.
    scale: Math.min(parent.width / 230, parent.height / 158)

    property bool dimmed: false
    property string title: ""
    property string unit: ""
    property real value: 0
    property string iconNormal: ""
    property string iconDim: ""
    property color accent: "#0E7C93"
    property var bars: []
    property int level: -1
    property string trend: ""
    property real reference: NaN
    property real chartScale: NaN

    // Keuzes uit het instellingenscherm (tandwiel in het detailscherm).
    property bool showCost: false
    property string costText: ""
    property bool showAverage: true
    property bool showChart: true

    // Verticale indeling (referentie 230x158). Met grafiek blijft de opbouw
    // zoals voorheen; de grafiek vult de ruimte onder de waarde en de
    // hulptekst. Zonder grafiek staan waarde en hulptekst verticaal
    // gecentreerd in de ruimte onder de kop.
    readonly property real regionTop: 36
    readonly property real regionBottom: 146
    readonly property real valueHeight: 40
    readonly property real helpHeight: 15
    readonly property real stackHeight: valueHeight + (showAverage ? 4 + helpHeight : 0)
    readonly property real valueY: showChart ? regionTop
                                   : regionTop + (regionBottom - regionTop - stackHeight) / 2
    readonly property real helpY: valueY + valueHeight + 4
    readonly property real chartHeight: showChart ? (showAverage ? 44 : 62) : 0

    readonly property color primaryColor: dimmed ? "#FFFFFF" : "#1F2430"
    readonly property color secondaryColor: dimmed ? "#A8AFBB" : "#4B5361"
    readonly property color avgLineColor: dimmed ? "#8A919E" : "#1F2430"
    readonly property color pastBarColor: dimmed ? "#5E6572" : "#9AA3B2"
    readonly property color chipColor: dimmed ? "#2A2E36"
                                      : (level === 0 ? "#DDF3E4"
                                      : (level === 4 ? "#FFF1D6" : "#E8EAEE"))
    readonly property color chipTextColor: dimmed ? "#FFFFFF"
                                          : (level === 0 ? "#14663A"
                                          : (level === 4 ? "#6B4200" : "#1F2430"))

    // ---- Kop: icoon, naam en verschil-chip --------------------------------
    Item {
        id: header
        x: 12; y: 10
        width: body.width - 24
        height: 22

        Image {
            id: icon
            x: 0; y: 1; width: 20; height: 20
            source: body.dimmed ? body.iconDim : body.iconNormal
            fillMode: Image.PreserveAspectFit
        }

        Rectangle {
            id: chip
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: chipText.implicitWidth + 14
            height: 20; radius: 10
            visible: body.level >= 0 && body.trend !== ""
            color: body.chipColor
            Text {
                id: chipText
                anchors.centerIn: parent
                text: body.trend
                font.pixelSize: 12
                font.family: qfont.semiBold.name
                color: body.chipTextColor
            }
        }

        Text {
            id: label
            anchors.left: icon.right
            anchors.leftMargin: 8
            anchors.right: chip.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: body.title
            font.pixelSize: 13
            font.family: qfont.semiBold.name
            color: body.primaryColor
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    // ---- Grote waarde, eenheid en (optioneel) de kosten ---------------------
    Item {
        id: valueRow
        x: 12; y: body.valueY
        width: body.width - 24
        height: body.valueHeight

        // Onzichtbare meting op de volle lettergrootte: past het getal samen met
        // eenheid en kostenbedrag niet, dan wordt het getal evenredig kleiner
        // (minimaal 50%) in plaats van afgekapt.
        Text {
            id: valMeasure
            visible: false
            text: valTxt.text
            font.pixelSize: 36
            font.family: qfont.semiBold.name
        }
        property real costReserve: body.showCost ? costTxt.implicitWidth + 10 : 0
        property real room: width - unitTxt.implicitWidth - 4 - costReserve
        property real fit: valMeasure.implicitWidth > room && valMeasure.implicitWidth > 0
                           ? Math.max(0.5, room / valMeasure.implicitWidth) : 1

        Text {
            id: valTxt
            x: 0
            height: parent.height
            text: app.nl(body.value, 2)
            font.pixelSize: Math.floor(36 * valueRow.fit)
            font.family: qfont.semiBold.name
            verticalAlignment: Text.AlignVCenter
            color: body.dimmed ? "#FFFFFF" : body.accent
            maximumLineCount: 1
        }

        Text {
            id: unitTxt
            anchors.left: valTxt.right
            anchors.leftMargin: 4
            anchors.baseline: valTxt.baseline
            text: body.unit
            font.pixelSize: 16
            font.family: qfont.semiBold.name
            color: body.dimmed ? "#FFFFFF" : body.accent
        }

        // Kosten rechts op dezelfde basislijn als het getal.
        Text {
            id: costTxt
            visible: body.showCost
            anchors.right: parent.right
            anchors.baseline: valTxt.baseline
            text: body.costText
            font.pixelSize: 20
            font.family: qfont.semiBold.name
            color: body.primaryColor
            maximumLineCount: 1
        }
    }

    // ---- Hulptekst: gemiddelde en periode ---------------------------------
    Text {
        id: help
        visible: body.showAverage
        x: 12; y: body.helpY
        width: body.width - 24
        height: body.helpHeight
        text: app.tileHelpText(body.reference, body.unit)
        font.pixelSize: 12
        font.family: qfont.regular.name
        verticalAlignment: Text.AlignVCenter
        color: body.secondaryColor
        elide: Text.ElideRight
        maximumLineCount: 1
    }

    // ---- Afwijkingsgrafiek, onderaan verankerd ----------------------------
    Item {
        id: miniChart
        visible: body.showChart
        x: 12
        y: body.height - height - 12
        width: body.width - 24
        height: body.chartHeight

        property real avg: body.reference
        property real scale: body.chartScale
        property real half: height / 2
        property bool ready: !isNaN(avg) && avg > 0 && !isNaN(scale) && scale > 0
        property real cap: body.bars.length < 4 ? 44 : body.bars.length < 8 ? 32 : 9999
        property real gap: body.bars.length < 8 ? 4 : body.bars.length < 15 ? 3 : 2
        property real barWidth: body.bars.length > 0
                                  ? Math.min(cap, (width - (body.bars.length - 1) * gap) / body.bars.length)
                                  : 0
        property real startX: body.bars.length > 0
                              ? (width - (body.bars.length * barWidth + (body.bars.length - 1) * gap)) / 2
                              : 0

        // Gestippelde gemiddeldelijn over de volle breedte.
        Repeater {
            model: body.showChart ? Math.ceil(miniChart.width / 12) : 0
            Rectangle {
                x: index * 12
                y: miniChart.half - 0.5
                width: Math.max(0, Math.min(6, miniChart.width - x))
                height: 1
                color: body.avgLineColor
                opacity: 0.8
                visible: miniChart.ready
            }
        }

        Repeater {
            model: body.showChart ? body.bars : []
            Item {
                x: miniChart.startX + index * (miniChart.barWidth + miniChart.gap)
                width: miniChart.barWidth
                height: miniChart.height

                property real diff: modelData.value - miniChart.avg
                property bool up: diff >= 0
                property real bh: miniChart.ready && modelData.valid
                                 ? Math.max(2, Math.abs(diff) / miniChart.scale * miniChart.half)
                                 : 1

                Rectangle {
                    width: parent.width
                    height: parent.bh
                    y: miniChart.ready && modelData.valid
                       ? (parent.up ? miniChart.half - height : miniChart.half)
                       : miniChart.half - height / 2
                    radius: 2
                    color: !modelData.valid ? (body.dimmed ? "#33FFFFFF" : "#E8EAEE")
                           : index === body.bars.length - 1 ? (body.dimmed ? "#FFFFFF" : body.accent)
                           : body.pastBarColor
                }
            }
        }
    }
}
