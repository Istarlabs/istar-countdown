// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#pragma once

#include "effect.h"

#include <QColor>
#include <QDateTime>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QtQmlIntegration>

namespace IstarCountdown
{
    /// "03:25:09", or "2 days 03:25:09" from a day up. Negative input reads as zero.
    QString formatRemaining(qint64 seconds);

    /// The big ticking text. Its finished message and gradient are kept in the settings file, in a group per
    /// timer, so the working-time countdown does not take over the message of the last event counted down to.
    class CountdownTimer : public QObject
    {
        Q_OBJECT
        QML_ELEMENT

        Q_PROPERTY(QString text READ text NOTIFY textChanged)
        Q_PROPERTY(bool running READ running NOTIFY runningChanged)
        Q_PROPERTY(QString finishedText READ finishedText WRITE setFinishedText NOTIFY finishedTextChanged)
        Q_PROPERTY(QColor startColor READ startColor WRITE setStartColor NOTIFY startColorChanged)
        Q_PROPERTY(QColor endColor READ endColor WRITE setEndColor NOTIFY endColorChanged)
        Q_PROPERTY(QString settingsGroup READ settingsGroup WRITE setSettingsGroup NOTIFY settingsGroupChanged)

        /// The effect that is to be seen right now, an Effect; 0 before the end, when its time is up and when the
        /// countdown has none.
        Q_PROPERTY(int shownEffect READ shownEffect NOTIFY shownEffectChanged)

    public:
        explicit CountdownTimer(QObject* parent = nullptr);

        [[nodiscard]] QString text() const;
        [[nodiscard]] bool running() const;
        [[nodiscard]] QString finishedText() const;
        [[nodiscard]] QColor startColor() const;
        [[nodiscard]] QColor endColor() const;

        /// The settings group the message and the gradient are read from and kept in; "Timer" by default.
        [[nodiscard]] QString settingsGroup() const;

        /// The share of the running countdown that is left, from 1 at the start down to 0.
        [[nodiscard]] double progress() const;

        /// The moment the last countdown ends or ended; invalid before the first one.
        [[nodiscard]] QDateTime target() const;

        [[nodiscard]] int shownEffect() const;

        void setFinishedText(const QString& text);
        void setStartColor(const QColor& color);
        void setEndColor(const QColor& color);
        void setSettingsGroup(const QString& group);

        /// Counts down to the next occurrence of a saved countdown, and shows its message at the end, with `effect`
        /// for `effectSeconds` from the end on.
        Q_INVOKABLE void startCountdown(const QDateTime& start, int occurrence, const QString& message, int effect = 0,
                                        int effectSeconds = DefaultEffectSeconds);

        /// Counts down to `target`, keeping the finished text as it is and without an effect. `from` is what the task
        /// manager's progress bar counts as 100 %; without it, the moment of this call is.
        Q_INVOKABLE void startAt(const QDateTime& target, const QDateTime& from = {});

        Q_INVOKABLE void stop();

        /// Before its time is up, or because it has none.
        Q_INVOKABLE void endEffect();

        /// Goes on with the countdown that was running when the program ended, and shows its message if it is over by
        /// now. False when there was none.
        Q_INVOKABLE bool resume();

    Q_SIGNALS:
        void textChanged();
        void runningChanged();
        void finishedTextChanged();
        void startColorChanged();
        void endColorChanged();
        void settingsGroupChanged();
        void shownEffectChanged();

        /// A countdown that was running has reached its end; not sent for one that was over when it started.
        void finished();

    private:
        void run(const QDateTime& target, const QDateTime& from);
        void setEffect(Effect effect, int seconds);
        void showEffect();
        void tick();
        void setText(const QString& text);
        void load();

        QTimer m_ticker;
        QTimer m_effectEnd;
        QDateTime m_start;
        QDateTime m_target;
        QString m_text;
        QString m_finishedText;
        QColor m_startColor;
        QColor m_endColor;
        Effect m_effect = Effect::None;
        Effect m_shownEffect = Effect::None;
        int m_effectSeconds = DefaultEffectSeconds;
        QString m_settingsGroup = QStringLiteral("Timer");
    };
} // namespace IstarCountdown
