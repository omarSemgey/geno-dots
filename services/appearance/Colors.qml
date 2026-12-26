pragma Singleton

import QtQuick
import Quickshell
import "../.."

Singleton {
    id: root

    readonly property int fade: ComponentMaterial3Anim.duration.colorFade
    readonly property var curve: ComponentMaterial3Anim.curve.colorFade
    readonly property var names: ["background", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "primary", "surfaceVariantContent", "outlineVariant", "error", "errorContainer", "secondary", "tertiary", "shadow", "surface", "surfaceVariant", "surfaceDim", "outline", "surfaceContainerLow", "primaryContent", "surfaceContent"]

    // Colors are applied instantly on the first load; only later palette
    // changes fade. This keeps the theme from fading in from black at startup.
    property bool loaded: false

    property color background: "transparent"
    property color surfaceContainer: "transparent"
    property color surfaceContainerHigh: "transparent"
    property color surfaceContainerHighest: "transparent"
    property color primary: "transparent"
    property color surfaceVariantContent: "transparent"
    property color outlineVariant: "transparent"
    property color error: "transparent"
    property color errorContainer: "transparent"
    property color secondary: "transparent"
    property color tertiary: "transparent"
    property color shadow: "transparent"
    property color surface: "transparent"
    property color surfaceVariant: "transparent"
    property color surfaceDim: "transparent"
    property color outline: "transparent"
    property color surfaceContainerLow: "transparent"
    property color primaryContent: "transparent"
    property color surfaceContent: "transparent"

    Behavior on background {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceContainer {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceContainerHigh {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceContainerHighest {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on primary {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceVariantContent {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on outlineVariant {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on error {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on errorContainer {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on secondary {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on tertiary {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on shadow {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surface {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceVariant {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceDim {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on outline {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceContainerLow {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on primaryContent {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }
    Behavior on surfaceContent {
        enabled: root.loaded
        ColorAnimation {
            duration: root.fade
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.curve
        }
    }

    function apply(raw) {
        if (!raw || typeof raw !== "object" || Object.keys(raw).length === 0)
            return;
        for (const k of names)
            if (typeof raw[k] === "string" && raw[k] !== "")
                root[k] = raw[k];
        root.loaded = true;
    }

    Connections {
        target: Config
        function onColorsChanged() {
            root.apply(Config.colors);
        }
    }

    Component.onCompleted: root.apply(Config.colors)
}
