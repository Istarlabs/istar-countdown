// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as Addons
import org.kde.kirigamiaddons.formcard as FormCard
import net.kurokyuu.istarcountdown

Kirigami.ScrollablePage {
    id: page

    required property CountdownModel countdowns
    required property CountdownTimer countdownTimer

    signal timerStarted
    signal deleteRequested(int row, string name)

    // What is typed there would be lost with the page.
    readonly property bool editing: dialog.visible

    title: i18n("Countdowns")

    // The locale's short date with a four-digit year (a birthday as "02.11.91" says nothing), then its
    // time. Not Qt.formatDateTime(date, Locale.ShortFormat): a number there is read as a Qt::DateFormat,
    // and ShortFormat is 1, which is Qt::ISODate - "1991-11-02T00:00:00".
    function dateText(dateTime) {
        const locale = Qt.locale();
        let dateFormat = locale.dateFormat(Locale.ShortFormat);

        if (dateFormat.indexOf("yyyy") < 0) {
            dateFormat = dateFormat.replace("yy", "yyyy");
        }

        return Qt.formatDateTime(dateTime, dateFormat + " " + locale.timeFormat(Locale.ShortFormat));
    }

    actions: [
        Kirigami.Action {
            text: i18n("Add Countdown")
            icon.name: "list-add"
            shortcut: "Ctrl+N"
            onTriggered: dialog.openNew()
        }
    ]

    // Only names the key in the tooltip, in the user's language; the row itself takes it.
    Shortcut {
        id: deleteKey

        enabled: false
        sequence: "Del"
    }

    // On a phone, for one row. Kept, unlike a ConvergentContextMenu, which is built and destroyed each time: with a screen
    // reader on, Qt 6.11 then reads what is already gone and crashes.
    Addons.BottomDrawer {
        id: rowMenu

        property int row
        property string name
        property date dateTime
        property int occurrence
        property string message
        property int effect
        property int effectSeconds

        ColumnLayout {
            spacing: 0

            FormCard.FormButtonDelegate {
                text: i18n("Start")
                icon.name: "chronometer-start"
                trailingLogo.visible: false
                onClicked: {
                    rowMenu.close();
                    page.start(rowMenu.dateTime, rowMenu.occurrence, rowMenu.message, rowMenu.effect, rowMenu.effectSeconds);
                }
            }

            FormCard.FormButtonDelegate {
                text: i18n("Edit")
                icon.name: "document-edit"
                trailingLogo.visible: false
                onClicked: {
                    rowMenu.close();
                    dialog.openEdit(rowMenu.row, rowMenu.name, rowMenu.dateTime, rowMenu.occurrence, rowMenu.message, rowMenu.effect, rowMenu.effectSeconds);
                }
            }

            FormCard.FormButtonDelegate {
                text: i18n("Delete")
                icon.name: "edit-delete"
                trailingLogo.visible: false
                onClicked: {
                    rowMenu.close();
                    page.deleteRequested(rowMenu.row, rowMenu.name);
                }
            }
        }
    }

    function start(dateTime, occurrence, message, effect, effectSeconds) {
        countdownTimer.startCountdown(dateTime, occurrence, message, effect, effectSeconds);
        timerStarted();
    }

    ListView {
        id: list

        model: page.countdowns

        delegate: Kirigami.SwipeListItem {
            id: item

            required property int index
            required property string name
            required property date dateTime
            required property int occurrence
            required property string occurrenceText
            required property string iconName
            required property string message
            required property int effect
            required property int effectSeconds
            readonly property string details: i18nc("date and time, then how often it repeats", "%1 · %2",
                                                    page.dateText(dateTime), occurrenceText)

            function start() {
                page.start(dateTime, occurrence, message, effect, effectSeconds);
            }

            function openMenu() {
                rowMenu.row = index;
                rowMenu.name = name;
                rowMenu.dateTime = dateTime;
                rowMenu.occurrence = occurrence;
                rowMenu.message = message;
                rowMenu.effect = effect;
                rowMenu.effectSeconds = effectSeconds;
                rowMenu.open();
            }

            Accessible.name: [name, details].join(", ")
            onClicked: start()
            onPressAndHold: {
                if (Kirigami.Settings.isMobile) {
                    openMenu();
                }
            }
            Keys.onDeletePressed: page.deleteRequested(index, name)

            contentItem: RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Kirigami.IconTitleSubtitle {
                    Layout.fillWidth: true
                    icon.name: item.iconName
                    title: item.name
                    subtitle: item.details
                }

                QQC2.ToolButton {
                    Layout.minimumWidth: 48
                    Layout.minimumHeight: 48
                    visible: Kirigami.Settings.isMobile
                    text: i18nc("%1 is the name of a countdown", "More actions for %1", item.name)
                    display: QQC2.AbstractButton.IconOnly
                    icon.name: "overflow-menu"
                    onClicked: item.openMenu()
                }
            }

            // On a phone they are in the menu: the handle they would hide behind lies where Android reads Back.
            alwaysVisibleActions: true
            actions: Kirigami.Settings.isMobile ? [] : [startAction, editAction, deleteAction]

            Kirigami.Action {
                id: startAction

                text: i18n("Start")
                icon.name: "chronometer-start"
                onTriggered: item.start()
            }

            Kirigami.Action {
                id: editAction

                text: i18n("Edit")
                icon.name: "document-edit"
                onTriggered: dialog.openEdit(item.index, item.name, item.dateTime, item.occurrence, item.message, item.effect, item.effectSeconds)
            }

            Kirigami.Action {
                id: deleteAction

                text: i18n("Delete")
                tooltip: i18nc("%1 is a key", "Delete (%1)", deleteKey.nativeText)
                icon.name: "edit-delete"
                onTriggered: page.deleteRequested(item.index, item.name)
            }
        }

        Kirigami.PlaceholderMessage {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.gridUnit * 4
            visible: list.count === 0
            icon.name: "view-calendar"
            text: i18n("No countdowns yet")
            helpfulAction: page.actions[0]
        }
    }

    CountdownDialog {
        id: dialog

        countdowns: page.countdowns
    }
}
