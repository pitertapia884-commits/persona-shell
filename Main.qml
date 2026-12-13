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
        enabled: !scene.transitionBusy
        onActivated: {
            if (scene.currentPage === "Aplicación" && appSearch.text.length > 0) {
                appSearch.text = ""
                appSearch.forceActiveFocus()
            } else if (scene.currentPage !== "") {
                scene.navigateTo("")
                scene.forceActiveFocus()
            } else {
                window.close()
            }
        }
    }

    Shortcut {
        sequence: "Left"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !appSearch.activeFocus && !scene.transitionBusy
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
        enabled: scene.currentPage === "Aplicación" && !appSearch.activeFocus && !scene.transitionBusy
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
        enabled: scene.currentPage === "Aplicación" && !scene.transitionBusy
        onActivated: scene.selectApplication(Math.min(scene.selectedAppIndex + 1, scene.filteredApplications.length - 1))
    }

    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !scene.transitionBusy
        onActivated: scene.selectApplication(Math.max(scene.selectedAppIndex - 1, 0))
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !scene.transitionBusy
        onActivated: scene.launchSelectedApplication()
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "Aplicación" && !scene.transitionBusy
        onActivated: scene.launchSelectedApplication()
    }

    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "" && !scene.transitionBusy
        onActivated: scene.selectedIndex = (scene.selectedIndex + 1) % scene.shellSections.length
    }

    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "" && !scene.transitionBusy
        onActivated: scene.selectedIndex = (scene.selectedIndex - 1 + scene.shellSections.length) % scene.shellSections.length
    }

    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "" && !scene.transitionBusy
        onActivated: scene.navigateTo(scene.shellSections[scene.selectedIndex])
    }

    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        enabled: scene.currentPage === "" && !scene.transitionBusy
        onActivated: scene.navigateTo(scene.shellSections[scene.selectedIndex])
    }

    Item {
        id: scene
        anchors.fill: parent
        focus: true

        property var shellSections: ["Aplicación", "Sistema", "Archivos", "Config", "Sesión"]
        property var sectionCodes: ["01", "02", "03", "04", "05"]
        property int selectedIndex: 0
        property string currentPage: ""
        property bool transitionBusy: false
        property string transitionTarget: ""
        property real uiScale: 1
        property real uiOpacity: 1
        property real transitionFlash: 0
        property real transitionSweepPosition: -0.35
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

        function navigateTo(page) {
            if (transitionBusy || page === currentPage)
                return
            transitionTarget = page
            transitionBusy = true
            pageTransition.restart()
        }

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

        SequentialAnimation {
            id: pageTransition

            ParallelAnimation {
                NumberAnimation {
                    target: scene; property: "uiScale"; to: 0.92
                    duration: scene.reducedMotion ? 0 : 190; easing.type: Easing.InCubic
                }
                NumberAnimation {
                    target: scene; property: "uiOpacity"; to: 0
                    duration: scene.reducedMotion ? 0 : 175; easing.type: Easing.InCubic
                }
            }

            ScriptAction {
                script: {
                    scene.currentPage = scene.transitionTarget
                    scene.uiScale = 1.09
                    scene.uiOpacity = 0.12
                    scene.transitionSweepPosition = -0.35
                    scene.transitionFlash = 1
                }
            }

            ParallelAnimation {
                NumberAnimation {
                    target: scene; property: "uiScale"; to: 1
                    duration: scene.reducedMotion ? 0 : 470; easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: scene; property: "uiOpacity"; to: 1
                    duration: scene.reducedMotion ? 0 : 390; easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: scene; property: "transitionSweepPosition"; to: 1.20
                    duration: scene.reducedMotion ? 0 : 440; easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: scene; property: "transitionFlash"; to: 0
                    duration: scene.reducedMotion ? 0 : 460; easing.type: Easing.OutQuad
                }
            }

            ScriptAction { script: scene.transitionBusy = false }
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

        // Atmósfera de la Hora Oscura: luna velada y silueta urbana distante.
        Item {
            id: darkHourBackdrop
            anchors.fill: parent
            opacity: 0.9

            // Velo profundo: convierte el fondo en una escena nocturna claramente legible.
            Rectangle {
                anchors.fill: parent
                opacity: 0.46
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#010615" }
                    GradientStop { position: 0.48; color: "#04132f" }
                    GradientStop { position: 0.78; color: "#061b3b" }
                    GradientStop { position: 1.0; color: "#010817" }
                }
            }

            // Nubes anchas y visibles que cruzan el cielo detrás de la luna.
            Repeater {
                model: 5
                delegate: Item {
                    property real cloudWidth: parent.width * (0.19 + (index % 3) * 0.045)
                    width: cloudWidth
                    height: parent.height * (0.055 + (index % 2) * 0.018)
                    y: parent.height * (0.12 + index * 0.105)
                    x: ((scene.motion * (0.010 + index * 0.0018) + index * parent.width * 0.27) % (parent.width + cloudWidth)) - cloudWidth
                    opacity: 0.105 + (index % 2) * 0.045
                    Rectangle {
                        x: 0; y: height * 0.38
                        width: parent.width; height: parent.height * 0.32
                        radius: height / 2
                        color: "#9bdcf4"
                    }
                    Rectangle {
                        x: parent.width * 0.16; y: 0
                        width: parent.width * 0.50; height: parent.height * 0.55
                        radius: height / 2
                        color: "#b8eaff"
                    }
                    Rectangle {
                        x: parent.width * 0.56; y: parent.height * 0.20
                        width: parent.width * 0.34; height: parent.height * 0.42
                        radius: height / 2
                        color: "#8dc9e8"
                    }
                }
            }

            // Luna grande: ahora es un elemento principal de la escena, no un brillo tenue.
            Rectangle {
                id: moonHalo
                x: parent.width * 0.655
                y: parent.height * 0.075
                width: parent.height * 0.43
                height: width
                radius: width / 2
                color: "transparent"
                border.color: "#73dcff"
                border.width: 4
                opacity: 0.38
            }
            Rectangle {
                x: moonHalo.x - moonHalo.width * 0.075
                y: moonHalo.y - moonHalo.height * 0.075
                width: moonHalo.width * 1.15
                height: width
                radius: width / 2
                color: "transparent"
                border.color: "#3cb9ee"
                border.width: 2
                opacity: 0.22
            }
            Rectangle {
                x: moonHalo.x + moonHalo.width * 0.13
                y: moonHalo.y + moonHalo.height * 0.13
                width: moonHalo.width * 0.74
                height: width
                radius: width / 2
                color: "#9edff5"
                opacity: 0.18
            }
            Rectangle {
                x: moonHalo.x + moonHalo.width * 0.22
                y: moonHalo.y + moonHalo.height * 0.22
                width: moonHalo.width * 0.56
                height: width
                radius: width / 2
                color: "#d9f6ff"
                opacity: 0.76
            }
            Rectangle {
                x: moonHalo.x + moonHalo.width * 0.29
                y: moonHalo.y + moonHalo.height * 0.19
                width: moonHalo.width * 0.46
                height: width
                radius: width / 2
                color: "#b9eafa"
                opacity: 0.20
            }

            // Ciudad lejana: una línea baja y fragmentada contra el cielo.
            Repeater {
                model: 42
                delegate: Rectangle {
                    width: parent.width * (0.010 + (index % 4) * 0.008)
                    height: parent.height * (0.10 + ((index * 11) % 8) * 0.020)
                    x: parent.width * (index / 42)
                    y: parent.height * 0.91 - height
                    color: index % 3 === 0 ? "#061126" : "#0a1b37"
                    opacity: 0.88
                }
            }

            // Bloques urbanos intermedios, con ventanas visibles en cian y rosa.
            Repeater {
                model: 27
                delegate: Rectangle {
                    property real buildingWidth: parent.width * (0.018 + (index % 4) * 0.010)
                    width: buildingWidth
                    height: parent.height * (0.18 + ((index * 13) % 11) * 0.022)
                    x: parent.width * (index / 27) + parent.width * 0.004
                    y: parent.height * 0.92 - height
                    color: index % 3 === 0 ? "#020918" : "#07152d"
                    opacity: 0.96
                    Rectangle {
                        x: parent.width * 0.20
                        y: parent.height * 0.16
                        width: Math.max(3, parent.width * 0.13)
                        height: Math.max(4, parent.height * 0.035)
                        color: "#78eaff"
                        opacity: 0.28 + (Math.sin(scene.motion / 14 + index * 1.7) + 1) * 0.17
                    }
                    Rectangle {
                        x: parent.width * 0.64
                        y: parent.height * 0.35
                        width: Math.max(3, parent.width * 0.12)
                        height: Math.max(4, parent.height * 0.035)
                        color: "#ff6b9e"
                        opacity: 0.22 + (Math.sin(scene.motion / 17 + index * 2.3) + 1) * 0.15
                    }
                }
            }

            // Primera línea de edificios cercanos: más alta y más oscura para dar profundidad.
            Repeater {
                model: 18
                delegate: Rectangle {
                    width: parent.width * (0.028 + (index % 4) * 0.012)
                    height: parent.height * (0.25 + ((index * 7) % 9) * 0.025)
                    x: parent.width * (index / 18) + parent.width * 0.012
                    y: parent.height * 0.94 - height
                    color: index % 2 === 0 ? "#010713" : "#041027"
                    opacity: 0.99
                    Rectangle {
                        x: parent.width * 0.28
                        y: parent.height * 0.19
                        width: Math.max(3, parent.width * 0.11)
                        height: Math.max(4, parent.height * 0.025)
                        color: "#8ceeff"
                        opacity: 0.25 + (Math.sin(scene.motion / 16 + index) + 1) * 0.16
                    }
                    Rectangle {
                        x: parent.width * 0.61
                        y: parent.height * 0.42
                        width: Math.max(3, parent.width * 0.10)
                        height: Math.max(4, parent.height * 0.025)
                        color: "#f35b91"
                        opacity: 0.20 + (Math.sin(scene.motion / 19 + index * 1.3) + 1) * 0.13
                    }
                }
            }

            // Tartarus: una torre escalonada, alta y reconocible sobre el perfil de la ciudad.
            Item {
                id: tartarusTower
                x: parent.width * 0.805
                y: parent.height * 0.245
                width: parent.width * 0.145
                height: parent.height * 0.70
                opacity: 0.96

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0
                    width: parent.width * 0.075
                    height: parent.height * 0.15
                    color: "#020817"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.105
                    width: parent.width * 0.24
                    height: parent.height * 0.895
                    color: "#020817"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.245
                    width: parent.width * 0.47
                    height: parent.height * 0.755
                    color: "#030b1d"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.39
                    width: parent.width * 0.72
                    height: parent.height * 0.61
                    color: "#041027"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.56
                    width: parent.width * 0.92
                    height: parent.height * 0.44
                    color: "#06132b"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.16
                    width: parent.width * 0.36
                    height: parent.height * 0.035
                    color: "#102b4b"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.34
                    width: parent.width * 0.62
                    height: parent.height * 0.04
                    color: "#102849"
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.51
                    width: parent.width * 0.84
                    height: parent.height * 0.045
                    color: "#112b4b"
                }
                Rectangle {
                    x: parent.width * 0.49
                    y: parent.height * 0.07
                    width: 4
                    height: parent.height * 0.87
                    color: "#65eaff"
                    opacity: 0.78
                }
                Rectangle {
                    x: parent.width * 0.27
                    y: parent.height * 0.31
                    width: 4
                    height: parent.height * 0.22
                    color: "#f45b91"
                    opacity: 0.62
                }
                Rectangle {
                    x: parent.width * 0.73
                    y: parent.height * 0.56
                    width: 4
                    height: parent.height * 0.18
                    color: "#65eaff"
                    opacity: 0.66
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.02
                    width: parent.width * 0.13
                    height: parent.height * 0.035
                    color: "#8befff"
                    opacity: 0.82
                }
            }

            // Línea de horizonte fría que separa el cielo de la ciudad.
            Rectangle {
                x: 0
                y: parent.height * 0.91
                width: parent.width
                height: 2
                color: "#7cecff"
                opacity: 0.16
            }
        }

        // Niebla distante: una capa tenue que separa la ciudad del cielo.
        Item {
            x: parent.width * 0.24 + Math.sin(scene.motion / 95) * 18
            y: parent.height * 0.735
            width: parent.width * 0.72
            height: parent.height * 0.12
            opacity: 0.20

            Rectangle {
                x: 0; y: parent.height * 0.22
                width: parent.width; height: parent.height * 0.34
                radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#007db9" }
                    GradientStop { position: 0.48; color: "#b8f4ff" }
                    GradientStop { position: 1.0; color: "#0875b7" }
                }
                opacity: 0.30
            }
            Rectangle {
                x: parent.width * 0.12; y: parent.height * 0.48
                width: parent.width * 0.76; height: parent.height * 0.22
                radius: height / 2
                color: "#b9efff"
                opacity: 0.22
            }
        }

        // Acentos laterales: cortes diagonales finos en vez de placas cuadradas.
        Item {
            x: -parent.width * 0.075
            y: parent.height * 0.10
            width: parent.width * 0.30
            height: parent.height * 0.80
            rotation: -9
            opacity: 0.92

            Rectangle {
                x: parent.width * 0.20
                y: parent.height * 0.03
                width: parent.width * 0.045
                height: parent.height * 0.88
                color: "#00dff5"
                opacity: 0.62
                rotation: 17
            }
            Rectangle {
                x: parent.width * 0.43
                y: parent.height * 0.18
                width: parent.width * 0.36
                height: 3
                color: "#e94b83"
                opacity: 0.9
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.12
                y: parent.height * 0.43
                width: parent.width * 0.58
                height: 2
                color: "#8ceeff"
                opacity: 0.72
                rotation: -17
            }
            Rectangle {
                x: parent.width * 0.47
                y: parent.height * 0.68
                width: parent.width * 0.035
                height: parent.height * 0.23
                color: "#f45186"
                opacity: 0.82
                rotation: 17
            }
            Rectangle {
                x: parent.width * 0.72
                y: parent.height * 0.30
                width: parent.width * 0.025
                height: parent.height * 0.48
                color: "#55eaff"
                opacity: 0.48
                rotation: 17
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

        // Indicador ambiental: lectura visual discreta de la señal de SEES.
        Item {
            x: parent.width * 0.865
            y: parent.height * 0.345
            width: parent.width * 0.105
            height: 34
            opacity: 0.72

            Text {
                x: 0; y: 0
                text: "SEES  //  LINK"
                color: "#9ceeff"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 2
            }
            Row {
                x: 1; y: 20
                spacing: 6
                Repeater {
                    model: 3
                    delegate: Rectangle {
                        width: 24; height: 3
                        color: index === 1 ? "#ff6b9c" : "#65eaff"
                        opacity: 0.35 + (index * 0.2)
                    }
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

        // La interfaz frontal se anima como una sola composición; el fondo queda independiente.
        Item {
            id: uiLayer
            anchors.fill: parent
            scale: scene.uiScale
            opacity: scene.uiOpacity
            transformOrigin: Item.Center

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

        // Menú principal: composición diagonal escalonada, con placas de selección.
        Item {
            id: menu
            visible: scene.currentPage === ""
            x: parent.width * 0.285
            y: parent.height * 0.345
            width: parent.width * 0.64
            height: parent.height * 0.62

            Column {
                id: menuColumn
                anchors.fill: parent
                spacing: menu.height * 0.045

                Repeater {
                    model: scene.shellSections
                    delegate: Item {
                        id: menuEntry
                        property bool selected: index === scene.selectedIndex
                        // Cada rótulo avanza en diagonal; el escalonamiento usa el ancho real.
                        property real stagger: menu.width * [0.00, 0.095, 0.035, 0.13, 0.07][index]
                        property real drift: 0
                        x: stagger
                        width: menuColumn.width - stagger
                        height: menu.height * 0.145
                        z: selected ? 20 : 2

                        SequentialAnimation on drift {
                            running: !scene.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: index % 2 === 0 ? -1.4 : 1.4
                                duration: 1900 + index * 170
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 0
                                duration: 1900 + index * 130
                                easing.type: Easing.InOutSine
                            }
                        }

                        Item {
                            id: menuVisual
                            x: 0
                            y: menuEntry.drift
                            width: Math.min(menuEntry.width,
                                            Math.max(menuLabel.implicitWidth + 104, menu.width * 0.38))
                            height: parent.height
                            rotation: -7.5
                            scale: menuEntry.selected ? 1.075 : 1.0
                            transformOrigin: Item.Left
                            Behavior on scale {
                                NumberAnimation { duration: 240; easing.type: Easing.OutBack }
                            }

                            // Placa principal: pertenece a la opción activa.
                            Rectangle {
                                id: selectedPlate
                                visible: menuEntry.selected
                                x: -8
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(parent.width, menuLabel.implicitWidth + 82)
                                height: parent.height * 0.79
                                rotation: -2.5
                                color: "#f45186"

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    width: 13
                                    height: parent.height
                                    color: "#ffd2df"
                                    opacity: 0.95
                                    rotation: 7
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    width: parent.width * 0.38
                                    height: 4
                                    color: "#ffffff"
                                    opacity: 0.82
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    width: parent.width * 0.18
                                    height: 3
                                    color: "#8d102d"
                                    opacity: 0.65
                                }
                                Behavior on width {
                                    NumberAnimation { duration: 210; easing.type: Easing.OutCubic }
                                }
                            }

                            // Acento lateral para dar continuidad a la diagonal incluso sin selección.
                            Rectangle {
                                visible: !menuEntry.selected
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 5
                                height: parent.height * 0.54
                                color: index % 2 === 0 ? "#f45186" : "#55e8ff"
                                opacity: 0.9
                                rotation: -2
                            }

                            Text {
                                id: menuLabel
                                x: 19
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 38
                                text: modelData.toUpperCase()
                                color: menuEntry.selected
                                       ? "#8d102d"
                                       : (index % 2 === 0 ? "#ffffff" : "#8deeff")
                                font.pixelSize: menuEntry.selected
                                                ? parent.height * 0.72
                                                : parent.height * 0.66
                                font.bold: true
                                font.italic: true
                                font.letterSpacing: menuEntry.selected ? 1.8 : 1.15
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                                Behavior on font.pixelSize {
                                    NumberAnimation { duration: 210; easing.type: Easing.OutBack }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: 170 }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !scene.transitionBusy
                            onClicked: {
                                scene.selectedIndex = index
                                scene.navigateTo(modelData)
                            }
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
                    readOnly: scene.transitionBusy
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
                    width: parent.width - 8; height: parent.height - 132
                    clip: true; spacing: -1
                    model: scene.filteredApplications
                    footer: Item {
                        width: applicationList.width
                        height: 90
                    }
                    currentIndex: scene.selectedAppIndex
                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, ListView.Contain)
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        id: appEntry
                        property bool selected: index === scene.selectedAppIndex
                        property real stagger: [8, 24, 13, 3, 19, 9][index % 6]
                        width: applicationList.width
                        height: 34
                        z: selected ? 10 : 2

                        Item {
                            x: appEntry.stagger
                            y: 0
                            width: parent.width - appEntry.stagger
                            height: parent.height
                            rotation: -7

                            Rectangle {
                                visible: appEntry.selected
                                x: 0
                                y: 5
                                width: Math.min(parent.width * 0.9, appLabel.implicitWidth + 38)
                                height: 25
                                rotation: -2
                                color: "#f45172"
                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    width: 12
                                    height: parent.height
                                    color: "#ffd2df"
                                    opacity: 0.9
                                    rotation: 8
                                }
                                Behavior on width {
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }
                            }

                            Text {
                                id: appLabel
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                text: modelData.name.toUpperCase()
                                color: appEntry.selected ? "#8d102d" : (index % 2 === 0 ? "#f3fcff" : "#8deeff")
                                font.pixelSize: appEntry.selected ? 23 : 20
                                font.bold: true
                                font.italic: true
                                font.letterSpacing: appEntry.selected ? 0.7 : 0.2
                                elide: Text.ElideRight
                                Behavior on font.pixelSize {
                                    NumberAnimation { duration: 170; easing.type: Easing.OutBack }
                                }
                            }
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

        } // uiLayer: no incluye el fondo animado.

        // Barrido de luz cian entre pantallas; el fondo permanece independiente.
        Item {
            anchors.fill: parent
            z: 1000
            visible: scene.transitionBusy

            Rectangle {
                x: scene.transitionSweepPosition * parent.width
                y: -parent.height * 0.18
                width: parent.width * 0.16
                height: parent.height * 1.36
                rotation: 17
                opacity: scene.transitionFlash * 0.34
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#00bfe9" }
                    GradientStop { position: 0.48; color: "#d8fbff" }
                    GradientStop { position: 1.0; color: "#00bfe9" }
                }
            }
            Rectangle {
                x: scene.transitionSweepPosition * parent.width + parent.width * 0.11
                y: -parent.height * 0.12
                width: parent.width * 0.012
                height: parent.height * 1.24
                rotation: 17
                color: "#ff6b9c"
                opacity: scene.transitionFlash * 0.72
            }
        }
    }
}
