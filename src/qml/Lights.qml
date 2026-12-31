// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "lights.js" as Light

/// Single lights in one colour, the building block of the effects. It has no background and no size of its own: `dots` comes
/// from lights.js, in the coordinates of the parent.
Shape {
    id: root

    property string dots
    property string tint: "warm"
    property real bulb: Light.Bulb
    // Off, a light can still be seen, so that the figure keeps its shape while it blinks.
    property bool lit: true

    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color light: Light.Tints[tint][dark ? 0 : 1]

    // Stays sharp at every scale without multisampling.
    preferredRendererType: Shape.CurveRenderer

    component Layer: ShapePath {
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap

        PathSvg {
            path: root.dots
        }
    }

    Layer {
        strokeWidth: root.bulb * 2.7
        strokeColor: Qt.alpha(root.light, !root.lit ? 0 : root.dark ? 0.1 : 0.07)
    }

    Layer {
        strokeWidth: root.bulb * 1.7
        strokeColor: Qt.alpha(root.light, !root.lit ? 0 : root.dark ? 0.22 : 0.14)
    }

    Layer {
        strokeWidth: root.bulb
        strokeColor: Qt.alpha(root.light, root.lit ? 1 : 0.3)
    }

    Layer {
        strokeWidth: root.bulb * 0.4
        strokeColor: Qt.alpha("white", root.lit && root.dark ? 0.75 : 0)
    }
}
