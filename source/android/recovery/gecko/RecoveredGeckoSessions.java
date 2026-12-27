package recovery.gecko;

import io.flutter.plugin.platform.PlatformViewRegistry;
import java.util.HashMap;
import java.util.Map;
import org.mozilla.geckoview.GeckoRuntime;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoSessionSettings;
import org.mozilla.geckoview.GeckoView;

/**
 * Review-only per-engine GeckoSession registry implementing
 * {@link RecoveredGeckoFactory.Sessions}, modeled on recovered DEX classes
 * v60 (GeckoLifecycle) and u60 (GeckoSessionHolder).
 *
 * <p>Requires a real caller-supplied {@link GeckoRuntime}; never fabricates
 * sessions, never registers WebExtensions against live URLs, and never closes
 * a replacement session when a stale {@link GeckoView} is disposed.
 *
 * <p>Not wired into flutter_app/android/ yet because GeckoView 162.0.20261214154921
 * requires minSdk >= 26 (app currently 24) and ships libxul.so for arm64-v8a only
 * (app currently builds 3 ABIs).
 */
public final class RecoveredGeckoSessions implements RecoveredGeckoFactory.Sessions {
    public static final class Entry {
        public final int sid;
        public final GeckoSession session;
        public GeckoView owner;

        Entry(int sid, GeckoSession session) {
            this.sid = sid;
            this.session = session;
        }
    }

    private final GeckoRuntime runtime;
    private final Map<Integer, Entry> entries = new HashMap<>();
    private boolean registered;

    public RecoveredGeckoSessions(GeckoRuntime runtime) {
        if (runtime == null) {
            throw new IllegalArgumentException("GeckoRuntime required (no fake production sessions)");
        }
        this.runtime = runtime;
    }

    /** Registers {@link RecoveredGeckoFactory} at most once per engine instance. */
    public boolean registerOnce(PlatformViewRegistry registry) {
        if (registered) {
            return false;
        }
        boolean ok = registry.registerViewFactory(
                RecoveredGeckoFactory.TYPE,
                new RecoveredGeckoFactory(this));
        if (ok) {
            registered = true;
        }
        return ok;
    }

    @Override
    public GeckoSession getOrCreate(int sid) {
        Entry existing = entries.get(sid);
        if (existing != null) {
            return existing.session;
        }
        GeckoSessionSettings settings = new GeckoSessionSettings.Builder()
                .usePrivateMode(false)
                .userAgentMode(GeckoSessionSettings.USER_AGENT_MODE_MOBILE)
                .viewportMode(GeckoSessionSettings.VIEWPORT_MODE_MOBILE)
                .build();
        GeckoSession session = new GeckoSession(settings);
        session.open(runtime);
        Entry created = new Entry(sid, session);
        entries.put(sid, created);
        return session;
    }

    @Override
    public void attached(int sid, GeckoView view) {
        Entry entry = entries.get(sid);
        if (entry != null) {
            entry.owner = view;
        }
    }

    @Override
    public void clearIfOwner(int sid, GeckoView expected) {
        Entry entry = entries.get(sid);
        if (entry != null && entry.owner == expected) {
            entry.owner = null;
        }
    }

    /** Explicit session shutdown (never triggered by stale view disposal). */
    public void closeSession(int sid) {
        Entry removed = entries.remove(sid);
        if (removed == null) {
            return;
        }
        if (removed.owner != null) {
            removed.owner.releaseSession();
            removed.owner = null;
        }
        if (removed.session.isOpen()) {
            removed.session.close();
        }
    }

    public int sessionCount() {
        return entries.size();
    }
}
