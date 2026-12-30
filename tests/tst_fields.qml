// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

import QtQuick
import QtTest
import "../src/qml"

TestCase {
    id: test

    property date moment

    name: "Fields"

    DateField {
        id: dateField

        text: "Date"
        value: test.moment
        onEdited: day => test.moment = day
    }

    TimeField {
        id: timeField

        label: "Time"
        value: test.moment
        onEdited: time => test.moment = time
    }

    function init() {
        moment = new Date(2026, 11, 30, 15, 30);
    }

    // Set one after the other, the 30th runs over into March before the 10th arrives.
    function test_pickInAShorterMonth() {
        dateField.pick(new Date(2027, 1, 10));
        compare(moment, new Date(2027, 1, 10, 15, 30));
    }

    function test_yearIsShownInFull() {
        dateField.pick(new Date(2027, 1, 10));
        verify(dateField.description.includes("2027"), dateField.description);
    }

    function typed() {
        return findChild(timeField, "typed");
    }

    function test_midnight() {
        typed().text = "00:00";
        verify(timeField.valid);
        timeField.commit();
        compare(moment, new Date(2026, 11, 30, 0, 0));
    }

    function test_noTime() {
        typed().text = "25:00";
        verify(!timeField.valid);
        timeField.commit();
        compare(moment, new Date(2026, 11, 30, 15, 30));
        compare(typed().text, "15:30");
    }
}
