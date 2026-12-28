package recovery.gecko;

import android.net.Uri;
import java.util.HashMap;
import java.util.Map;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import org.mozilla.geckoview.GeckoRuntime;
import org.mozilla.geckoview.GeckoSession;

// Single offline lab session. No generic load, script or booking endpoints.
public final class RunnerLabActivity extends FlutterActivity {
    private static final int SID = 14;
    private static final String[] PAGES = {"train-list", "psgninput", "reviewBooking", "paymentoptions"};
    private MethodChannel channel;
    private RecoveredGeckoSessions sessions;
    private GeckoSession current;
    private static String fixture(String key) {
        return "data:text/html," + Uri.encode("<meta name=viewport content='width=device-width'>"
            + "<body style='background:#153249;color:white;font:22px sans-serif;padding:22px'>"
            + "Offline GeckoView<br><b>" + key + "</b></body>");
    }
    private void emit(String name, String key) {
        Map<String,Object> args = new HashMap<>();
        args.put("sid", SID);
        args.put("url", key);
        channel.invokeMethod(name, args);
    }
    private void open() {
        if (current != null) return;
        current = sessions.getOrCreate(SID);
        current.setProgressDelegate(new GeckoSession.ProgressDelegate() {
            private String marker;
            @Override public void onPageStart(GeckoSession s, String uri) {
                if (s != current) return;
                marker = null;
                for (String key : PAGES) {
                    if (fixture(key).equals(uri)) {
                        marker = key;
                        emit("pageStarted", key);
                        return;
                    }
                }
            }
            @Override public void onPageStop(GeckoSession s, boolean success) {
                if (s != current || marker == null) return;
                String key = marker;
                marker = null;
                emit(success ? "pageFinished" : "fixtureFailed", key);
            }
        });
    }
    private void close() {
        current = null;
        if (sessions != null) sessions.closeSession(SID);
    }
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        sessions = new RecoveredGeckoSessions(GeckoRuntime.getDefault(getApplicationContext()));
        if (!sessions.registerOnce(engine.getPlatformViewsController().getRegistry())) {
            throw new IllegalStateException("Gecko registration failed");
        }
        channel = new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "recovery/runner14");
        channel.setMethodCallHandler((call, result) -> {
            if (!(call.arguments instanceof Map) || !Integer.valueOf(SID).equals(call.argument("sid"))) {
                result.error("sid", "Unexpected session", null); return;
            }
            if ("create".equals(call.method)) { open(); result.success(true); return; }
            if ("dispose".equals(call.method)) { close(); result.success(null); return; }
            if (current == null) { result.error("closed", "Session closed", null); return; }
            switch (call.method) {
                case "fixture":
                    Object index = call.argument("index");
                    if (!(index instanceof Integer) || (int)index < 0 || (int)index >= PAGES.length) {
                        result.error("index", "Unknown fixture", null); return;
                    }
                    current.loadUri(fixture(PAGES[(int)index]));
                    break;
                case "reload": current.reload(); break;
                case "goBack": current.goBack(); break;
                default: result.notImplemented(); return;
            }
            result.success(true);
        });
    }
    @Override public void cleanUpFlutterEngine(FlutterEngine engine) {
        if (channel != null) channel.setMethodCallHandler(null);
        close();
        super.cleanUpFlutterEngine(engine);
    }
}
