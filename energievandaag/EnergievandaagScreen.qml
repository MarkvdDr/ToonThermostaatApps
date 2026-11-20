import QtQuick 2.1
import qb.components 1.0

Screen {
    id: detailScreen
    // De Screen vult het schermgedeelte van de Toon; zonder deze anker heeft
    // de root geen afmetingen en kan de schaal hieronder niet berekend worden.
    anchors.fill: parent
    // Het ontwerp heeft een eigen koptekst; de titelbalk van de Toon blijft
    // daarom leeg en de bijbehorende knoppen zijn uitgeschakeld.
    screenTitle: ""
    hasBackButton: false
    hasHomeButton: false
    onShown: {
        app.forceSync();
        tariffPanelOpen = false;
        headerDate = app.dateLabel();
        // De Stage kan bij het openen de standaardknoppen aanzetten; daarom
        // hier opnieuw uitzetten, zoals de ToonStore-schermen doen.
        hasBackButton = false;
        hasHomeButton = false;
    }

    property bool tariffPanelOpen: false
    property string headerDate: app.dateLabel()

    Component.onCompleted: {
        // Beide modellen horen 800x480 te zijn; wijkt de werkelijke maat sterk
        // af, dan is dat een firmware- of emulatorafwijking. Eenmalig melden,
        // zonder de layout te breken.
        var w = width > 0 ? width : (parent ? parent.width : 0);
        var h = height > 0 ? height : (parent ? parent.height : 0);
        if (w > 0 && h > 0 && (w < 800 || h < 480 || Math.abs(w / h - 800 / 480) > 0.05))
            console.warn("Energievandaag: onverwachte schermafmeting " + w + "x" + h);
    }

    function goHome() {
        // stage is de globale Toon-navigatie. De hide()-terugval houdt de knop
        // bruikbaar wanneer een ander platform stage niet aanbiedt.
        if (typeof stage !== "undefined" && stage && stage.navigateHome)
            stage.navigateHome();
        else
            hide();
    }

    // De achtergrond vult het hele scherm, ook als de referentiestage op een
    // groter scherm gecentreerd staat.
    Rectangle {
        anchors.fill: parent
        color: "#DDDDDD"
    }

    Item {
        id: detailStage
        width: 800
        height: 480
        x: 0
        y: 0
        // Schaal de 800×480 referentielaag evenredig naar de werkelijke
        // schermroot (800×480 op een echte Toon, ~800×417 in ToonSim omdat de
        // Toon-kop de bovenste ~63 px inneemt). Op 800×480 is de schaal (1,1);
        // anders vult de inhoud het scherm zonder centreren of zijruimte.
        transform: Scale {
            origin: Qt.point(0, 0)
            xScale: parent.width / 800
            yScale: parent.height / 480
        }

        Rectangle {
            anchors.fill: parent
            color: "#DDDDDD"
        }

        // ---- Koptekst -----------------------------------------------------
        Item {
            id: header
            x: 16; y: 0
            width: 768; height: 56

            // Alleen het contour-huisje, zonder wit vlak. Het aanraakvlak is
            // 56x56 met het middelpunt op (43, 28).
            Item {
                id: homeButton
                x: 15; y: 0
                width: 56; height: 56

                Item {
                    anchors.centerIn: parent
                    width: 20; height: 20

                    Rectangle {
                        x: 3; y: 8; width: 14; height: 11
                        color: "transparent"
                        border.width: 1.5
                        border.color: "#555555"
                        radius: 1
                    }
                    Rectangle {
                        x: 2; y: 8; width: 11.3; height: 1.5
                        color: "#555555"
                        rotation: -45
                        transformOrigin: Item.TopLeft
                    }
                    Rectangle {
                        x: 10; y: 0; width: 11.3; height: 1.5
                        color: "#555555"
                        rotation: 45
                        transformOrigin: Item.TopLeft
                    }
                    Rectangle {
                        x: 9; y: 13; width: 3; height: 6
                        color: "transparent"
                        border.width: 1
                        border.color: "#555555"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: detailScreen.goHome()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                text: app.t("Energie vandaag", "Energy today")
                font.pixelSize: 24
                font.family: qfont.regular.name
                color: "#555555"
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 300)
                horizontalAlignment: Text.AlignRight
                text: detailScreen.headerDate
                font.pixelSize: 15
                font.family: qfont.regular.name
                color: "#4B5361"
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        // ---- Gas ----------------------------------------------------------
        Rectangle {
            id: gasCard
            x: 16; y: 64
            width: 376; height: 342
            radius: 20
            color: "#FFFFFF"

            Column {
                id: gasTop
                x: 18; y: 16
                width: parent.width - 36
                spacing: 8

                Item {
                    id: gasRow1
                    width: parent.width
                    height: 28

                    Image {
                        id: gasIcon
                        x: 0; y: 1
                        width: 26; height: 26
                        source: "drawables/gasverbruik_teal.png"
                        fillMode: Image.PreserveAspectFit
                    }

                    Text {
                        id: gasName
                        anchors.left: gasIcon.right
                        anchors.leftMargin: 8
                        anchors.right: gasChip.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: app.t("Gas", "Gas")
                        font.pixelSize: 18
                        font.family: qfont.semiBold.name
                        color: "#1F2430"
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Rectangle {
                        id: gasChip
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: gasChipText.implicitWidth + 18
                        height: 24; radius: 12
                        visible: app.gasLevel >= 0 && app.gasTrend !== ""
                        color: app.gasLevel === 0 ? "#DDF3E4"
                             : app.gasLevel === 4 ? "#FFF1D6" : "#E8EAEE"

                        Text {
                            id: gasChipText
                            anchors.centerIn: parent
                            text: app.gasTrend
                            font.pixelSize: 14
                            font.family: qfont.semiBold.name
                            color: app.gasLevel === 0 ? "#14663A"
                                 : app.gasLevel === 4 ? "#6B4200" : "#1F2430"
                        }
                    }
                }

                Item {
                    id: gasRow2
                    width: parent.width
                    height: 60

                    Column {
                        id: gasCostCol
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(72, gasCostAmount.implicitWidth)

                        Text {
                            id: gasCostLabel
                            width: parent.width
                            height: 16
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("Kosten", "Costs")
                            font.pixelSize: 13
                            font.family: qfont.regular.name
                            color: "#4B5361"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Text {
                            id: gasCostAmount
                            width: parent.width
                            height: 28
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            text: app.costText(app.gasCost, app.gasTariffSet)
                            font.pixelSize: 24
                            font.family: qfont.semiBold.name
                            color: "#4B5361"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    Text {
                        id: gasValue
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - gasCostCol.width - 8 - gasUnit.implicitWidth - 5
                        text: app.nl(app.gasUsage, 2)
                        font.pixelSize: 56
                        font.family: qfont.semiBold.name
                        color: "#0E7C93"
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        id: gasUnit
                        anchors.left: gasValue.right
                        anchors.leftMargin: 5
                        anchors.baseline: gasValue.baseline
                        text: "m\u00b3"
                        font.pixelSize: 22
                        font.family: qfont.semiBold.name
                        color: "#0E7C93"
                    }
                }

                Text {
                    id: gasSummary
                    width: parent.width
                    height: 16
                    text: app.comparisonText(app.gasLevel, app.gasTrend, app.gasReference, "m\u00b3")
                    font.pixelSize: 13
                    font.family: qfont.regular.name
                    verticalAlignment: Text.AlignVCenter
                    color: "#4B5361"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Item {
                    id: gasLegendRow
                    width: parent.width
                    height: 16

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14

                        Item {
                            width: 8; height: 16
                            Rectangle {
                                width: 8; height: 8
                                anchors.centerIn: parent
                                radius: 2
                                color: "#0E7C93"
                            }
                        }

                        Text {
                            height: 16
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("vandaag", "today")
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#4B5361"
                        }

                        Item {
                            width: 16; height: 16
                            Row {
                                anchors.centerIn: parent
                                spacing: 3
                                Repeater {
                                    model: 3
                                    Rectangle {
                                        width: 3; height: 1.5
                                        color: "#7E8796"
                                    }
                                }
                            }
                        }

                        Text {
                            height: 16
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("gemiddelde", "average")
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#4B5361"
                        }
                    }
                }
            }

            // Grafiek onderaan de kaart, met de labels direct onder de staven.
            Item {
                id: gasChartArea
                x: 18
                width: parent.width - 36
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                height: gasChart.height + 4 + (app.comparisonDays < 8 ? 28 : 14)
                property int labelHeight: app.comparisonDays < 8 ? 28 : 14

                Item {
                    id: gasChart
                    width: parent.width
                    height: 116
                    anchors.top: parent.top

                    property real avg: app.gasReference
                    property real scale: app.gasChartScale
                    property real half: height / 2
                    property bool ready: !isNaN(avg) && avg > 0 && !isNaN(scale) && scale > 0
                    property int barCount: app.gasBars.length
                    property real cap: app.comparisonDays < 2 ? 100 : app.comparisonDays < 4 ? 84 : app.comparisonDays < 8 ? 60 : 9999
                    property real gap: app.comparisonDays < 8 ? 10 : app.comparisonDays < 15 ? 6 : app.comparisonDays < 22 ? 3 : 2
                    property real barWidth: barCount > 0
                                              ? Math.min(cap, (width - (barCount - 1) * gap) / barCount)
                                              : 0
                    property real startX: barCount > 0
                                          ? (width - (barCount * barWidth + (barCount - 1) * gap)) / 2
                                          : 0

                    // Gestippelde gemiddeldelijn over de volle breedte.
                    Repeater {
                        model: Math.ceil(gasChart.width / 13)
                        Rectangle {
                            x: index * 13
                            y: gasChart.half - 0.75
                            width: Math.max(0, Math.min(7, gasChart.width - x))
                            height: 1.5
                            color: "#1F2430"
                            opacity: 0.7
                            visible: gasChart.ready
                        }
                    }

                    Repeater {
                        model: app.gasBars
                        Item {
                            x: gasChart.startX + index * (gasChart.barWidth + gasChart.gap)
                            width: gasChart.barWidth
                            height: gasChart.height

                            property real diff: modelData.value - gasChart.avg
                            property bool up: diff >= 0
                            property real bh: gasChart.ready && modelData.valid
                                             ? Math.max(2, Math.abs(diff) / gasChart.scale * gasChart.half)
                                             : 2

                            Rectangle {
                                width: parent.width
                                height: parent.bh
                                y: gasChart.ready && modelData.valid
                                   ? (parent.up ? gasChart.half - height : gasChart.half)
                                   : gasChart.half - height / 2
                                radius: 3
                                color: !modelData.valid ? "#E8EAEE"
                                       : index === app.gasBars.length - 1 ? "#0E7C93" : "#9AA3B2"
                            }
                        }
                    }
                }

                Repeater {
                    model: app.comparisonDays < 15 ? app.gasBars : 0
                    Item {
                        x: gasChart.startX + index * (gasChart.barWidth + gasChart.gap)
                        y: gasChart.height + 4
                        width: gasChart.barWidth
                        height: gasChartArea.labelHeight

                        Column {
                            width: parent.width
                            visible: app.comparisonDays < 8

                            Text {
                                width: parent.width
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: app.nl(modelData.value, 1)
                                font.pixelSize: 12
                                font.family: qfont.regular.name
                                color: index === app.gasBars.length - 1 ? "#0E7C93" : "#4B5361"
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                width: parent.width
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: app.weekdayLabel(app.gasBars.length - 1 - index)
                                font.pixelSize: 12
                                font.family: qfont.regular.name
                                color: index === app.gasBars.length - 1 ? "#0E7C93" : "#4B5361"
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        Text {
                            width: parent.width
                            height: 14
                            visible: app.comparisonDays >= 8
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: app.weekdayLabel(app.gasBars.length - 1 - index).charAt(0)
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: index === app.gasBars.length - 1 ? "#0E7C93" : "#4B5361"
                            maximumLineCount: 1
                        }
                    }
                }

                Item {
                    y: gasChart.height + 4
                    width: parent.width
                    height: 14
                    visible: app.comparisonDays >= 15

                    Text {
                        anchors.left: parent.left
                        text: app.comparisonDays + app.t(" dagen terug", " days ago")
                        font.pixelSize: 12
                        font.family: qfont.regular.name
                        color: "#4B5361"
                        maximumLineCount: 1
                    }

                    Text {
                        anchors.right: parent.right
                        text: app.t("vandaag", "today")
                        font.pixelSize: 12
                        font.family: qfont.regular.name
                        color: "#0E7C93"
                        font.bold: true
                        maximumLineCount: 1
                    }
                }
            }
        }

        // ---- Elektriciteit ------------------------------------------------
        Rectangle {
            id: elecCard
            x: 408; y: 64
            width: 376; height: 342
            radius: 20
            color: "#FFFFFF"

            Column {
                id: elecTop
                x: 18; y: 16
                width: parent.width - 36
                spacing: 8

                Item {
                    id: elecRow1
                    width: parent.width
                    height: 28

                    Image {
                        id: elecIcon
                        x: 0; y: 1
                        width: 26; height: 26
                        source: "drawables/elektriciteit_vandaag_paars.png"
                        fillMode: Image.PreserveAspectFit
                    }

                    Text {
                        id: elecName
                        anchors.left: elecIcon.right
                        anchors.leftMargin: 8
                        anchors.right: elecChip.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: app.t("Elektriciteit", "Electricity")
                        font.pixelSize: 18
                        font.family: qfont.semiBold.name
                        color: "#1F2430"
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Rectangle {
                        id: elecChip
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: elecChipText.implicitWidth + 18
                        height: 24; radius: 12
                        visible: app.electricityLevel >= 0 && app.electricityTrend !== ""
                        color: app.electricityLevel === 0 ? "#DDF3E4"
                             : app.electricityLevel === 4 ? "#FFF1D6" : "#E8EAEE"

                        Text {
                            id: elecChipText
                            anchors.centerIn: parent
                            text: app.electricityTrend
                            font.pixelSize: 14
                            font.family: qfont.semiBold.name
                            color: app.electricityLevel === 0 ? "#14663A"
                                 : app.electricityLevel === 4 ? "#6B4200" : "#1F2430"
                        }
                    }
                }

                Item {
                    id: elecRow2
                    width: parent.width
                    height: 60

                    Column {
                        id: elecCostCol
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(72, elecCostAmount.implicitWidth)

                        Text {
                            id: elecCostLabel
                            width: parent.width
                            height: 16
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("Kosten", "Costs")
                            font.pixelSize: 13
                            font.family: qfont.regular.name
                            color: "#4B5361"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Text {
                            id: elecCostAmount
                            width: parent.width
                            height: 28
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            text: app.costText(app.electricityCost, app.electricityTariffSet)
                            font.pixelSize: 24
                            font.family: qfont.semiBold.name
                            color: "#4B5361"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    Text {
                        id: elecValue
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - elecCostCol.width - 8 - elecUnit.implicitWidth - 5
                        text: app.nl(app.electricityUsage, 2)
                        font.pixelSize: 56
                        font.family: qfont.semiBold.name
                        color: "#5B33B5"
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        id: elecUnit
                        anchors.left: elecValue.right
                        anchors.leftMargin: 5
                        anchors.baseline: elecValue.baseline
                        text: "kWh"
                        font.pixelSize: 22
                        font.family: qfont.semiBold.name
                        color: "#5B33B5"
                    }
                }

                Text {
                    id: elecSummary
                    width: parent.width
                    height: 16
                    text: app.comparisonText(app.electricityLevel, app.electricityTrend, app.electricityReference, "kWh")
                    font.pixelSize: 13
                    font.family: qfont.regular.name
                    verticalAlignment: Text.AlignVCenter
                    color: "#4B5361"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Item {
                    id: elecLegendRow
                    width: parent.width
                    height: 16

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14

                        Item {
                            width: 8; height: 16
                            Rectangle {
                                width: 8; height: 8
                                anchors.centerIn: parent
                                radius: 2
                                color: "#5B33B5"
                            }
                        }

                        Text {
                            height: 16
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("vandaag", "today")
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#4B5361"
                        }

                        Item {
                            width: 16; height: 16
                            Row {
                                anchors.centerIn: parent
                                spacing: 3
                                Repeater {
                                    model: 3
                                    Rectangle {
                                        width: 3; height: 1.5
                                        color: "#7E8796"
                                    }
                                }
                            }
                        }

                        Text {
                            height: 16
                            verticalAlignment: Text.AlignVCenter
                            text: app.t("gemiddelde", "average")
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#4B5361"
                        }
                    }
                }
            }

            Item {
                id: elecChartArea
                x: 18
                width: parent.width - 36
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                height: elecChart.height + 4 + (app.comparisonDays < 8 ? 28 : 14)
                property int labelHeight: app.comparisonDays < 8 ? 28 : 14

                Item {
                    id: elecChart
                    width: parent.width
                    height: 116
                    anchors.top: parent.top

                    property real avg: app.electricityReference
                    property real scale: app.electricityChartScale
                    property real half: height / 2
                    property bool ready: !isNaN(avg) && avg > 0 && !isNaN(scale) && scale > 0
                    property int barCount: app.electricityBars.length
                    property real cap: app.comparisonDays < 2 ? 100 : app.comparisonDays < 4 ? 84 : app.comparisonDays < 8 ? 60 : 9999
                    property real gap: app.comparisonDays < 8 ? 10 : app.comparisonDays < 15 ? 6 : app.comparisonDays < 22 ? 3 : 2
                    property real barWidth: barCount > 0
                                              ? Math.min(cap, (width - (barCount - 1) * gap) / barCount)
                                              : 0
                    property real startX: barCount > 0
                                          ? (width - (barCount * barWidth + (barCount - 1) * gap)) / 2
                                          : 0

                    Repeater {
                        model: Math.ceil(elecChart.width / 13)
                        Rectangle {
                            x: index * 13
                            y: elecChart.half - 0.75
                            width: Math.max(0, Math.min(7, elecChart.width - x))
                            height: 1.5
                            color: "#1F2430"
                            opacity: 0.7
                            visible: elecChart.ready
                        }
                    }

                    Repeater {
                        model: app.electricityBars
                        Item {
                            x: elecChart.startX + index * (elecChart.barWidth + elecChart.gap)
                            width: elecChart.barWidth
                            height: elecChart.height

                            property real diff: modelData.value - elecChart.avg
                            property bool up: diff >= 0
                            property real bh: elecChart.ready && modelData.valid
                                             ? Math.max(2, Math.abs(diff) / elecChart.scale * elecChart.half)
                                             : 2

                            Rectangle {
                                width: parent.width
                                height: parent.bh
                                y: elecChart.ready && modelData.valid
                                   ? (parent.up ? elecChart.half - height : elecChart.half)
                                   : elecChart.half - height / 2
                                radius: 3
                                color: !modelData.valid ? "#E8EAEE"
                                       : index === app.electricityBars.length - 1 ? "#5B33B5" : "#9AA3B2"
                            }
                        }
                    }
                }

                Repeater {
                    model: app.comparisonDays < 15 ? app.electricityBars : 0
                    Item {
                        x: elecChart.startX + index * (elecChart.barWidth + elecChart.gap)
                        y: elecChart.height + 4
                        width: elecChart.barWidth
                        height: elecChartArea.labelHeight

                        Column {
                            width: parent.width
                            visible: app.comparisonDays < 8

                            Text {
                                width: parent.width
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: app.nl(modelData.value, 1)
                                font.pixelSize: 12
                                font.family: qfont.regular.name
                                color: index === app.electricityBars.length - 1 ? "#5B33B5" : "#4B5361"
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                width: parent.width
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: app.weekdayLabel(app.electricityBars.length - 1 - index)
                                font.pixelSize: 12
                                font.family: qfont.regular.name
                                color: index === app.electricityBars.length - 1 ? "#5B33B5" : "#4B5361"
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        Text {
                            width: parent.width
                            height: 14
                            visible: app.comparisonDays >= 8
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: app.weekdayLabel(app.electricityBars.length - 1 - index).charAt(0)
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: index === app.electricityBars.length - 1 ? "#5B33B5" : "#4B5361"
                            maximumLineCount: 1
                        }
                    }
                }

                Item {
                    y: elecChart.height + 4
                    width: parent.width
                    height: 14
                    visible: app.comparisonDays >= 15

                    Text {
                        anchors.left: parent.left
                        text: app.comparisonDays + app.t(" dagen terug", " days ago")
                        font.pixelSize: 12
                        font.family: qfont.regular.name
                        color: "#4B5361"
                        maximumLineCount: 1
                    }

                    Text {
                        anchors.right: parent.right
                        text: app.t("vandaag", "today")
                        font.pixelSize: 12
                        font.family: qfont.regular.name
                        color: "#5B33B5"
                        font.bold: true
                        maximumLineCount: 1
                    }
                }
            }
        }

        // ---- Voetregel ----------------------------------------------------
        Item {
            id: footer
            x: 16; y: 416
            width: 768; height: 52

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    height: 48
                    verticalAlignment: Text.AlignVCenter
                    text: app.t("Vergelijk met de vorige", "Compare with the previous")
                    font.pixelSize: 15
                    font.family: qfont.regular.name
                    color: "#4B5361"
                    maximumLineCount: 1
                }

                Item {
                    width: 48; height: 48

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: minusArea.pressed ? "#E4E8EE" : "#FFFFFF"
                        opacity: app.pendingComparisonDays <= 1 ? 0.35 : 1

                        Text {
                            anchors.centerIn: parent
                            text: "\u2212"
                            font.pixelSize: 28
                            font.family: qfont.regular.name
                            color: "#1F2430"
                        }
                    }

                    MouseArea {
                        id: minusArea
                        anchors.fill: parent
                        enabled: app.pendingComparisonDays > 1
                        property bool repeated: false
                        onPressed: { repeated = false; minusHold.start(); }
                        onReleased: minusHold.stop()
                        onCanceled: minusHold.stop()
                        onClicked: if (!repeated) app.stepComparison(-1)

                        Timer {
                            id: minusHold
                            interval: 150
                            repeat: true
                            onTriggered: {
                                minusArea.repeated = true;
                                app.stepComparison(-1);
                            }
                        }
                    }
                }

                Text {
                    width: 36
                    height: 48
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: app.pendingComparisonDays
                    font.pixelSize: 22
                    font.family: qfont.semiBold.name
                    color: "#1F2430"
                    maximumLineCount: 1
                }

                Item {
                    width: 48; height: 48

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: plusArea.pressed ? "#E4E8EE" : "#FFFFFF"
                        opacity: app.pendingComparisonDays >= 30 ? 0.35 : 1

                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            font.pixelSize: 28
                            font.family: qfont.regular.name
                            color: "#1F2430"
                        }
                    }

                    MouseArea {
                        id: plusArea
                        anchors.fill: parent
                        enabled: app.pendingComparisonDays < 30
                        property bool repeated: false
                        onPressed: { repeated = false; plusHold.start(); }
                        onReleased: plusHold.stop()
                        onCanceled: plusHold.stop()
                        onClicked: if (!repeated) app.stepComparison(1)

                        Timer {
                            id: plusHold
                            interval: 150
                            repeat: true
                            onTriggered: {
                                plusArea.repeated = true;
                                app.stepComparison(1);
                            }
                        }
                    }
                }

                Text {
                    height: 48
                    verticalAlignment: Text.AlignVCenter
                    text: app.pendingComparisonDays === 1 ? app.t("dag", "day") : app.t("dagen", "days")
                    font.pixelSize: 15
                    font.family: qfont.regular.name
                    color: "#4B5361"
                    maximumLineCount: 1
                }
            }

            // Melding alleen zolang er nog geen tarief is ingesteld.
            // padding 4/4/4/16 (top/right/bottom/left), 12 px tussen tekst en
            // knop, knop 44 hoog met radius 10, rechter rand op x 784.
            Rectangle {
                id: tariffNotice
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 16 + noticeText.implicitWidth + 12 + 100 + 4
                height: 52
                radius: 10
                color: "#FFF1D6"
                visible: app.tariffChecked && !app.tariffActive

                Text {
                    id: noticeText
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: app.t("Tarief niet ingesteld", "Tariff not set")
                    font.pixelSize: 14
                    font.family: qfont.regular.name
                    color: "#6B4200"
                    maximumLineCount: 1
                }

                Rectangle {
                    x: noticeText.x + noticeText.implicitWidth + 12
                    y: 4
                    width: 100; height: 44
                    radius: 10
                    color: "#1F2430"

                    Text {
                        anchors.centerIn: parent
                        text: app.t("Instellen", "Set up")
                        font.pixelSize: 14
                        font.family: qfont.semiBold.name
                        color: "#FFFFFF"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: detailScreen.tariffPanelOpen = true
                    }
                }
            }
        }

        // ---- Uitlegpaneel ------------------------------------------------
        Item {
            anchors.fill: parent
            visible: detailScreen.tariffPanelOpen
            z: 50
            Rectangle {
                anchors.fill: parent
                color: "#CC1F2430"
                MouseArea {
                    anchors.fill: parent
                    onClicked: detailScreen.tariffPanelOpen = false
                }
            }
            Rectangle {
                width: 540; height: 340
                radius: 20
                anchors.centerIn: parent
                color: "#FFFFFF"
                MouseArea { anchors.fill: parent }

                Text {
                    x: 28; y: 24
                    text: app.t("Tarieven instellen", "Set tariffs")
                    font.pixelSize: 22
                    font.family: qfont.semiBold.name
                    color: "#1F2430"
                }
                Text {
                    x: 28; y: 64
                    width: 484
                    wrapMode: Text.WordWrap
                    text: app.t("Ga in het TSC-menu naar Instellingen en vul daar het gas- en stroomtarief in. De app leest de tarieven daarna automatisch opnieuw.",
                                "Open the TSC menu, go to Settings and enter the gas and electricity tariff there. The app reads the tariffs again automatically.")
                    font.pixelSize: 15
                    font.family: qfont.regular.name
                    color: "#4B5361"
                }
                Rectangle {
                    x: 28; y: 130
                    width: 484; height: 100
                    radius: 12
                    color: "#F3F5F8"
                    Column {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 6
                        Text {
                            width: parent.width
                            text: app.t("Status: ", "Status: ") + app.tariffStatus
                            font.pixelSize: 13
                            font.family: qfont.regular.name
                            color: "#4B5361"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                        Text {
                            width: parent.width
                            text: app.t("Bron: ", "Source: ") + app.tariffSource
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#6B7280"
                            elide: Text.ElideMiddle
                            maximumLineCount: 1
                        }
                        Text {
                            width: parent.width
                            visible: app.usageErrorText() !== ""
                            text: app.usageErrorText()
                            font.pixelSize: 12
                            font.family: qfont.regular.name
                            color: "#6B4200"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }
                Rectangle {
                    width: 140; height: 48
                    radius: 12
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                        bottomMargin: 24
                    }
                    color: "#1F2430"
                    Text {
                        anchors.centerIn: parent
                        text: app.t("Sluiten", "Close")
                        font.pixelSize: 16
                        font.family: qfont.semiBold.name
                        color: "#FFFFFF"
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: detailScreen.tariffPanelOpen = false
                    }
                }
            }
        }
    }
}
