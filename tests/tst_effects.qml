// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtTest
import "../src/qml"
import "../src/qml/lights.js" as Light

TestCase {
    id: test

    name: "Effects"
    when: windowShown
    width: 640
    height: 480
    visible: true

    EffectScene {
        id: scene

        anchors.fill: parent
        message: "Happy New Year!"
    }

    EffectPreview {
        id: preview
    }

    ArcText {
        id: arc

        radius: 200
    }

    NeonText {
        id: neon

        maximumWidth: 300
    }

    function init() {
        failOnWarning(/.*/);
    }

    function cleanup() {
        scene.effect = 0;
        scene.still = false;
    }

    function test_plays_data() {
        return ["fireworks", "fireworks still", "tree", "tree still", "presents", "presents still"].map((tag, i) => ({
                    tag: tag,
                    effect: Math.floor(i / 2) + 1,
                    still: i % 2 === 1
                }));
    }

    function test_plays(data) {
        scene.still = data.still;
        scene.effect = data.effect;
        tryCompare(scene, "status", Loader.Ready);
        compare(scene.item["message"], scene.message);
        // Long enough for every timer and animation to have started.
        wait(700);
    }

    function test_preview() {
        preview.play(2, "Christmas tree", "Merry Christmas");
        tryVerify(() => preview.opened);
        compare(preview.title, "Christmas tree");
        preview.close();
        tryVerify(() => !preview.visible);
    }

    function test_unknownEffectIsNone() {
        scene.effect = 99;
        compare(scene.item, null);
    }

    function test_lightsSitOnTheCorners() {
        const places = Light.places(Light.closed([0, 0], [100, 0], [100, 50], [0, 50]), 10);

        compare(places.length, 30);

        for (const corner of [[0, 0], [100, 0], [100, 50], [0, 50]]) {
            verify(places.some(([x, y]) => Math.abs(x - corner[0]) < 0.01 && Math.abs(y - corner[1]) < 0.01), String(corner));
        }
    }

    function test_longMessages() {
        neon.text = "Hi";
        verify(neon.outlined);
        compare(neon.size, neon.wantedSize);
        neon.text = "A message that is a little longer";
        verify(!neon.outlined || neon.implicitWidth <= 300);
        neon.text = "word ".repeat(40);
        verify(!neon.outlined);
        verify(neon.implicitHeight > 30);

        arc.text = "Merry Christmas";
        verify(arc.bent);
        arc.text = "word ".repeat(40);
        verify(!arc.bent);
    }

    // Emoji have no outline to draw, and are more than one character of a string.
    function test_emoji() {
        neon.text = "2027 \u{1F389}";
        verify(!neon.outlined);
        verify(neon.oneLine);
        arc.text = "a\u{1F389}b\u2764\uFE0F";
        compare(arc.letters.length, 4);
        compare(arc.letters[1], "\u{1F389}");
        compare(arc.letters[3], "\u2764\uFE0F");
    }
}
