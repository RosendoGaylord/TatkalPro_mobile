package com.jpttechnologies.tatkalpro;

import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.SystemClock;
import android.view.MotionEvent;
import android.view.View;
import defpackage.a20;
import defpackage.b60;
import defpackage.u60;
import defpackage.v60;
import defpackage.zh0;
import org.mozilla.geckoview.GeckoView;

/**
 * Review reconstruction of the remaining branches in defpackage.dm0.l:
 * - "launchIntent" (tatkalpro/device)
 * - "tap"          (tatkalpro/native_tap)
 * - "paymentDone"  (tatkalpro/native_tap)
 *
 * Complements ChannelHandlers.java (P5: "rail", "screen", "image").
 * Offline review source only; no live payments or external apps invoked.
 */
public final class DeviceChannelHandlers {
    private DeviceChannelHandlers() {}

    public static void launchIntent(MainActivity activity, zh0 call, a20 result) {
        String rawUrl = (String) call.A("url");
        String url = rawUrl == null ? "" : rawUrl;
        Intent intent;
        String outcome;
        try {
            intent = Intent.parseUri(url, Intent.URI_INTENT_SCHEME);
        } catch (Exception e) {
            outcome = "parse_error:" + e.getMessage();
            result.c(outcome);
            return;
        }
        String pkg = intent.getPackage();
        intent.addCategory(Intent.CATEGORY_BROWSABLE);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        try {
            if (url.regionMatches(true, 0, "upi:", 0, 4) && pkg == null) {
                Intent viewIntent = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
                Intent chooser = Intent.createChooser(viewIntent, "Pay with");
                chooser.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                activity.startActivity(chooser);
            } else {
                activity.startActivity(intent);
            }
            outcome = "ok";
        } catch (ActivityNotFoundException e) {
            String target = pkg == null ? intent.getDataString() : pkg;
            outcome = "not_found:" + target;
        } catch (Exception e) {
            try {
                Intent fallback = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
                fallback.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                activity.startActivity(fallback);
                outcome = "ok_fallback";
            } catch (Exception fallbackError) {
                outcome = "error:" + fallbackError.getMessage();
            }
        }
        if (outcome.startsWith("ok")) {
            Context appCtx = activity.getApplicationContext();
            try {
                Intent svc = new Intent(appCtx, PaymentKeepAlive.class);
                appCtx.startForegroundService(svc);
                v60.f.post(new b60(true));
            } catch (Throwable ignored) {
                // Matches catchall_2 in dm0.smali lines 621-645.
            }
        }
        result.c(outcome);
    }

    public static void tap(MainActivity activity, zh0 call, a20 result) {
        Double xObj = (Double) call.A("x");
        Double yObj = (Double) call.A("y");
        float x = (float) (xObj == null ? 0.0 : xObj);
        float y = (float) (yObj == null ? 0.0 : yObj);

        GeckoView target = null;
        for (Object entry : v60.g.values()) {
            u60 holder = (u60) entry;
            if (holder.i != null && holder.i.isShown()) {
                target = holder.i;
                break;
            }
        }
        if (target == null) {
            View decor = activity.getWindow().getDecorView();
            target = MainActivity.m(decor);
        }
        if (target == null) {
            result.c(Boolean.FALSE);
            return;
        }
        float density = target.getResources().getDisplayMetrics().density;
        float px = x * density;
        float py = y * density;
        long downTime = SystemClock.uptimeMillis();
        MotionEvent down = MotionEvent.obtain(downTime, downTime, MotionEvent.ACTION_DOWN, px, py, 0);
        MotionEvent up = MotionEvent.obtain(downTime, downTime + 80L, MotionEvent.ACTION_UP, px, py, 0);
        boolean dispatched = false;
        try {
            target.dispatchTouchEvent(down);
            target.dispatchTouchEvent(up);
            dispatched = true;
        } catch (Exception ignored) {
            dispatched = false;
        } finally {
            down.recycle();
            up.recycle();
        }
        result.c(Boolean.valueOf(dispatched));
    }

    public static void paymentDone(MainActivity activity, a20 result) {
        Context appCtx = activity.getApplicationContext();
        try {
            Intent svc = new Intent(appCtx, PaymentKeepAlive.class);
            appCtx.stopService(svc);
        } catch (Throwable ignored) {
            // Matches catchall_4 in dm0.smali lines 963-975.
        }
        v60.f.post(new b60(false));
        PaymentKeepAlive.i = false;
        result.c(Boolean.TRUE);
    }
}
