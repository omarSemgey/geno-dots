import QtQuick 6.10
import ".."

Flickable {
    id: root

    readonly property var cfg: Config

    property bool showScrollBar: false
    property color scrollBarColor: Qt.rgba(1, 1, 1, cfg.stateOpacity.accentBorder)
    property color scrollBarActiveColor: Qt.rgba(1, 1, 1, cfg.stateOpacity.scrimStrong)

    maximumFlickVelocity: 3000
    flickDeceleration: 1500
    boundsBehavior: Flickable.DragAndOvershootBounds
    boundsMovement: Flickable.FollowBoundsBehavior

    rebound: Transition {
        NumberAnimation {
            properties: "x,y"
            duration: ComponentMaterial3Anim.duration.medium
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.curve.emphasizedDecel
        }
    }

    Rectangle {
        id: scrollBar

        anchors.right: parent.right
        anchors.rightMargin: cfg.ui.popup.flickableRightMargin

        y: root.visibleArea.yPosition * root.height
        width: cfg.ui.popup.scrollBarWidth
        height: root.visibleArea.heightRatio * root.height
        radius: cfg.ui.popup.scrollBarRadius

        visible: root.showScrollBar && root.contentHeight > root.height

        color: scrollBarMouseArea.containsMouse || scrollBarMouseArea.pressed ? root.scrollBarActiveColor : root.scrollBarColor

        opacity: root.moving || scrollBarMouseArea.containsMouse || fadeTimer.running ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.duration.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.curve.standard
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.duration.quick
            }
        }

        MouseArea {
            id: scrollBarMouseArea
            anchors.fill: parent
            anchors.margins: cfg.ui.popup.scrollbarHitInset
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
        interval: ComponentMaterial3Anim.duration.xxl
        running: root.moving
        onTriggered: {}
    }

    onMovingChanged: {
        if (moving) {
            fadeTimer.restart();
        }
    }
}
