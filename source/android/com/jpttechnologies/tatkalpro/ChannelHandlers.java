package com.jpttechnologies.tatkalpro;

import android.content.ContentValues;
import android.net.Uri;
import android.os.Build;
import android.provider.MediaStore;
import defpackage.a20;
import defpackage.p11;
import defpackage.q11;
import defpackage.zh0;
import java.io.OutputStream;
import java.util.concurrent.ExecutorService;

/** Review source. Two branches of dm0.l and the rail handler in yv0.l. */
public final class ChannelHandlers {
    private ChannelHandlers() {}

    public static void rail(zh0 call, a20 result) {
        ExecutorService queue = q11.a;
        String method = (String) call.i;
        if (method.equals("pnr")) {
            queue.execute(new p11((String) call.A("pnr"), result, 1));
        } else if (method.equals("ntes")) {
            queue.execute(new p11((String) call.A("q"), result, 0));
        } else {
            result.a();
        }
    }

    public static void screen(MainActivity activity, zh0 call, a20 result) {
        if (Boolean.TRUE.equals(call.A("on"))) {
            activity.getWindow().addFlags(0x80);
        } else {
            activity.getWindow().clearFlags(0x80);
        }
        result.c(Boolean.TRUE);
    }

    public static void image(MainActivity activity, zh0 call, a20 result) {
        byte[] bytes = (byte[]) call.A("bytes");
        String name = (String) call.A("name");
        if (name == null) name = "TatkalPro_QR.png";
        String action = (String) call.A("action");
        if (action == null) action = "share";
        String message;
        if (bytes == null) {
            message = "error:no_image";
        } else if (!action.equals("save")) {
            message = activity.n(name, bytes);
        } else {
            try {
                if (Build.VERSION.SDK_INT < 29) {
                    message = activity.n(name, bytes);
                } else {
                    ContentValues values = new ContentValues();
                    values.put("_display_name", name);
                    values.put("mime_type", "image/png");
                    values.put("relative_path", "Pictures/TatkalPro");
                    Uri uri = activity.getContentResolver().insert(
                            MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values);
                    if (uri == null) {
                        message = "error:no_uri";
                    } else {
                        try (OutputStream stream = activity.getContentResolver().openOutputStream(uri)) {
                            if (stream == null) {
                                message = "error:no_stream";
                            } else {
                                stream.write(bytes);
                                message = "ok";
                            }
                        }
                    }
                }
            } catch (Exception e) {
                message = "error:" + e.getMessage();
            }
        }
        result.c(message);
    }
}
