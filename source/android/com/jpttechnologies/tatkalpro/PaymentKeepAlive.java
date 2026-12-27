package com.jpttechnologies.tatkalpro;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import defpackage.b60;
import defpackage.i3;
import defpackage.v60;

// Preserve the obfuscated callback targets until their surrounding code is recovered.
public class PaymentKeepAlive extends Service {
    public static volatile boolean i;
    public final Handler h = new Handler(Looper.getMainLooper());

    @Override public final IBinder onBind(Intent intent) {
        return null;
    }

    @Override public final void onDestroy() {
        i = false;
        h.removeCallbacksAndMessages(null);
        v60.f.post(new b60(false));
        super.onDestroy();
    }

    @Override public final int onStartCommand(Intent intent, int flags, int startId) {
        String channel = "tp_payment";
        NotificationManager manager = (NotificationManager) getSystemService("notification");
        if (manager != null && manager.getNotificationChannel(channel) == null) {
            manager.createNotificationChannel(new NotificationChannel(
                    channel, "Payment in progress", NotificationManager.IMPORTANCE_LOW));
        }
        Intent launch = getPackageManager().getLaunchIntentForPackage(getPackageName());
        PendingIntent open = launch == null ? null : PendingIntent.getActivity(
                this, 7, launch, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        Notification.Builder builder = new Notification.Builder(this, channel);
        builder.setSmallIcon(getApplicationInfo().icon)
                .setContentTitle("TatkalPro is waiting for your payment")
                .setContentText("After paying, come back to TatkalPro to get your PNR")
                .setOngoing(true);
        if (open != null) builder.setContentIntent(open);
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                // Inlined from h20.o in classes.dex
                startForeground(4711, builder.build(), 1);
            } else {
                startForeground(4711, builder.build());
            }
        } catch (Throwable failure) {
            stopSelf();
            return START_NOT_STICKY;
        }
        // DEX try_end_0 precedes these state changes and the timeout registration.
        i = true;
        h.removeCallbacksAndMessages(null);
        h.postDelayed(new i3(this, 29), 720000L);
        return START_NOT_STICKY;
    }
}
