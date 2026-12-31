import QtQuick 6.10
import ".."

Flickable {
    id: root

    readonly property var cfg: Config

    property bool showScrollBar: false
    property color scrollBarColor: Qt.rgba(ServiceColors.surfaceContent.r, ServiceColors.surfaceContent.g, ServiceColors.surfaceContent.b, Appearance.stateOpacity.accentBorder)
    property color scrollBarActiveColor: Qt.rgba(ServiceColors.surfaceContent.r, ServiceColors.surfaceContent.g, ServiceColors.surfaceContent.b, Appearance.stateOpacity.scrimStrong)

    maximumFlickVelocity: 3000
    flickDeceleration: 1500
    boundsBehavior: Flickable.DragAndOvershootBounds
    boundsMovement: Flickable.FollowBoundsBehavior

    rebound: Transition {
        NumberAnimation {
            properties: "x,y"
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.curve
        }
    }

    Rectangle {
        id: scrollBar

        anchors.right: parent.right
        anchors.rightMargin: Appearance.ui.popup.flickableRightMargin

        y: root.visibleArea.yPosition * root.height
        width: Appearance.ui.popup.scrollBarWidth
        height: root.visibleArea.heightRatio * root.height
        radius: Appearance.ui.popup.scrollBarRadius

        visible: root.showScrollBar && root.contentHeight > root.height

        color: scrollBarMouseArea.containsMouse || scrollBarMouseArea.pressed ? root.scrollBarActiveColor : root.scrollBarColor

        opacity: root.moving || scrollBarMouseArea.containsMouse || fadeTimer.running ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.quick.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.micro.duration
                easing.type: ComponentMaterial3Anim.presets.micro.easing
            }
        }

        MouseArea {
            id: scrollBarMouseArea
            anchors.fill: parent
            anchors.margins: Appearance.ui.popup.scrollbarHitInset
            hoverEnabled: true

            drag.target: scrollBar
            drag.axis: Drag.YAxis
            drag.minimumY: 0
            drag.maximumY: root.height - scrollBar.height

            onPositionChanged: {
                if (pressed) {
                    root.contentY = scrollBar.y / root.height * root.contentHeight;
                }
            }
        }
    }

    Timer {
        id: fadeTimer
        interval: Config.timing.flickableFadeHold
        running: root.moving
        onTriggered: {}
    }

    onMovingChanged: {
        if (moving) {
            fadeTimer.restart();
        }
    }
}
