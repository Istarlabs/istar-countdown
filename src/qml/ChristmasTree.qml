// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import "lights.js" as Light

/// Christmas: a tree whose baubles light up in two groups in turn, with the message in an arc above it.
Item {
    id: root

    property string message
    property bool still

    readonly property real unit: Math.min(width / 380, height / 472)
    // Higher up where there is room to spare, as on a phone.
    readonly property real ground: height - Math.max(14, height * 0.05) - Math.min(height * 0.14, (height - 472 * unit) / 2)

    readonly property var half: [Light.curve([0, -302], [-14, -244], [-56, -206]), Light.curve([-56, -206], [-38, -192], [-28, -196]), Light.curve([-28, -196], [-42, -146], [-88, -118]), Light.curve([-88, -118], [-62, -102], [-46, -108]), Light.curve([-46, -108], [-68, -58], [-124, -30]), Light.curve([-124, -30], [-66, -14], [-18, -22]), [[-18, -22], [-18, 0]]]
    // From the top down, the order in which they light up.
    readonly property var baubles: [[-9, -232, "red"], [16, -208, "gold"], [2, -166, "pink"], [-32, -138, "blue"], [38, -134, "red"], [-20, -92, "violet"], [28, -88, "blue"], [4, -50, "red"], [-62, -46, "gold"], [64, -46, "pink"]]

    // 0 is dark, 1 the star and the outline, then one bauble after the other; from then on the groups take turns.
    property int beat: still ? baubles.length + 2 : 0

    function isLit(bauble) {
        return beat < baubles.length + 2 ? bauble < beat - 1 : (bauble + beat) % 2 === 0;
    }

    Timer {
        // One change takes 1.2 seconds: anything that flashes more than three times a second can cause seizures.
        interval: root.beat === 0 ? 500 : root.beat < root.baubles.length + 1 ? 130 : 1200
        repeat: true
        running: !root.still
        onTriggered: ++root.beat
    }

    component Switched: Item {
        id: switched

        property bool on
        property string dots
        property string tint
        property real bulb: Light.Bulb

        Lights {
            dots: switched.dots
            tint: switched.tint
            bulb: switched.bulb
            lit: false
        }

        Lights {
            dots: switched.dots
            tint: switched.tint
            bulb: switched.bulb
            opacity: switched.on ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 500
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    ArcText {
        x: root.width / 2
        y: root.ground - 172 * root.unit
        text: root.message
        radius: 206 * root.unit
        wantedSize: 46 * root.unit
        // The tops of the letters are 252 units from the middle and have to stay inside.
        maximumAngle: Math.min(2.2, 2 * Math.asin(Math.min(1, root.width / 2 / root.unit / 252)))
        maximumWidth: root.width * 0.9
        shown: root.still ? letters.length : Math.max(0, count)

        property int count: 0

        NumberAnimation on count {
            running: !root.still
            from: -18
            to: Math.max(60, root.message.length)
            // 80 ms a letter, after 1.5 seconds.
            duration: (18 + to) * 80
        }
    }

    Item {
        x: root.width / 2
        y: root.ground
        scale: root.unit

        Switched {
            on: root.beat > 0
            tint: "green"
            dots: Light.outline([...root.half, ...Light.mirror(root.half), [[-18, 0], [18, 0]]])
        }

        Switched {
            on: root.beat > 0
            tint: "gold"
            dots: Light.outline(Light.star(0, -326, 25, 10.5), Light.Bulb * 1.6)
        }

        Repeater {
            model: root.baubles.length

            Switched {
                required property int index
                readonly property var bauble: root.baubles[index]

                on: root.isLit(index)
                tint: bauble[2]
                bulb: Light.Bulb * 2.7
                dots: Light.dots([bauble])
            }
        }
    }
}
