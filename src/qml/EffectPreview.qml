// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

/// Plays an effect until it is closed, for the dialog in which one is chosen.
Kirigami.Dialog {
    id: root

    function play(effect, name, message) {
        title = name;
        scene.message = message;
        scene.effect = effect;
        open();
    }

    preferredWidth: Kirigami.Units.gridUnit * 34
    padding: 0
    standardButtons: QQC2.Dialog.Close

    onClosed: scene.effect = 0

    // A Loader has no implicit size of its own to set. Not higher than there is room, or the dialog scrolls.
    Item {
        implicitWidth: root.preferredWidth
        implicitHeight: Math.min(Kirigami.Units.gridUnit * 23, root.maximumHeight - (root.header?.height ?? 0) - (root.footer?.height ?? 0))

        EffectScene {
            id: scene

            anchors.fill: parent
        }
    }
}
