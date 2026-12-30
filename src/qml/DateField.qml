// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.dateandtime as DateTime
import org.kde.kirigamiaddons.formcard as FormCard

// A day in a form card, picked in a calendar. Not a FormDateTimeDelegate: that one shows the year with two digits or
// not at all, and it sets year, month and day one after the other, so 10 February picked while the field is on a 30th
// becomes 10 March. Like TimeField it does not change `value` itself, it hands the new one to `edited`.
FormCard.FormButtonDelegate {
    id: root

    property date value
    // Android's picker is one object for the whole app, so its answer is only ours after we asked.
    property bool asked: false

    signal edited(date day)

    // The picked day, at the time of day `value` has.
    function pick(day) {
        const date = new Date(root.value);
        date.setFullYear(day.getFullYear(), day.getMonth(), day.getDate());
        root.edited(date);
    }

    description: value.toLocaleDateString(Qt.locale(), Locale.LongFormat)
    icon.name: "view-calendar"
    trailingLogo.visible: false

    onClicked: {
        if (Qt.platform.os === "android") {
            asked = true;
            DateTime.AndroidIntegration.showDatePicker(value.getTime(), false, ""); // qmllint disable unresolved-type missing-property
        } else {
            const popup = calendar.createObject(root, {
                value: root.value
            }) as DateTime.DatePopup;
            popup.open();
        }
    }

    // The type exists on Android only; qmllint looks at the desktop's module.
    Connections {
        target: root.asked ? DateTime.AndroidIntegration : null // qmllint disable unresolved-type missing-property

        function onDatePickerFinished(accepted, date) {
            root.asked = false;

            if (accepted) {
                root.pick(date);
            }
        }
    }

    // Built for each use: the calendar keeps the day that was clicked, also after Cancel.
    Component {
        id: calendar

        DateTime.DatePopup {
            parent: QQC2.Overlay.overlay
            anchors.centerIn: parent
            z: Kirigami.OverlayZStacking.z
            width: Math.min(Kirigami.Units.gridUnit * 20, parent.width - Kirigami.Units.gridUnit * 2)
            height: Math.min(Kirigami.Units.gridUnit * 20, parent.height - Kirigami.Units.gridUnit * 2)
            modal: true
            onAccepted: root.pick(value)
            onClosed: destroy()
        }
    }
}
