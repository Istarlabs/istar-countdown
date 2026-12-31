// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import net.kurokyuu.istarcountdown

FormCard.FormCardDialog {
    id: dialog

    required property CountdownModel countdowns

    // -1 while a new countdown is being entered.
    property int row: -1
    property date dateTime

    // Until the user closes it is UntilClosed of effect.h.
    readonly property var durations: [10, 30, 60, 300, 0]

    function setEffect(effect, seconds) {
        effectField.currentIndex = effect;
        durationField.currentIndex = Math.max(0, durations.indexOf(seconds));
    }

    // Only in place of another suggestion: what the user wrote stays.
    function suggestMessage(effect) {
        const greetings = countdowns.effectGreetings;

        if (messageField.text === "" || greetings.includes(messageField.text)) {
            messageField.text = greetings[effect];
        }
    }

    function openNew() {
        row = -1;
        nameField.text = "";
        dateTime = new Date();
        occurrenceField.currentIndex = 0;
        setEffect(0, 30);
        messageField.text = countdowns.effectGreetings[0];
        open();
    }

    function openEdit(index, name, dateTime, occurrence, message, effect, effectSeconds) {
        row = index;
        nameField.text = name;
        dialog.dateTime = dateTime;
        occurrenceField.currentIndex = occurrence;
        setEffect(effect, effectSeconds);
        messageField.text = message;
        open();
    }

    // A deleted countdown that comes back above the one being edited moves it down.
    Connections {
        target: dialog.countdowns

        function onRowsInserted(parent, first, last) {
            if (first <= dialog.row) {
                dialog.row += last - first + 1;
            }
        }
    }

    title: row < 0 ? i18n("Add Countdown") : i18n("Edit Countdown")
    standardButtons: QQC2.Dialog.Save | QQC2.Dialog.Cancel

    // Otherwise the keys still go to the list behind it. Not on a phone, where the keyboard would cover the dialog.
    onOpened: {
        if (!Kirigami.Settings.isMobile) {
            nameField.forceActiveFocus();
        }
    }

    onAccepted: {
        timeField.commit();

        const values = [nameField.text, dateTime, occurrenceField.currentIndex, messageField.text, effectField.currentIndex, durations[durationField.currentIndex]];

        if (row < 0) {
            countdowns.add(...values);
        } else {
            countdowns.update(row, ...values);
        }
    }

    Component.onCompleted: standardButton(QQC2.Dialog.Save).enabled = Qt.binding(() => nameField.text.length > 0 && timeField.valid)

    FormCard.FormTextFieldDelegate {
        id: nameField

        label: i18n("Countdown name")
    }

    FormCard.FormDelegateSeparator {}

    DateField {
        text: i18n("Date")
        value: dialog.dateTime
        onEdited: day => dialog.dateTime = day
    }

    FormCard.FormDelegateSeparator {}

    TimeField {
        id: timeField

        label: i18n("Time")
        value: dialog.dateTime
        onEdited: time => dialog.dateTime = time
    }

    FormCard.FormDelegateSeparator {}

    FormCard.FormComboBoxDelegate {
        id: occurrenceField

        text: i18n("Occurrence")
        model: dialog.countdowns.occurrenceLabels
    }

    FormCard.FormDelegateSeparator {}

    FormCard.FormComboBoxDelegate {
        id: effectField

        text: i18n("Effect when it is over")
        model: dialog.countdowns.effectLabels
        onActivated: index => dialog.suggestMessage(index)

        trailing: QQC2.Button {
            text: i18n("Preview")
            icon.name: "media-playback-start"
            enabled: effectField.currentIndex > 0
            onClicked: preview.play(effectField.currentIndex, effectField.currentText, messageField.text)
        }
    }

    FormCard.FormDelegateSeparator {
        visible: durationField.visible
    }

    FormCard.FormComboBoxDelegate {
        id: durationField

        visible: effectField.currentIndex > 0
        text: i18n("Show the effect for")
        // In the order of `durations`.
        model: [i18n("10 seconds"), i18n("30 seconds"), i18n("1 minute"), i18n("5 minutes"), i18n("Until I close it")]
    }

    FormCard.FormDelegateSeparator {}

    FormCard.FormTextFieldDelegate {
        id: messageField

        label: i18n("Message when it is over")
    }

    EffectPreview {
        id: preview
    }
}
