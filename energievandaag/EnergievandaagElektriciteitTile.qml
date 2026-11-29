import QtQuick 2.1
import qb.components 1.0

Tile {
    id: root
    onClicked: { if (app.energieScreen) app.energieScreen.show(); }

    EnergievandaagTileBody {
        title: app.t("Elektriciteit", "Electricity")
        unit: "kWh"
        value: app.electricityUsage
        iconNormal: "drawables/elektriciteit_vandaag_paars.png"
        iconDim: "drawables/elektriciteit_vandaag_dim_wit.png"
        accent: "#5B33B5"
        bars: app.electricityBars
        level: app.electricityLevel
        trend: app.electricityTrend
        reference: app.electricityReference
        chartScale: app.electricityChartScale
        showCost: app.electricityShowCost
        costText: app.costText(app.electricityCost, app.electricityTariffSet)
        showAverage: app.electricityShowAverage
        showChart: app.electricityShowChart
        dimmed: typeof dimState !== "undefined" ? dimState === true : false
    }
}
