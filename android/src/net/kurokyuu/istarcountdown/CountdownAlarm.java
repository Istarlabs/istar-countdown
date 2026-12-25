// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

package net.kurokyuu.istarcountdown;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.provider.Settings;

import net.kurokyuu.app.istarcountdown.R;

/**
 * The end of a countdown as an alarm of Android, which also comes when the app is no longer running. Called from phone.cpp.
 *
 * ponytail: Android forgets alarms when the phone restarts, and opening the app sets them again; a BOOT_COMPLETED receiver
 * if that is not enough.
 */
public class CountdownAlarm extends BroadcastReceiver {
    private static final String CHANNEL = "countdownFinished";
    private static final int PERMISSION_REQUEST = 7300;

    public static void schedule(Context context, int id, long time, String title, String text) {
        Intent intent = new Intent(context, CountdownAlarm.class)
            .putExtra("id", id)
            .putExtra("title", title)
            .putExtra("text", text);
        PendingIntent alarm = PendingIntent.getBroadcast(context, id, intent,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        AlarmManager alarms = context.getSystemService(AlarmManager.class);

        // On Android 12 the user can take the exact ones away; later versions grant them to a timer.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, alarm);
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, alarm);
        }
    }

    public static void cancel(Context context, int id) {
        PendingIntent alarm = PendingIntent.getBroadcast(context, id, new Intent(context, CountdownAlarm.class),
            PendingIntent.FLAG_NO_CREATE | PendingIntent.FLAG_IMMUTABLE);

        if (alarm != null) {
            context.getSystemService(AlarmManager.class).cancel(alarm);
            alarm.cancel();
        }
    }

    public static boolean allowed(Context context) {
        return context.getSystemService(NotificationManager.class).areNotificationsEnabled();
    }

    public static void askForPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && context instanceof Activity) {
            ((Activity) context).requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, PERMISSION_REQUEST);
        }
    }

    public static void openSettings(Context context) {
        context.startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, context.getPackageName())
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        String title = intent.getStringExtra("title");
        int id = intent.getIntExtra("id", 0);
        NotificationManager notifications = context.getSystemService(NotificationManager.class);
        Intent launch = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());

        // Creating it again only takes over the name, which is in the user's language.
        notifications.createNotificationChannel(new NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_HIGH));
        notifications.notify(id, new Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(intent.getStringExtra("text"))
            .setCategory(Notification.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setContentIntent(PendingIntent.getActivity(context, id, launch, PendingIntent.FLAG_IMMUTABLE))
            .build());
    }
}
