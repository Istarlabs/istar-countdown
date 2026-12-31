// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick

/// Neon writing along the top of a circle around this item's position. Qt has no text on a path, so every letter is put in
/// its place and turned. A text too long for the arc stands straight above the circle, inside the parent.
Item {
    id: root

    property string text
    property real radius
    property real wantedSize: 48
    // How much of the circle the text may take, in radians.
    property real maximumAngle: 2.2
    property real maximumWidth: Infinity
    // How many letters are to be seen, from the left.
    property int shown: letters.length

    // A letter with its accents, an emoji with what is joined to it. QML's Array.from() would cut an emoji in half.
    // ponytail: flags and joined scripts such as Arabic come apart; Intl.Segmenter once QML has it.
    readonly property var letters: text.match(/(?:[\uD800-\uDBFF][\uDC00-\uDFFF]|[^])(?:[\uFE0F\u0300-\u036F]|\uD83C[\uDFFB-\uDFFF]|\u200D(?:[\uD800-\uDBFF][\uDC00-\uDFFF]|[^]))*/g) ?? []
    readonly property real fittingSize: Math.min(wantedSize, maximumAngle * radius * metrics.font.pixelSize / Math.max(1, metrics.advanceWidth(text)))
    readonly property bool bent: fittingSize >= straight.smallestSize
    readonly property real factor: fittingSize / metrics.font.pixelSize

    FontMetrics {
        id: metrics

        font.bold: true
        font.pixelSize: 100
    }

    Repeater {
        model: root.bent ? root.letters.length : 0

        Item {
            id: letter

            required property int index

            // From the text before it, so that kerning counts.
            readonly property real before: metrics.advanceWidth(root.letters.slice(0, index).join(""))
            readonly property real after: metrics.advanceWidth(root.letters.slice(0, index + 1).join(""))
            readonly property real whole: metrics.advanceWidth(root.text)

            rotation: ((before + after) / 2 - whole / 2) * root.factor / root.radius * 180 / Math.PI
            opacity: index < root.shown ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }

            NeonText {
                x: -width / 2
                // The letters stand on the circle.
                y: -root.radius - metrics.ascent * root.factor
                text: root.letters[letter.index]
                wantedSize: root.fittingSize
            }
        }
    }

    NeonText {
        id: straight

        x: -width / 2
        y: Math.max(-root.y, -root.radius - height)
        width: implicitWidth
        height: implicitHeight
        visible: !root.bent
        opacity: root.shown > 0 ? 1 : 0
        text: root.bent ? "" : root.text
        wantedSize: root.wantedSize
        maximumWidth: root.maximumWidth
    }
}
