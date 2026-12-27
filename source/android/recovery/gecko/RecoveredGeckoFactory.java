package recovery.gecko;

import android.content.Context;
import android.view.View;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;
import java.util.Map;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoView;

/** Adapter for the existing Gecko session owner. Register once per Flutter engine. */
public final class RecoveredGeckoFactory extends PlatformViewFactory {
    public static final String TYPE = "tatkalpro/geckoview";

    public interface Sessions {
        GeckoSession getOrCreate(int sid);
        void attached(int sid, GeckoView view);
        void clearIfOwner(int sid, GeckoView expected);
    }

    private final Sessions sessions;

    public RecoveredGeckoFactory(Sessions sessions) {
        super(StandardMessageCodec.INSTANCE);
        this.sessions = sessions;
    }

    static int sessionId(Object args) {
        Object value = args instanceof Map ? ((Map<?, ?>) args).get("sid") : null;
        return value instanceof Number ? ((Number) value).intValue() : 0;
    }

    @Override public PlatformView create(Context context, int viewId, Object args) {
        final int sid = sessionId(args);
        GeckoSession session = sessions.getOrCreate(sid);
        GeckoView view = new GeckoView(context);
        view.setViewBackend(2);
        view.setSession(session);
        sessions.attached(sid, view);
        session.setActive(true);
        session.setFocused(true);
        return new PlatformView() {
            private boolean disposed;
            @Override public View getView() { return view; }
            @Override public void dispose() {
                if (disposed) return; // compatibility guard
                disposed = true;
                sessions.clearIfOwner(sid, view);
                view.releaseSession();
            }
        };
    }
}
