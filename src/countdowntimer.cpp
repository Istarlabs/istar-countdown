// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#include "countdowntimer.h"

#include "occurrence.h"

#include <KConfigGroup>
#include <KLocalizedString>
#include <KSharedConfig>

#include <QTime>

#include <algorithm>
#include <chrono>

using namespace Qt::StringLiterals;

namespace
{
    constexpr qint64 SecondsPerDay = 24LL * 60 * 60;

    constexpr auto FinishedTextKey = "FinishedText"_L1;
    constexpr auto StartColorKey = "StartColor"_L1;
    constexpr auto EndColorKey = "EndColor"_L1;
    constexpr auto EffectKey = "Effect"_L1;
    constexpr auto EffectSecondsKey = "EffectSeconds"_L1;
    constexpr auto RunningFromKey = "RunningFrom"_L1;
    constexpr auto RunningUntilKey = "RunningUntil"_L1;

    /// A group of ~/.config/istar-countdownrc, [Timer] unless the timer was given another.
    KConfigGroup settings(const QString& group)
    {
        return KSharedConfig::openConfig()->group(group);
    }

    template <typename Value>
    void remember(const QString& groupName, QLatin1StringView key, const Value& value)
    {
        KConfigGroup group = settings(groupName);

        group.writeEntry(key, value);
        group.sync();
    }
} // namespace

namespace IstarCountdown
{
    QString formatRemaining(qint64 seconds)
    {
        seconds = qMax<qint64>(seconds, 0);

        QString clock = QTime(0, 0).addSecs(static_cast<int>(seconds % SecondsPerDay)).toString(u"hh:mm:ss"_s);
        const qint64 days = seconds / SecondsPerDay;

        if (days == 0)
        {
            return clock;
        }

        // i18n: %1 is a number of days, %2 the remaining time of day as hh:mm:ss
        return i18np("%1 day %2", "%1 days %2", days, clock);
    }

    CountdownTimer::CountdownTimer(QObject* parent) : QObject(parent), m_text(formatRemaining(0))
    {
        load();
        m_ticker.setInterval(1000);
        connect(&m_ticker, &QTimer::timeout, this, &CountdownTimer::tick);
        m_effectEnd.setSingleShot(true);
        // The default is up to 5% early, 15 seconds of five minutes.
        m_effectEnd.setTimerType(Qt::PreciseTimer);
        connect(&m_effectEnd, &QTimer::timeout, this, &CountdownTimer::endEffect);
    }

    QString CountdownTimer::settingsGroup() const
    {
        return m_settingsGroup;
    }

    void CountdownTimer::setSettingsGroup(const QString& group)
    {
        if (group == m_settingsGroup)
        {
            return;
        }

        m_settingsGroup = group;
        load();
        Q_EMIT settingsGroupChanged();
        Q_EMIT finishedTextChanged();
        Q_EMIT startColorChanged();
        Q_EMIT endColorChanged();
    }

    QString CountdownTimer::text() const
    {
        return m_text;
    }

    bool CountdownTimer::running() const
    {
        return m_ticker.isActive();
    }

    QString CountdownTimer::finishedText() const
    {
        return m_finishedText;
    }

    QColor CountdownTimer::startColor() const
    {
        return m_startColor;
    }

    QColor CountdownTimer::endColor() const
    {
        return m_endColor;
    }

    double CountdownTimer::progress() const
    {
        const qint64 total = m_start.msecsTo(m_target);

        if (total <= 0)
        {
            return 0;
        }

        const auto left = static_cast<double>(QDateTime::currentDateTime().msecsTo(m_target));

        return std::clamp(left / static_cast<double>(total), 0.0, 1.0);
    }

    QDateTime CountdownTimer::target() const
    {
        return m_target;
    }

    int CountdownTimer::shownEffect() const
    {
        return static_cast<int>(m_shownEffect);
    }

    void CountdownTimer::setFinishedText(const QString& text)
    {
        if (text == m_finishedText)
        {
            return;
        }

        m_finishedText = text;
        remember(m_settingsGroup, FinishedTextKey, text);
        Q_EMIT finishedTextChanged();
    }

    void CountdownTimer::setStartColor(const QColor& color)
    {
        if (color == m_startColor)
        {
            return;
        }

        m_startColor = color;
        remember(m_settingsGroup, StartColorKey, color);
        Q_EMIT startColorChanged();
    }

    void CountdownTimer::setEndColor(const QColor& color)
    {
        if (color == m_endColor)
        {
            return;
        }

        m_endColor = color;
        remember(m_settingsGroup, EndColorKey, color);
        Q_EMIT endColorChanged();
    }

    void CountdownTimer::startCountdown(const QDateTime& start, int occurrence, const QString& message, int effect,
                                        int effectSeconds)
    {
        const bool known = occurrence >= 0 && occurrence < OccurrenceCount;

        setFinishedText(message);
        setEffect(effectFrom(effect), effectSeconds);
        run(nextOccurrence(start, known ? static_cast<Occurrence>(occurrence) : Occurrence::Once,
                           QDateTime::currentDateTime()),
            {});
    }

    void CountdownTimer::startAt(const QDateTime& target, const QDateTime& from)
    {
        setEffect(Effect::None, DefaultEffectSeconds);
        run(target, from);
    }

    void CountdownTimer::run(const QDateTime& target, const QDateTime& from)
    {
        endEffect();
        m_start = from.isValid() ? from : QDateTime::currentDateTime();
        m_target = target;
        remember(m_settingsGroup, RunningFromKey, m_start.toMSecsSinceEpoch());
        remember(m_settingsGroup, RunningUntilKey, m_target.toMSecsSinceEpoch());
        m_ticker.start();
        Q_EMIT runningChanged();
        tick();
    }

    void CountdownTimer::stop()
    {
        if (!m_ticker.isActive())
        {
            return;
        }

        m_ticker.stop();
        remember(m_settingsGroup, RunningUntilKey, qint64{0});
        Q_EMIT runningChanged();
    }

    void CountdownTimer::endEffect()
    {
        m_effectEnd.stop();

        if (m_shownEffect != Effect::None)
        {
            m_shownEffect = Effect::None;
            Q_EMIT shownEffectChanged();
        }
    }

    void CountdownTimer::setEffect(Effect effect, int seconds)
    {
        m_effect = effect;
        m_effectSeconds = seconds;
        remember(m_settingsGroup, EffectKey, static_cast<int>(effect));
        remember(m_settingsGroup, EffectSecondsKey, seconds);
    }

    /// Its time counts from the end of the countdown, not from now: resume() may come here much later.
    void CountdownTimer::showEffect()
    {
        const qint64 left = QDateTime::currentDateTime().msecsTo(m_target.addSecs(m_effectSeconds));

        if (m_effect == Effect::None || (m_effectSeconds != UntilClosed && left <= 0))
        {
            return;
        }

        if (m_effectSeconds != UntilClosed)
        {
            m_effectEnd.start(std::chrono::milliseconds(left));
        }

        m_shownEffect = m_effect;
        Q_EMIT shownEffectChanged();
    }

    bool CountdownTimer::resume()
    {
        const KConfigGroup group = settings(m_settingsGroup);
        const auto until = group.readEntry(RunningUntilKey, qint64{0});

        if (until <= 0)
        {
            return false;
        }

        run(QDateTime::fromMSecsSinceEpoch(until),
            QDateTime::fromMSecsSinceEpoch(group.readEntry(RunningFromKey, qint64{0})));

        return true;
    }

    void CountdownTimer::tick()
    {
        const qint64 remaining = QDateTime::currentDateTime().secsTo(m_target);

        if (remaining < 0)
        {
            setText(m_finishedText);
            stop();

            // A one-off started after its date is over at once; that is no news worth a popup.
            if (m_start < m_target)
            {
                showEffect();
                Q_EMIT finished();
            }

            return;
        }

        setText(formatRemaining(remaining));
    }

    void CountdownTimer::load()
    {
        const KConfigGroup group = settings(m_settingsGroup);

        // The defaults are the colours and the message the WinUI version shipped with.
        m_finishedText = group.readEntry(FinishedTextKey, i18n("Let's go!"));
        m_startColor = group.readEntry(StartColorKey, QColor(0x3C, 0xA1, 0xDD));
        m_endColor = group.readEntry(EndColorKey, QColor(0x6B, 0x8C, 0xDF));
        m_effect = effectFrom(group.readEntry(EffectKey, 0));
        m_effectSeconds = group.readEntry(EffectSecondsKey, DefaultEffectSeconds);
    }

    void CountdownTimer::setText(const QString& text)
    {
        if (text == m_text)
        {
            return;
        }

        m_text = text;
        Q_EMIT textChanged();
    }
} // namespace IstarCountdown
