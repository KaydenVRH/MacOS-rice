import QtQuick

// One of kshell's bar widgets: an icon and a label side by side, padded either
// side, the icon in the accent and the label in the highlight unless told
// otherwise. One with an action grows a little under the pointer.
Item {
    id: item

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.accent
    property color labelColor: Theme.highlight
    property real padding: 6
    property real spacing: 10
    property real maxLabelWidth: 420
    property bool clickable: false

    signal clicked()
    signal scrolled(real notches)

    implicitWidth: visible ? row.implicitWidth + padding * 2 : 0
    implicitHeight: row.implicitHeight

    Row {
        id: row
        anchors.centerIn: parent
        spacing: item.icon !== "" && item.label !== "" ? item.spacing : 0

        Text {
            visible: item.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: item.icon
            color: item.iconColor
            renderType: Theme.textRendering
            font.family: Theme.font
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: item.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, item.maxLabelWidth)
            text: item.label
            color: item.labelColor
            renderType: Theme.textRendering
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            elide: Text.ElideRight
        }
    }

    scale: hover.hovered && clickable ? 1.08 : 1
    Behavior on scale {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: item.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (item.clickable) item.clicked()
        onWheel: wheel => item.scrolled(wheel.angleDelta.y / 120)
    }
}
