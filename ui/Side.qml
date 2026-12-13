import QtQuick

Rectangle {
    id: rail
    color: app.panel
    Rectangle {
        width: 1
        height: parent.height
        color: app.line
    }
    component Title: Label {
        font.pixelSize: 15
        font.letterSpacing: 1.55
        font.weight: Font.Bold
        color: app.soft
    }
    component Rule: Rectangle {
        width: 372
        height: 1
        color: app.line
    }
    component Pair: Item {
        property string name
        property string value
        property color tint: app.ink
        width: 372
        height: 38
        Label {
            text: parent.name
            color: app.soft
            font.pixelSize: 17
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: parent.value
            color: parent.tint
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            font.weight: Font.DemiBold
        }
    }
    component SliderRow: Item {
        property string legend
        property int low: 0
        property int high: 50
        property real value: 0
        signal adjusted(int n)
        width: 372
        height: 56
        Label {
            text: parent.legend
            font.pixelSize: 16
            color: app.soft
        }
        Label {
            text: Math.round(parent.value) + "°"
            anchors.right: parent.right
            font.pixelSize: 17
        }
        Rectangle {
            y: 36
            color: app.line
            height: 6
            radius: 2
            width: parent.width
            Rectangle {
                color: app.aqua
                width: parent.width * (parent.parent.value - parent.parent.low) / (parent.parent.high - parent.parent.low)
                height: 6
                Rectangle {
                    x: parent.width - 9
                    y: -6
                    width: 18
                    height: 18
                    radius: 9
                    color: app.aqua
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            function set(v) {
                parent.adjusted(Math.round(parent.low + (parent.high - parent.low) * Math.max(0, Math.min(v / width, 1))));
            }
            onPressed: e => set(e.x)
            onPositionChanged: e => {
                if (pressed)
                    set(e.x);
            }
        }
    }
    Item {
        x: 28
        width: 372
        height: rail.height
        visible: app.page === 0
        Title {
            y: 24
            text: d.cycle ? "AUTONOMOUS CYCLE" : "SINGLE TASK"
        }
        Label {
            y: 49
            text: app.destination
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }
        Label {
            y: 94
            text: d.action
            color: app.aqua
            font.pixelSize: 19
        }
        Btn {
            x: 267
            y: 53
            label: "Plan"
            icon: 1
            onTap: app.gotoPage(1)
        }
        Plan {
            id: mini
            y: 139
            width: 372
            height: Math.max(164, rail.height - 459)
            MouseArea {
                anchors.fill: parent
                onClicked: app.gotoPage(1)
            }
        }
        Row {
            y: mini.y + mini.height + 17
            Repeater {
                model: ["Remaining", "Travel ETA", "Leg"]
                delegate: Column {
                    required property int index
                    required property string modelData
                    width: [146, 134, 92][index]
                    spacing: 3
                    Label {
                        text: modelData
                        color: app.soft
                        font.pixelSize: 16
                    }
                    Label {
                        text: [app.val(d.left) + " m", d.stale ? "—" : app.clock(d.eta), app.val(d.progress * 100) + " %"][index]
                        font.pixelSize: 25
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
        Rectangle {
            y: rail.height - 235
            width: 372
            height: 5
            color: app.line
            Rectangle {
                width: parent.width * (d.stale ? 0 : d.progress)
                height: 5
                color: app.aqua
            }
        }
        Pair {
            y: rail.height - 218
            name: "Next maneuver"
            value: d.stale ? "Unknown" : d.turn
        }
        Rule {
            y: rail.height - 166
        }
        Title {
            y: rail.height - 153
            text: "MACHINE HEALTH"
        }
        Column {
            y: rail.height - 130
            Pair {
                name: "Electric drive"
                value: app.val(d.temp) + " °C"
            }
            Pair {
                name: "LiDAR"
                value: d.stale ? "No data" : d.fault & 2 ? "Degraded" : "Online"
                tint: d.stale || d.fault & 2 ? app.amber : app.aqua
            }
            Pair {
                name: "Operating hours"
                value: app.val(d.hours, 1) + " h"
            }
        }
    }
    Column {
        visible: app.page === 1
        x: 28
        y: 25
        width: 372
        spacing: 11
        Title {
            text: "MISSION PLANNING"
        }
        Label {
            text: "Destination"
            font.pixelSize: 29
            font.weight: Font.DemiBold
        }
        Repeater {
            model: ["Full load–haul–dump cycle", "Load at North face 04", "Unload at Ore pass 02", "Park in service bay"]
            delegate: Btn {
                required property string modelData
                required property int index
                width: 372
                height: 49
                label: modelData
                enabled: (d.phase === 0 || d.phase === 6) && !(index === 1 && m.fill > .07) && !(index === 2 && m.fill <= .07)
                active: index === 0 ? d.cycle : !d.cycle && d.target === [9, 4, 7, 0][index]
                onTap: io.cmd("dest", [9, 4, 7, 0][index])
            }
        }
        Rule {}
        Title {
            text: "ROUTING   /   A*"
        }
        Row {
            spacing: 8
            Btn {
                width: 182
                label: "Shortest"
                active: !d.alt
                onTap: if (d.alt)
                    io.cmd("alt")
            }
            Btn {
                width: 182
                label: "Alternative"
                active: d.alt
                onTap: if (!d.alt)
                    io.cmd("alt")
            }
        }
        Pair {
            name: app.destination
            value: app.val(d.left) + " m  ·  " + (d.stale ? "—" : app.clock(d.eta))
        }
        Btn {
            width: 372
            label: (d.fault & 8) ? "Clear obstruction" : "Block crosscut C6"
            icon: 8
            active: !!(d.fault & 8)
            onTap: io.cmd("fault", 3)
        }
        Btn {
            width: 372
            label: "Route overlay"
            icon: 1
            active: app.routeLayer
            onTap: app.routeLayer = !app.routeLayer
        }
        Label {
            width: 372
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            color: app.soft
            font.pixelSize: 16
            text: d.phase > 0 && d.phase < 6 ? "Wait for the current bucket task to finish." : "Changes take effect at the next junction."
        }
    }
    Column {
        visible: app.page === 2
        x: 28
        y: 24
        width: 372
        spacing: 10
        Title {
            text: "SYNTHETIC SCANS"
        }
        Label {
            text: "Perception"
            font.pixelSize: 31
            font.weight: Font.DemiBold
        }
        Pair {
            name: "Dual scanner returns"
            value: d.stale ? "—" : d.scans + " pts"
            tint: app.aqua
        }
        Pair {
            name: "Localization confidence"
            value: app.val(d.fix, 1) + " %"
        }
        Title {
            text: "RAYS PER SENSOR"
        }
        Row {
            spacing: 8
            Repeater {
                model: [48, 96, 192]
                delegate: Btn {
                    required property int index
                    required property int modelData
                    label: modelData.toString()
                    width: 118
                    active: app.rays === index
                    enabled: index <= 2 - app.quality
                    onTap: app.density = index
                }
            }
        }
        Title {
            text: "SCAN RATE"
        }
        Row {
            spacing: 8
            Repeater {
                model: [2, 5, 10]
                delegate: Btn {
                    required property int modelData
                    width: 118
                    label: modelData + " Hz"
                    active: app.hz === modelData
                    onTap: app.hz = modelData
                }
            }
        }
        Rule {}
        Btn {
            width: 372
            label: "Occupied cells"
            icon: 13
            active: app.cells
            onTap: app.cells = !app.cells
        }
        Btn {
            width: 372
            label: "Camera frustums"
            icon: 7
            active: app.frusta
            onTap: app.frusta = !app.frusta
        }
        Btn {
            width: 372
            label: "Navigation corridor"
            icon: 1
            active: app.routeLayer
            onTap: app.routeLayer = !app.routeLayer
        }
        Label {
            width: 372
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            color: app.soft
            font.pixelSize: 16
            text: "Rays stop at the first return. Unobserved space beyond it remains unknown."
        }
    }
    Item {
        visible: app.page === 3
        x: 28
        width: 372
        height: rail.height
        Title {
            y: 23
            text: "DIGITAL TWIN    /    E16"
        }
        Label {
            y: 49
            text: app.part < 0 ? "Select an assembly" : app.names[app.part]
            font.pixelSize: 27
            font.weight: Font.DemiBold
        }
        Grid {
            y: 100
            columns: 2
            spacing: 7
            Repeater {
                model: app.names
                delegate: Btn {
                    required property int index
                    required property string modelData
                    label: modelData
                    size: 16
                    width: 182
                    height: 46
                    active: app.part === index
                    onTap: app.part = index
                }
            }
        }
        Pair {
            y: 316
            name: ["Pressure", "Steering joint", "Ground speed", "State of charge", "Localization", "Drive temperature", "Operating hours", "Payload"][Math.max(0, app.part)]
            value: [app.val(d.pressure) + " bar", app.val(m.joint, 1) + "°", app.val(d.speed, 1) + " km/h", app.val(d.soc, 1) + " %", app.val(d.fix, 1) + " %", app.val(d.temp, 1) + " °C", app.val(d.hours, 1) + " h", app.val(d.load, 1) + " t"][Math.max(0, app.part)]
        }
        Pair {
            y: 352
            name: "Oil temperature"
            value: app.val(d.oil, 1) + " °C"
            tint: d.fault & 1 ? app.red : app.aqua
        }
        Plot {
            y: 395
            width: 372
            height: 70
            samples: d.oilHistory
            low: 30
            high: 116
            limit: 95
            stroke: d.fault & 1 ? app.red : app.aqua
            visible: !d.manual
        }
        Label {
            y: 478
            text: "Hydraulic oil   /   last 30 s"
            font.pixelSize: 16
            color: app.soft
            visible: !d.manual
        }
        Column {
            visible: d.manual
            enabled: !d.disabled
            y: 401
            spacing: 8
            SliderRow {
                legend: "Lift"
                high: 48
                value: m.lift
                onAdjusted: n => io.cmd("lift", n)
            }
            SliderRow {
                legend: "Bucket tilt"
                low: -38
                high: 22
                value: m.tilt
                onAdjusted: n => io.cmd("tilt", n)
            }
        }
        Btn {
            y: parent.height - 79
            width: 372
            enabled: !d.disabled && (d.phase === 0 || d.phase === 6)
            label: d.manual ? "Exit manual mode" : "Manual bucket control"
            active: d.manual
            icon: 22
            onTap: io.cmd("manual")
        }
    }
    Column {
        visible: app.page >= 4
        x: 28
        y: 20
        spacing: 8
        Title {
            text: "SIMULATION CONTROLS"
        }
        Label {
            text: "Inject a fault"
            font.pixelSize: 29
            font.weight: Font.DemiBold
        }
        Repeater {
            model: app.faults
            delegate: Btn {
                required property int index
                required property string modelData
                width: 372
                height: 47
                label: modelData
                icon: active ? 8 : 15
                active: (d.fault & (1 << index)) !== 0
                danger: active
                onTap: io.cmd("fault", index)
            }
        }
        Rule {}
        Row {
            spacing: 8
            Btn {
                icon: 14
                width: 182
                label: "Reset"
                onTap: io.cmd("reset")
            }
            Btn {
                icon: 17
                width: 182
                label: d.replay ? "Replaying" : "Replay"
                enabled: d.recorded > 0
                onTap: io.cmd("replay")
            }
        }
        Label {
            color: app.soft
            font.pixelSize: 16
            text: d.recorded + " recorded inputs   /   20 ms step"
        }
        Btn {
            width: 372
            label: "Inspect hydraulics"
            icon: 3
            onTap: {
                app.gotoPage(3);
                app.part = 0;
            }
        }
    }
}
