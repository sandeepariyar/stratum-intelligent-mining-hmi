import QtQuick

Rectangle {
    id: sheet
    color: app.bg
    readonly property bool lab: app.page === 5
    readonly property var parts: app.chartMap.assets[app.lod]
    component Tag: Label {
        font.pixelSize: 15
        font.letterSpacing: 1.55
        font.weight: Font.Bold
        color: app.soft
    }
    component Rule: Rectangle {
        height: 1
        color: app.line
        width: parent.width
    }
    component Line: Item {
        width: parent.width
        height: 39
        property string key
        property string detail
        property color tint: app.ink
        Label {
            text: parent.key
            color: app.soft
            font.pixelSize: 17
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: parent.detail
            color: parent.tint
            font.pixelSize: 17
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }
        Rectangle {
            width: parent.width
            anchors.bottom: parent.bottom
            height: 1
            color: app.hi
        }
    }
    function num(v) {
        return v > 0 ? Number(v).toFixed(1) : "—";
    }
    Item {
        visible: !sheet.lab
        anchors.fill: parent
        anchors.margins: 31
        Label {
            text: "Diagnostics"
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }
        Label {
            x: 226
            y: 11
            text: d.reason || "No active warnings"
            color: d.disabled ? app.red : d.fault ? app.amber : app.aqua
        }
        Rule {
            y: 60
        }
        Column {
            y: 86
            width: 605
            spacing: 10
            Row {
                spacing: 16
                Tag {
                    text: "HYDRAULIC OIL   /   30 S"
                }
                Label {
                    text: app.val(d.oil, 1) + " °C"
                    font.weight: Font.DemiBold
                    color: d.fault & 1 ? app.red : app.aqua
                }
            }
            Plot {
                width: 605
                height: 103
                samples: d.oilHistory
                low: 30
                high: 116
                limit: 95
                stroke: d.fault & 1 ? app.red : app.aqua
            }
            Label {
                text: "30 – 116 °C      ·      Warning threshold 95 °C"
                font.pixelSize: 15
                color: app.soft
            }
            Item {
                height: 3
                width: 1
            }
            Row {
                spacing: 16
                Tag {
                    text: "HYDRAULIC PRESSURE   /   30 S"
                }
                Label {
                    text: app.val(d.pressure) + " bar"
                    color: app.amber
                }
            }
            Plot {
                width: 605
                height: 102
                samples: d.pressureHistory
                low: 0
                high: 320
                stroke: app.amber
            }
            Label {
                text: "0 – 320 bar      ·      Samples every 200 ms"
                font.pixelSize: 15
                color: app.soft
            }
            Rule {}
            Tag {
                text: "MAINTENANCE   /   SIMULATED"
            }
            Label {
                text: "Inspect lift circuit at 450 h    ·    " + app.val(Math.max(0, 450 - d.hours), 1) + " h remaining"
                font.pixelSize: 18
            }
        }
        Column {
            x: 649
            y: 86
            width: 452
            Tag {
                text: "TELEMETRY HEALTH"
                height: 30
            }
            Line {
                key: "Scanner pair"
                detail: d.stale ? "Unavailable" : d.fault & 2 ? "Degraded" : "Online"
                tint: d.stale || d.fault & 2 ? app.amber : app.aqua
            }
            Line {
                key: "Localization"
                detail: app.val(d.fix, 1) + " %"
            }
            Line {
                key: "Frame / age"
                detail: "#" + d.seq + "  /  " + d.age + " ms"
            }
            Line {
                key: "Transport"
                detail: d.fault & 4 ? "Link lost" : d.fault & 64 ? "Invalid frame" : "Local loopback"
                tint: d.stale ? app.red : app.ink
            }
            Line {
                key: "Electric drive"
                detail: app.val(d.temp, 1) + " °C"
            }
            Tag {
                text: "EVENT HISTORY"
                height: 62
            }
            ListView {
                width: 452
                height: sheet.height - 440
                clip: true
                spacing: 4
                model: d.events
                delegate: Label {
                    required property int index
                    required property string modelData
                    text: modelData
                    font.pixelSize: 17
                    color: index === 0 ? app.ink : app.soft
                    height: 31
                    width: 452
                }
            }
        }
    }
    Item {
        visible: sheet.lab
        anchors.fill: parent
        anchors.margins: 31
        Label {
            text: "Rendering"
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }
        Label {
            x: 197
            y: 11
            text: "Qt " + io.survey.qt + "    /    " + (perf.graphicsApiName || "RHI") + "    /    " + Math.round(app.width * Screen.devicePixelRatio) + " × " + Math.round(app.height * Screen.devicePixelRatio)
            color: app.soft
        }
        Btn {
            anchors.right: parent.right
            label: "Reset sample"
            icon: 14
            onTap: io.resetStats()
        }
        Rule {
            y: 64
        }
        Row {
            y: 86
            spacing: 14
            Repeater {
                model: ["FPS", "MEAN", "P95", "P99", "WORKING SET"]
                delegate: Column {
                    required property int index
                    required property string modelData
                    width: 208
                    spacing: 4
                    Tag {
                        text: modelData
                    }
                    Label {
                        text: [sheet.num(st.fps), sheet.num(st.mean) + " ms", sheet.num(st.p95) + " ms", sheet.num(st.p99) + " ms", st.rss > 0 ? Math.round(st.rss) + " MiB" : "Unavailable"][index]
                        font.pixelSize: 29
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
        Column {
            y: 174
            width: 589
            spacing: 9
            Tag {
                text: "FRAME INTERVALS    /    0 – 66 MS"
            }
            Plot {
                width: 589
                height: 121
                samples: st.line || []
                high: 66
                limit: 33.33
            }
            Label {
                text: "33.3 ms reference     ·     " + (st.size || 0) + " frame rolling sample"
                color: app.soft
                font.pixelSize: 16
            }
            Rule {}
            Tag {
                text: "RENDERING PROFILE"
            }
            Row {
                spacing: 8
                Repeater {
                    model: ["High", "Industrial", "Lightweight"]
                    delegate: Btn {
                        required property int index
                        required property string modelData
                        label: modelData
                        width: 190
                        active: app.quality === index
                        onTap: {
                            app.quality = index;
                            app.sourceMesh = false;
                            io.resetStats();
                        }
                    }
                }
            }
            Row {
                spacing: 8
                Btn {
                    label: "Full mesh"
                    width: 190
                    active: app.sourceMesh
                    onTap: {
                        app.sourceMesh = !app.sourceMesh;
                        io.resetStats();
                    }
                }
                Btn {
                    label: "Inspect view"
                    icon: 3
                    width: 190
                    onTap: app.gotoPage(3)
                }
                Btn {
                    label: "Operations"
                    width: 190
                    onTap: app.gotoPage(0)
                }
            }
            Label {
                width: 580
                text: "Profiles change detail and scan budgets. Hardware is not emulated."
                font.pixelSize: 16
                color: app.soft
                wrapMode: Text.WordWrap
            }
        }
        Column {
            x: 634
            y: 174
            width: 469
            Tag {
                text: "QUICK 3D    /    LIVE"
                height: 31
            }
            Line {
                key: "Draw calls"
                detail: perf.drawCallCount || "Unavailable"
            }
            Line {
                key: "Mesh memory"
                detail: perf.meshDataSize ? sheet.num(Number(perf.meshDataSize) / 1048576) + " MiB" : "Unavailable"
            }
            Line {
                key: "GPU time"
                detail: perf.lastCompletedGpuTime > 0 ? sheet.num(perf.lastCompletedGpuTime) + " ms" : "Unavailable"
            }
            Line {
                key: "CPU render time"
                detail: perf.renderTime > 0 ? sheet.num(perf.renderTime) + " ms" : "Unavailable"
            }
            Tag {
                text: "LOADER    /    LOD " + app.lod
                height: 49
            }
            Line {
                key: "Triangles"
                detail: parts.tri + "  /  " + app.chartMap.assets[0].tri
            }
            Line {
                key: "Vertices"
                detail: parts.vertices.toString()
            }
            Line {
                key: "Packed geometry"
                detail: Math.round(parts.bytes / 1024) + " KiB"
            }
            Line {
                key: "LiDAR budget"
                detail: (48 << app.rays) + " × " + (8 + app.rays * 4) + " × 2"
            }
            Line {
                key: "Telemetry frame"
                detail: "#" + d.seq + "   /   " + d.age + " ms"
            }
        }
    }
}
