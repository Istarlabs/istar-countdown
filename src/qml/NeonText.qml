// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "lights.js" as Light

/// A line of neon writing, only the outline of its letters. It is as large as `wantedSize`, or smaller to fit `maximumWidth`.
/// A text too long for that is wrapped and has filled letters, and so has one with emoji, which have no outline.
Item {
    id: root

    property string text
    property real wantedSize: 48
    property real maximumWidth: Infinity
    // Below this the outlines run into each other.
    readonly property int smallestSize: 20

    readonly property real fittingSize: Math.min(wantedSize, metrics.advanceWidth > 0 ? maximumWidth * metrics.font.pixelSize / metrics.advanceWidth : wantedSize)
    readonly property int size: Math.max(smallestSize, Math.floor(fittingSize))
    readonly property bool oneLine: fittingSize >= smallestSize
    readonly property bool outlined: oneLine && !/[\uD800-\uDFFF\u2600-\u27BF\u2B50\u2B55\uFE0F]/.test(text)
    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color light: Light.Tints.warm[dark ? 0 : 1]

    implicitWidth: oneLine ? metrics.advanceWidth * size / metrics.font.pixelSize : maximumWidth
    implicitHeight: oneLine ? size * 1.4 : filled.implicitHeight

    TextMetrics {
        id: metrics

        font.bold: true
        font.pixelSize: 100
        text: root.text
    }

    FontMetrics {
        id: fontMetrics

        font: metrics.font
    }

    component Outline: ShapePath {
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin

        PathText {
            // It puts the top of the letters there, not that of the line: an "e" would hang as high as an "h".
            y: (fontMetrics.ascent + metrics.tightBoundingRect.y) * root.size / metrics.font.pixelSize
            text: root.outlined ? root.text : ""
            font.bold: true
            font.pixelSize: root.size
        }
    }

    Shape {
        visible: root.outlined
        preferredRendererType: Shape.CurveRenderer

        // Twice as wide, because the letters cover its inner half.
        Outline {
            strokeWidth: Math.max(1.1, root.size * 0.042) * 2
            strokeColor: root.light
        }

        // Fonts such as Android's Roboto put a letter together from parts that overlap. This hides the lines inside it.
        Outline {
            strokeWidth: -1
            fillColor: Kirigami.Theme.backgroundColor
            fillRule: ShapePath.WindingFill
        }

        Outline {
            strokeWidth: root.size * 0.21
            strokeColor: Qt.alpha(root.light, root.dark ? 0.1 : 0)
        }

        Outline {
            strokeWidth: root.size * 0.12
            strokeColor: Qt.alpha(root.light, root.dark ? 0.2 : 0)
        }
    }

    Text {
        id: filled

        anchors.fill: parent
        visible: !root.outlined
        text: root.text
        color: root.light
        font.bold: true
        font.pixelSize: root.size
        horizontalAlignment: Text.AlignHCenter
        wrapMode: root.oneLine ? Text.NoWrap : Text.Wrap
        elide: root.oneLine ? Text.ElideNone : Text.ElideRight
        maximumLineCount: 4
    }
}
