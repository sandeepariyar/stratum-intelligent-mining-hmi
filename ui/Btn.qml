import QtQuick

Rectangle {
    id: b
    property string label: ""
    property int icon: -1
    property bool active: false
    property bool primary: false
    property bool danger: false
    property bool glass: false
    property bool flat: false
    property int size: 17
    signal tap
    implicitHeight: 48
    implicitWidth: Math.max(46, row.width + 29)
    radius: 5
    readonly property color fg: primary ? "#0b2527" : danger ? "#ff887d" : active ? app.aqua : glass ? "#e6edef" : app.ink
    color: primary ? (click.pressed ? "#4baea8" : "#76e3d3") : danger ? "#3b2428" : active ? app.selected : click.pressed ? app.line : click.containsMouse ? app.hi : glass ? "#ee17232d" : flat ? "transparent" : app.hi
    border.width: flat || primary ? 0 : 1
    border.color: danger ? "#9e4945" : active ? app.aqua : glass ? "#48606c" : app.line
    opacity: enabled ? 1 : .42
    Behavior on color {
        enabled: !app.reduced
        ColorAnimation {
            duration: 110
        }
    }
    Row {
        id: row
        spacing: 9
        anchors.centerIn: parent
        Glyph {
            visible: b.icon >= 0
            icon: b.icon
            tint: b.fg
            width: 22
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: b.label !== ""
            color: b.fg
            text: b.label
            font.pixelSize: b.size
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: click
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.tap()
    }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: tap()
}
