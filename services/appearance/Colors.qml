pragma Singleton

import QtQuick
import Quickshell
import "../.."

Singleton {
    id: root

    readonly property int fade: ComponentMaterial3Anim.presets.crossfade.duration
    readonly property var curve: ComponentMaterial3Anim.presets.crossfade.curve
    readonly property var names: ["background", "backgroundContent", "surface", "surfaceContent", "surfaceVariant", "surfaceVariantContent", "surfaceTint", "surfaceDim", "surfaceBright", "surfaceContainerLowest", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "primary", "primaryContent", "primaryContainer", "primaryContainerContent", "primaryFixed", "primaryFixedDim", "primaryFixedContent", "primaryFixedVariantContent", "secondary", "secondaryContent", "secondaryContainer", "secondaryContainerContent", "secondaryFixed", "secondaryFixedDim", "secondaryFixedContent", "secondaryFixedVariantContent", "tertiary", "tertiaryContent", "tertiaryContainer", "tertiaryContainerContent", "tertiaryFixed", "tertiaryFixedDim", "tertiaryFixedContent", "tertiaryFixedVariantContent", "error", "errorContent", "errorContainer", "errorContainerContent", "outline", "outlineVariant", "inverseSurface", "inverseOnSurface", "inversePrimary", "shadow", "scrim"]

    // Colors are applied instantly on the first load; only later palette
    // changes fade. This keeps the theme from fading in from black at startup.
    property bool loaded: false

    component Fade: Behavior {
        id: behavior
        enabled: behavior.targetProperty.object?.loaded ?? false
        ColorAnimation {
            duration: behavior.targetProperty.object?.fade ?? 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: behavior.targetProperty.object?.curve ?? []
        }
    }

    // QML reads names starting with "on" as signal handlers, so matugen's onPrimary is primaryContent here.
    property color background: "transparent"
    Fade on background {}
    property color backgroundContent: "transparent"
    Fade on backgroundContent {}

    property color surface: "transparent"
    Fade on surface {}
    property color surfaceContent: "transparent"
    Fade on surfaceContent {}
    property color surfaceVariant: "transparent"
    Fade on surfaceVariant {}
    property color surfaceVariantContent: "transparent"
    Fade on surfaceVariantContent {}
    property color surfaceTint: "transparent"
    Fade on surfaceTint {}
    property color surfaceDim: "transparent"
    Fade on surfaceDim {}
    property color surfaceBright: "transparent"
    Fade on surfaceBright {}

    property color surfaceContainerLowest: "transparent"
    Fade on surfaceContainerLowest {}
    property color surfaceContainerLow: "transparent"
    Fade on surfaceContainerLow {}
    property color surfaceContainer: "transparent"
    Fade on surfaceContainer {}
    property color surfaceContainerHigh: "transparent"
    Fade on surfaceContainerHigh {}
    property color surfaceContainerHighest: "transparent"
    Fade on surfaceContainerHighest {}

    property color primary: "transparent"
    Fade on primary {}
    property color primaryContent: "transparent"
    Fade on primaryContent {}
    property color primaryContainer: "transparent"
    Fade on primaryContainer {}
    property color primaryContainerContent: "transparent"
    Fade on primaryContainerContent {}
    property color primaryFixed: "transparent"
    Fade on primaryFixed {}
    property color primaryFixedDim: "transparent"
    Fade on primaryFixedDim {}
    property color primaryFixedContent: "transparent"
    Fade on primaryFixedContent {}
    property color primaryFixedVariantContent: "transparent"
    Fade on primaryFixedVariantContent {}

    property color secondary: "transparent"
    Fade on secondary {}
    property color secondaryContent: "transparent"
    Fade on secondaryContent {}
    property color secondaryContainer: "transparent"
    Fade on secondaryContainer {}
    property color secondaryContainerContent: "transparent"
    Fade on secondaryContainerContent {}
    property color secondaryFixed: "transparent"
    Fade on secondaryFixed {}
    property color secondaryFixedDim: "transparent"
    Fade on secondaryFixedDim {}
    property color secondaryFixedContent: "transparent"
    Fade on secondaryFixedContent {}
    property color secondaryFixedVariantContent: "transparent"
    Fade on secondaryFixedVariantContent {}

    property color tertiary: "transparent"
    Fade on tertiary {}
    property color tertiaryContent: "transparent"
    Fade on tertiaryContent {}
    property color tertiaryContainer: "transparent"
    Fade on tertiaryContainer {}
    property color tertiaryContainerContent: "transparent"
    Fade on tertiaryContainerContent {}
    property color tertiaryFixed: "transparent"
    Fade on tertiaryFixed {}
    property color tertiaryFixedDim: "transparent"
    Fade on tertiaryFixedDim {}
    property color tertiaryFixedContent: "transparent"
    Fade on tertiaryFixedContent {}
    property color tertiaryFixedVariantContent: "transparent"
    Fade on tertiaryFixedVariantContent {}

    property color error: "transparent"
    Fade on error {}
    property color errorContent: "transparent"
    Fade on errorContent {}
    property color errorContainer: "transparent"
    Fade on errorContainer {}
    property color errorContainerContent: "transparent"
    Fade on errorContainerContent {}

    property color outline: "transparent"
    Fade on outline {}
    property color outlineVariant: "transparent"
    Fade on outlineVariant {}
    property color inverseSurface: "transparent"
    Fade on inverseSurface {}
    property color inverseOnSurface: "transparent"
    Fade on inverseOnSurface {}
    property color inversePrimary: "transparent"
    Fade on inversePrimary {}
    property color shadow: "transparent"
    Fade on shadow {}
    property color scrim: "transparent"
    Fade on scrim {}

    function sourceKey(name) {
        return name.endsWith("Content") ? "on" + name[0].toUpperCase() + name.slice(1, -7) : name;
    }

    function apply(raw) {
        if (!raw || typeof raw !== "object" || Object.keys(raw).length === 0)
            return;
        for (const k of names) {
            const value = raw[k] ?? raw[sourceKey(k)];
            if (typeof value === "string" && value !== "")
                root[k] = value;
        }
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
