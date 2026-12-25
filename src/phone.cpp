// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#include "phone.h"

#ifdef Q_OS_ANDROID
#include <KLocalizedString>

#include <QCoreApplication>
#include <QDateTime>
#include <QGuiApplication>
#include <QJniObject>

namespace
{
    constexpr auto AlarmClass = "net/kurokyuu/istarcountdown/CountdownAlarm";

    /// The activity while there is one, which moveTaskToBack() and the permission dialog need.
    QtJniTypes::Context context()
    {
        return QNativeInterface::QAndroidApplication::context();
    }
} // namespace
#endif

namespace IstarCountdown
{
    Phone::Phone(QObject* parent) : QObject(parent)
    {
#ifdef Q_OS_ANDROID
        // The permission dialog and the settings both take the focus and give it back.
        connect(qGuiApp, &QGuiApplication::applicationStateChanged, this, &Phone::refresh);
        refresh();
#endif
    }

    bool Phone::notificationsAllowed() const
    {
        return m_notificationsAllowed;
    }

    void Phone::announceEnd([[maybe_unused]] CountdownTimer* timer, [[maybe_unused]] int id)
    {
#ifdef Q_OS_ANDROID
        const auto update = [this, timer, id]
        {
            const bool ahead = timer->target() > QDateTime::currentDateTime();

            if (timer->running() && ahead)
            {
                if (!m_notificationsAllowed)
                {
                    QJniObject::callStaticMethod<void>(AlarmClass, "askForPermission", context());
                }

                QJniObject::callStaticMethod<void>(AlarmClass, "schedule", context(), jint(id),
                                                   jlong(timer->target().toMSecsSinceEpoch()),
                                                   i18n("Countdown finished"), timer->finishedText());
            }
            // One that has just ended keeps its alarm, which may be a moment behind the timer here.
            else if (timer->running() || ahead)
            {
                QJniObject::callStaticMethod<void>(AlarmClass, "cancel", context(), jint(id));
            }
        };

        connect(timer, &CountdownTimer::runningChanged, this, update);
        connect(timer, &CountdownTimer::finishedTextChanged, this,
                [timer, update]
                {
                    if (timer->running())
                    {
                        update();
                    }
                });
#endif
    }

    void Phone::openNotificationSettings()
    {
#ifdef Q_OS_ANDROID
        QJniObject::callStaticMethod<void>(AlarmClass, "openSettings", context());
#endif
    }

    void Phone::leave()
    {
#ifdef Q_OS_ANDROID
        QJniObject(context()).callMethod<jboolean>("moveTaskToBack", jboolean(true));
#endif
    }

    void Phone::refresh()
    {
#ifdef Q_OS_ANDROID
        const bool allowed = QJniObject::callStaticMethod<jboolean>(AlarmClass, "allowed", context());

        if (allowed != m_notificationsAllowed)
        {
            m_notificationsAllowed = allowed;
            Q_EMIT notificationsAllowedChanged();
        }
#endif
    }
} // namespace IstarCountdown
