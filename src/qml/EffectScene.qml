// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import org.kde.kirigami as Kirigami

/// Plays one of the effects from the start, with its message, for as long as `effect` is not 0. Drawn in the Penpot file "Effects".
Loader {
    id: root

    // An Effect of effect.h.
    property int effect
    property string message
    // The desktop's animations are switched off: a still picture instead.
    property bool still: Kirigami.Units.longDuration <= 1

    // In the tray or in the background nothing is drawn; coming back starts the effect again.
    readonly property bool onScreen: Window.window !== null && Window.window.visible && Application.state >= Qt.ApplicationInactive

    // By name and not as Components: those would load QtQuick.Shapes with every page that has a scene, also when no effect
    // is ever played. In the order of the enum, without None.
    readonly property string file: onScreen ? ["Fireworks.qml", "ChristmasTree.qml", "Presents.qml"][effect - 1] ?? "" : ""

    // The message is what there is to read; the figures are decoration.
    Accessible.role: Accessible.StaticText
    Accessible.name: message

    clip: true

    onFileChanged: {
        if (file === "") {
            source = "";
        } else {
            // Initial values, because the animations start with the scene.
            setSource(file, {
                message: Qt.binding(() => root.message),
                still: Qt.binding(() => root.still)
            });
        }
    }
}
