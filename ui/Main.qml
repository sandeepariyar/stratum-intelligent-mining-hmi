import QtQuick
import QtQuick3D
import Stratum

Window {
    id: app
    width: 1440
    height: 810
    minimumWidth: 960
    minimumHeight: 580
    visible: true
    title: "STRATUM  /  Intelligent Underground Operations"
    color: bg
    readonly property color bg: light ? "#e8edf0" : "#10171d"
    readonly property color panel: light ? "#f8fafc" : "#17212a"
    readonly property color hi: light ? "#dce5eb" : "#22303b"
    readonly property color line: light ? "#bdccd4" : "#34434e"
    readonly property color ink: light ? "#162933" : "#f2f5f6"
    readonly property color soft: light ? "#4a626f" : "#a1b3c0"
    readonly property color aqua: light ? "#006e67" : "#69e1cf"
    readonly property color selected: light ? "#c5ede7" : "#173c3d"
    readonly property color amber: light ? "#975400" : "#ffbd5b"
    readonly property color red: light ? "#ab2226" : "#ff8178"
    property bool light: false
    property int page: 0
    property int quality: Qt.platform.os === "wasm" ? 1 : 0
    property int lod: sourceMesh ? 0 : quality
    property bool sourceMesh: false
    property int part: -1
    property bool reduced: false
    property bool routeLayer: true
    property bool clay: false
    property bool explode: false
    property bool xray: false
    property bool frusta: true
    property bool cells: true
    property int density: 2
    property int hz: 10
    property int rate: 1
    // Copy the static survey once. QML sequence wrappers can copy nested
    // QVariant lists on every road coordinate lookup during canvas painting.
    readonly property var chartMap: JSON.parse(JSON.stringify(io.survey))
    property var d: io.data
    property var m: io.motion
    property var st: io.stats
    property var perf: view.counters
    property string destination: d.target === 4 ? "North face 04" : d.target === 7 ? "Ore pass 02" : "Service bay"
    property var names: ["Lift hydraulics", "Articulation", "Wheel assemblies", "Battery drive", "Sensor array", "Cooling pack", "Operator cab", "Bucket linkage"]
    property var faults: ["Hydraulic overheat", "LiDAR degradation", "Link interruption", "Crosscut blocked", "Localization loss", "Payload overload", "Invalid telemetry"]
    property real scaleUi: Math.min(width / 1600, height / 900)
    property alias camera: view.cam
    property alias orbit: view.orbit
    property alias elevation: view.elevation
    property alias zoom: view.zoom
    property var drawStats: [Number(perf.drawCallCount), Number(perf.drawVertexCount), Number(perf.meshDataSize), perf.graphicsApiName, Number(perf.lastCompletedGpuTime), Number(perf.renderTime)]
    property int rays: Math.min(density, 2 - quality)
    function val(x, n = 0) {
        return d.stale ? "—" : Number(x).toFixed(n);
    }
    function clock(t) {
        return Math.floor(t / 60).toString().padStart(2, "0") + ":" + Math.floor(t % 60).toString().padStart(2, "0");
    }
    function gotoPage(i) {
        page = i;
        view.reset();
    }
    onPageChanged: {
        view.reset();
        if (page !== 3)
            part = -1;
    }
    // Service the QML heap at a bounded interval between simulation callbacks.
    Timer {
        interval: 4500
        repeat: true
        running: true
        onTriggered: gc()
    }
    FrameAnimation {
        running: true
        onTriggered: io.frame(frameTime, app.page === 2, app.rays, app.hz, app.cells, app.frusta, app.rate)
    }
    Item {
        id: layout
        width: 1600
        height: Math.min(1080, app.height / app.scaleUi)
        y: (app.height - height * app.scaleUi) / 2
        x: (app.width - width * app.scaleUi) / 2
        scale: app.scaleUi
        transformOrigin: Item.TopLeft
        Rectangle {
            id: top
            width: parent.width
            height: 82
            color: app.bg
            Canvas {
                x: 25
                y: 18
                width: 46
                height: 46
                onPaint: {
                    let c = getContext("2d");
                    c.fillStyle = "#f6af44";
                    for (let i = 0; i < 3; i++) {
                        let y = 2 + i * 11;
                        c.beginPath();
                        c.moveTo(1, y + 8);
                        c.lineTo(22, y);
                        c.lineTo(43, y + 8);
                        c.lineTo(43, y + 15);
                        c.lineTo(22, y + 7);
                        c.lineTo(1, y + 15);
                        c.fill();
                    }
                }
            }
            Label {
                x: 83
                y: 19
                text: "STRATUM"
                font.letterSpacing: 3.1
                font.pixelSize: 26
                font.weight: Font.Bold
            }
            Label {
                x: 84
                y: 50
                text: "Intelligent Underground Operations"
                font.letterSpacing: .34
                font.pixelSize: 10
                color: app.soft
            }
            Rectangle {
                x: 289
                y: 19
                width: 1
                height: 44
                color: app.line
            }
            Row {
                x: 314
                height: parent.height
                Repeater {
                    model: ["Operations", "Mission", "Perception", "Digital twin", "Diagnostics", "Validation"]
                    delegate: Item {
                        required property int index
                        required property string modelData
                        width: [167, 140, 165, 170, 174, 162][index]
                        height: 82
                        property bool active: app.page === index
                        Rectangle {
                            anchors.fill: parent
                            color: app.hi
                            opacity: tap.containsMouse ? .55 : 0
                        }
                        Row {
                            spacing: 10
                            anchors.centerIn: parent
                            Glyph {
                                icon: index
                                tint: active ? app.aqua : app.soft
                            }
                            Label {
                                text: modelData
                                color: active ? app.ink : app.soft
                                font.weight: active ? Font.DemiBold : Font.Medium
                                font.pixelSize: 18
                            }
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            height: 3
                            x: 11
                            width: parent.width - 22
                            color: app.aqua
                            visible: active
                        }
                        MouseArea {
                            id: tap
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: app.gotoPage(index)
                        }
                    }
                }
            }
            Rectangle {
                x: 1314
                y: 19
                width: 1
                height: 44
                color: app.line
            }
            Label {
                x: 1337
                y: 20
                text: "SIMULATION"
                font.pixelSize: 15
                font.letterSpacing: 1.6
                color: app.amber
                font.weight: Font.Bold
            }
            Label {
                x: 1337
                y: 42
                text: "Local  /  " + app.clock(d.tick / 50)
                font.pixelSize: 16
                color: app.soft
            }
            Btn {
                x: 1484
                y: 17
                icon: 22
                active: app.reduced
                onTap: app.reduced = !app.reduced
                Accessible.name: "Reduce motion"
            }
            Btn {
                x: 1538
                y: 17
                icon: 6
                onTap: app.light = !app.light
                Accessible.name: "High visibility theme"
            }
        }
        Rectangle {
            id: status
            y: 82
            width: 1600
            height: 56
            color: d.disabled ? (app.light ? "#ffdfd9" : "#44292b") : d.fault ? (app.light ? "#ffeac9" : "#392e20") : app.panel
            Rectangle {
                width: parent.width
                height: 1
                color: app.line
            }
            Row {
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                spacing: 16
                Rectangle {
                    width: 13
                    height: 13
                    radius: d.disabled ? 1 : 7
                    color: d.disabled ? app.red : d.fault ? app.amber : d.run ? app.aqua : app.soft
                    anchors.verticalCenter: parent.verticalCenter
                }
                Label {
                    text: d.mode
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    color: d.disabled ? app.red : d.fault ? app.amber : app.ink
                }
                Label {
                    text: "/"
                    color: app.soft
                }
                Label {
                    text: "E16–04"
                    font.weight: Font.DemiBold
                }
                Label {
                    text: "·"
                    color: app.soft
                }
                Label {
                    text: "Level −420 m"
                    color: app.soft
                }
                Rectangle {
                    color: app.line
                    width: 1
                    height: 21
                    anchors.verticalCenter: parent.verticalCenter
                }
                Glyph {
                    icon: 8
                    visible: d.reason !== ""
                    tint: d.disabled ? app.red : app.amber
                }
                Label {
                    text: d.reason || ("LHD    /    " + d.action)
                    font.weight: Font.Medium
                    color: d.disabled ? app.red : d.fault ? app.amber : app.soft
                    width: 519
                }
            }
            Row {
                x: 1195
                spacing: 13
                anchors.verticalCenter: parent.verticalCenter
                Glyph {
                    icon: 10
                    tint: d.stale ? app.red : app.aqua
                }
                Label {
                    text: d.stale ? "No data" : "Link OK"
                    width: 91
                }
                Glyph {
                    icon: 11
                    tint: d.fault & 18 ? app.amber : app.aqua
                }
                Label {
                    text: app.val(d.fix, 1) + " %"
                    width: 85
                }
                Glyph {
                    icon: 9
                    tint: app.soft
                }
                Label {
                    text: app.val(d.soc) + " %"
                }
            }
        }
        Item {
            id: body
            y: 138
            width: 1600
            height: layout.height - y - 122
            Item {
                id: stage
                width: 1172
                height: parent.height
                clip: true
                Viewport {
                    id: view
                    anchors.fill: parent
                    visible: app.page !== 1
                }
                Plan {
                    id: planner
                    anchors.fill: parent
                    visible: app.page === 1
                    large: true
                }
                Review {
                    visible: app.page === 4 || app.page === 5
                    anchors.fill: parent
                }
                Rectangle {
                    visible: app.page < 4
                    anchors.fill: parent
                    color: "transparent"
                    border.width: 1
                    border.color: app.line
                }
                Row {
                    visible: app.page < 4
                    x: 24
                    y: 23
                    spacing: 8
                    Rectangle {
                        height: 44
                        width: readout.width + 32
                        radius: 4
                        color: "#e4131e26"
                        Label {
                            id: readout
                            anchors.centerIn: parent
                            color: "#ecf1f3"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.35
                            text: ["E16   /   BATTERY LHD", "LEVEL 04   /   ROUTE PLANNER", "SIMULATED LiDAR   /   " + d.scans + " RETURNS", "E16   /   " + (app.part >= 0 ? app.names[app.part].toUpperCase() : "ASSEMBLY")][app.page] || ""
                        }
                    }
                    Rectangle {
                        height: 44
                        width: reverse.width + 27
                        radius: 4
                        color: "#2c2c27"
                        visible: d.reverse && app.page === 0
                        Label {
                            id: reverse
                            text: "REV"
                            font.weight: Font.Bold
                            anchors.centerIn: parent
                            color: "#ffbf5b"
                        }
                    }
                }
                Row {
                    visible: app.page === 0 || app.page === 2
                    x: 24
                    y: parent.height - 73
                    spacing: 6
                    Repeater {
                        model: ["Follow", "Top", "Isometric", "Cab", "Inspect"]
                        delegate: Btn {
                            required property string modelData
                            required property int index
                            glass: true
                            label: modelData
                            icon: index === 0 ? 7 : -1
                            active: view.cam === index
                            onTap: {
                                view.zoom = 1;
                                view.cam = index;
                            }
                        }
                    }
                }
                Row {
                    visible: app.page === 3
                    x: 24
                    y: parent.height - 73
                    spacing: 8
                    Btn {
                        glass: true
                        label: "Explode"
                        icon: 13
                        active: app.explode
                        onTap: app.explode = !app.explode
                    }
                    Btn {
                        glass: true
                        label: "Isolate"
                        active: app.xray
                        enabled: app.part >= 0
                        onTap: app.xray = !app.xray
                    }
                    Btn {
                        glass: true
                        label: "Clay"
                        active: app.clay
                        onTap: app.clay = !app.clay
                    }
                    Btn {
                        glass: true
                        label: "All parts"
                        onTap: app.part = -1
                    }
                }
                Row {
                    visible: app.page === 1
                    x: 25
                    y: parent.height - 68
                    spacing: 11
                    Btn {
                        label: "Select a destination on the map"
                        glass: true
                        icon: 1
                        flat: true
                    }
                    Btn {
                        label: "Restricted spur"
                        glass: true
                        icon: 8
                        flat: true
                    }
                }
                Row {
                    visible: app.page < 4 && app.page !== 1
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    y: parent.height - 73
                    spacing: 7
                    Btn {
                        icon: 16
                        glass: true
                        onTap: view.zoom = Math.min(1.65, view.zoom + .14)
                    }
                    Btn {
                        icon: 15
                        glass: true
                        onTap: view.zoom = Math.max(.4, view.zoom - .14)
                    }
                    Btn {
                        icon: 12
                        glass: true
                        onTap: view.reset()
                    }
                }
            }
            Side {
                x: 1172
                width: 428
                height: parent.height
            }
        }
        Rectangle {
            y: layout.height - 122
            width: 1600
            height: 122
            color: app.bg
            Rectangle {
                height: 1
                width: parent.width
                color: app.line
            }
            Row {
                x: 26
                y: 22
                Repeater {
                    model: ["Ground speed", "Payload", "Oil pressure", "Oil temperature", "Articulation", "Bucket lift"]
                    delegate: Item {
                        required property string modelData
                        required property int index
                        width: [192, 185, 173, 189, 170, 170][index]
                        height: 88
                        Label {
                            text: modelData
                            font.pixelSize: 16
                            color: app.soft
                        }
                        Row {
                            y: 21
                            spacing: 7
                            Label {
                                text: [app.val(d.speed, 1), app.val(d.load, 1), app.val(d.pressure), app.val(d.oil), app.val(m.joint, 1), app.val(m.lift, 1)][index]
                                color: (index === 3 && (d.fault & 1) || index === 1 && (d.fault & 32)) ? app.red : app.ink
                                font.pixelSize: 39
                                font.weight: Font.DemiBold
                            }
                            Label {
                                y: 19
                                text: ["km/h", "/ 16 t", "bar", "°C", "°", "°"][index]
                                color: app.soft
                                font.pixelSize: 18
                            }
                        }
                        Rectangle {
                            visible: index === 1
                            y: 80
                            height: 4
                            width: 129
                            color: app.line
                            Rectangle {
                                color: d.load > 16 ? app.red : app.aqua
                                width: parent.width * (d.stale ? 0 : Math.min(d.load / 16, 1))
                                height: 4
                            }
                        }
                        Rectangle {
                            x: parent.width - 25
                            y: 5
                            width: 1
                            height: 68
                            color: app.line
                        }
                    }
                }
            }
            Row {
                x: 1110
                y: 28
                spacing: 12
                Btn {
                    width: 68
                    height: 66
                    label: app.rate + "×"
                    onTap: app.rate = app.rate === 1 ? 2 : app.rate === 2 ? 5 : 1
                }
                Btn {
                    width: 215
                    height: 66
                    primary: true
                    size: 20
                    enabled: !d.disabled
                    label: d.manual ? "Exit manual" : d.run ? "Pause" : d.phase === 6 ? "New cycle" : d.progress > .002 ? "Resume" : "Start mission"
                    icon: d.run ? 18 : 17
                    onTap: io.cmd(d.manual ? "manual" : "run")
                }
                Btn {
                    width: 155
                    height: 66
                    danger: true
                    label: d.stop ? "Release" : "Sim stop"
                    icon: 19
                    onTap: io.cmd("stop")
                }
            }
        }
    }
}
