#!/bin/sh
DIR=/qmf/qml/apps/energievandaag
ERROR=0
for FILE in EnergievandaagApp.qml EnergievandaagElektriciteitTile.qml EnergievandaagGasTile.qml EnergievandaagScreen.qml EnergievandaagIndicator.qml EnergievandaagTileBody.qml EnergievandaagSettings.qml EnergievandaagSettingsCard.qml qmldir version.txt; do
  if [ -f "$DIR/$FILE" ]; then echo "OK: $FILE"; else echo "ONTBREEKT: $FILE"; ERROR=1; fi
done

NOW=$(date +%s)
FROM=$((NOW - 90000))
echo ""
for LOGGER in gas_quantity elec_quantity_nt elec_quantity_lt; do
  echo "RRD-test $LOGGER:"
  wget -qO- "http://127.0.0.1/hcb_rrd?action=getRrdData&loggerName=$LOGGER&rra=5yrhours&readableTime=0&nullForNaN=1&from=$FROM&to=$NOW" | head -c 220
  echo ""
done

echo "Weekdata (aantal rijen, 30 dagen):"
FROM30=$((NOW - 30 * 86400))
for LOGGER in gas_quantity elec_quantity_nt elec_quantity_lt; do
  N=$(wget -qO- "http://127.0.0.1/hcb_rrd?action=getRrdData&loggerName=$LOGGER&rra=5yrhours&readableTime=0&nullForNaN=1&from=$FROM30&to=$NOW" | grep -o '[0-9]\{10\}' | wc -l)
  echo "  $LOGGER: $N rijen (verwacht ongeveer 720)"
done
exit $ERROR
