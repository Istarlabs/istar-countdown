// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#pragma once

#include "countdowntimer.h"

#include <QObject>
#include <QtQmlIntegration>

namespace IstarCountdown
{
    /// What only Android has. On a desktop nothing here does anything, and notifications count as allowed.
    class Phone : public QObject
    {
        Q_OBJECT
        QML_ELEMENT
        QML_SINGLETON

        Q_PROPERTY(bool notificationsAllowed READ notificationsAllowed NOTIFY notificationsAllowedChanged)

    public:
        explicit Phone(QObject* parent = nullptr);

        [[nodiscard]] bool notificationsAllowed() const;

        /// Has Android show a notification when `timer` ends, also when the app is closed by then. `id` tells the
        /// timers apart. The permission is asked for when the first countdown starts.
        Q_INVOKABLE void announceEnd(IstarCountdown::CountdownTimer* timer, int id);

        /// Android asks for the permission twice at most; after that only its settings can grant it.
        Q_INVOKABLE void openNotificationSettings();

        /// To the background, where a countdown goes on. Quitting would end it.
        Q_INVOKABLE void leave();

    Q_SIGNALS:
        void notificationsAllowedChanged();

    private:
        void refresh();

        bool m_notificationsAllowed = true;
    };
} // namespace IstarCountdown
