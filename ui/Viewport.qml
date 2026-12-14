import QtQuick
import QtQuick3D
import Stratum

Item {
    id: root
    property int cam: 0
    property bool twin: app.page === 3
    property bool scan: app.page === 2
    property real orbit: twin ? 58 : 35
    property real elevation: 18
    property real zoom: 1
    property bool reduced: app.reduced
    property real sep: app.explode ? 1 : 0
    property real turn: twin ? 0 : -m.heading
    property real px: twin ? 0 : m.x
    property real py: twin ? 0 : m.y
    property real pz: twin ? 0 : m.z
    property bool cut: !twin && cam !== 3 && (cam === 1 || cam === 2 || scan || (cam === 4 && elev > 26))
    property alias counters: view.renderStats
    property real azim: twin || cam === 4 ? orbit : cam === 1 ? 89.9 : cam === 2 ? 54 : cam === 3 ? 180 : ((d.phase >= 1 && d.phase <= 5) ? 62 : d.reverse ? 30 : 148)
    property real elev: twin || cam === 4 ? elevation : cam === 1 ? 89.8 : cam === 2 ? 43 : cam === 3 ? 0 : scan ? 32 : 15
    readonly property real fit: Math.max(1, Math.min(1.5, 1.55 * height / Math.max(width, 1)))
    property real rad: (twin ? 15.6 + sep * 6.05 : cam === 1 ? 21 : cam === 2 ? 20 : cam === 3 ? 1 : scan ? 17.6 : 12.95) * zoom * (cam === 3 ? 1 : fit)
    property real angle: (azim - turn) * Math.PI / 180
    property real high: elev * Math.PI / 180
    property real eyeH: cam === 3 && !twin ? 2.708 : twin ? 1.52 : cam === 0 ? (m.lift > 15 ? 1.94 : 1.41) : 1.24
    property vector3d focusPoint: Qt.vector3d(px, py + eyeH, pz)
    property vector3d cab: Qt.vector3d(px - 1.715 * Math.cos(-turn * Math.PI / 180) - .935 * Math.sin(-turn * Math.PI / 180), py + 2.704, pz + .935 * Math.cos(-turn * Math.PI / 180) - 1.715 * Math.sin(-turn * Math.PI / 180))
    property vector3d aim: cam === 3 && !twin ? cab.plus(Qt.vector3d(9 * Math.cos(-turn * Math.PI / 180), -.69, 9 * Math.sin(-turn * Math.PI / 180))) : focusPoint
    Behavior on azim {
        enabled: !reduced && !mouse.pressed
        NumberAnimation {
            duration: 570
            easing.type: Easing.InOutCubic
        }
    }
    Behavior on elev {
        enabled: !reduced && !mouse.pressed
        NumberAnimation {
            duration: 510
            easing.type: Easing.InOutCubic
        }
    }
    Behavior on rad {
        enabled: !reduced
        NumberAnimation {
            duration: 530
            easing.type: Easing.InOutCubic
        }
    }
    Behavior on sep {
        enabled: !reduced
        NumberAnimation {
            duration: 630
            easing.type: Easing.InOutCubic
        }
    }
    function reset() {
        cam = scan ? 2 : 0;
        orbit = twin ? 58 : 36;
        elevation = twin ? 17 : 19;
        zoom = 1;
    }
    Rectangle {
        anchors.fill: parent
        color: twin ? "#13191e" : "#11171d"
    }
    View3D {
        id: view
        anchors.fill: parent
        renderStats.extendedDataCollectionEnabled: true
        environment: SceneEnvironment {
            antialiasingMode: app.quality === 2 ? SceneEnvironment.NoAA : SceneEnvironment.MSAA
            antialiasingQuality: app.quality === 0 ? SceneEnvironment.High : SceneEnvironment.Medium
        }
        PerspectiveCamera {
            id: eye
            position: cam === 3 && !twin ? cab : focusPoint.plus(Qt.vector3d(rad * Math.cos(angle) * Math.cos(high), rad * Math.sin(high), rad * Math.sin(angle) * Math.cos(high)))
            clipNear: .08
            clipFar: 175
            fieldOfView: cam === 3 && !twin ? 67 : twin ? 32 : cam === 0 ? 40 : 49
            frustumCullingEnabled: true
            onPositionChanged: lookAt(aim)
            Component.onCompleted: lookAt(aim)
        }
        DirectionalLight {
            eulerRotation.x: -58
            eulerRotation.y: -38
            ambientColor: "#888888"
        }
        Texture {
            id: strata
            source: "../assets/strata.jpg"
            generateMipmaps: true
            mipFilter: Texture.Linear
            tilingModeHorizontal: Texture.Repeat
            tilingModeVertical: Texture.Repeat
        }
        Node {
            visible: !twin
            Repeater3D {
                model: ["floor", "rock", "works"]
                delegate: Model {
                    required property int index
                    required property string modelData
                    geometry: Surface {
                        asset: modelData + app.lod
                    }
                    materials: CustomMaterial {
                        shadingMode: CustomMaterial.Unshaded
                        cullMode: Material.NoCulling
                        property int kind: index
                        property vector3d machine: Qt.vector3d(m.x, m.y, m.z)
                        property vector2d heading: Qt.vector2d(Math.cos(m.heading * Math.PI / 180), Math.sin(m.heading * Math.PI / 180))
                        property bool section: root.cut
                        property bool onboard: root.cam === 3
                        property bool surveyMode: root.scan
                        property TextureInput grain: TextureInput {
                            texture: strata
                        }
                        vertexShader: "../shaders/surface.vert"
                        fragmentShader: "../shaders/mine.frag"
                    }
                }
            }
            Model {
                visible: d.phase === 4
                geometry: oreGeometry
                materials: PrincipledMaterial {
                    lighting: PrincipledMaterial.NoLighting
                    vertexColorsEnabled: true
                    cullMode: Material.NoCulling
                }
            }
            Model {
                visible: app.routeLayer
                geometry: laneGeometry
                materials: PrincipledMaterial {
                    lighting: PrincipledMaterial.NoLighting
                    vertexColorsEnabled: true
                    cullMode: Material.NoCulling
                }
            }
            Model {
                visible: root.scan && !d.stale
                geometry: cloudGeometry
                materials: PrincipledMaterial {
                    lighting: PrincipledMaterial.NoLighting
                    vertexColorsEnabled: true
                    cullMode: Material.NoCulling
                }
            }
            Model {
                visible: (d.fault & 8) !== 0
                position: Qt.vector3d(8, 1.71, 11.5)
                source: "#Sphere"
                scale: Qt.vector3d(.03, .028, .03)
                materials: PrincipledMaterial {
                    baseColor: "#bc5126"
                    roughness: 1
                }
            }
        }
        Model {
            source: "#Rectangle"
            visible: twin
            eulerRotation.x: -90
            scale: Qt.vector3d(1.7, 1.7, 1.7)
            materials: CustomMaterial {
                cullMode: Material.NoCulling
                shadingMode: CustomMaterial.Unshaded
                vertexShader: "../shaders/surface.vert"
                fragmentShader: "../shaders/ground.frag"
            }
        }
        Node {
            position: Qt.vector3d(px, py, pz)
            eulerRotation.y: turn
            Rig {
                id: rig
                studio: root.twin
                clay: app.clay && studio
                lod: app.lod
                deck: py
                selected: studio ? app.part : -1
                xray: app.xray
                separation: studio ? sep : 0
                inCab: cam === 3 && !studio
                spin: m.spin
                tilt: m.tilt
                lift: m.lift
                yaw: -m.joint
                roll: m.roll
                fill: m.fill
                eulerRotation.z: studio ? 0 : m.grade
            }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        property real ox
        property real oy
        property bool drag: false
        onPressed: e => {
            ox = e.x;
            oy = e.y;
            drag = false;
        }
        onPositionChanged: e => {
            if (!pressed)
                return;
            if (Math.abs(e.x - ox) + Math.abs(e.y - oy) > 3 || drag) {
                if (!twin && cam !== 4) {
                    orbit = azim;
                    elevation = elev;
                    cam = 4;
                }
                orbit -= (e.x - ox) * .32;
                elevation = Math.max(3, Math.min(87, elevation + (e.y - oy) * .27));
                ox = e.x;
                oy = e.y;
                drag = true;
            }
        }
        onClicked: e => {
            if (!twin || drag)
                return;
            let hit = view.pick(e.x, e.y);
            app.part = hit.objectHit ? hit.objectHit.part : -1;
        }
        onWheel: e => zoom = Math.min(1.65, Math.max(.4, zoom - e.angleDelta.y / 1800))
        onDoubleClicked: root.reset()
    }
    onAimChanged: if (eye)
        eye.lookAt(aim)
}
