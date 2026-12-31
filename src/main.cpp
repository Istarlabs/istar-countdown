// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#include "countdowntimer.h"

#include <istar/kirigami/aboutdata.h>
#include <istar/kirigami/application.h>

#include <KAboutData>
#include <KLocalizedQmlContext>
#include <KLocalizedString>

#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>

#ifndef Q_OS_ANDROID
#include <istar/kirigami/taskprogress.h>

#include <KDBusService>
#include <KNotification>
#include <KStatusNotifierItem>

#include <QApplication>
#include <QPainter>
#include <QPixmap>

#include <memory>
#endif

using namespace Qt::StringLiterals;

namespace
{
    /// The desktop entry the window, the task and its progress bar belong to.
    constexpr auto DesktopEntry = "net.kurokyuu.istar-countdown"_L1;
} // namespace

#ifndef Q_OS_ANDROID
namespace
{
    /// A circle in `color`, filled clockwise from twelve o'clock with the share `left` (1 to 0) of the time.
    QIcon remainingIcon(double left, const QColor& color)
    {
        constexpr int Size = 64;
        constexpr int Margin = 4;

        QPixmap pixmap(Size, Size);
        pixmap.fill(Qt::transparent);

        QPainter painter(&pixmap);
        painter.setRenderHint(QPainter::Antialiasing);

        const QRectF circle(Margin, Margin, Size - (2 * Margin), Size - (2 * Margin));
        QColor faint = color;

        faint.setAlphaF(0.25);
        painter.setPen(QPen(color, Margin));
        painter.setBrush(faint);
        painter.drawEllipse(circle);

        // Angles are in 1/16 degree, counter-clockwise from three o'clock; a negative span runs clockwise.
        painter.setPen(Qt::NoPen);
        painter.setBrush(color);
        painter.drawPie(circle, 90 * 16, -qRound(left * 360 * 16));
        painter.end();

        return QIcon(pixmap);
    }

    /// Sets the progress bar on this program's task manager entry; works while the window is minimized too.
    void publishProgress(double progress, bool visible)
    {
        Istar::Kirigami::publishTaskProgress(DesktopEntry, progress, visible);
    }

    /// The tray icon: closing the window leaves the program running there, a click brings the window back,
    /// and while a countdown runs the icon and the task manager entry show how much of it is left. There is
    /// one of each for both timers, so the working-time countdown has them while it runs: it is the one
    /// that runs all day.
    void addTrayIcon(QQuickWindow* window, const IstarCountdown::CountdownTimer* mainTimer,
                     const IstarCountdown::CountdownTimer* workTimer)
    {
        auto* tray = new KStatusNotifierItem(window);

        tray->setTitle(i18n("Istar Countdown"));
        tray->setCategory(KStatusNotifierItem::ApplicationStatus);
        tray->setStatus(KStatusNotifierItem::Active);
        tray->setAssociatedWindow(window);
        tray->setIconByName(u"chronometer"_s);
        tray->setToolTip(u"chronometer"_s, i18n("Istar Countdown"), {});

        // ponytail: without a tray host (no Plasma, no SNI watcher) a closed window leaves a process that only a
        // second launch brings back; ask the tray whether it is shown if that ever comes up.
        QGuiApplication::setQuitOnLastWindowClosed(false);

        if (mainTimer == nullptr || workTimer == nullptr)
        {
            return;
        }

        // The icon goes over D-Bus as a pixmap, so it is redrawn per whole percent, not every second.
        auto shownPercent = std::make_shared<int>(-1);
        const auto refresh = [tray, mainTimer, workTimer, shownPercent]
        {
            const auto* timer = workTimer->running() ? workTimer : mainTimer;

            if (!timer->running())
            {
                *shownPercent = -1;
                tray->setIconByName(u"chronometer"_s);
                tray->setToolTip(u"chronometer"_s, i18n("Istar Countdown"), {});
                publishProgress(0, false);
                return;
            }

            const double left = timer->progress();

            if (const int percent = qRound(left * 100); percent != *shownPercent)
            {
                *shownPercent = percent;
                tray->setIconByPixmap(remainingIcon(left, timer->startColor()));
            }

            tray->setToolTip(u"chronometer"_s, i18n("Istar Countdown"), timer->text());
            publishProgress(left, true);
        };

        for (const auto* timer : {mainTimer, workTimer})
        {
            QObject::connect(timer, &IstarCountdown::CountdownTimer::textChanged, tray, refresh);
            QObject::connect(timer, &IstarCountdown::CountdownTimer::runningChanged, tray, refresh);
        }
    }

    /// A notification when a countdown is over; clicking it brings the window back, from the tray too, and opens
    /// the timer's page with `showPage`, a function of Main.qml.
    void notifyWhenFinished(QQuickWindow* window, const IstarCountdown::CountdownTimer* timer, const char* showPage)
    {
        QObject::connect(timer, &IstarCountdown::CountdownTimer::finished, window,
                         [window, timer, showPage]
                         {
                             // Deletes itself once it is closed.
                             auto* notification = new KNotification(u"countdownFinished"_s);

                             notification->setTitle(i18n("Countdown finished"));
                             notification->setText(timer->finishedText());
                             notification->setIconName(u"chronometer"_s);

                             const KNotificationAction* show = notification->addDefaultAction(i18n("Show"));

                             QObject::connect(show, &KNotificationAction::activated, window,
                                              [window, notification, showPage]
                                              {
                                                  QMetaObject::invokeMethod(window, showPage);
                                                  // On Wayland, raising needs the token the click hands over.
                                                  Istar::Kirigami::raiseWindow(window,
                                                                               notification->xdgActivationToken());
                                              });
                             notification->sendEvent();
                         });
    }
} // namespace

// The tray icon's context menu is a QMenu, so the desktop needs the widgets application.
using Application = QApplication;
#else
using Application = QGuiApplication;
#endif

int main(int argc, char* argv[])
{
    const Application app(argc, argv);

    // The domain the .mo files are installed under; it has to match i18n.domain in Scripts/project.toml,
    // and it has to be set before the first i18n() call - the about data below makes one.
    KLocalizedString::setApplicationDomain("istar-countdown");

    // The author, the organisation domain, the homepage and the bug address come with it.
    KAboutData about = Istar::Kirigami::aboutData({
        .componentName = u"istar-countdown"_s,
        .displayName = i18n("Istar Countdown"),
        .version = QStringLiteral(ISTAR_COUNTDOWN_VERSION),
        .shortDescription = i18n("Countdowns, a timer and a working-time calculator"),
        .licence = KAboutLicense::MIT,
        .repository = u"istar-countdown"_s,
        .copyrightStatement = u"© 2026 Pascal Klose"_s,
    });
    about.setDesktopFileName(DesktopEntry);
    KAboutData::setApplicationData(about);

#ifndef Q_OS_ANDROID
    // One window per session: a second launch exits right here and brings the running window back instead.
    const KDBusService service(KDBusService::Unique);
#endif

    // On Android too, where the launcher icon comes from the APK: the About page draws this one.
    QGuiApplication::setWindowIcon(QIcon::fromTheme(u"chronometer"_s));

    // Without a style a session that is not Plasma gets Fusion; on Android Breeze follows the phone's light and dark
    // setting, where Kirigami would otherwise stay light. Vulkan before the first window exists.
    Istar::Kirigami::setupQuickStyle();
#ifdef ISTAR_COUNTDOWN_EMULATOR
    // Only in the .apk of `cpp.py android build --emulator`; preferVulkan() leaves the choice to this variable.
    qputenv("QSG_RHI_BACKEND", "opengl");
#endif
    Istar::Kirigami::preferVulkan();

    QQmlApplicationEngine engine;
    auto* localized = new KLocalizedQmlContext(&engine);
    engine.rootContext()->setContextObject(localized);
    QQmlEngine::setContextForObject(localized, engine.rootContext());
    engine.loadFromModule("net.kurokyuu.istarcountdown", "Main");

    if (engine.rootObjects().isEmpty())
    {
        return 1;
    }

#ifndef Q_OS_ANDROID
    if (auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().first()))
    {
        const auto* mainTimer = window->findChild<IstarCountdown::CountdownTimer*>(u"mainTimer"_s);
        const auto* workTimer = window->findChild<IstarCountdown::CountdownTimer*>(u"workTimer"_s);

        addTrayIcon(window, mainTimer, workTimer);

        if (mainTimer != nullptr && workTimer != nullptr)
        {
            notifyWhenFinished(window, mainTimer, "openTimer");
            notifyWhenFinished(window, workTimer, "openWorkTime");
        }

        // On Wayland, raising needs the activation token the second launch passed along.
        QObject::connect(&service, &KDBusService::activateRequested, window,
                         [window] { Istar::Kirigami::raiseWindow(window); });
    }
#endif

    return QGuiApplication::exec();
}
