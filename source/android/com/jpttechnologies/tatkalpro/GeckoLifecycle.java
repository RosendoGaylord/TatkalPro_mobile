package com.jpttechnologies.tatkalpro;

import android.app.Activity;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.util.Log;
import defpackage.a20;
import defpackage.c60;
import defpackage.d60;
import defpackage.er0;
import defpackage.f60;
import defpackage.g60;
import defpackage.h60;
import defpackage.k60;
import defpackage.nq;
import defpackage.t60;
import defpackage.u60;
import defpackage.v60;
import defpackage.z1;
import defpackage.zh0;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import org.json.JSONObject;
import org.mozilla.geckoview.AllowOrDeny;
import org.mozilla.geckoview.GeckoResult;
import org.mozilla.geckoview.GeckoRuntime;
import org.mozilla.geckoview.GeckoRuntimeSettings;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoSessionSettings;
import org.mozilla.geckoview.GeckoView;
import org.mozilla.geckoview.WebExtension;

/**
 * Review reconstruction of the GeckoView lifecycle manager, WebExtension port
 * router, navigation policy, and tatkalpro/gecko MethodChannel handler.
 *
 * Original DEX classes: v60, c60, d60, f60, g60, h60, i60, j60, k60, nq (0x1b/0x1c/0x1d).
 */
public final class GeckoLifecycle {
    public static final String LOG_TAG = "TatkalProGecko";
    public static final String EXTENSION_URI = "resource://android/assets/tpext/";
    public static final String EXTENSION_ID = "tatkalpro@jpttechnologies.in";
    public static final String MESSAGE_APP = "tatkalpro";
    public static final long EVAL_TIMEOUT_MS = 20_000L;

    private GeckoLifecycle() {}

    /** v60.a(u60) */
    public static void attachExtension(u60 holder) {
        if (!holder.j && v60.b != null) {
            holder.j = true;
            holder.b.getWebExtensionController()
                    .setMessageDelegate(v60.b, new k60(holder), MESSAGE_APP);
        }
    }

    /** v60.b(int) */
    public static u60 getOrCreateSession(int sid) {
        u60 existing = (u60) v60.g.get(sid);
        if (existing != null) {
            return existing;
        }
        Activity activity = (Activity) v60.e.get();
        if (activity != null) {
            Context appContext = activity.getApplicationContext();
            synchronized (v60.class) {
                if (v60.a == null) {
                    boolean debuggable = (appContext.getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0;
                    GeckoRuntimeSettings settings = new GeckoRuntimeSettings.Builder()
                            .remoteDebuggingEnabled(debuggable)
                            .consoleOutput(debuggable)
                            .javaScriptEnabled(true)
                            .build();
                    GeckoRuntime runtime = GeckoRuntime.create(appContext, settings);
                    v60.a = runtime;
                    runtime.getWebExtensionController()
                            .ensureBuiltIn(EXTENSION_URI, EXTENSION_ID)
                            .accept(new nq(0x1c), new nq(0x1d));
                }
            }
        }
        GeckoSessionSettings sessionSettings = new GeckoSessionSettings.Builder()
                .usePrivateMode(false)
                .userAgentMode(0)
                .viewportMode(0)
                .build();
        GeckoSession session = new GeckoSession(sessionSettings);
        u60 holder = new u60(session, sid);
        v60.g.put(sid, holder);
        session.setProgressDelegate(new f60(holder));
        session.setNavigationDelegate(new g60(holder));
        session.setContentDelegate(new h60(holder));
        session.setPromptDelegate(new t60());
        session.open(v60.a);
        c60 attachTask = new c60(holder, 1);
        if (v60.b != null) {
            attachTask.run();
        } else {
            v60.c.add(attachTask);
        }
        return holder;
    }

    /** v60.c(int, String, String, String) */
    public static void emitEvent(int sid, String event, String url, String msg) {
        if (v60.d == null) {
            return;
        }
        HashMap<String, Object> payload = new HashMap<>();
        payload.put("sid", sid);
        if (url != null) {
            payload.put("url", url);
        }
        if (msg != null) {
            payload.put("msg", msg);
        }
        v60.f.post(new defpackage.cb(0xb, event, payload));
    }

    /** v60.d(u60, String) */
    public static GeckoResult<AllowOrDeny> handleLoadRequest(u60 holder, String url) {
        String normalized = url == null ? "" : url;
        String scheme = "";
        if (normalized.contains(":")) {
            scheme = normalized.substring(0, normalized.indexOf(':')).toLowerCase();
        }
        if (scheme.isEmpty()
                || scheme.equals("http")
                || scheme.equals("https")
                || scheme.equals("about")
                || scheme.equals("data")
                || scheme.equals("blob")
                || scheme.equals("javascript")
                || scheme.equals("resource")
                || scheme.equals("moz-extension")) {
            return GeckoResult.allow();
        }
        if (v60.d == null) {
            return GeckoResult.deny();
        }
        GeckoResult<AllowOrDeny> result = new GeckoResult<>();
        HashMap<String, Object> payload = new HashMap<>();
        payload.put("sid", holder.a);
        payload.put("url", normalized);
        v60.f.post(new defpackage.cb(0xc, payload, result));
        return result;
    }

    /** v60.e(u60) */
    public static void handleProcessDied(u60 holder) {
        if (PaymentKeepAlive.i) {
            Log.e(LOG_TAG, "page process died during an outside-app payment: " + holder.f);
        }
        v60.f.post(new c60(holder, 2));
    }

    /** v60.f(u60) */
    public static void sendFrameMode(u60 holder) {
        if (holder.d == null || holder.e.isEmpty()) {
            return;
        }
        try {
            JSONObject payload = new JSONObject();
            payload.put("t", "go");
            payload.put("mode", holder.e);
            holder.d.postMessage(payload);
        } catch (Exception ignored) {
            holder.d = null;
        }
    }

    /** c60.run() case 2 */
    public static void reopenSession(u60 holder) {
        try {
            GeckoSession session = holder.b;
            if (session.isOpen()) {
                session.close();
            }
            session.open(v60.a);
            holder.j = false;
            c60 attachTask = new c60(holder, 0);
            if (v60.b != null) {
                attachTask.run();
            } else {
                v60.c.add(attachTask);
            }
            GeckoView view = holder.i;
            if (view != null) {
                view.setSession(session);
            }
            session.loadUri(holder.f);
        } catch (Exception e) {
            Log.e(LOG_TAG, "reopen failed", e);
        }
    }

    /** d60.run() case 1 */
    public static void evalTimeout(u60 holder, String id) {
        er0 callback = (er0) holder.h.remove(id);
        if (callback != null) {
            callback.c(null);
        }
    }

    /** f60.onPageStart */
    public static void onPageStart(u60 holder, String url) {
        holder.f = url;
        ArrayList<JSONObject> pending = holder.g;
        for (int i = 0; i < pending.size(); i++) {
            JSONObject item = pending.get(i);
            er0 callback = (er0) holder.h.remove(item.optString("id"));
            if (callback != null) {
                callback.c(null);
            }
        }
        pending.clear();
        emitEvent(holder.a, "pageStarted", url, null);
    }

    /** f60.onPageStop */
    public static void onPageStop(u60 holder) {
        emitEvent(holder.a, "pageFinished", holder.f, null);
    }

    /** g60.onNewSession */
    public static GeckoResult<GeckoSession> onNewSession(u60 holder, String uri) {
        v60.f.post(new d60(holder, uri, 2));
        return null;
    }

    /** h60.onCrash / h60.onKill */
    public static void onCrash(u60 holder) {
        Log.e(LOG_TAG, "page process crashed, reopening");
        handleProcessDied(holder);
    }

    public static void onKill(u60 holder) {
        Log.e(LOG_TAG, "page process killed, reopening");
        handleProcessDied(holder);
    }

    /** i60 (navRequest callback) */
    public static void onNavReply(GeckoResult<AllowOrDeny> result, Object reply) {
        result.complete(Boolean.TRUE.equals(reply) ? AllowOrDeny.ALLOW : AllowOrDeny.DENY);
    }

    public static void onNavDeny(GeckoResult<AllowOrDeny> result) {
        result.complete(AllowOrDeny.DENY);
    }

    /** j60.onDisconnect */
    public static void onPortDisconnect(u60 holder, WebExtension.Port port) {
        if (holder.c == port) {
            holder.c = null;
        }
        if (holder.d == port) {
            holder.d = null;
        }
    }

    /** j60.onPortMessage */
    public static void onPortMessage(u60 holder, Object raw, WebExtension.Port port) {
        if (!(raw instanceof JSONObject msg)) {
            return;
        }
        String type = msg.optString("t");
        switch (type) {
            case "ready": {
                holder.c = port;
                String url = msg.optString("url");
                if (!url.isEmpty()) {
                    holder.f = url;
                }
                ArrayList<JSONObject> queued = new ArrayList<>(holder.g);
                holder.g.clear();
                for (int i = 0; i < queued.size(); i++) {
                    holder.a(queued.get(i));
                }
                return;
            }
            case "frame":
                holder.d = port;
                sendFrameMode(holder);
                return;
            case "res": {
                er0 callback = (er0) holder.h.remove(msg.optString("id"));
                if (callback != null) {
                    callback.c(msg.isNull("r") ? null : msg.optString("r"));
                }
                return;
            }
            case "log":
                emitEvent(holder.a, "console", null, msg.optString("m"));
                return;
            case "loc":
                holder.f = msg.optString("url", holder.f);
                return;
            case "ch": {
                HashMap<String, Object> payload = new HashMap<>();
                payload.put("sid", holder.a);
                payload.put("ch", msg.optString("ch"));
                payload.put("msg", msg.optString("m"));
                z1 channel = v60.d;
                if (channel != null) {
                    channel.i("channel", payload, null);
                }
                return;
            }
            default:
                return;
        }
    }

    /** nq.accept case 0x1c */
    public static void onExtensionReady(WebExtension extension) {
        v60.b = extension;
        Log.i(LOG_TAG, "agent extension ready");
        ArrayList<Runnable> tasks = new ArrayList<>(v60.c);
        for (int i = 0; i < tasks.size(); i++) {
            tasks.get(i).run();
        }
        v60.c.clear();
    }

    /** nq.accept case 0x1d */
    public static void onExtensionFailed(Throwable error) {
        Log.e(LOG_TAG, "agent extension failed", error);
    }

    /** nq.l(zh0, a20) — tatkalpro/gecko MethodChannel handler */
    public static void handleMethodCall(zh0 call, a20 result) {
        Integer sidObj = (Integer) call.A("sid");
        int sid = sidObj == null ? 0 : sidObj;
        String method = (String) call.i;

        if (method.equals("create")) {
            getOrCreateSession(sid);
            result.c(Boolean.TRUE);
            return;
        }
        if (method.equals("dispose")) {
            u60 removed = (u60) v60.g.remove(sid);
            if (removed != null) {
                Collection<er0> callbacks = removed.h.values();
                for (er0 callback : callbacks) {
                    callback.c(null);
                }
                removed.h.clear();
                if (removed.i != null) {
                    removed.i.releaseSession();
                }
                removed.b.close();
            }
            result.c(Boolean.TRUE);
            return;
        }

        u60 holder = (u60) v60.g.get(sid);
        if (holder == null) {
            holder = getOrCreateSession(sid);
        }
        GeckoSession session = holder.b;

        switch (method) {
            case "frameMode": {
                String mode = (String) call.A("mode");
                holder.e = mode == null ? "" : mode;
                sendFrameMode(holder);
                result.c(Boolean.TRUE);
                return;
            }
            case "load": {
                String url = (String) call.A("url");
                d60 loadTask = new d60(holder, url, 0);
                if (v60.b != null) {
                    loadTask.run();
                } else {
                    v60.c.add(loadTask);
                }
                result.c(Boolean.TRUE);
                return;
            }
            case "eval": {
                String code = (String) call.A("code");
                Boolean want = (Boolean) call.A("want");
                try {
                    JSONObject payload = new JSONObject();
                    payload.put("t", "eval");
                    payload.put("code", code);
                    if (Boolean.TRUE.equals(want)) {
                        String id = "r" + (v60.h++);
                        payload.put("id", id);
                        holder.h.put(id, result);
                        v60.f.postDelayed(new d60(holder, id, 1), EVAL_TIMEOUT_MS);
                        holder.a(payload);
                        return;
                    }
                    holder.a(payload);
                    result.c(null);
                } catch (Exception ignored) {
                    result.c(null);
                }
                return;
            }
            case "reload":
                session.reload();
                result.c(Boolean.TRUE);
                return;
            case "currentUrl":
                result.c(holder.f);
                return;
            case "goBack":
                session.goBack();
                result.c(Boolean.TRUE);
                return;
            default:
                result.a();
        }
    }
}
