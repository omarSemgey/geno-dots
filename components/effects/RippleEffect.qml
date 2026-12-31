import QtQuick
import "../.."

Item {
    id: root

    readonly property var cfg: Config

    property color rippleColor: Qt.rgba(ServiceColors.surfaceContent.r, ServiceColors.surfaceContent.g, ServiceColors.surfaceContent.b, Appearance.stateOpacity.border)
    property int rippleDuration: ComponentMaterial3Anim.feature.ripple
    property bool centered: false

    clip: true

    signal triggered(real x, real y)

    function trigger(mouseX, mouseY) {
        const ripple = rippleComponent.createObject(root, {
            "startX": centered ? width / 2 : mouseX,
            "startY": centered ? height / 2 : mouseY
        });
        ripple.start();
    }

    function triggerCentered() {
        trigger(width / 2, height / 2);
    }

    Component {
        id: rippleComponent

        Item {
            id: ripple
            anchors.fill: parent

            property real startX: 0
            property real startY: 0
            property real maxRadius: Math.sqrt(parent.width * parent.width + parent.height * parent.height)

            Rectangle {
                id: circle
                x: ripple.startX - radius
                y: ripple.startY - radius
                width: radius * 2
                height: radius * 2
                radius: 0
                color: root.rippleColor
                opacity: 0

                SequentialAnimation {
                    id: animation

                    ParallelAnimation {
                        NumberAnimation {
                            target: circle
                            property: "radius"
                            from: 0
                            to: ripple.maxRadius
                            duration: root.rippleDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ComponentMaterial3Anim.presets.quick.curve
                        }

                        SequentialAnimation {
                            NumberAnimation {
                                target: circle
                                property: "opacity"
                                from: 0
                                to: Appearance.stateOpacity.pressed + 0.04
                                duration: root.rippleDuration * 0.3
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ComponentMaterial3Anim.presets.quick.curve
                            }
                            NumberAnimation {
                                target: circle
                                property: "opacity"
                                to: 0
                                duration: root.rippleDuration * 0.7
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ComponentMaterial3Anim.presets.quick.curve
                            }
                        }
                    }

                    ScriptAction {
                        script: ripple.destroy()
                    }
                }
            }

            function start() {
                animation.start();
            }
        }
    }
}
