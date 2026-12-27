package com.jpttechnologies.tatkalpro;

import defpackage.er0;
import java.util.ArrayList;
import java.util.HashMap;
import org.json.JSONObject;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoView;
import org.mozilla.geckoview.WebExtension;

/**
 * Reconstructed from defpackage.u60 (per-session GeckoView state holder).
 * Maintains pending WebExtension messages (capped at 200), pending eval callbacks,
 * active content/frame ports, current URL, and attached GeckoView reference.
 */
public final class GeckoSessionHolder {
    public static final int MAX_PENDING_MESSAGES = 200;

    public final int sid;
    public final GeckoSession session;
    public WebExtension.Port contentPort;
    public WebExtension.Port rzpPort;
    public String frameMode = "";
    public String currentUrl = "about:blank";
    public final ArrayList<JSONObject> pendingMessages = new ArrayList<>();
    public final HashMap<String, er0> pendingEvals = new HashMap<>();
    public GeckoView view;
    public boolean extensionAttached = false;

    public GeckoSessionHolder(GeckoSession session, int sid) {
        this.sid = sid;
        this.session = session;
    }

    public final void postContent(JSONObject message) {
        WebExtension.Port port = this.contentPort;
        if (port != null) {
            try {
                port.postMessage(message);
                return;
            } catch (Exception ignored) {
                this.contentPort = null;
            }
        }
        if (this.pendingMessages.size() < MAX_PENDING_MESSAGES) {
            this.pendingMessages.add(message);
        }
    }
}
