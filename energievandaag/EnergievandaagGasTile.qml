import QtQuick 2.1
import qb.components 1.0

Tile {
    id: root
    onClicked: { if (app.energieScreen) app.energieScreen.show(); }

    EnergievandaagTileBody {
        title: app.t("Gas", "Gas")
        unit: "m\u00b3"
        value: app.gasUsage
        iconNormal: "drawables/gasverbruik_teal.png"
        iconDim: "drawables/gasverbruik_dim_wit.png"
        accent: "#0E7C93"
        bars: app.gasBars
        level: app.gasLevel
        trend: app.gasTrend
        reference: app.gasReference
        chartScale: app.gasChartScale
        dimmed: typeof dimState !== "undefined" ? dimState === true : false
    }
}
