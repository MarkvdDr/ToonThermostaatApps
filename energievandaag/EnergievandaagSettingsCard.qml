import QtQuick 2.1

// Instellingenkaart voor één tegel (gas of elektriciteit): bovenaan een
// voorbeeld van de tegel zoals die op het startscherm komt te staan en
// daaronder drie schakelaars: kosten, gemiddelde en grafiek.
// Referentie 376x342, zelfde maat als de kaarten van het detailscherm.
Rectangle {
    id: card
    width: 376
    height: 342
    radius: 20
    color: "#FFFFFF"

    // "gas" of "electricity"
    property string kind: "gas"
    readonly property bool isGas: kind === "gas"
    readonly property color accent: isGas ? "#0E7C93" : "#5B33B5"
    readonly property bool tariffSet: isGas ? app.gasTariffSet : app.electricityTariffSet

    function optionLabel(option) {
        if (option === "cost") return app.t("Kosten", "Costs");
        if (option === "average") return app.t("Gemiddelde", "Average");
        return app.t("Grafiek", "Chart");
    }

    function optionHint(option) {
        var days = app.comparisonDays;
        if (option === "cost") {
            return tariffSet ? app.t("Bedrag naast de hoeveelheid", "Amount next to the usage")
                             : app.t("Tarief niet ingesteld: toont \u20ac \u2014",
                                     "Tariff not set: shows \u20ac \u2014");
        }
        if (option === "average") {
            return days === 1 ? app.t("Tekst met verbruik van gisteren", "Text with yesterday's usage")
                              : app.t("Tekst met gemiddelde, vorige ", "Text with average, previous ")
                                + days + app.t(" dagen", " days");
        }
        return days === 1 ? app.t("Balk met verbruik van gisteren", "Bar with yesterday's usage")
                          : app.t("Balken van de vorige ", "Bars of the previous ")
                            + days + app.t(" dagen", " days");
    }

    // ---- Voorbeeld van de tegel -------------------------------------------
    Rectangle {
        id: previewArea
        x: 18; y: 12
        width: parent.width - 36
        height: 164
        radius: 12
        color: "#DDDDDD"

        // De tegel zelf is wit met afgeronde hoeken, zoals op het startscherm.
        Rectangle {
            id: previewTile
            objectName: "preview_" + card.kind
            anchors.centerIn: parent
            width: 230; height: 158
            radius: 6
            color: "#FFFFFF"

            EnergievandaagTileBody {
                title: card.isGas ? app.t("Gas", "Gas") : app.t("Elektriciteit", "Electricity")
                unit: card.isGas ? "m\u00b3" : "kWh"
                value: card.isGas ? app.gasUsage : app.electricityUsage
                iconNormal: card.isGas ? "drawables/gasverbruik_teal.png"
                                       : "drawables/elektriciteit_vandaag_paars.png"
                iconDim: card.isGas ? "drawables/gasverbruik_dim_wit.png"
                                    : "drawables/elektriciteit_vandaag_dim_wit.png"
                accent: card.accent
                bars: card.isGas ? app.gasBars : app.electricityBars
                level: card.isGas ? app.gasLevel : app.electricityLevel
                trend: card.isGas ? app.gasTrend : app.electricityTrend
                reference: card.isGas ? app.gasReference : app.electricityReference
                chartScale: card.isGas ? app.gasChartScale : app.electricityChartScale
                showCost: app.tileOption(card.kind, "cost")
                costText: card.isGas ? app.costText(app.gasCost, app.gasTariffSet)
                                     : app.costText(app.electricityCost, app.electricityTariffSet)
                showAverage: app.tileOption(card.kind, "average")
                showChart: app.tileOption(card.kind, "chart")
                dimmed: false
            }
        }
    }

    // ---- Drie schakelaars --------------------------------------------------
    Repeater {
        model: ["cost", "average", "chart"]

        Item {
            id: row
            x: 18
            y: 182 + index * 48
            width: card.width - 36
            height: 48

            property string option: modelData
            property bool on: app.tileOption(card.kind, modelData)

            // Scheidingslijn boven elke rij behalve de eerste.
            Rectangle {
                visible: index > 0
                x: 0; y: 0
                width: parent.width; height: 1
                color: "#E8EAEE"
            }

            Text {
                x: 0; y: 5
                width: parent.width - toggle.width - 14
                height: 21
                verticalAlignment: Text.AlignVCenter
                text: card.optionLabel(row.option)
                font.pixelSize: 17
                font.family: qfont.semiBold.name
                color: "#1F2430"
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                x: 0; y: 26
                width: parent.width - toggle.width - 14
                height: 16
                verticalAlignment: Text.AlignVCenter
                text: card.optionHint(row.option)
                font.pixelSize: 12
                font.family: qfont.regular.name
                color: row.option === "cost" && !card.tariffSet ? "#6B4200" : "#4B5361"
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            // Schakelaar: aan = kleur van de brandstof, uit = grijs.
            Rectangle {
                id: toggle
                x: parent.width - width
                anchors.verticalCenter: parent.verticalCenter
                width: 52; height: 30
                radius: 15
                color: row.on ? card.accent : "#C9CED8"

                Rectangle {
                    x: row.on ? parent.width - width - 3 : 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24; height: 24
                    radius: 12
                    color: "#FFFFFF"
                }
            }

            // De hele rij is het aanraakvlak (48 px hoog).
            MouseArea {
                objectName: "toggle_" + card.kind + "_" + row.option
                anchors.fill: parent
                onClicked: app.toggleTileOption(card.kind, row.option)
            }
        }
    }
}
