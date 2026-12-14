import QtQuick
import QtQuick3D
import Stratum

Node {
    id: rig
    property int lod: 0
    property bool studio: false
    property bool clay: false
    property bool xray: false
    property bool inCab: false
    property int selected: -1
    property real deck: 0
    property real separation: 0
    property real yaw: 0
    property real spin: 0
    property real roll: 0
    property real lift: 0
    property real tilt: 0
    property real fill: 0
    readonly property real a: lift * Math.PI / 180
    readonly property real t: tilt * Math.PI / 180
    readonly property real pinX: .574 + 3.109 * Math.cos(a) + 1.436 * Math.sin(a)
    readonly property real pinY: 2.015 + 3.109 * Math.sin(a) - 1.436 * Math.cos(a)
    Texture {
        id: patina
        source: "../assets/strata.jpg"
        tilingModeHorizontal: Texture.Repeat
        tilingModeVertical: Texture.Repeat
        generateMipmaps: true
        mipFilter: Texture.Linear
    }
    component Finish: CustomMaterial {
        property TextureInput scuff: TextureInput {
            texture: patina
        }
        shadingMode: CustomMaterial.Unshaded
        cullMode: Material.NoCulling
        property bool studio: rig.studio
        property bool clay: rig.clay
        property real deck: rig.deck
        property real accent: 0
        property real fade: 1
        property real transparency: 1
        vertexShader: "../shaders/surface.vert"
        fragmentShader: "../shaders/paint.frag"
    }
    Finish {
        id: normal
    }
    Finish {
        id: hot
        accent: 1
    }
    Finish {
        id: muted
        fade: .58
    }
    Finish {
        id: ghost
        fade: .42
        transparency: .17
        sourceBlend: CustomMaterial.SrcAlpha
        destinationBlend: CustomMaterial.OneMinusSrcAlpha
    }
    component Piece: Model {
        property string key
        property int part
        property bool subdued: rig.studio && rig.selected >= 0 && rig.selected !== part
        property vector3d shift: Qt.vector3d(0, 0, 0)
        position: shift.times(rig.separation)
        geometry: Surface {
            asset: key + rig.lod
        }
        materials: [subdued ? (rig.xray ? ghost : muted) : rig.selected === part ? hot : normal]
        pickable: rig.studio
    }
    component Tube: Model {
        property real radius
        property real len
        property int part: 0
        property color paint
        pickable: rig.studio
        source: "#Cylinder"
        scale: Qt.vector3d(radius * .02, len * .01, radius * .02)
        materials: PrincipledMaterial {
            baseColor: rig.selected === 0 ? "#3fdbd4" : parent.paint
            metalness: .26
            roughness: .36
        }
    }
    component Ram: Node {
        property real ax
        property real ay
        property real bx
        property real by
        property real r: .116
        property real barrel: 1.04
        property real span: Math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by))
        x: ax
        y: ay
        eulerRotation.z: Math.atan2(by - ay, bx - ax) * 180 / Math.PI - 90
        Tube {
            radius: r
            len: barrel
            y: barrel * .5
            paint: rig.clay ? "#adb5b8" : "#d88d26"
        }
        Tube {
            radius: r * 1.12
            len: .09
            y: barrel
            paint: "#46515b"
        }
        Tube {
            radius: r * .63
            len: Math.max(.01, span - barrel)
            y: barrel + (span - barrel) * .5
            paint: "#cedbe1"
        }
    }
    Piece {
        key: "hull"
        part: 3
        shift: Qt.vector3d(-.47, 0, 0)
    }
    Piece {
        key: "cab"
        part: 6
        visible: !inCab
        shift: Qt.vector3d(0, 1.66, 0)
    }
    Piece {
        key: "seat"
        part: 6
        shift: Qt.vector3d(0, .41, 0)
    }
    Piece {
        key: "cooler"
        part: 5
        shift: Qt.vector3d(-1.68, 0, 0)
    }
    Piece {
        key: "drive"
        part: 3
        shift: Qt.vector3d(-.65, .91, 0)
    }
    Piece {
        key: "optics"
        part: 4
        shift: Qt.vector3d(0, 2.4, 0)
    }
    Piece {
        key: "interior"
        part: 6
        visible: inCab
    }
    Piece {
        key: "cabOptics"
        part: 4
        visible: !inCab
        shift: Qt.vector3d(0, 2.4, 0)
    }
    Piece {
        key: "joint"
        part: 1
    }
    Surface {
        id: sharedTyre
        asset: "tyre" + rig.lod
    }
    component Wheels: Node {
        id: axles
        property real center
        Repeater3D {
            model: 2
            delegate: Node {
                required property int index
                property int side: index === 0 ? -1 : 1
                position: Qt.vector3d(axles.center, .916, side * (1.147 + rig.separation * 1.214))
                eulerRotation.z: rig.spin
                Piece {
                    key: "tyre"
                    geometry: sharedTyre
                    part: 2
                    eulerRotation.y: parent.side === -1 ? 180 : 0
                }
            }
        }
    }
    Node {
        y: .916
        eulerRotation.x: rig.roll
        Node {
            y: -.916
            Piece {
                key: "axle"
                part: 2
            }
            Wheels {
                center: -1.95
            }
        }
    }
    Node {
        id: nose
        eulerRotation.y: rig.yaw
        x: rig.separation * .76
        Piece {
            key: "front"
            part: 1
        }
        Piece {
            key: "frontScan"
            part: 4
            shift: Qt.vector3d(0, 1.6, 0)
        }
        Wheels {
            center: 1.95
        }
        Node {
            x: .574
            y: 2.015
            eulerRotation.z: rig.lift
            Piece {
                key: "boom"
                part: 0
                position: Qt.vector3d(-.574, .815 * rig.separation - 2.015, 0)
            }
        }
        Repeater3D {
            model: 2
            delegate: Ram {
                required property int index
                z: (index ? 1 : -1) * (.651 + .225 * rig.separation)
                ax: .676
                ay: .819
                bx: .574 + 1.836 * Math.cos(rig.a) + .484 * Math.sin(rig.a)
                by: 2.015 + 1.836 * Math.sin(rig.a) - .484 * Math.cos(rig.a) + rig.separation * .815
                barrel: 1.48
            }
        }
        Ram {
            ax: 1.039
            ay: 2.105
            bx: rig.pinX + .067 * Math.cos(rig.t) - .892 * Math.sin(rig.t)
            by: rig.pinY + .067 * Math.sin(rig.t) + .892 * Math.cos(rig.t)
            barrel: 1.89
            r: .146
        }
        Node {
            x: rig.pinX + rig.separation * 1.31
            y: rig.pinY
            eulerRotation.z: rig.tilt
            Piece {
                key: "scoop"
                part: 7
                position: Qt.vector3d(-3.683, -.579, 0)
            }
            Piece {
                key: "ore"
                part: 7
                scale: Qt.vector3d(1, .14 + .86 * Math.min(1,rig.fill), 1)
                position: Qt.vector3d(-3.683, -.579 + .255 * (1 - scale.y), 0)
                visible: rig.fill > .04
            }
        }
    }
}
