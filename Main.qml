import QtQuick 2.15
import QtQuick.Window 2.15

Window {
    id: window
    visible: true
    visibility: Window.FullScreen
    width: 1920
    height: 1080
    title: "Persona Shell — Persona 3 Reload"
    color: "#06172f"

    Item {
        id: scene
        anchors.fill: parent
        focus: true

        property var sections: ["SKILL", "ITEM", "EQUIP", "PERSONA", "STATS", "QUEST", "SOCIAL LINK", "CALENDAR", "SYSTEM"]
        property var shellSections: ["Aplicación", "Sistema", "Archivos", "Config", "Sesión"]
        property int selectedIndex: 1
        property string currentPage: ""
        property real motion: 0
        property bool reducedMotion: false

        Timer {
            interval: 32
            repeat: true
            running: !scene.reducedMotion
            onTriggered: {
                scene.motion = (scene.motion + 0.45) % 10000
                waves.requestPaint()
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#061426" }
                GradientStop { position: 0.42; color: "#063b86" }
                GradientStop { position: 0.72; color: "#087ce0" }
                GradientStop { position: 1.0; color: "#071c58" }
            }
        }

        // Grandes planos diagonales: la composición no es una tarjeta centrada.
        Rectangle {
            width: parent.width * 0.58
            height: parent.height * 1.5
            x: parent.width * 0.43 + Math.sin(scene.motion / 180) * 18
            y: -parent.height * 0.22
            rotation: 17
            gradient: Gradient {
                GradientStop { position: 0; color: "#05d8f0" }
                GradientStop { position: 0.55; color: "#0876d9" }
                GradientStop { position: 1; color: "#082e91" }
            }
            opacity: 0.88
        }

        Rectangle {
            width: parent.width * 0.33
            height: parent.height * 1.35
            x: parent.width * 0.75
            y: -parent.height * 0.15
            rotation: 17
            color: "#061a48"
            opacity: 0.68
        }

        Rectangle {
            width: parent.width * 0.22
            height: parent.height * 1.2
            x: parent.width * 0.82
            y: -parent.height * 0.1
            rotation: 17
            color: "#19d5ee"
            opacity: 0.13
        }

        // Silueta gráfica abstracta en el borde izquierdo.
        Canvas {
            id: leftArtwork
            x: 0
            y: 0
            width: parent.width * 0.34
            height: parent.height
            opacity: 0.96
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)

                // Fragmentos geométricos pequeños: acompañan la composición sin dominarla.
                c.fillStyle = "rgba(4, 215, 239, 0.72)"
                c.beginPath()
                c.moveTo(width * 0.08, height * 0.13)
                c.lineTo(width * 0.30, height * 0.18)
                c.lineTo(width * 0.18, height * 0.27)
                c.closePath()
                c.fill()

                c.fillStyle = "rgba(7, 22, 46, 0.88)"
                c.beginPath()
                c.moveTo(0, height * 0.34)
                c.lineTo(width * 0.24, height * 0.39)
                c.lineTo(width * 0.10, height * 0.49)
                c.lineTo(0, height * 0.46)
                c.closePath()
                c.fill()

                c.fillStyle = "rgba(4, 215, 239, 0.34)"
                c.beginPath()
                c.moveTo(width * 0.03, height * 0.63)
                c.lineTo(width * 0.20, height * 0.68)
                c.lineTo(width * 0.12, height * 0.76)
                c.closePath()
                c.fill()

                c.fillStyle = "#ec4774"
                c.beginPath()
                c.moveTo(width * 0.22, height * 0.82)
                c.lineTo(width * 0.30, height * 0.86)
                c.lineTo(width * 0.18, height * 0.91)
                c.closePath()
                c.fill()

                c.strokeStyle = "rgba(190, 248, 255, 0.58)"
                c.lineWidth = 3
                c.beginPath()
                c.moveTo(width * 0.04, height * 0.56)
                c.lineTo(width * 0.28, height * 0.60)
                c.stroke()
            }
        }

        // Trazos ambientales animados.
        Canvas {
            id: waves
            anchors.fill: parent
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)
                for (var i = 0; i < 9; ++i) {
                    var y = height * (0.10 + i * 0.055)
                    c.beginPath()
                    c.moveTo(width * 0.28, y)
                    c.bezierCurveTo(width * 0.48, y - 80 + Math.sin(scene.motion / 90 + i) * 22,
                                    width * 0.72, y + 100, width * 1.04, y - 20)
                    c.strokeStyle = i % 3 === 0 ? "rgba(113,246,255,0.23)" : "rgba(255,255,255,0.09)"
                    c.lineWidth = i % 3 === 0 ? 3 : 1.5
                    c.stroke()
                }
            }
        }

        Text {
            x: parent.width * 0.80
            y: parent.height * 0.27
            text: "3"
            font.pixelSize: parent.height * 0.62
            font.bold: true
            font.italic: true
            color: "#d7f7ff"
            opacity: 0.12
            rotation: -8
        }

        Text {
            x: parent.width * 0.035
            y: parent.height * 0.055
            text: "PERSONA SHELL"
            color: "white"
            font.pixelSize: Math.max(15, parent.height * 0.022)
            font.bold: true
            font.letterSpacing: 5
        }
        Rectangle {
            x: parent.width * 0.19
            y: parent.height * 0.078
            width: parent.width * 0.77
            height: 1
            color: "#78eaff"
            opacity: 0.48
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: parent.width * 0.035
            y: parent.height * 0.055
            text: "PERSONA 3 RELOAD   /   ALPHA 0.0.2"
            color: "#7eeaff"
            font.pixelSize: Math.max(10, parent.height * 0.013)
            font.letterSpacing: 2
        }

        Text {
            x: parent.width * 0.34
            y: parent.height * 0.19
            text: "月光館学園"
            color: "#8deeff"
            font.pixelSize: parent.height * 0.018
            font.letterSpacing: 5
        }
        Text {
            x: parent.width * 0.33
            y: parent.height * 0.225
            text: scene.currentPage === "" ? "PERSONA 3" : scene.currentPage.toUpperCase()
            color: "white"
            font.pixelSize: parent.height * 0.075
            font.bold: true
            font.letterSpacing: 3
        }
        Text {
            x: parent.width * 0.335
            y: parent.height * 0.315
            text: scene.currentPage === "" ? "RELOAD" : "TARTARUS // SYSTEM"
            color: "#48d9ff"
            font.pixelSize: parent.height * 0.027
            font.letterSpacing: 10
        }
        Rectangle {
            x: parent.width * 0.335
            y: parent.height * 0.365
            width: parent.width * 0.11
            height: 4
            color: "#54eaff"
            rotation: -2
        }

        // Menú principal: tipografía grande, inclinación y selección con acento cálido.
        Item {
            id: menu
            visible: scene.currentPage === ""
            x: parent.width * 0.34
            y: parent.height * 0.405
            width: parent.width * 0.53
            height: parent.height * 0.49

            // Un único selector se desplaza entre opciones en vez de aparecer instantáneamente.
            Rectangle {
                id: selectionPlate
                x: 0
                y: scene.selectedIndex * (menu.height * 0.178)
                width: menu.width * 0.91
                height: menu.height * 0.17
                rotation: -1
                color: "#ed426e"
                opacity: 0.96
                z: 0

                Behavior on y {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 5
                    color: "#fff4f7"
                    opacity: 0.9
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: parent.width * 0.16
                    height: 3
                    color: "#ffd8e3"
                    opacity: 0.8
                }
            }

            Repeater {
                model: scene.shellSections
                delegate: Item {
                    id: menuEntry
                    property bool selected: index === scene.selectedIndex
                    x: index * 13
                    y: index * (menu.height * 0.178)
                    width: menu.width * 0.91
                    height: menu.height * 0.17
                    rotation: -7 + index * 0.35

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 11
                        height: 34
                        color: menuEntry.selected ? "#071b4a" : "#5beaff"
                        rotation: 12
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 32
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: menuEntry.selected ? "#071b4a" : (index % 2 === 0 ? "#f4fdff" : "#9bf2ff")
                        font.pixelSize: parent.height * 0.76
                        font.bold: true
                        font.italic: true
                        font.letterSpacing: menuEntry.selected ? 1 : 0
                        scale: menuEntry.selected ? 1.0 : 0.88
                        Behavior on scale {
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }
                        Behavior on color {
                            ColorAnimation { duration: 180 }
                        }
                        rotation: -1
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: menuEntry.selected ? "▶" : "◆"
                        color: menuEntry.selected ? "#071b4a" : "#63eaff"
                        font.pixelSize: 22
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            scene.selectedIndex = index
                            scene.currentPage = modelData
                        }
                    }
                }
            }
        }

        // Vista de sección: mantiene el lenguaje visual, no abre otra ventana.
        Item {
            visible: scene.currentPage !== ""
            x: parent.width * 0.35
            y: parent.height * 0.43
            width: parent.width * 0.57
            height: parent.height * 0.4

            Text {
                text: "◆   " + scene.currentPage.toUpperCase()
                color: "#ffffff"
                font.pixelSize: parent.height * 0.12
                font.bold: true
                font.italic: true
            }
            Text {
                y: parent.height * 0.22
                width: parent.width * 0.8
                text: "SECCIÓN EN CONSTRUCCIÓN"
                color: "#ff7193"
                font.pixelSize: parent.height * 0.065
                font.bold: true
                font.letterSpacing: 3
            }
            Text {
                y: parent.height * 0.42
                text: "ESC  VOLVER AL MENÚ"
                color: "#a4f5ff"
                font.pixelSize: parent.height * 0.045
                font.letterSpacing: 2
            }
        }

        // Caja de estado deliberadamente pequeña, como HUD de juego.
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: parent.width * 0.035
            anchors.bottomMargin: parent.height * 0.075
            width: parent.width * 0.19
            height: parent.height * 0.13
            color: "#061a3b"
            opacity: 0.76
            rotation: -2
            border.color: "#4edcf5"
            border.width: 1

            Column {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 7
                Text {
                    text: "TARTARUS  //  TERMINAL"
                    color: "#65e5ff"
                    font.pixelSize: parent.parent.height * 0.16
                    font.letterSpacing: 3
                }
                Text {
                    text: "La noche todavía no termina."
                    color: "white"
                    font.pixelSize: parent.parent.height * 0.18
                }
                Text {
                    text: "PERSONA SHELL  •  0.0.2"
                    color: "#8abbd8"
                    font.pixelSize: parent.parent.height * 0.12
                }
            }
        }

        Text {
            x: parent.width * 0.035
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.045
            text: scene.currentPage === "" ? "↑  ↓   NAVEGAR       ENTER   SELECCIONAR       ESC   SALIR" : "ESC   VOLVER"
            color: "#85eaff"
            font.pixelSize: Math.max(10, parent.height * 0.014)
            font.letterSpacing: 2
        }

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (scene.currentPage !== "")
                    scene.currentPage = ""
                else
                    window.close()
                event.accepted = true
            } else if (scene.currentPage === "" && event.key === Qt.Key_Down) {
                scene.selectedIndex = (scene.selectedIndex + 1) % scene.shellSections.length
                event.accepted = true
            } else if (scene.currentPage === "" && event.key === Qt.Key_Up) {
                scene.selectedIndex = (scene.selectedIndex - 1 + scene.shellSections.length) % scene.shellSections.length
                event.accepted = true
            } else if (scene.currentPage === "" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                scene.currentPage = scene.shellSections[scene.selectedIndex]
                event.accepted = true
            }
        }
    }
}
