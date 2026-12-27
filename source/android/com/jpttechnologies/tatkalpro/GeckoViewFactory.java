package com.jpttechnologies.tatkalpro;

import android.content.Context;
import defpackage.iw0;
import defpackage.kw0;
import java.util.Map;

/**
 * Reconstructed from defpackage.e60 (tatkalpro/geckoview PlatformViewFactory).
 * Registered in u00.smali line 1932 for view type "tatkalpro/geckoview".
 */
public final class GeckoViewFactory extends kw0 {
    @Override
    public final iw0 a(Context context, Object args) {
        int sid = 0;
        if (args instanceof Map<?, ?> map) {
            Object rawSid = map.get("sid");
            if (rawSid instanceof Number number) {
                sid = number.intValue();
            }
        }
        return new GeckoPlatformView(context, sid);
    }
}
