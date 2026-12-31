// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import org.kde.config as KConfig
import org.kde.kirigami as Kirigami
import net.kurokyuu.istarcountdown

Kirigami.ApplicationWindow {
    id: root

    property string currentPage: ""

    title: i18n("Istar Countdown")
    width: Kirigami.Units.gridUnit * 48
    height: Kirigami.Units.gridUnit * 32
    minimumWidth: Kirigami.Units.gridUnit * 22
    minimumHeight: Kirigami.Units.gridUnit * 20

    KConfig.WindowStateSaver {
        configGroupName: "MainWindow"
    }

    // They live here, not in the pages, so that the timer keeps ticking while another page is shown.
    CountdownModel {
        id: allCountdowns
    }

    CountdownTimer {
        id: mainTimer
        // main.cpp finds it by this name for the tray icon.
        objectName: "mainTimer"
    }

    // The working day's own countdown, so counting down to its end leaves a running event countdown alone.
    CountdownTimer {
        id: workTimer
        // main.cpp finds it by this name for the tray icon.
        objectName: "workTimer"
        settingsGroup: "WorkTimer"
    }

    WorkTime {
        id: mainWorkTime

        // Kept here, not on the page, so it holds while another page is shown.
        property bool resumeAfterPause: false

        // The countdown holds during a pause and goes on to the end the pause has moved.
        onPausedChanged: {
            if (paused) {
                resumeAfterPause = workTimer.running;
                workTimer.stop();
            } else if (resumeAfterPause) {
                resumeAfterPause = false;
                workTimer.startAt(endTarget(), startTarget());
            }
        }

        // A changed start, pause or target moves a countdown that is already running.
        onEndChanged: {
            if (workTimer.running) {
                workTimer.startAt(endTarget(), startTarget());
            }
        }
    }

    function showCountdowns() {
        currentPage = "countdowns";
        pageStack.clear();
        const page = pageStack.push(Qt.resolvedUrl("CountdownsPage.qml"), {
            countdowns: allCountdowns,
            countdownTimer: mainTimer
        });
        page.timerStarted.connect(showTimer);
        page.deleteRequested.connect(deleteCountdown);
    }

    // Here, not on the page: Undo still works when another page is shown by then.
    function deleteCountdown(row, name) {
        const removal = allCountdowns.remove(row);

        showPassiveNotification(i18n("Countdown \"%1\" deleted", name), 8000, i18n("Undo"), () => allCountdowns.restore(removal));
    }

    function showTimer() {
        currentPage = "timer";
        pageStack.clear();
        pageStack.push(Qt.resolvedUrl("TimerPage.qml"), {
            countdownTimer: mainTimer
        });
    }

    function showWorkTime() {
        currentPage = "worktime";
        pageStack.clear();
        pageStack.push(Qt.resolvedUrl("WorkTimePage.qml"), {
            workTime: mainWorkTime,
            countdownTimer: workTimer
        });
    }

    // For the notification at the end of a countdown, called from main.cpp. A countdown that is being edited stays open.
    function openTimer() {
        if (currentPage !== "timer" && !(pageStack.currentItem as CountdownsPage)?.editing) {
            showTimer();
        }
    }

    function openWorkTime() {
        if (currentPage !== "worktime" && !(pageStack.currentItem as CountdownsPage)?.editing) {
            showWorkTime();
        }
    }

    // A page of the stack like the others, not a dialog layer: a layer covers the drawer.
    function showAbout() {
        currentPage = "about";
        pageStack.clear();
        pageStack.push(Qt.resolvedUrl("AboutAppPage.qml"));
    }

    // Menus, dialogs and layers close themselves, but nothing happens on the page at the bottom of the stack. As keys,
    // not as a Shortcut: Kirigami 6.32 has one of its own for Back that is always on, and with two neither is activated.
    // The open drawer leaves the focus on the page, so it is closed here too; left to Qt, the app ends.
    readonly property bool handlesBack: Kirigami.Settings.isMobile && pageStack.layers.depth === 1 && pageStack.currentIndex === 0

    pageStack.Keys.onShortcutOverride: event => event.accepted = handlesBack && event.key === Qt.Key_Back
    pageStack.Keys.onBackPressed: event => {
        if (!handlesBack) {
            event.accepted = false;
        } else if (globalDrawer.drawerOpen) {
            globalDrawer.close();
        } else if (currentPage === "countdowns") {
            Phone.leave();
        } else {
            showCountdowns();
        }
    }

    globalDrawer: Kirigami.GlobalDrawer {
        isMenu: false
        actions: [
            Kirigami.Action {
                text: i18n("Countdowns")
                icon.name: "view-calendar"
                checked: root.currentPage === "countdowns"
                onTriggered: root.showCountdowns()
            },
            Kirigami.Action {
                text: i18n("Timer")
                icon.name: "chronometer"
                checked: root.currentPage === "timer"
                onTriggered: root.showTimer()
            },
            Kirigami.Action {
                text: i18n("Working Time")
                icon.name: "appointment-new"
                checked: root.currentPage === "worktime"
                onTriggered: root.showWorkTime()
            },
            Kirigami.Action {
                text: i18n("About Istar Countdown")
                icon.name: "help-about"
                checked: root.currentPage === "about"
                onTriggered: root.showAbout()
            }
        ]
    }

    pageStack.columnView.columnResizeMode: Kirigami.ColumnView.SingleColumn

    Component.onCompleted: {
        // Android ends an app in the background whenever it needs the memory.
        if (Kirigami.Settings.isMobile) {
            Phone.announceEnd(mainTimer, 1);
            Phone.announceEnd(workTimer, 2);
            workTimer.resume();

            if (mainTimer.resume()) {
                showTimer();
                return;
            }
        }

        showCountdowns();
    }
}
