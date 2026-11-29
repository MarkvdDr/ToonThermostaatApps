import QtQuick 2.1
import qb.components 1.0
import qb.base 1.0
import FileIO 1.0

App {
    id: app
    objectName: "EnergievandaagApp"

    property url gasTileUrl: "EnergievandaagGasTile.qml"
    property url electricityTileUrl: "EnergievandaagElektriciteitTile.qml"
    property url screenUrl: "EnergievandaagScreen.qml"
    property EnergievandaagScreen energieScreen

    // De taal van de Toon (TSC-instelling). qlanguage is de taalvoorziening
    // van de Toon; ontbreekt die, dan blijft Nederlands de standaard. Elke
    // andere taal dan Nederlands toont Engels.
    property string toonLocale: typeof qlanguage !== "undefined" && qlanguage && qlanguage.locale
                                ? String(qlanguage.locale) : "nl_NL"
    property bool english: toonLocale !== "" && toonLocale.substring(0, 2).toLowerCase() !== "nl"

    // Kies de tekst voor de actieve taal.
    function t(dutch, englishText) {
        return app.english ? englishText : dutch;
    }

    property real gasRate: 0
    property real electricityRateNormal: 0
    property real electricityRateLow: 0
    property bool separateBilling: false
    property string tariffSource: "/qmf/config/config_happ_pwrusage.xml"
    property string tariffStatus: "Nog niet gelezen"
    property bool tariffChecked: false
    property bool tariffActive: false

    property real gasUsage: 0
    property real electricityUsageNormal: 0
    property real electricityUsageLow: 0
    property real electricityUsage: electricityUsageNormal + electricityUsageLow
    property real gasCost: gasUsage * gasRate
    property real electricityCost: separateBilling
        ? electricityUsageNormal * electricityRateNormal + electricityUsageLow * electricityRateLow
        : electricityUsage * electricityRateNormal

    property real lastGasMeter: NaN
    property real lastNormalMeter: NaN
    property real lastLowMeter: NaN
    property bool refreshing: false
    property bool refreshPending: false
    property bool usageChecked: false
    property string activeDay: ""
    property string gasStatus: "Starten..."
    property string electricityStatus: "Starten..."

    // Weekvergelijking: verbruik tot nu toe t.o.v. het gemiddelde van de vorige
    // comparisonDays dagen op hetzelfde tijdstip.
    property int comparisonDays: 7
    // Tijdens snel tikken wordt alleen dit getal direct bijgewerkt; de zware
    // herberekening volgt pas als de kiezer 150 ms stil staat.
    property int pendingComparisonDays: 7
    // Onder deze referentie (gemiddeld verbruik tot nu toe) is vergelijken zinloos, bv. vlak na middernacht
    property real minGasReference: 0.10
    property real minElectricityReference: 0.25
    property var gasHistory: []
    property var normalHistory: []
    property var lowHistory: []
    property bool historyLoading: false
    property bool historyPending: false
    property bool historyChecked: false
    property string historyDay: ""
    property double lastHistoryAttempt: 0
    property string historyStatus: "Nog niet gelezen"
    property real gasReference: NaN
    property real electricityReference: NaN
    // Vaste schaal per kaart, één keer berekend per data- of n-wijziging.
    property real gasChartScale: NaN
    property real electricityChartScale: NaN
    property int gasLevel: -1
    property int electricityLevel: -1
    property string gasTrend: ""
    property string electricityTrend: ""
    // Eén staaf per vorige dag plus vandaag (laatste element). Elke staaf is
    // { value, valid }; een ongeldige dag blijft zichtbaar als lege staaf.
    property var gasBars: []
    property var electricityBars: []
    property bool gasTariffSet: gasRate > 0
    property bool electricityTariffSet: electricityRateNormal > 0 && electricityRateLow > 0

    // Tegelinstellingen (instelbaar via het tandwiel in het detailscherm).
    // Per brandstof en onafhankelijk van elkaar: kosten naast de hoeveelheid,
    // de tekst met het gemiddelde van de vorige dagen en de staafgrafiek.
    // De standaardwaarden geven de tegels zoals ze in 3.0.0 waren.
    property bool gasShowCost: false
    property bool gasShowAverage: true
    property bool gasShowChart: true
    property bool electricityShowCost: false
    property bool electricityShowAverage: true
    property bool electricityShowChart: true

    FileIO { id: p1File; source: "file:///qmf/config/config_hdrv_p1.xml" }
    FileIO { id: p1FileAlt; source: "file:///HCBv2/config/config_hdrv_p1.xml" }
    FileIO { id: tariffFile; source: "file:///qmf/config/config_happ_pwrusage.xml" }
    FileIO { id: tariffFileAlt; source: "file:///HCBv2/config/config_happ_pwrusage.xml" }
    // Buiten de app-map, zodat de keuze bij een herinstallatie bewaard blijft.
    FileIO { id: settingsFile; source: "file:///qmf/config/energievandaag.json" }
    FileIO { id: settingsFileAlt; source: "file:///HCBv2/config/energievandaag.json" }

    Timer {
        id: comparisonTimer
        interval: 150
        repeat: false
        onTriggered: app.applyComparisonDays()
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: app.checkMeterChanges()
    }

    Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: true
        onTriggered: app.refreshUsage()
    }

    function init() {
        registry.registerWidget("tile", gasTileUrl, this, null, {
            thumbLabel: app.t("Gas", "Gas"),
            thumbIcon: Qt.resolvedUrl("drawables/gasverbruik_teal.png"),
            thumbCategory: "general",
            thumbWeight: 30,
            baseTileWeight: 10,
            baseTileSolarWeight: 10,
            thumbIconVAlignment: "center"
        });
        registry.registerWidget("tile", electricityTileUrl, this, null, {
            thumbLabel: app.t("Elektriciteit", "Electricity"),
            thumbIcon: Qt.resolvedUrl("drawables/elektriciteit_vandaag_paars.png"),
            thumbCategory: "general",
            thumbWeight: 31,
            baseTileWeight: 10,
            baseTileSolarWeight: 10,
            thumbIconVAlignment: "center"
        });
        registry.registerWidget("screen", screenUrl, this, "energieScreen");
    }

    Component.onCompleted: {
        loadSettings();
        initialize();
    }

    function trim(value) {
        return String(value === undefined || value === null ? "" : value)
               .replace(/^\s+|\s+$/g, "");
    }

    function decodeXml(value) {
        var text = String(value === undefined || value === null ? "" : value);
        for (var i = 0; i < 2; i++) {
            text = text.replace(/&amp;/g, "&")
                       .replace(/&lt;/g, "<")
                       .replace(/&gt;/g, ">")
                       .replace(/&quot;/g, "\"")
                       .replace(/&apos;/g, "'");
        }
        return text;
    }

    function parseNumber(value) {
        var text = trim(decodeXml(value)).replace(/\s/g, "");
        if (!text || text.toLowerCase() === "null" || text.toLowerCase() === "nan") return NaN;
        var comma = text.lastIndexOf(",");
        var dot = text.lastIndexOf(".");
        if (comma >= 0 && dot >= 0) {
            text = comma > dot ? text.replace(/\./g, "").replace(",", ".")
                               : text.replace(/,/g, "");
        } else if (comma >= 0) {
            text = text.replace(",", ".");
        }
        var number = Number(text);
        return isNaN(number) ? NaN : number;
    }

    function tagText(block, tag) {
        var match = new RegExp("<" + tag + "(?:\\s[^>]*)?>\\s*([\\s\\S]*?)\\s*</" + tag + ">", "i")
                    .exec(block || "");
        return match ? trim(decodeXml(match[1])) : "";
    }

    function blocks(xml, tag) {
        var result = [];
        var expression = new RegExp("<" + tag + "(?:\\s[^>]*)?>[\\s\\S]*?</" + tag + ">", "gi");
        var match;
        while ((match = expression.exec(xml || "")) !== null) result.push(match[0]);
        return result;
    }

    function readText(file) {
        try { return decodeXml(file.read()); }
        catch (error) { return ""; }
    }

    function currentValue(xml, address) {
        var list = blocks(xml, "device");
        for (var i = 0; i < list.length; i++) {
            if (tagText(list[i], "internalAddress") === address)
                return parseNumber(tagText(list[i], "currentValue"));
        }
        return NaN;
    }

    function readMeters() {
        var xml = readText(p1File);
        if (!xml) xml = readText(p1FileAlt);
        if (!xml) return null;
        return {
            gas: currentValue(xml, "gas"),
            normal: currentValue(xml, "elec_house_nt"),
            low: currentValue(xml, "elec_house_lt")
        };
    }

    function billingPrice(xml, address, type) {
        var list = blocks(xml, "billingInfo");
        for (var i = 0; i < list.length; i++) {
            if (tagText(list[i], "internalAddress") === address && tagText(list[i], "type") === type)
                return parseNumber(tagText(list[i], "price"));
        }
        return NaN;
    }

    function baseField(xml, type) {
        var list = blocks(xml, "BaseField");
        for (var i = 0; i < list.length; i++) {
            if (tagText(list[i], "Type").toUpperCase() === type) return list[i];
        }
        return "";
    }

    function boolTag(block, tag, fallback) {
        var value = tagText(block, tag).toLowerCase();
        if (value === "true" || value === "1" || value === "yes") return true;
        if (value === "false" || value === "0" || value === "no") return false;
        return fallback;
    }

    function loadTariffs() {
        gasRate = 0;
        electricityRateNormal = 0;
        electricityRateLow = 0;
        separateBilling = false;
        tariffActive = false;

        var xml = readText(tariffFile);
        if (!xml) {
            var altXml = readText(tariffFileAlt);
            if (altXml) {
                xml = altXml;
                tariffSource = "/HCBv2/config/config_happ_pwrusage.xml";
            }
        }
        if (!xml) {
            tariffStatus = t("Tariefbestand niet gevonden of leeg", "Tariff file not found or empty");
            tariffChecked = true;
            return;
        }

        // Dit is de structuur die in het aangeleverde bestand daadwerkelijk staat.
        var electricityBilling = billingPrice(xml, "ElecBilling", "elec");
        var gasBilling = billingPrice(xml, "GasBilling", "gas");
        if (!isNaN(electricityBilling) && electricityBilling > 0) {
            electricityRateNormal = electricityBilling;
            electricityRateLow = electricityBilling;
        }
        if (!isNaN(gasBilling) && gasBilling > 0) gasRate = gasBilling;

        // BaseField overschrijft billingInfo alleen wanneer TSC dag/nacht heeft ingesteld.
        var power = baseField(xml, "POWER");
        var gas = baseField(xml, "GAS");
        if (power) {
            var peak = parseNumber(tagText(power, "TariffPeak"));
            var offPeak = parseNumber(tagText(power, "TariffOffPeak"));
            separateBilling = boolTag(power, "SeparateBilling", false);
            if (!isNaN(peak) && peak > 0) electricityRateNormal = peak;
            if (separateBilling && !isNaN(offPeak) && offPeak > 0)
                electricityRateLow = offPeak;
            else
                electricityRateLow = electricityRateNormal;
        }
        if (gas) {
            var gasTariff = parseNumber(tagText(gas, "TariffPeak"));
            if (!isNaN(gasTariff) && gasTariff > 0) gasRate = gasTariff;
        }

        tariffActive = gasRate > 0 && electricityRateNormal > 0 && electricityRateLow > 0;
        tariffStatus = tariffActive ? t("TSC-tarieven actief", "TSC tariffs active")
                                    : t("TSC-tarieven onvolledig", "TSC tariffs incomplete");
        tariffChecked = true;
    }

    function pad(value) { return value < 10 ? "0" + value : String(value); }
    function dayKey(date) {
        return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate());
    }

    function epochSeconds(date) {
        return Math.floor(date.getTime() / 1000);
    }

    function parseTimestamp(value) {
        var text = trim(value);
        if (/^\d{10}(?:\.\d+)?$/.test(text)) return Number(text) * 1000;
        if (/^\d{13}$/.test(text)) return Number(text);

        var match = /^(\d{4})-(\d\d)-(\d\d)[ T](\d\d):(\d\d):(\d\d)$/.exec(text);
        if (match) return new Date(+match[1], +match[2] - 1, +match[3], +match[4], +match[5], +match[6]).getTime();

        match = /^(\d\d)-(\d\d)-(\d{4})[ T](\d\d):(\d\d):(\d\d)$/.exec(text);
        if (match) return new Date(+match[3], +match[2] - 1, +match[1], +match[4], +match[5], +match[6]).getTime();
        return NaN;
    }

    function addRrdRow(result, timeValue, meterValue) {
        var timestamp = parseTimestamp(timeValue);
        var value = parseNumber(meterValue);
        if (!isNaN(timestamp) && !isNaN(value)) result.push({ time: timestamp, value: value });
    }

    function parseRrd(text) {
        var result = [];
        var raw = String(text || "");
        try {
            var json = JSON.parse(raw);
            if (json instanceof Array) {
                for (var i = 0; i < json.length; i++) {
                    if (json[i] instanceof Array && json[i].length >= 2)
                        addRrdRow(result, json[i][0], json[i][1]);
                    else if (json[i] && json[i].time !== undefined)
                        addRrdRow(result, json[i].time, json[i].value);
                }
            } else {
                for (var key in json) addRrdRow(result, key, json[key]);
            }
        } catch (jsonError) {
            var lines = raw.replace(/\r/g, "").split("\n");
            for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
                var line = trim(lines[lineIndex]);
                if (!line) continue;
                var match = /^(.*?)[;,]\s*(-?[0-9.,]+)\s*$/.exec(line);
                if (match) addRrdRow(result, trim(match[1]), match[2]);
            }
        }
        result.sort(function(a, b) { return a.time - b.time; });
        return result;
    }

    function calculateUsage(rows, midnight) {
        if (!rows || rows.length < 2) return NaN;

        var baseline = null;
        var nearestDistance = Number.MAX_VALUE;
        for (var i = 0; i < rows.length; i++) {
            var distance = Math.abs(rows[i].time - midnight.getTime());
            if (distance < nearestDistance) {
                baseline = rows[i];
                nearestDistance = distance;
            }
        }
        // Een uurreeks hoort een punt rond middernacht te hebben.
        if (!baseline || nearestDistance > 90 * 60 * 1000) return NaN;

        var latest = rows[rows.length - 1];
        if (latest.time < midnight.getTime()) return NaN;
        var difference = latest.value - baseline.value;
        if (difference < 0) return NaN;
        return difference / 1000.0;
    }

    function readToday(logger, callback) {
        var now = new Date();
        var midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0);
        // Vanaf 22:00 gisteren, zodat de rij rond 00:00 zeker in de uurreeks zit.
        var from = new Date(midnight.getTime() - 2 * 60 * 60 * 1000);

        // readableTime=0 voorkomt het datumformaatprobleem volledig.
        var url = "http://127.0.0.1/hcb_rrd?action=getRrdData"
                + "&loggerName=" + encodeURIComponent(logger)
                + "&rra=5yrhours&readableTime=0&nullForNaN=1"
                + "&from=" + epochSeconds(from)
                + "&to=" + epochSeconds(now);

        var request = new XMLHttpRequest();
        request.onreadystatechange = function() {
            if (request.readyState !== 4) return;
            if (request.status !== 200 && request.status !== 0) {
                callback(false, 0, "HTTP " + request.status);
                return;
            }
            var rows = parseRrd(request.responseText);
            var usage = calculateUsage(rows, midnight);
            callback(!isNaN(usage), isNaN(usage) ? 0 : usage,
                     isNaN(usage) ? t("Geen bruikbare RRD-rijen", "No usable RRD rows") : "");
        };
        request.open("GET", url, true);
        request.send();
    }

    function refreshUsage() {
        if (refreshing) {
            refreshPending = true;
            return;
        }
        refreshing = true;
        refreshPending = false;
        loadTariffs();

        var done = 0;
        var gasOk = false;
        var normalOk = false;
        var lowOk = false;
        var gasValue = 0;
        var normalValue = 0;
        var lowValue = 0;
        var gasError = "";
        var normalError = "";
        var lowError = "";

        function finish() {
            done++;
            if (done < 3) return;

            if (gasOk) gasUsage = gasValue;
            if (normalOk) electricityUsageNormal = normalValue;
            if (lowOk) electricityUsageLow = lowValue;

            gasStatus = gasOk ? "OK" : t("geen data", "no data") + " (" + gasError + ")";
            var problems = [];
            if (!normalOk) problems.push(t("NT: ", "Normal: ") + normalError);
            if (!lowOk) problems.push(t("LT: ", "Low: ") + lowError);
            electricityStatus = problems.length === 0 ? "OK"
                               : t("onvolledig", "incomplete") + " (" + problems.join(", ") + ")";
            usageChecked = true;
            activeDay = dayKey(new Date());
            refreshing = false;
            updateComparison();
            if (historyDay !== activeDay && !historyLoading && Date.now() - lastHistoryAttempt > 10 * 60 * 1000)
                refreshHistory();
            if (refreshPending) refreshUsage();
        }

        readToday("gas_quantity", function(ok, value, error) {
            gasOk = ok; gasValue = value; gasError = error; finish();
        });
        readToday("elec_quantity_nt", function(ok, value, error) {
            normalOk = ok; normalValue = value; normalError = error; finish();
        });
        readToday("elec_quantity_lt", function(ok, value, error) {
            lowOk = ok; lowValue = value; lowError = error; finish();
        });
    }

    function initialize() {
        var meters = readMeters();
        if (meters) {
            lastGasMeter = meters.gas;
            lastNormalMeter = meters.normal;
            lastLowMeter = meters.low;
        }
        refreshUsage();
        refreshHistory();
    }

    // Het aantal vergelijkingsdagen is instelbaar van 1 tot 30. Minder dan 1
    // is niet mogelijk; boven 30 worden de staven te druk voor het scherm.
    function limitDays(value) {
        var days = Math.round(Number(value));
        if (isNaN(days)) return 7;
        return Math.max(1, Math.min(30, days));
    }

    function loadSettings() {
        var raw = "";
        try { raw = settingsFile.read(); } catch (error) { raw = ""; }
        if (!raw) {
            try { raw = settingsFileAlt.read(); } catch (altError) { raw = ""; }
        }
        if (!raw) return;
        try {
            var settings = JSON.parse(raw);
            if (settings && settings.comparisonDays !== undefined) {
                comparisonDays = limitDays(settings.comparisonDays);
                pendingComparisonDays = comparisonDays;
            }
            // Ontbreekt een onderdeel (bestand van een oudere versie), dan
            // geldt de standaardwaarde; alleen echte true/false wordt overgenomen.
            if (settings && settings.tiles) {
                var gas = settings.tiles.gas || {};
                var electricity = settings.tiles.electricity || {};
                gasShowCost = boolOption(gas.cost, false);
                gasShowAverage = boolOption(gas.average, true);
                gasShowChart = boolOption(gas.chart, true);
                electricityShowCost = boolOption(electricity.cost, false);
                electricityShowAverage = boolOption(electricity.average, true);
                electricityShowChart = boolOption(electricity.chart, true);
            }
        } catch (error) {
            // Geen of onleesbaar settingsbestand: de standaardwaarde blijft gelden.
        }
    }

    function saveSettings() {
        var text = JSON.stringify({
            comparisonDays: comparisonDays,
            tiles: {
                gas: { cost: gasShowCost, average: gasShowAverage, chart: gasShowChart },
                electricity: { cost: electricityShowCost, average: electricityShowAverage,
                               chart: electricityShowChart }
            }
        });
        try {
            if (settingsFile.write(text)) return;
        } catch (error) {
            // Bestand bestaat nog niet of is niet schrijfbaar; hieronder via PUT.
        }
        try {
            if (settingsFileAlt.write(text)) return;
        } catch (altError) {
            // Ook de HCBv2-locatie is niet schrijfbaar; hieronder via PUT.
        }
        // Lukt aanmaken via FileIO niet, dan schrijft een PUT het bestand alsnog.
        try {
            var request = new XMLHttpRequest();
            request.open("PUT", "file:///qmf/config/energievandaag.json", true);
            request.send(text);
        } catch (putError) {
            // Niet kunnen bewaren mag de app niet blokkeren.
        }
    }

    function boolOption(value, fallback) {
        return value === true || value === false ? value : fallback;
    }

    // kind: "gas" of "electricity"; option: "cost", "average" of "chart".
    function tileOption(kind, option) {
        if (kind === "gas") {
            if (option === "cost") return gasShowCost;
            if (option === "average") return gasShowAverage;
            if (option === "chart") return gasShowChart;
        } else if (kind === "electricity") {
            if (option === "cost") return electricityShowCost;
            if (option === "average") return electricityShowAverage;
            if (option === "chart") return electricityShowChart;
        }
        return false;
    }

    function setTileOption(kind, option, value) {
        var on = value === true;
        if (kind === "gas") {
            if (option === "cost") gasShowCost = on;
            else if (option === "average") gasShowAverage = on;
            else if (option === "chart") gasShowChart = on;
            else return;
        } else if (kind === "electricity") {
            if (option === "cost") electricityShowCost = on;
            else if (option === "average") electricityShowAverage = on;
            else if (option === "chart") electricityShowChart = on;
            else return;
        } else {
            return;
        }
        saveSettings();
    }

    function toggleTileOption(kind, option) {
        setTileOption(kind, option, !tileOption(kind, option));
    }

    function resetTileOptions() {
        gasShowCost = false;
        gasShowAverage = true;
        gasShowChart = true;
        electricityShowCost = false;
        electricityShowAverage = true;
        electricityShowChart = true;
        saveSettings();
    }

    function requestComparisonDays(value) {
        var days = limitDays(value);
        if (days === pendingComparisonDays) return;
        pendingComparisonDays = days;
        comparisonTimer.restart();
    }

    function applyComparisonDays() {
        if (pendingComparisonDays === comparisonDays) return;
        comparisonDays = pendingComparisonDays;
        saveSettings();
        historyDay = "";
        updateComparison();
        refreshHistory();
    }

    function stepComparison(delta) {
        requestComparisonDays(pendingComparisonDays + delta);
    }

    function setComparisonDays(value) {
        requestComparisonDays(value);
    }

    // Alleen echte fouten; bij een geslaagde verversing blijft de regel leeg.
    function usageErrorText() {
        var parts = [];
        if (usageChecked && gasStatus !== "OK") parts.push("Gas: " + gasStatus);
        if (usageChecked && electricityStatus !== "OK") parts.push(t("Elektriciteit: ", "Electricity: ") + electricityStatus);
        if (historyChecked && historyStatus !== "OK") parts.push(t("Weekdata: ", "Week data: ") + historyStatus);
        return parts.join("  •  ");
    }

    function different(a, b) {
        if (isNaN(a) && isNaN(b)) return false;
        if (isNaN(a) || isNaN(b)) return true;
        return Math.abs(a - b) > 0.0001;
    }

    function checkMeterChanges() {
        if (dayKey(new Date()) !== activeDay) {
            initialize();
            return;
        }
        var meters = readMeters();
        if (!meters) return;
        var changed = different(lastGasMeter, meters.gas)
                   || different(lastNormalMeter, meters.normal)
                   || different(lastLowMeter, meters.low);
        lastGasMeter = meters.gas;
        lastNormalMeter = meters.normal;
        lastLowMeter = meters.low;
        if (changed) refreshUsage();
    }

    function forceSync() {
        refreshUsage();
    }

    // ---- Weekvergelijking -------------------------------------------------
    // Tellerstand op een tijdstip, lineair geinterpoleerd tussen twee uurwaarden.
    // NaN als het tijdstip buiten de data valt of er een gat van meer dan 2 uur zit.
    function counterAt(rows, target) {
        if (!rows || rows.length < 2) return NaN;
        var t = target.getTime();
        if (t < rows[0].time || t > rows[rows.length - 1].time) return NaN;
        if (rows[0].time === t) return rows[0].value;
        for (var i = 1; i < rows.length; i++) {
            // Valt het tijdstip precies op een rij (bv. het 00:00-label), dan is er niets te interpoleren.
            if (rows[i].time === t) return rows[i].value;
            if (rows[i].time > t) {
                var a = rows[i - 1];
                var b = rows[i];
                if (b.time - a.time > 2 * 60 * 60 * 1000) return NaN;
                return a.value + (b.value - a.value) * (t - a.time) / (b.time - a.time);
            }
        }
        return NaN;
    }

    // Verbruik van middernacht tot hetzelfde kloktijdstip als nu, dayOffset dagen geleden.
    function dayUsage(rows, dayOffset, now) {
        var y = now.getFullYear();
        var m = now.getMonth();
        var d = now.getDate() - dayOffset;
        var start = new Date(y, m, d, 0, 0, 0);
        var target = new Date(y, m, d, now.getHours(), now.getMinutes(), now.getSeconds());
        var a = counterAt(rows, start);
        var b = counterAt(rows, target);
        if (isNaN(a) || isNaN(b) || b < a) return NaN;
        return (b - a) / 1000.0;
    }

    // Gemiddelde over de bruikbare dagen. rowSets: een reeks per teller (stroom = NT + LT).
    // Een dag telt alleen mee als alle tellers voor die dag data hebben. Voor een
    // periode van 1 of 2 dagen is dat aantal dagen zelf de ondergrens.
    function referenceUsage(rowSets, now) {
        var total = 0;
        var days = 0;
        for (var k = 1; k <= comparisonDays; k++) {
            var sum = 0;
            var valid = true;
            for (var s = 0; s < rowSets.length; s++) {
                var usage = dayUsage(rowSets[s], k, now);
                if (isNaN(usage)) { valid = false; break; }
                sum += usage;
            }
            if (valid) { total += sum; days++; }
        }
        return days >= Math.min(3, comparisonDays) ? { average: total / days, days: days } : null;
    }

    function levelFor(ratio) {
        if (isNaN(ratio)) return -1;
        var p = Math.round((ratio - 1) * 100);
        if (p <= -3) return 0; // groen
        if (p >= 3) return 4;  // amber
        return 2;             // neutraal
    }

    function trendText(ratio) {
        if (isNaN(ratio)) return "";
        var percent = Math.round((ratio - 1) * 100);
        var sign = percent >= 0 ? "+" : "\u2212";
        return sign + Math.abs(percent) + "%";
    }

    function updateComparison() {
        var now = new Date();
        var gasRef = referenceUsage([gasHistory], now);
        var electricityRef = referenceUsage([normalHistory, lowHistory], now);

        gasReference = gasRef ? gasRef.average : NaN;
        electricityReference = electricityRef ? electricityRef.average : NaN;

        var gasRatio = (gasRef && gasRef.average >= minGasReference) ? gasUsage / gasRef.average : NaN;
        var electricityRatio = (electricityRef && electricityRef.average >= minElectricityReference)
                             ? electricityUsage / electricityRef.average : NaN;

        gasLevel = levelFor(gasRatio);
        electricityLevel = levelFor(electricityRatio);
        gasTrend = trendText(gasRatio);
        electricityTrend = trendText(electricityRatio);

        // De staven gebruiken dezelfde dagberekening als het gemiddelde,
        // zodat grafiek, gemiddeldelijn, chip en hulptekst bij elkaar passen.
        gasBars = dailyBars([gasHistory], usageChecked ? gasUsage : NaN, now);
        electricityBars = dailyBars([normalHistory, lowHistory], usageChecked ? electricityUsage : NaN, now);
        gasChartScale = chartScale(gasBars, gasReference);
        electricityChartScale = chartScale(electricityBars, electricityReference);
    }

    // Eén waarde per dag: comparisonDays vorige dagen (oudste eerst) en daarna
    // vandaag. Een dag is alleen geldig als alle tellers voor die dag data hebben.
    function dailyBars(rowSets, todayValue, now) {
        var result = [];
        for (var k = comparisonDays; k >= 1; k--) {
            var sum = 0;
            var valid = true;
            for (var s = 0; s < rowSets.length; s++) {
                var usage = dayUsage(rowSets[s], k, now);
                if (isNaN(usage)) { valid = false; break; }
                sum += usage;
            }
            result.push({ value: valid ? sum : 0, valid: valid });
        }
        result.push({ value: isNaN(todayValue) ? 0 : todayValue, valid: !isNaN(todayValue) });
        return result;
    }

    // Schaalmoment voor de afwijkingsgrafiek: de grootste afwijking vult de
    // halve hoogte, met een ondergrens van 10% van het gemiddelde.
    function chartScale(bars, reference) {
        if (isNaN(reference) || reference <= 0) return NaN;
        var maxDiff = chartMaxDiff(bars, reference);
        return Math.max(maxDiff, reference * 0.10, 0.0001);
    }

    function chartMaxDiff(bars, reference) {
        var max = 0;
        for (var i = 0; i < bars.length; i++) {
            // Ontbrekende dagen staan als 0 op het scherm, maar mogen de
            // schaal van de wél beschikbare dagen niet beïnvloeden.
            if (!bars[i].valid) continue;
            var diff = Math.abs((bars[i].value) - reference);
            if (diff > max) max = diff;
        }
        return max;
    }

    function comparisonText(level, trend, reference, unit) {
        if (level < 0 || isNaN(reference)) return "";
        var ref = comparisonDays === 1 ? t("gisteren (", "yesterday (")
                                      : t("gem. vorige ", "avg. previous ") + comparisonDays + t(" dagen (", " days (");
        
        if (level === 2) {
            return t("Gelijk aan ", "Equal to ") + ref + nl(reference, 2) + " " + unit + ")";
        }
        var amount = String(trend || "");
        if (amount.length > 0 && (amount.charAt(0) === "+" || amount.charAt(0) === "\u2212"))
            amount = amount.substring(1);
        
        return amount + " " + (level < 2 ? t("onder", "below") : t("boven", "above"))
               + " " + ref + nl(reference, 2) + " " + unit + ")";
    }

    function tileHelpText(reference, unit) {
        if (isNaN(reference)) return "";
        if (comparisonDays === 1) return t("Gisteren ", "Yesterday ") + nl(reference, 2) + " " + unit;
        // Vanaf 14 dagen is de volledige regel te breed voor de tegel; dan
        // vervalt "vorige" en blijft het aantal dagen leesbaar.
        if (comparisonDays >= 14)
            return t("Gem. ", "Avg. ") + nl(reference, 2) + " " + unit + " \u00b7 "
                   + comparisonDays + t(" dagen", " days");
        return t("Gem. ", "Avg. ") + nl(reference, 2) + " " + unit + " \u00b7 "
               + t("vorige ", "previous ") + comparisonDays + t(" dagen", " days");
    }

    // Eén compacte tariefregel per kaart; ontbreekt een tarief, dan blijft
    // zichtbaar dat er niets is ingesteld.
    function tariffText(kind) {
        if (kind === "gas") {
            if (!(gasRate > 0)) return t("Tarief \u20ac \u2014", "Tariff \u20ac \u2014");
            return t("Tarief ", "Tariff ") + euro(gasRate, 4) + "/m\u00b3";
        }
        if (!(electricityRateNormal > 0)) return t("Tarief \u20ac \u2014", "Tariff \u20ac \u2014");
        if (separateBilling) {
            if (!(electricityRateLow > 0)) return t("Tarief \u20ac \u2014", "Tariff \u20ac \u2014");
            return t("Tarief laag ", "Low tariff ") + euro(electricityRateLow, 4)
                   + t(" \u00b7 hoog ", " \u00b7 high ") + euro(electricityRateNormal, 4) + "/kWh";
        }
        return t("Tarief ", "Tariff ") + euro(electricityRateNormal, 4) + "/kWh";
    }

    function costText(value, tariffSet) {
        return tariffSet ? euro(value, 2) : "\u20ac \u2014";
    }

    function dateLabel() {
        var now = new Date();
        if (english) {
            var englishDays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
            var englishMonths = ["January", "February", "March", "April", "May", "June",
                                 "July", "August", "September", "October", "November", "December"];
            return englishDays[now.getDay()] + " " + now.getDate() + " "
                   + englishMonths[now.getMonth()] + " " + now.getFullYear();
        }
        var dutchDays = ["zondag", "maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag"];
        var dutchMonths = ["januari", "februari", "maart", "april", "mei", "juni",
                           "juli", "augustus", "september", "oktober", "november", "december"];
        return dutchDays[now.getDay()] + " " + now.getDate() + " "
               + dutchMonths[now.getMonth()] + " " + now.getFullYear();
    }

    function readHistory(logger, callback) {
        var now = new Date();
        var first = new Date(now.getFullYear(), now.getMonth(), now.getDate() - comparisonDays, 0, 0, 0);
        // Twee uur extra vooraf, zodat de rij rond 00:00 van de eerste dag zeker in de reeks zit.
        var from = new Date(first.getTime() - 2 * 60 * 60 * 1000);
        var url = "http://127.0.0.1/hcb_rrd?action=getRrdData"
                + "&loggerName=" + encodeURIComponent(logger)
                + "&rra=5yrhours&readableTime=0&nullForNaN=1"
                + "&from=" + epochSeconds(from)
                + "&to=" + epochSeconds(now);

        var request = new XMLHttpRequest();
        request.onreadystatechange = function() {
            if (request.readyState !== 4) return;
            if (request.status !== 200 && request.status !== 0) {
                callback(false, [], "HTTP " + request.status);
                return;
            }
            var rows = parseRrd(request.responseText);
            callback(rows.length >= 2, rows, rows.length >= 2 ? ""
                     : t("Geen bruikbare RRD-rijen", "No usable RRD rows"));
        };
        request.open("GET", url, true);
        request.send();
    }

    // Vorige dagen veranderen niet meer: een keer per dag ophalen is genoeg.
    function refreshHistory() {
        if (historyLoading) {
            historyPending = true;
            return;
        }
        historyLoading = true;
        historyPending = false;
        lastHistoryAttempt = Date.now();

        var done = 0;
        var results = {};

        function finish(name, ok, rows, error) {
            results[name] = { ok: ok, rows: rows, error: error };
            done++;
            if (done < 3) return;

            if (results.gas.ok) gasHistory = results.gas.rows;
            if (results.nt.ok) normalHistory = results.nt.rows;
            if (results.lt.ok) lowHistory = results.lt.rows;

            var allOk = results.gas.ok && results.nt.ok && results.lt.ok;
            historyDay = allOk ? dayKey(new Date()) : "";
            if (allOk) {
                historyStatus = "OK";
            } else {
                var problems = [];
                if (!results.gas.ok) problems.push("gas: " + results.gas.error);
                if (!results.nt.ok) problems.push(t("NT: ", "Normal: ") + results.nt.error);
                if (!results.lt.ok) problems.push(t("LT: ", "Low: ") + results.lt.error);
                historyStatus = problems.join(", ");
            }
            historyChecked = true;
            historyLoading = false;
            updateComparison();
            if (historyPending) refreshHistory();
        }

        readHistory("gas_quantity", function(ok, rows, error) { finish("gas", ok, rows, error); });
        readHistory("elec_quantity_nt", function(ok, rows, error) { finish("nt", ok, rows, error); });
        readHistory("elec_quantity_lt", function(ok, rows, error) { finish("lt", ok, rows, error); });
    }

    function weekdayLabel(offset) {
        var now = new Date();
        var d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - offset);
        var days = english ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
                           : ["zo", "ma", "di", "wo", "do", "vr", "za"];
        return days[d.getDay()];
    }

    function nl(value, decimals) {
        var number = Number(value);
        if (isNaN(number)) number = 0;
        var text = number.toFixed(decimals);
        return english ? text : text.replace(".", ",");
    }

    function euro(value, decimals) {
        return "€ " + nl(value, decimals === undefined ? 2 : decimals);
    }
}
