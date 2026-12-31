// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import "lights.js" as Light

/// Birthday: two small presents and a large one that hop twice and then open, with balloons and confetti. What the
/// properties start with is the still picture, with everything open; the animations begin with closed presents.
Item {
    id: root

    property string message
    property bool still

    // A phone held upright: larger writing, and the sky goes further up.
    readonly property bool tall: height > width * 1.6
    readonly property real unit: Math.min(width / 590, height / 410)
    // Higher up where there is room to spare, as on a phone.
    readonly property real ground: height - Math.max(16, height * 0.06) - Math.min(height * 0.1, (height - 410 * unit) / 2)
    // Where the balloons float, above the ground.
    readonly property int sky: tall ? -390 : -300

    // When the large present opens.
    readonly property int opening: 2800

    NeonText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * (root.tall ? 0.12 : 0.015)
        width: implicitWidth
        height: implicitHeight
        text: root.message
        wantedSize: root.tall ? 54 : 46 * root.unit
        maximumWidth: root.width * 0.84

        SequentialAnimation on opacity {
            running: !root.still

            PropertyAction {
                value: 0
            }
            PauseAnimation {
                duration: root.opening
            }
            NumberAnimation {
                to: 1
                duration: 700
            }
        }
    }

    component Present: Item {
        id: present

        required property int boxWidth
        required property int boxHeight
        required property string paper
        required property string ribbon
        // Where the lid floats once it is off: to the side, up, and turned.
        required property var away
        // The first hop, how high it goes, and the moment the lid flies off.
        required property int start
        required property int leap
        required property int opens

        property real lift: 0
        property real squash: 1
        property real open: 1

        readonly property real half: boxWidth / 2
        readonly property real lidHeight: boxHeight * 0.24
        readonly property real bow: boxWidth < 110 ? 0.8 : 1.1

        transform: [
            Scale {
                xScale: 1 / Math.sqrt(present.squash)
                yScale: present.squash
            },
            Translate {
                y: -present.lift
            }
        ]

        Lights {
            tint: present.paper
            dots: Light.outline(Light.lines([-present.half, -present.boxHeight], [-present.half, 0], [present.half, 0], [present.half, -present.boxHeight]))
        }

        Lights {
            tint: present.ribbon
            dots: Light.outline(Light.lines([0, 0], [0, -present.boxHeight]))
        }

        Item {
            id: lid

            readonly property real over: present.half + 7
            readonly property real edge: -present.lidHeight
            property real sway: 0

            x: present.away[0] * present.open
            y: -present.boxHeight - present.away[1] * present.open
            rotation: (present.away[2] + sway) * present.open

            Lights {
                tint: present.paper
                dots: Light.outline(Light.closed([-lid.over, 0], [lid.over, 0], [lid.over, lid.edge], [-lid.over, lid.edge]))
            }

            Lights {
                tint: present.ribbon
                dots: {
                    const loop = side => [Light.curve([0, lid.edge], [34 * present.bow * side, lid.edge - 42 * present.bow], [36 * present.bow * side, lid.edge - 10 * present.bow]), Light.curve([36 * present.bow * side, lid.edge - 10 * present.bow], [26 * present.bow * side, lid.edge + 2], [0, lid.edge])];

                    return Light.outline([...Light.lines([0, 0], [0, lid.edge]), ...loop(-1), ...loop(1)]);
                }
            }

            SequentialAnimation on sway {
                running: !root.still
                loops: Animation.Infinite

                NumberAnimation {
                    to: 4
                    duration: 1300
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: -4
                    duration: 1300
                    easing.type: Easing.InOutSine
                }
            }
        }

        SequentialAnimation {
            running: !root.still

            PropertyAction {
                target: present
                property: "open"
                value: 0
            }
            PauseAnimation {
                duration: present.start
            }
            Hop {
                who: present
                leap: present.leap * 0.7
                lean: -5
            }
            Hop {
                who: present
                leap: present.leap
                lean: 6
            }
            PauseAnimation {
                duration: present.opens - present.start - 2 * 860
            }
            NumberAnimation {
                target: present
                property: "open"
                to: 1
                duration: 600
                easing.type: Easing.OutBack
            }
        }
    }

    component Hop: SequentialAnimation {
        id: hop

        required property Item who
        required property real leap
        required property real lean

        NumberAnimation {
            target: hop.who
            property: "squash"
            to: 0.86
            duration: 130
            easing.type: Easing.OutQuad
        }
        ParallelAnimation {
            NumberAnimation {
                target: hop.who
                property: "squash"
                to: 1
                duration: 120
            }
            NumberAnimation {
                target: hop.who
                property: "lift"
                to: hop.leap
                duration: 240
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: hop.who
                property: "rotation"
                to: hop.lean
                duration: 240
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: hop.who
                property: "lift"
                to: 0
                duration: 240
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: hop.who
                property: "rotation"
                to: 0
                duration: 240
            }
        }
        NumberAnimation {
            target: hop.who
            property: "squash"
            to: 0.9
            duration: 90
        }
        NumberAnimation {
            target: hop.who
            property: "squash"
            to: 1
            duration: 160
            easing.type: Easing.OutBack
        }
    }

    component Balloon: Item {
        id: balloon

        required property int radius
        required property string tint
        required property int startY
        property int place
        property real bob: 0

        y: place + bob

        Lights {
            tint: balloon.tint
            dots: Light.outline(Light.oval(0, 0, balloon.radius, balloon.radius * 1.18))
        }

        Lights {
            dots: Light.outline([Light.curve([0, balloon.radius * 1.2], [balloon.radius * 0.6, balloon.radius * 1.9], [-balloon.radius * 0.1, balloon.radius * 2.7])], Light.Bulb * 2.2)
        }

        SequentialAnimation {
            running: !root.still

            PropertyAction {
                target: balloon
                property: "opacity"
                value: 0
            }
            PauseAnimation {
                duration: root.opening
            }
            ParallelAnimation {
                NumberAnimation {
                    target: balloon
                    property: "opacity"
                    to: 1
                    duration: 400
                }
                NumberAnimation {
                    target: balloon
                    property: "bob"
                    from: balloon.startY - balloon.place
                    to: 0
                    duration: 1600 + balloon.radius * 20
                    easing.type: Easing.OutCubic
                }
            }
            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: balloon
                    property: "bob"
                    to: -9
                    duration: 1500 + balloon.radius * 10
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: balloon
                    property: "bob"
                    to: 0
                    duration: 1500 + balloon.radius * 10
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    // One colour of confetti: thrown out of the large present, it spreads, sinks a little and fades, again and again.
    component Confetti: Item {
        id: confetti

        required property int number
        readonly property string tint: ["red", "gold", "blue", "green", "violet", "pink"][number]
        property real thrown: 1

        readonly property string pieces: {
            const points = [];

            for (let i = 0; i < 9; ++i) {
                // Spread over the width and up to the balloons, evenly but without rows (the R2 sequence).
                const across = ((i * 6 + number) * 0.7549) % 1;
                const up = ((i * 6 + number) * 0.5698) % 1;

                points.push([(across - 0.5) * 480, (root.sky + 125) * up]);
            }

            return Light.dots(points);
        }

        y: -125 + 30 * Math.max(0, thrown - 1)
        opacity: thrown <= 1 ? thrown : 2 - thrown
        scale: Math.min(1, thrown)

        Lights {
            tint: confetti.tint
            bulb: Light.Bulb * 0.85
            dots: confetti.pieces
        }

        SequentialAnimation {
            running: !root.still

            PropertyAction {
                target: confetti
                property: "thrown"
                value: 0
            }
            PauseAnimation {
                duration: root.opening + confetti.number * 330
            }
            SequentialAnimation {
                loops: Animation.Infinite

                NumberAnimation {
                    target: confetti
                    property: "thrown"
                    from: 0
                    to: 1
                    duration: 700
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: confetti
                    property: "thrown"
                    to: 2
                    duration: 1300
                }
            }
        }
    }

    Item {
        x: root.width / 2
        y: root.ground
        scale: root.unit

        Repeater {
            model: 6

            Confetti {
                required property int index

                number: index
            }
        }

        Balloon {
            x: -104
            place: root.sky + 62
            startY: -130
            radius: 24
            tint: "blue"
        }

        Balloon {
            x: -34
            place: root.sky + 34
            startY: -130
            radius: 28
            tint: "gold"
        }

        Balloon {
            x: -218
            place: root.sky + 92
            startY: -90
            radius: 21
            tint: "violet"
        }

        Balloon {
            x: 214
            place: root.sky + 74
            startY: -90
            radius: 22
            tint: "red"
        }

        Present {
            x: -178
            boxWidth: 96
            boxHeight: 76
            paper: "blue"
            ribbon: "gold"
            away: [-32, 34, -26]
            start: 400
            leap: 42
            opens: root.opening - 400
        }

        Present {
            x: 178
            boxWidth: 96
            boxHeight: 76
            paper: "green"
            ribbon: "gold"
            away: [32, 34, 26]
            start: 650
            leap: 36
            opens: root.opening - 250
        }

        Present {
            boxWidth: 144
            boxHeight: 114
            paper: "pink"
            ribbon: "warm"
            away: [52, 44, 24]
            start: 900
            leap: 48
            opens: root.opening
        }
    }
}
