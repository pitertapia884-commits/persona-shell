import QtQuick 2.15
import QtQuick.Window 2.15

Window {
    id: window
    visible: true
    visibility: Window.FullScreen
    width: 1920
    height: 1080
    title: "Persona Shell — Persona 3 Reload"
    color: "#041126"

    // Atajos de ventana: siguen funcionando aunque un control interno pierda el foco.
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (scene.currentPage === "Aplicación" && appSearch.text.length > 0) {
                appSearch.text = ""
                appSearch.forceActiveFocus()
            } else if (scene.currentPage !== "") {
                scene.currentPage = ""
                scene.forceActiveFocus()
            } else {
                window.close()
            }
        }
    }

    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !appSearch.activeFocus
        onActivated: {
            scene.appFocusArea = "categories"
            scene.selectedCategoryIndex = Math.max(0, scene.selectedCategoryIndex - 1)
            scene.appCategory = scene.appCategories[scene.selectedCategoryIndex]
            scene.refreshApplications()
        }
    }

    Shortcut {
        sequence: "Right"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !appSearch.activeFocus
        onActivated: {
            scene.appFocusArea = "categories"
            scene.selectedCategoryIndex = Math.min(scene.appCategories.length - 1, scene.selectedCategoryIndex + 1)
            scene.appCategory = scene.appCategories[scene.selectedCategoryIndex]
            scene.refreshApplications()
        }
    }

    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación"
        onActivated: scene.selectApplication(Math.min(scene.selectedAppIndex + 1, scene.filteredApplications.length - 1))
    }

    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación"
        onActivated: scene.selectApplication(Math.max(scene.selectedAppIndex - 1, 0))
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación"
        onActivated: scene.launchSelectedApplication()
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación"
        onActivated: scene.launchSelectedApplication()
    }

    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === ""
        onActivated: scene.selectedIndex = (scene.selectedIndex + 1) % scene.shellSections.length
    }

    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === ""
        onActivated: scene.selectedIndex = (scene.selectedIndex - 1 + scene.shellSections.length) % scene.shellSections.length
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === ""
        onActivated: scene.currentPage = scene.shellSections[scene.selectedIndex]
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === ""
        onActivated: scene.currentPage = scene.shellSections[scene.selectedIndex]
    }

    Item {
        id: scene
        anchors.fill: parent
        focus: true

        property var shellSections: ["Aplicación", "Sistema", "Archivos", "Config", "Sesión"]
        property var sectionCodes: ["01", "02", "03", "04", "05"]
        property int selectedIndex: 0
        property string currentPage: ""
        property real motion: 0
        property bool reducedMotion: false
        property string appSearchText: ""
        property string appCategory: "Todas"
        property string appFocusArea: "search"
        property int selectedCategoryIndex: 0
        property int selectedAppIndex: -1
        property var filteredApplications: []
        property var appCategories: ["Todas"]
        property var selectedApp: null
        property string appLaunchStatus: ""

        function normalizeSearch(value) {
            return String(value).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        }

        function refreshApplications() {
            var allApps = appCatalog.applications
            var categories = ["Todas"]
            for (var i = 0; i < allApps.length; ++i) {
                var category = allApps[i].category || "Other"
                if (categories.indexOf(category) === -1)
                    categories.push(category)
            }
            categories.sort()
            categories.splice(categories.indexOf("Todas"), 1)
            categories.unshift("Todas")
            appCategories = categories

            if (categories.indexOf(appCategory) === -1)
                appCategory = "Todas"

            var needle = normalizeSearch(appSearchText.trim())
            var startsWithResults = []
            var containsResults = []
            for (var j = 0; j < allApps.length; ++j) {
                var app = allApps[j]
                var categoryMatch = appCategory === "Todas" || app.category === appCategory
                var searchableName = normalizeSearch(app.name)
                if (categoryMatch && (!needle || searchableName.indexOf(needle) !== -1)) {
                    if (needle && searchableName.indexOf(needle) === 0)
                        startsWithResults.push(app)
                    else
                        containsResults.push(app)
                }
            }

            // Prioriza nombres que empiezan con lo escrito; el resto queda debajo.
            var results = startsWithResults.concat(containsResults)
            filteredApplications = results
            selectedAppIndex = results.length > 0 ? 0 : -1
            selectedApp = results.length > 0 ? results[0] : null
            appLaunchStatus = ""
        }

        function selectApplication(index) {
            if (index < 0 || index >= filteredApplications.length)
                return
            selectedAppIndex = index
            selectedApp = filteredApplications[index]
            appLaunchStatus = ""
        }

        function launchSelectedApplication() {
            if (!selectedApp)
                return
            var allApps = appCatalog.applications
            for (var i = 0; i < allApps.length; ++i) {
                if (allApps[i].desktopId === selectedApp.desktopId) {
                    appLaunchStatus = appCatalog.launch(i)
                        ? "INICIANDO APLICACIÓN..."
                        : "NO SE PUDO INICIAR"
                    return
                }
            }
            appLaunchStatus = "APLICACIÓN NO DISPONIBLE"
        }

        onCurrentPageChanged: {
            if (currentPage === "Aplicación") {
                appFocusArea = "search"
                selectedCategoryIndex = Math.max(0, appCategories.indexOf(appCategory))
                refreshApplications()
                Qt.callLater(function() { appSearch.forceActiveFocus() })
            }
        }

        Connections {
            target: appCatalog
            function onApplicationsChanged() {
                scene.refreshApplications()
            }
        }

        Timer {
            interval: 48
            repeat: true
            running: !scene.reducedMotion
            onTriggered: {
                scene.motion = (scene.motion + 0.7) % 10000
                waves.requestPaint()
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#030b1b" }
                GradientStop { position: 0.34; color: "#06275d" }
                GradientStop { position: 0.70; color: "#0876ca" }
                GradientStop { position: 1.0; color: "#04143b" }
            }
        }

        // Diagonal principal: se mueve lentamente para que el fondo nunca quede congelado.
        Rectangle {
            id: cyanPlane
            width: parent.width * 0.58
            height: parent.height * 1.55
            x: parent.width * 0.46 + Math.sin(scene.motion / 210) * 28
            y: -parent.height * 0.25
            rotation: 17
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#05dff4" }
                GradientStop { position: 0.48; color: "#087bdc" }
                GradientStop { position: 1.0; color: "#092b83" }
            }
            opacity: 0.82
        }

        Rectangle {
            id: darkPlane
            width: parent.width * 0.31
            height: parent.height * 1.5
            x: parent.width * 0.76
            y: -parent.height * 0.22
            rotation: 17
            color: "#03102d"
            opacity: 0.78
        }

        Rectangle {
            width: parent.width * 0.12
            height: parent.height * 1.4
            x: parent.width * 0.88 + Math.sin(scene.motion / 145) * 13
            y: -parent.height * 0.18
            rotation: 17
            color: "#38efff"
            opacity: 0.16
        }

        // Grandes marcas gráficas en el borde: varias capas, no una silueta minimalista.
        Item {
            x: -parent.width * 0.08
            y: parent.height * 0.12
            width: parent.width * 0.38
            height: parent.height * 0.78
            rotation: -9

            Rectangle {
                x: 0; y: 0
                width: parent.width * 0.58; height: parent.height * 0.15
                color: "#00dff5"; opacity: 0.78
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.08; y: parent.height * 0.24
                width: parent.width * 0.72; height: parent.height * 0.045
                color: "#e94b83"; opacity: 0.92
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.02; y: parent.height * 0.34
                width: parent.width * 0.48; height: parent.height * 0.20
                color: "#06112f"; opacity: 0.82
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.18; y: parent.height * 0.62
                width: parent.width * 0.64; height: parent.height * 0.07
                color: "#50eaff"; opacity: 0.64
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.40; y: parent.height * 0.78
                width: parent.width * 0.34; height: parent.height * 0.12
                color: "#e94b83"; opacity: 0.84
                rotation: -17
            }
        }

        // Anillos diagonales que giran despacio detrás del menú.
        Item {
            x: parent.width * 0.69
            y: parent.height * 0.20
            width: parent.height * 0.60
            height: parent.height * 0.60
            rotation: -18
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.color: "#7ceeff"
                border.width: 3
                opacity: 0.18
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.72
                height: parent.height * 0.72
                radius: width / 2
                color: "transparent"
                border.color: "#ff5c91"
                border.width: 2
                opacity: 0.25
            }
            RotationAnimation on rotation {
                from: -18; to: 342
                duration: 52000
                loops: Animation.Infinite
                running: !scene.reducedMotion
            }
        }

        // Partículas geométricas flotantes.
        Repeater {
            model: 18
            delegate: Rectangle {
                property real baseY: parent.height * (0.12 + (index % 8) * 0.105)
                width: 5 + (index % 3) * 3
                height: width
                x: parent.width * (0.31 + (index * 37 % 65) / 100)
                y: baseY
                rotation: 45
                color: index % 4 === 0 ? "#ff6b9c" : "#9af6ff"
                opacity: 0.24 + (index % 4) * 0.10

                SequentialAnimation on y {
                    running: !scene.reducedMotion
                    loops: Animation.Infinite
                    NumberAnimation { to: baseY - 38 - (index % 4) * 12; duration: 2600 + index * 170; easing.type: Easing.InOutSine }
                    NumberAnimation { to: baseY; duration: 2900 + index * 130; easing.type: Easing.InOutSine }
                }
            }
        }

        Canvas {
            id: waves
            anchors.fill: parent
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)
                for (var i = 0; i < 13; ++i) {
                    var y = height * (0.12 + i * 0.052)
                    c.beginPath()
                    c.moveTo(width * 0.24, y)
                    c.bezierCurveTo(width * 0.45, y - 95 + Math.sin(scene.motion / 105 + i) * 28,
                                    width * 0.72, y + 78, width * 1.04, y - 28)
                    c.strokeStyle = i % 3 === 0 ? "rgba(111,244,255,0.25)" : "rgba(255,255,255,0.075)"
                    c.lineWidth = i % 3 === 0 ? 3 : 1.4
                    c.stroke()
                }
            }
        }

        Text {
            x: parent.width * 0.78
            y: parent.height * 0.18
            text: "3"
            font.pixelSize: parent.height * 0.78
            font.bold: true
            font.italic: true
            color: "#d7f7ff"
            opacity: 0.10
            rotation: -11
        }

        // Cabecera con jerarquía fuerte.
        Text {
            x: parent.width * 0.045
            y: parent.height * 0.045
            text: "PERSONA SHELL"
            color: "#ffffff"
            font.pixelSize: Math.max(17, parent.height * 0.024)
            font.bold: true
            font.letterSpacing: 6
        }
        Rectangle {
            x: parent.width * 0.045
            y: parent.height * 0.091
            width: parent.width * 0.91
            height: 2
            color: "#74edff"
            opacity: 0.55
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: parent.width * 0.045
            y: parent.height * 0.045
            text: "PERSONA 3 RELOAD   //   ALPHA 0.0.2"
            color: "#91f3ff"
            font.pixelSize: Math.max(11, parent.height * 0.014)
            font.bold: true
            font.letterSpacing: 2
        }

        Text {
            x: parent.width * 0.31
            y: parent.height * 0.145
            text: "月光館学園  //  SEES TERMINAL"
            color: "#8deeff"
            font.pixelSize: parent.height * 0.019
            font.letterSpacing: 5
        }
        Text {
            x: parent.width * 0.30
            y: parent.height * 0.185
            text: scene.currentPage === "" ? "PERSONA 3" : scene.currentPage.toUpperCase()
            color: "#ffffff"
            font.pixelSize: parent.height * 0.092
            font.bold: true
            font.italic: true
            font.letterSpacing: 2
        }
        Text {
            x: parent.width * 0.315
            y: parent.height * 0.292
            text: scene.currentPage === "" ? "RELOAD" : "TARTARUS // SYSTEM"
            color: "#4ce7ff"
            font.pixelSize: parent.height * 0.027
            font.bold: true
            font.letterSpacing: 11
        }

        Rectangle {
            x: parent.width * 0.315
            y: parent.height * 0.345
            width: parent.width * 0.18
            height: 5
            color: "#f34f86"
            rotation: -2
        }
        Rectangle {
            x: parent.width * 0.315
            y: parent.height * 0.357
            width: parent.width * 0.11
            height: 2
            color: "#8cf5ff"
            rotation: -2
        }

        // Menú principal: cada opción es una pieza gráfica que crece en su sitio.
        Item {
            id: menu
            visible: scene.currentPage === ""
            x: parent.width * 0.315
            y: parent.height * 0.405
            width: parent.width * 0.54
            height: parent.height * 0.49

            Repeater {
                model: scene.shellSections
                delegate: Item {
                    id: menuEntry
                    property bool selected: index === scene.selectedIndex
                    property real driftX: 0
                    property real driftY: 0
                    property real driftRotation: 0
                    property real baseOffsetX: [-4, 10, -7, 12, -3][index]
                    property real baseTilt: [-1.4, 1.1, -0.8, 1.3, -1.0][index]
                    property real selectionShift: selected ? -8 : 18
                    property real selectionScale: selected ? 1.045 : 1.0
                    property real restingTilt: selected ? -3.0 : baseTilt
                    x: selectionShift + baseOffsetX + driftX
                    y: index * (menu.height * 0.17) + driftY
                    width: selected ? menu.width * 0.96 : menu.width * 0.88
                    height: menu.height * 0.15
                    z: selected ? 10 : 2
                    rotation: restingTilt + driftRotation
                    transformOrigin: Item.Center
                    transform: Scale {
                        origin.x: menuEntry.width / 2
                        origin.y: menuEntry.height / 2
                        xScale: menuEntry.selectionScale
                        yScale: menuEntry.selectionScale
                    }

                    Behavior on selectionScale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                    Behavior on selectionShift { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                    Behavior on restingTilt { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                    // Deriva desigual y lenta: cada placa tiene su propio ritmo.
                    SequentialAnimation on driftX {
                        running: !scene.reducedMotion
                        loops: Animation.Infinite
                        NumberAnimation { to: menuEntry.baseOffsetX >= 0 ? -2.5 : 2.5; duration: 1050 + index * 190; easing.type: Easing.InOutSine }
                        NumberAnimation { to: menuEntry.baseOffsetX >= 0 ? 3 : -2.5; duration: 780 + index * 230; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 0; duration: 1250 + index * 110; easing.type: Easing.OutCubic }
                    }
                    SequentialAnimation on driftY {
                        running: !scene.reducedMotion
                        loops: Animation.Infinite
                        NumberAnimation { to: index % 2 === 0 ? 1.2 : -1.2; duration: 1180 + index * 150; easing.type: Easing.InOutSine }
                        NumberAnimation { to: index % 2 === 0 ? -1 : 1.3; duration: 840 + index * 210; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 0; duration: 1370 + index * 90; easing.type: Easing.OutCubic }
                    }
                    SequentialAnimation on driftRotation {
                        running: !scene.reducedMotion
                        loops: Animation.Infinite
                        NumberAnimation { to: index % 2 === 0 ? 0.28 : -0.24; duration: 1450 + index * 170; easing.type: Easing.InOutSine }
                        NumberAnimation { to: index % 2 === 0 ? -0.22 : 0.3; duration: 920 + index * 190; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 0; duration: 1510 + index * 130; easing.type: Easing.OutCubic }
                    }

                    Rectangle {
                        property real plateInset: menuEntry.selected ? 0 : 5
                        anchors.fill: parent
                        anchors.margins: plateInset
                        color: menuEntry.selected ? "#f45186" : "#061a43"
                        opacity: menuEntry.selected ? 0.98 : 0.72
                        border.color: menuEntry.selected ? "#ffd1df" : "#42dff6"
                        border.width: menuEntry.selected ? 2 : 1
                        rotation: menuEntry.selected ? 1.1 : -1.8
                        Behavior on plateInset { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                    }

                    // Corte diagonal interior para romper la forma de botón rectangular.
                    Rectangle {
                        x: parent.width * 0.76
                        y: -5
                        width: parent.width * 0.20
                        height: parent.height * 1.12
                        rotation: -8
                        color: menuEntry.selected ? "#07152f" : "#13cde9"
                        opacity: menuEntry.selected ? 0.18 : 0.12
                    }

                    Rectangle {
                        x: -13
                        y: parent.height * 0.13
                        width: menuEntry.selected ? 13 : 6
                        height: parent.height * 0.72
                        color: menuEntry.selected ? "#ffffff" : "#51eaff"
                        rotation: 7
                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    }

                    Text {
                        x: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: scene.sectionCodes[index]
                        color: menuEntry.selected ? "#07152f" : "#63eaff"
                        font.pixelSize: menuEntry.selected ? parent.height * 0.35 : parent.height * 0.27
                        font.bold: true
                        font.italic: true
                        Behavior on font.pixelSize { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    }

                    Text {
                        x: 92
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.toUpperCase()
                        color: menuEntry.selected ? "#07152f" : (index % 2 === 0 ? "#f3fcff" : "#a5efff")
                        font.pixelSize: menuEntry.selected ? parent.height * 0.61 : parent.height * 0.49
                        font.bold: true
                        font.italic: true
                        font.letterSpacing: menuEntry.selected ? 2 : 1
                        Behavior on font.pixelSize { NumberAnimation { duration: 230; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 30
                        anchors.verticalCenter: parent.verticalCenter
                        text: menuEntry.selected ? "▶  SELECT" : "◆"
                        color: menuEntry.selected ? "#07152f" : "#58e8ff"
                        font.pixelSize: menuEntry.selected ? 17 : 21
                        font.bold: true
                        font.letterSpacing: 2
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

        // Pantalla de sección con una entrada visual más marcada.
        Item {
            id: sectionPage
            visible: scene.currentPage !== "" && scene.currentPage !== "Aplicación"
            opacity: visible ? 1 : 0
            x: parent.width * 0.33
            y: parent.height * 0.43
            width: parent.width * 0.60
            height: parent.height * 0.40
            Behavior on opacity { NumberAnimation { duration: 220 } }

            Rectangle {
                x: 0; y: 0
                width: parent.width * 0.012
                height: parent.height * 0.78
                color: "#f45186"
                rotation: 4
            }
            Text {
                x: 42
                text: "◆   " + scene.currentPage.toUpperCase()
                color: "#ffffff"
                font.pixelSize: parent.height * 0.15
                font.bold: true
                font.italic: true
                font.letterSpacing: 2
            }
            Text {
                x: 46
                y: parent.height * 0.25
                width: parent.width * 0.82
                text: "SECCIÓN EN CONSTRUCCIÓN"
                color: "#ff82aa"
                font.pixelSize: parent.height * 0.075
                font.bold: true
                font.letterSpacing: 4
            }
            Text {
                x: 46
                y: parent.height * 0.48
                text: "ESC   VOLVER AL MENÚ"
                color: "#a4f5ff"
                font.pixelSize: parent.height * 0.05
                font.letterSpacing: 3
            }
        }


        // Aplicación: las placas del menú principal se adaptan al catálogo de apps.
        Item {
            id: applicationPage
            visible: scene.currentPage === "Aplicación"
            x: parent.width * 0.315
            y: parent.height * 0.405
            width: parent.width * 0.64
            height: parent.height * 0.49

            Item {
                id: appListPanel
                width: parent.width * 0.625
                height: parent.height

                // La búsqueda y las categorías comparten el lenguaje gráfico de la shell.
                Rectangle {
                    x: 7; y: 2
                    width: parent.width * 0.96; height: 43
                    color: "#061a43"; opacity: 0.78
                    rotation: -1.2
                    border.color: "#42dff6"; border.width: 1
                }
                Rectangle {
                    x: 0; y: 0
                    width: 5; height: 42
                    color: "#f45186"
                    rotation: 3
                }
                Text {
                    x: 17; y: 7
                    text: "⌕"
                    color: "#ff82aa"; font.pixelSize: 27; font.bold: true
                }
                TextInput {
                    id: appSearch
                    x: 52; y: 5
                    width: parent.width - 78; height: 34
                    color: "#ffffff"; selectionColor: "#f45186"
                    selectedTextColor: "#06142f"
                    font.pixelSize: 16; font.bold: true
                    clip: true; focus: applicationPage.visible
                    text: scene.appSearchText
                    onTextChanged: {
                        if (scene.appSearchText !== text) {
                            scene.appSearchText = text
                            scene.refreshApplications()
                        }
                    }
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "BUSCAR APLICACIÓN"
                        color: "#7898bd"; font: appSearch.font
                        visible: !appSearch.text
                    }
                    Keys.priority: Keys.BeforeItem
                    Keys.onLeftPressed: {
                        scene.appFocusArea = "categories"
                        scene.selectedCategoryIndex = Math.max(0, scene.selectedCategoryIndex - 1)
                        scene.appCategory = scene.appCategories[scene.selectedCategoryIndex]
                        scene.refreshApplications()
                    }
                    Keys.onRightPressed: {
                        scene.appFocusArea = "categories"
                        scene.selectedCategoryIndex = Math.min(scene.appCategories.length - 1, scene.selectedCategoryIndex + 1)
                        scene.appCategory = scene.appCategories[scene.selectedCategoryIndex]
                        scene.refreshApplications()
                    }
                    onActiveFocusChanged: {
                        if (activeFocus)
                            scene.appFocusArea = "search"
                    }
                }

                Flickable {
                    x: 4; y: 49
                    width: parent.width - 12; height: 32
                    clip: true; contentWidth: categoryRow.width; contentHeight: height
                    flickableDirection: Flickable.HorizontalFlick
                    Row {
                        id: categoryRow
                        spacing: 18
                        Repeater {
                            model: scene.appCategories
                            delegate: Item {
                                width: categoryLabel.implicitWidth + 12
                                height: 29
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    width: parent.width; height: 3
                                    color: scene.appCategory === modelData ? "#f45186" : "#3b8eaf"
                                }
                                Text {
                                    id: categoryLabel
                                    anchors.centerIn: parent
                                    text: modelData.toUpperCase()
                                    color: scene.appCategory === modelData ? "#ffffff" : "#8deeff"
                                    font.pixelSize: 11; font.bold: true
                                    font.letterSpacing: 1
                                }
                                Rectangle {
                                    visible: scene.appFocusArea === "categories" && scene.selectedCategoryIndex === index
                                    anchors.right: parent.right; anchors.top: parent.top
                                    width: 5; height: 5; color: "#ffffff"
                                    rotation: 45
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        scene.appFocusArea = "categories"
                                        scene.selectedCategoryIndex = index
                                        scene.appCategory = modelData
                                        scene.refreshApplications()
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    x: 2; y: 84
                    width: parent.width - 10; height: 2
                    color: "#51eaff"; opacity: 0.55
                    rotation: -0.5
                }

                ListView {
                    id: applicationList
                    x: 0; y: 96
                    width: parent.width - 8; height: parent.height - 101
                    clip: true; spacing: 5
                    model: scene.filteredApplications
                    currentIndex: scene.selectedAppIndex
                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, ListView.Contain)
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        id: appEntry
                        property bool selected: index === scene.selectedAppIndex
                        property real driftX: 0
                        property real driftY: 0
                        property real driftRotation: 0
                        property real baseOffsetX: [0, 8, -5, 7, -3, 5][index % 6]
                        property real baseTilt: [-1.1, 0.8, -0.7, 1.0, -0.8, 0.6][index % 6]
                        property real selectionShift: selected ? -5 : 9
                        property real selectionScale: selected ? 1.035 : 1.0
                        property real restingTilt: selected ? -2.2 : baseTilt
                        // ListView controla la coordenada Y de cada delegate.
                        // El desplazamiento ambiental se aplica como transform para no romper el layout.
                        x: selectionShift + baseOffsetX + driftX
                        width: selected ? applicationList.width * 0.98 : applicationList.width * 0.91
                        height: 45
                        z: selected ? 10 : 2
                        rotation: restingTilt + driftRotation
                        transformOrigin: Item.Center
                        transform: [
                            Scale {
                                origin.x: appEntry.width / 2
                                origin.y: appEntry.height / 2
                                xScale: appEntry.selectionScale
                                yScale: appEntry.selectionScale
                            },
                            Translate {
                                y: appEntry.driftY
                            }
                        ]
                        Behavior on selectionScale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on selectionShift { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        Behavior on restingTilt { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                        SequentialAnimation on driftX {
                            running: !scene.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: appEntry.baseOffsetX >= 0 ? -2 : 2; duration: 1200 + index * 110; easing.type: Easing.InOutSine }
                            NumberAnimation { to: appEntry.baseOffsetX >= 0 ? 2 : -2; duration: 1500 + index * 90; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 900 + index * 130; easing.type: Easing.OutCubic }
                        }
                        SequentialAnimation on driftY {
                            running: !scene.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: index % 2 === 0 ? 1.1 : -1.1; duration: 1500 + index * 100; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 1700 + index * 90; easing.type: Easing.InOutSine }
                        }
                        SequentialAnimation on driftRotation {
                            running: !scene.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: index % 2 === 0 ? 0.18 : -0.18; duration: 1700 + index * 120; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 1800 + index * 100; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            property real plateInset: appEntry.selected ? 0 : 4
                            anchors.fill: parent
                            anchors.margins: plateInset
                            color: appEntry.selected ? "#f45186" : "#061a43"
                            opacity: appEntry.selected ? 0.98 : 0.76
                            border.color: appEntry.selected ? "#ffd1df" : "#42dff6"
                            border.width: appEntry.selected ? 2 : 1
                            rotation: appEntry.selected ? 1.1 : -1.8
                            Behavior on plateInset { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                        Rectangle {
                            x: parent.width * 0.78; y: -5
                            width: parent.width * 0.17; height: parent.height * 1.15
                            rotation: -8
                            color: appEntry.selected ? "#07152f" : "#13cde9"
                            opacity: appEntry.selected ? 0.18 : 0.12
                        }
                        Rectangle {
                            x: -10; y: parent.height * 0.13
                            width: appEntry.selected ? 10 : 5
                            height: parent.height * 0.72
                            color: appEntry.selected ? "#ffffff" : "#51eaff"
                            rotation: 7
                            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        }
                        Text {
                            x: 18; anchors.verticalCenter: parent.verticalCenter
                            text: index < 9 ? "0" + (index + 1) : String(index + 1)
                            color: appEntry.selected ? "#07152f" : "#63eaff"
                            font.pixelSize: appEntry.selected ? 15 : 13
                            font.bold: true; font.italic: true
                        }
                        Text {
                            x: 61; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 105
                            text: modelData.name
                            color: appEntry.selected ? "#07152f" : (index % 2 === 0 ? "#f3fcff" : "#a5efff")
                            font.pixelSize: appEntry.selected ? 18 : 16
                            font.bold: true; font.italic: true
                            font.letterSpacing: appEntry.selected ? 1.5 : 0.5
                            elide: Text.ElideRight
                            Behavior on font.pixelSize { NumberAnimation { duration: 210; easing.type: Easing.OutBack } }
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: appEntry.selected ? "▶" : "◆"
                            color: appEntry.selected ? "#07152f" : "#58e8ff"
                            font.pixelSize: appEntry.selected ? 18 : 12
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                scene.appFocusArea = "apps"
                                scene.selectApplication(index)
                            }
                        }
                    }
                }
                Text {
                    x: 4; anchors.bottom: parent.bottom
                    text: "◆  " + scene.filteredApplications.length + " APPLICATIONS"
                    color: "#91f3ff"; font.pixelSize: 10
                    font.bold: true; font.letterSpacing: 2
                }
            }

            // La vista previa se presenta como una placa compañera, no como una ventana aparte.
            Item {
                id: appPreviewPanel
                x: parent.width * 0.65
                y: parent.height * 0.11
                width: parent.width * 0.34
                height: parent.height * 0.86
                rotation: 1.1

                Rectangle {
                    anchors.fill: parent
                    color: "#061a43"; opacity: 0.82
                    border.color: "#4ce7ff"; border.width: 1
                    rotation: -1.4
                }
                Rectangle {
                    x: 0; y: 0; width: parent.width * 0.42; height: 5
                    color: "#f45186"
                }
                Rectangle {
                    x: parent.width * 0.78; y: -5
                    width: 8; height: parent.height * 0.46
                    color: "#51eaff"; rotation: 7
                }
                Text {
                    x: 17; y: 15
                    text: "◆  SELECTED"
                    color: "#ff82aa"; font.pixelSize: 10
                    font.bold: true; font.letterSpacing: 2
                }
                Rectangle {
                    x: 18; y: 47
                    width: 104; height: 104
                    color: "#0b2b58"; border.color: "#5beaff"; border.width: 2
                    rotation: -2
                    Image {
                        anchors.fill: parent; anchors.margins: 10
                        source: scene.selectedApp ? scene.selectedApp.iconData : ""
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !scene.selectedApp || !scene.selectedApp.iconData
                        text: scene.selectedApp ? scene.selectedApp.name.charAt(0).toUpperCase() : "?"
                        color: "#ffffff"; font.pixelSize: 58; font.bold: true; font.italic: true
                    }
                }
                Text {
                    x: 17; y: 166
                    width: parent.width - 34
                    text: scene.selectedApp ? scene.selectedApp.name.toUpperCase() : "SELECCIONA UNA APP"
                    color: "#ffffff"; font.pixelSize: 19
                    font.bold: true; font.italic: true
                    font.letterSpacing: 1
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    elide: Text.ElideRight
                }
                Rectangle {
                    x: 17; y: 221
                    width: parent.width - 34; height: 2
                    color: "#f45186"
                }
                Text {
                    x: 17; y: 234
                    width: parent.width - 34
                    text: scene.selectedApp
                          ? (scene.selectedApp.genericName || scene.selectedApp.category).toUpperCase()
                          : "APPLICATION DATABASE"
                    color: "#63eaff"; font.pixelSize: 11
                    font.bold: true; font.letterSpacing: 1
                    wrapMode: Text.Wrap
                }
                Text {
                    x: 17; y: 267
                    width: parent.width - 34; height: 75
                    text: scene.selectedApp
                          ? (scene.selectedApp.comment || "Sin descripción disponible.")
                          : "Catálogo de aplicaciones instaladas."
                    color: "#c2e9f3"; font.pixelSize: 12
                    wrapMode: Text.WordWrap; elide: Text.ElideRight
                }
                Text {
                    x: 17; y: 353
                    width: parent.width - 34
                    text: scene.selectedApp
                          ? "CATEGORY  //  " + scene.selectedApp.category.toUpperCase()
                          : "CATEGORY  //  —"
                    color: "#ff80a7"; font.pixelSize: 10
                    font.bold: true; font.letterSpacing: 1
                    elide: Text.ElideRight
                }
                Text {
                    x: 17; y: 379
                    width: parent.width - 34
                    text: scene.appLaunchStatus ||
                          (scene.selectedApp ? "ENTER  //  EJECUTAR" : "")
                    color: "#77edff"; font.pixelSize: 10
                    font.bold: true; font.letterSpacing: 1
                    elide: Text.ElideRight
                }
            }
        }

        // HUD angular inferior derecho.
        Rectangle {
            visible: scene.currentPage !== "Aplicación"
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: parent.width * 0.045
            anchors.bottomMargin: parent.height * 0.075
            width: parent.width * 0.22
            height: parent.height * 0.145
            color: "#04132f"
            opacity: 0.88
            rotation: -2
            border.color: "#54e6ff"
            border.width: 2

            Rectangle {
                x: -8; y: -7
                width: parent.width * 0.48
                height: 5
                color: "#f45186"
                rotation: -2
            }
            Column {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 7
                Text {
                    text: "TARTARUS  //  TERMINAL"
                    color: "#65e5ff"
                    font.pixelSize: parent.parent.height * 0.15
                    font.bold: true
                    font.letterSpacing: 3
                }
                Text {
                    text: "La noche todavía no termina."
                    color: "white"
                    font.pixelSize: parent.parent.height * 0.17
                }
                Text {
                    text: "PERSONA SHELL  •  0.0.2"
                    color: "#ff80a7"
                    font.pixelSize: parent.parent.height * 0.12
                    font.letterSpacing: 2
                }
            }
        }

        Text {
            x: parent.width * 0.045
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.045
            text: scene.currentPage === "" ? "↑  ↓   NAVEGAR       ENTER   ENTRAR       ESC   SALIR" : (scene.currentPage === "Aplicación" ? "←  →  CATEGORÍAS       ↑  ↓  APLICACIONES       ENTER  EJECUTAR       ESC  VOLVER" : "ESC   VOLVER AL MENÚ")
            color: "#91efff"
            font.pixelSize: Math.max(11, parent.height * 0.015)
            font.bold: true
            font.letterSpacing: 2
        }


    }
}
