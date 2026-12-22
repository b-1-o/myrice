import qs.components
import QtQuick

Item {
    id: root

    default property alias content: contentContainer.data

    property bool open: false
    readonly property bool hovered: hover.hovered

    // Legacy properties retained for compatibility.
    property real tiltStrength: 0
    property real parallaxX: 0
    property real parallaxY: 0
    property int fadeDuration: 140
    property int popDuration: 0
    property int tiltDuration: 0
    property int popEasing: Easing.OutCubic
    property real closedScale: 1.0
    property real closeSpeed: 1.0
    property int closeEasing: Easing.InCubic
    property bool cacheContent: false
    property bool prewarm: false

    opacity: open ? 1 : (prewarm ? 0.004 : 0)
    visible: opacity > 0.001

    Behavior on opacity {
        NumberAnimation {
            duration: root.fadeDuration
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hover
        enabled: root.open
    }

    Item {
        id: contentContainer
        anchors.fill: parent
    }
}
