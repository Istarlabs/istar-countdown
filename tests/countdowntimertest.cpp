// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#include "countdowntimer.h"

#include <KConfigGroup>
#include <KSharedConfig>

#include <QStandardPaths>
#include <QTest>

using namespace IstarCountdown;
using namespace Qt::StringLiterals;

class CountdownTimerTest : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    // Starting a countdown writes to the settings file, which must not be the user's.
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
    }

    void format_data()
    {
        QTest::addColumn<qint64>("seconds");
        QTest::addColumn<QString>("expected");

        QTest::newRow("zero") << qint64{0} << u"00:00:00"_s;
        QTest::newRow("negative reads as zero") << qint64{-5} << u"00:00:00"_s;
        QTest::newRow("clock only") << qint64{(3 * 3600) + (25 * 60) + 9} << u"03:25:09"_s;
        QTest::newRow("just under a day") << qint64{86399} << u"23:59:59"_s;
        QTest::newRow("one day") << qint64{86400 + 61} << u"1 day 00:01:01"_s;
        QTest::newRow("several days") << qint64{(3 * 86400) + 3661} << u"3 days 01:01:01"_s;
    }

    void format()
    {
        QFETCH(qint64, seconds);
        QFETCH(QString, expected);

        QCOMPARE(formatRemaining(seconds), expected);
    }

    void progressStartsFullAndStopsAtZero()
    {
        CountdownTimer timer;

        QCOMPARE(timer.progress(), 0.0);

        timer.startAt(QDateTime::currentDateTime().addSecs(100));
        QVERIFY(timer.progress() > 0.99);

        // A day that began before the timer was started: halfway through it.
        const QDateTime now = QDateTime::currentDateTime();

        timer.startAt(now.addSecs(100), now.addSecs(-100));
        QVERIFY(qAbs(timer.progress() - 0.5) < 0.01);

        timer.startAt(QDateTime::currentDateTime().addSecs(-1));
        QCOMPARE(timer.progress(), 0.0);
        QVERIFY(!timer.running());
    }

    void resumesWhatWasRunning()
    {
        const QDateTime now = QDateTime::currentDateTime();

        CountdownTimer().startAt(now.addSecs(100), now.addSecs(-100));

        CountdownTimer next;
        QVERIFY(next.resume());
        QVERIFY(next.running());
        QCOMPARE(next.target(), now.addSecs(100));
        QVERIFY(qAbs(next.progress() - 0.5) < 0.01);

        next.stop();
        QVERIFY(!CountdownTimer().resume());
    }

    void resumesWithTheMessageWhenItIsOver()
    {
        CountdownTimer timer;

        timer.setFinishedText(u"Over"_s);
        timer.startAt(QDateTime::currentDateTime().addMSecs(100));
        // Without an event loop `timer` does not notice, like a program that has been ended.
        QTest::qSleep(1200);

        CountdownTimer next;
        QVERIFY(next.resume());
        QTRY_COMPARE_WITH_TIMEOUT(next.text(), u"Over"_s, 3000);
        QVERIFY(!next.running());
        QVERIFY(!CountdownTimer().resume());
    }

    void showsTheEffectForItsTime()
    {
        const int fireworks = static_cast<int>(Effect::Fireworks);
        CountdownTimer timer;

        timer.startCountdown(QDateTime::currentDateTime().addMSecs(200), 0, u"Over"_s, fireworks, 3);
        QCOMPARE(timer.shownEffect(), 0);
        QTRY_COMPARE_WITH_TIMEOUT(timer.shownEffect(), fireworks, 3000);
        QVERIFY(timer.target().msecsTo(QDateTime::currentDateTime()) < 3000);
        QTRY_COMPARE_WITH_TIMEOUT(timer.shownEffect(), 0, 4000);
        // Counted from the end of the countdown, not from when it was noticed.
        QVERIFY(qAbs(timer.target().msecsTo(QDateTime::currentDateTime()) - 3000) < 300);
        QCOMPARE(timer.text(), u"Over"_s);
    }

    void anEffectCanBeEnded()
    {
        const int tree = static_cast<int>(Effect::ChristmasTree);
        CountdownTimer timer;

        timer.startCountdown(QDateTime::currentDateTime().addMSecs(200), 0, u"Over"_s, tree, UntilClosed);
        QTRY_COMPARE_WITH_TIMEOUT(timer.shownEffect(), tree, 3000);
        timer.endEffect();
        QCOMPARE(timer.shownEffect(), 0);
    }

    void resumesWithWhatIsLeftOfTheEffect_data()
    {
        QTest::addColumn<int>("endedAgo");
        QTest::addColumn<int>("seconds");
        QTest::addColumn<bool>("shown");

        QTest::newRow("still on") << 20 << 30 << true;
        QTest::newRow("time is up") << 40 << 30 << false;
        QTest::newRow("until closed") << 4000 << UntilClosed << true;
    }

    void resumesWithWhatIsLeftOfTheEffect()
    {
        QFETCH(int, endedAgo);
        QFETCH(int, seconds);
        QFETCH(bool, shown);

        const QDateTime end = QDateTime::currentDateTime().addSecs(-endedAgo);

        {
            CountdownTimer ended;
            ended.startCountdown(QDateTime::currentDateTime().addSecs(100), 0, u"Over"_s,
                                 static_cast<int>(Effect::Presents), seconds);
        }

        // As if the program had been gone when it ended.
        KConfigGroup group = KSharedConfig::openConfig()->group(u"Timer"_s);
        group.writeEntry("RunningFrom", end.addSecs(-60).toMSecsSinceEpoch());
        group.writeEntry("RunningUntil", end.toMSecsSinceEpoch());

        CountdownTimer next;
        QVERIFY(next.resume());
        QCOMPARE(next.shownEffect(), shown ? static_cast<int>(Effect::Presents) : 0);
    }

    void noEffectWithoutASavedCountdown()
    {
        CountdownTimer timer;

        // Over before it was started.
        timer.startCountdown(QDateTime::currentDateTime().addSecs(-5), 0, u"Over"_s,
                             static_cast<int>(Effect::Fireworks), 30);
        QVERIFY(!timer.running());
        QCOMPARE(timer.shownEffect(), 0);

        // A quick countdown after one with an effect.
        timer.startCountdown(QDateTime::currentDateTime().addSecs(100), 0, u"Over"_s,
                             static_cast<int>(Effect::Fireworks), 30);
        timer.startAt(QDateTime::currentDateTime().addMSecs(200));
        QTRY_VERIFY_WITH_TIMEOUT(!timer.running(), 3000);
        QCOMPARE(timer.shownEffect(), 0);
    }
};

QTEST_GUILESS_MAIN(CountdownTimerTest)
#include "countdowntimertest.moc"
