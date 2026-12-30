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

    function openNew() {
        row = -1;
        nameField.text = "";
        dateTime = new Date();
        occurrenceField.currentIndex = 0;
        messageField.text = i18n("Let's go!");
        open();
    }

    function openEdit(index, name, dateTime, occurrence, message) {
        row = index;
        nameField.text = name;
        dialog.dateTime = dateTime;
        occurrenceField.currentIndex = occurrence;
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

        if (row < 0) {
            countdowns.add(nameField.text, dateTime, occurrenceField.currentIndex, messageField.text);
        } else {
            countdowns.update(row, nameField.text, dateTime, occurrenceField.currentIndex, messageField.text);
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

    FormCard.FormTextFieldDelegate {
        id: messageField

        label: i18n("Message when it is over")
    }
}
