package com.jpttechnologies.tatkalpro;

import android.content.Context;
import android.view.View;
import defpackage.iw0;
import defpackage.u60;
import defpackage.v60;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoView;

/**
 * Reconstructed from defpackage.l60 (GeckoView PlatformView wrapper).
 * Attaches a GeckoSession to a GeckoView using backend 2, activates and focuses it,
 * and on dispose clears the holder's view pointer only if it still owns this view.
 */
public final class GeckoPlatformView implements iw0 {
    public final GeckoView view;
    public final int sid;

    public GeckoPlatformView(Context context, int sid) {
        this.sid = sid;
        u60 holder = (u60) v60.g.get(sid);
        if (holder == null) {
            holder = v60.b(sid);
        }
        GeckoSession session = holder.b;
        GeckoView geckoView = new GeckoView(context);
        this.view = geckoView;
        geckoView.setViewBackend(2);
        geckoView.setSession(session);
        holder.i = geckoView;
        session.setActive(true);
        session.setFocused(true);
    }

    @Override
    public final void a() {
        u60 holder = (u60) v60.g.get(this.sid);
        if (holder != null && holder.i == this.view) {
            holder.i = null;
        }
        this.view.releaseSession();
    }

    @Override
    public final View getView() {
        return this.view;
    }
}
