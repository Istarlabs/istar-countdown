// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import org.kde.kirigami as Kirigami
import net.kurokyuu.istarcountdown

// Says that nobody will be told about the end of the countdown that is running.
Kirigami.InlineMessage {
    required property CountdownTimer countdownTimer

    visible: countdownTimer.running && !Phone.notificationsAllowed
    type: Kirigami.MessageType.Warning
    text: i18n("Notifications are off, so nothing will tell you when the countdown is over.")
    actions: Kirigami.Action {
        text: i18n("Allow")
        onTriggered: Phone.openNotificationSettings()
    }
}
