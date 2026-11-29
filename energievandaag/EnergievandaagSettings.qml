import QtQuick 2.1

// Instellingenweergave voor de tegels op het startscherm. Wordt door het
// detailscherm over de volledige 800x480-referentielaag gelegd.
Item {
    id: settings
    objectName: "settingsView"

    signal closed()

    // Volle achtergrond; vangt aanrakingen op zodat het detailscherm eronder
    // niet reageert.
    Rectangle {
        anchors.fill: parent
        color: "#DDDDDD"
        MouseArea { anchors.fill: parent }
    }

    // ---- Koptekst ---------------------------------------------------------
    Item {
        id: head
        x: 16; y: 0
        width: 768; height: 56

        // Terug naar het detailscherm: chevron met raakvlak 56x56.
        Item {
            id: backButton
            objectName: "settingsBack"
            x: 15; y: 0
            width: 56; height: 56

            Item {
                anchors.centerIn: parent
                width: 20; height: 20

                Rectangle {
                    x: 6; y: 9; width: 12; height: 2; radius: 1
                    color: "#555555"
                    rotation: -45
                    transformOrigin: Item.Left
                }
                Rectangle {
                    x: 6; y: 9; width: 12; height: 2; radius: 1
                    color: "#555555"
                    rotation: 45
                    transformOrigin: Item.Left
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: settings.closed()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            text: app.t("Instellingen", "Settings")
            font.pixelSize: 24
            font.family: qfont.regular.name
            color: "#555555"
        }
    }

    // ---- Kaarten: gas links, elektriciteit rechts -------------------------
    EnergievandaagSettingsCard { kind: "gas"; x: 16; y: 64 }
    EnergievandaagSettingsCard { kind: "electricity"; x: 408; y: 64 }

    // ---- Voetregel --------------------------------------------------------
    Item {
        id: footer
        x: 16; y: 416
        width: 768; height: 52

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 120 - 12 - 130 - 16
            text: app.t("Voor de tegels op het startscherm \u00b7 direct bewaard",
                        "For the tiles on the start screen \u00b7 saved immediately")
            font.pixelSize: 15
            font.family: qfont.regular.name
            color: "#4B5361"
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        // Standaard herstellen
        Rectangle {
            id: resetButton
            objectName: "settingsReset"
            x: parent.width - 130 - 12 - 120
            anchors.verticalCenter: parent.verticalCenter
            width: 130; height: 48
            radius: 12
            color: resetArea.pressed ? "#E4E8EE" : "#FFFFFF"

            Text {
                anchors.centerIn: parent
                text: app.t("Standaard", "Defaults")
                font.pixelSize: 16
                font.family: qfont.semiBold.name
                color: "#1F2430"
            }

            MouseArea {
                id: resetArea
                anchors.fill: parent
                onClicked: app.resetTileOptions()
            }
        }

        // Gereed
        Rectangle {
            id: doneButton
            objectName: "settingsDone"
            x: parent.width - width
            anchors.verticalCenter: parent.verticalCenter
            width: 120; height: 48
            radius: 12
            color: doneArea.pressed ? "#3A4150" : "#1F2430"

            Text {
                anchors.centerIn: parent
                text: app.t("Gereed", "Done")
                font.pixelSize: 16
                font.family: qfont.semiBold.name
                color: "#FFFFFF"
            }

            MouseArea {
                id: doneArea
                anchors.fill: parent
                onClicked: settings.closed()
            }
        }
    }
}
