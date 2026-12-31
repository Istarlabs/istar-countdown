// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import "lights.js" as Light

/// New Year: rockets that explode, a battery that throws sparks and two stick figures with sparklers. What the properties
/// start with is the still picture; the animations take over from there.
Item {
    id: root

    property string message
    property bool still

    // A phone held upright: larger writing, and the sky goes further up.
    readonly property bool tall: height > width * 1.6
    readonly property real unit: Math.min(width / 560, height / 420)
    // Higher up where there is room to spare, as on a phone.
    readonly property real ground: height - Math.max(16, height * 0.05) - Math.min(height * 0.06, (height - 420 * unit) / 2)
    readonly property real reach: Math.min(178, width * 0.33 / Math.max(unit, 0.01))

    // Counts the 150 ms steps the running lights and the sparklers move in.
    property int step: 0

    Timer {
        interval: 150
        repeat: true
        running: !root.still
        onTriggered: ++root.step
    }

    NeonText {
        id: writing

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * (root.tall ? 0.08 : 0.02)
        width: implicitWidth
        height: implicitHeight
        text: root.message
        wantedSize: root.tall ? 54 : 52 * root.unit
        maximumWidth: root.width * 0.84

        SequentialAnimation on opacity {
            running: !root.still

            PropertyAction {
                value: 0
            }
            PauseAnimation {
                duration: 1500
            }
            NumberAnimation {
                to: 1
                duration: 700
            }
        }
    }

    // Two of them in turn, so that there is an explosion every 1.5 seconds, never two at once.
    component Rocket: Item {
        id: rocket

        required property int number
        property real targetX: root.width * (number === 0 ? 0.27 : 0.74)
        property real targetY: root.height * (root.tall ? 0.3 : 0.36)
        property var tints: number === 0 ? ["pink", "gold"] : ["blue", "violet"]
        property real spread: 1
        property real fading: 1
        property real flight: 0
        property bool flying: false

        readonly property real startX: root.width / 2 + 78 * root.unit * (number === 0 ? -1 : 1)
        readonly property real startY: root.ground - 26 * root.unit

        function aim() {
            const colors = [["pink", "gold"], ["blue", "violet"], ["green", "warm"], ["red", "gold"], ["violet", "pink"]];

            targetX = root.width * (number === 0 ? 0.24 + Math.random() * 0.16 : 0.6 + Math.random() * 0.16);
            targetY = root.height * (root.tall ? 0.24 + Math.random() * 0.2 : 0.34 + Math.random() * 0.08);
            tints = colors[Math.floor(Math.random() * colors.length)];
        }

        Item {
            x: rocket.startX + (rocket.targetX - rocket.startX) * rocket.flight
            y: rocket.startY + (rocket.targetY - rocket.startY) * rocket.flight
            rotation: Math.atan2(rocket.targetX - rocket.startX, rocket.startY - rocket.targetY) * 180 / Math.PI
            scale: root.unit
            visible: rocket.flying

            RocketFigure {
                sparks: rocket.flight > 0
            }
        }

        Item {
            x: rocket.targetX
            y: rocket.targetY
            scale: root.unit * rocket.spread
            opacity: rocket.fading

            Burst {
                tints: rocket.tints
            }
        }

        SequentialAnimation {
            running: !root.still

            PropertyAction {
                target: rocket
                property: "fading"
                value: 0
            }
            PauseAnimation {
                duration: 500 + rocket.number * 1500
            }
            SequentialAnimation {
                loops: Animation.Infinite

                ScriptAction {
                    script: rocket.aim()
                }
                PropertyAction {
                    target: rocket
                    property: "flying"
                    value: true
                }
                NumberAnimation {
                    target: rocket
                    property: "flight"
                    from: 0
                    to: 1
                    duration: 1000
                    easing.type: Easing.OutQuad
                }
                PropertyAction {
                    target: rocket
                    property: "flying"
                    value: false
                }
                PropertyAction {
                    target: rocket
                    property: "fading"
                    value: 1
                }
                NumberAnimation {
                    target: rocket
                    property: "spread"
                    from: 0.1
                    to: 1
                    duration: 700
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: rocket
                    property: "fading"
                    to: 0
                    duration: 900
                    easing.type: Easing.InQuad
                }
                PauseAnimation {
                    duration: 400
                }
            }
        }
    }

    component RocketFigure: Item {
        property bool sparks: true

        Lights {
            dots: Light.outline(Light.lines([-11, -22], [-11, 22], [11, 22], [11, -22]))
        }

        Lights {
            tint: "red"
            dots: Light.outline([...Light.lines([-11, -22], [0, -48], [11, -22]), ...Light.lines([-11, 4], [-22, 26]), ...Light.lines([11, 4], [22, 26])])
        }

        Lights {
            tint: "gold"
            visible: parent.sparks
            bulb: Light.Bulb * 0.8
            dots: Light.dots([[0, 34], [1, 45], [-2, 56], [3, 67], [-3, 78]])
        }
    }

    component Burst: Item {
        property var tints: ["pink", "gold"]
        readonly property int radius: root.tall ? 120 : 69

        // Rows of lights from the middle outwards; the outer ones already sink a little.
        function rays(count, from, to, turn) {
            const points = [];

            for (let i = 0; i < count; ++i) {
                const angle = i / count * 2 * Math.PI + turn;

                for (let distance = radius * from; distance <= radius * to; distance += Light.Bulb * 2) {
                    points.push([distance * Math.cos(angle), distance * Math.sin(angle) + distance * distance / radius * 0.07]);
                }
            }

            return Light.dots(points);
        }

        Lights {
            tint: parent.tints[0]
            dots: parent.rays(16, 0.42, 1, 0)
        }

        Lights {
            tint: parent.tints[1]
            dots: parent.rays(8, 0.22, 0.5, 0.2)
        }

        Lights {
            tint: parent.tints[0]
            bulb: Light.Bulb * 1.6
            dots: "M0 0h.01"
        }
    }

    component StickFigure: Item {
        id: figure

        // -1 holds the sparkler to the left, 1 to the right.
        required property int side
        required property string hat
        readonly property var tip: [62 * side, -132]

        // Every second ray of the sparkler, as places of lights.
        function rays(first) {
            const points = [];

            for (let i = first; i < 12; i += 2) {
                const angle = i / 12 * 2 * Math.PI + 0.13;

                for (const distance of first === 0 ? [21] : [12, 30]) {
                    points.push([tip[0] + distance * Math.cos(angle), tip[1] + distance * Math.sin(angle)]);
                }
            }

            return Light.dots(points);
        }

        Lights {
            dots: Light.outline([...Light.lines([-17, 0], [0, -44], [17, 0]), ...Light.lines([0, -44], [0, -82], [0, -92]), ...Light.lines([0, -82], [24 * figure.side, -74], [48 * figure.side, -100]), ...Light.lines([0, -82], [-18 * figure.side, -64], [-27 * figure.side, -44]), ...Light.oval(0, -110, 18, 18)])
        }

        Lights {
            tint: figure.hat
            dots: Light.outline([Light.curve([-19, -120], [0, -166], [19, -120])])
        }

        Lights {
            tint: figure.hat
            bulb: Light.Bulb * 1.5
            dots: "M0 -152h.01"
        }

        Lights {
            tint: "brown"
            dots: Light.outline(Light.lines([48 * figure.side, -100], figure.tip))
        }

        Lights {
            tint: "gold"
            bulb: Light.Bulb * 2.1
            dots: Light.dots([figure.tip])
        }

        Repeater {
            model: 2

            Lights {
                required property int index

                tint: "gold"
                bulb: Light.Bulb * 0.75
                dots: figure.rays(index)
                // Softly, in turn; one of the two figures starts with the other half.
                opacity: root.still || (Math.floor(root.step / 3) + index + (figure.side > 0 ? 1 : 0)) % 2 === 0 ? 1 : 0.35

                Behavior on opacity {
                    NumberAnimation {
                        duration: 300
                    }
                }
            }
        }

        SequentialAnimation on rotation {
            running: !root.still
            loops: Animation.Infinite

            NumberAnimation {
                to: 2 * figure.side
                duration: 1100
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                to: -2 * figure.side
                duration: 1100
                easing.type: Easing.InOutSine
            }
        }
    }

    component Battery: Item {
        id: battery

        // The places of the sparks on six arcs. Every third light is off and the gap runs outwards.
        readonly property var arcs: [[-58, 48], [-36, 72], [-14, 84], [12, 86], [34, 70], [58, 50]].map(([lean, up], i) => {
            const start = -30 + i * 12;

            return Light.along(Light.curve([start, -72], [start + lean * 0.35, -72 - up * 1.1], [start + lean, -72 - up * 0.82]), Light.Bulb * 2.1);
        })

        function sparks(phase) {
            return Light.dots(Light.joined(arcs.map(arc => arc.filter((_, i) => i % 3 === phase))));
        }

        Lights {
            tint: "red"
            dots: Light.outline([...Light.closed([-52, 0], [52, 0], [52, -44], [-52, -44]), ...Light.joined([-36, -12, 12].map(x => Light.lines([x, -44], [x, -62], [x + 24, -62], [x + 24, -44])))])
        }

        Lights {
            tint: "gold"
            dots: Light.outline(Light.lines([-36, -22], [36, -22]))
        }

        Item {
            // The sparks grow out of the tubes when the battery catches fire.
            transform: Scale {
                id: power

                origin.y: -62

                NumberAnimation on yScale {
                    running: !root.still
                    from: 0.1
                    to: 1
                    duration: 900
                    easing.type: Easing.OutQuad
                }
            }

            Repeater {
                model: 3

                Lights {
                    required property int index

                    tint: "gold"
                    bulb: Light.Bulb * 0.8
                    dots: battery.sparks(index)
                    opacity: root.still || root.step % 3 !== index ? 1 : 0.2
                }
            }
        }
    }

    Repeater {
        model: 2

        Rocket {
            required property int index

            number: index
        }
    }

    Item {
        x: root.width / 2
        y: root.height * (root.tall ? 0.53 : 0.43)
        scale: root.unit
        rotation: 5
        visible: root.still

        RocketFigure {}
    }

    Item {
        x: root.width / 2
        y: root.ground
        scale: root.unit

        Battery {}

        StickFigure {
            x: -root.reach
            side: -1
            hat: "blue"
        }

        StickFigure {
            x: root.reach
            side: 1
            hat: "green"
        }
    }
}
