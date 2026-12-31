// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Dialogs // FormColorDelegate needs it; on Android only a module named in our own QML is packed into the APK
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import net.kurokyuu.istarcountdown

Kirigami.ScrollablePage {
    id: page

    required property CountdownTimer countdownTimer

    // It takes the place of everything else on the page, until it has faded out.
    readonly property bool effectVisible: effectScene.opacity > 0

    title: i18n("Timer")

    actions: [
        Kirigami.Action {
            text: i18n("Stop")
            icon.name: "chronometer-pause"
            visible: page.countdownTimer.running
            onTriggered: page.countdownTimer.stop()
        },
        Kirigami.Action {
            text: i18n("End Effect")
            icon.name: "window-close"
            shortcut: "Esc"
            enabled: page.countdownTimer.shownEffect > 0
            visible: enabled
            onTriggered: page.countdownTimer.endEffect()
        }
    ]

    // Today at the chosen hour and minute; a time that has already passed today means tomorrow.
    function countDownUntil(time) {
        const now = new Date();
        const target = new Date(now.getFullYear(), now.getMonth(), now.getDate(), time.getHours(), time.getMinutes());

        if (target <= now) {
            target.setDate(target.getDate() + 1);
        }

        page.countdownTimer.startAt(target);
    }

    ColumnLayout {
        spacing: Kirigami.Units.gridUnit

        EffectScene {
            id: effectScene

            Layout.fillWidth: true
            Layout.preferredHeight: page.flickable.height - page.topPadding - page.bottomPadding
            visible: opacity > 0
            opacity: page.countdownTimer.shownEffect > 0 ? 1 : 0
            message: page.countdownTimer.finishedText

            // The scene stays while it fades out.
            Binding on effect {
                when: page.countdownTimer.shownEffect > 0
                value: page.countdownTimer.shownEffect
                restoreMode: Binding.RestoreNone
            }

            onOpacityChanged: {
                if (opacity === 0) {
                    effect = 0;
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: effectScene.still ? 0 : 1000
                }
            }
        }

        GradientText {
            Layout.fillWidth: true
            visible: !page.effectVisible
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            text: page.countdownTimer.text
            startColor: page.countdownTimer.startColor
            endColor: page.countdownTimer.endColor
            font.pixelSize: Kirigami.Units.gridUnit * 4
            font.bold: true
        }

        NotificationHint {
            Layout.fillWidth: true
            countdownTimer: page.countdownTimer
        }

        // A quick countdown without saving one first.
        FormCard.FormCard {
            Layout.fillWidth: true
            visible: !page.effectVisible

            TimeField {
                id: untilField

                label: i18n("Count down until")
                value: new Date()
                onEdited: time => value = time
            }

            FormCard.FormDelegateSeparator {}

            FormCard.FormButtonDelegate {
                text: i18n("Start")
                icon.name: "chronometer-start"
                trailingLogo.visible: false
                onClicked: page.countDownUntil(untilField.value)
            }
        }

        FormCard.FormCard {
            Layout.fillWidth: true
            visible: !page.effectVisible

            FormCard.FormTextFieldDelegate {
                label: i18n("Message when it is over")
                text: page.countdownTimer.finishedText
                onTextChanged: page.countdownTimer.finishedText = text
            }

            FormCard.FormDelegateSeparator {}

            FormCard.FormColorDelegate {
                text: i18n("Gradient start")
                color: page.countdownTimer.startColor
                onColorChanged: page.countdownTimer.startColor = color
            }

            FormCard.FormDelegateSeparator {}

            FormCard.FormColorDelegate {
                text: i18n("Gradient end")
                color: page.countdownTimer.endColor
                onColorChanged: page.countdownTimer.endColor = color
            }
        }
    }
}
