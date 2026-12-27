package com.jpttechnologies.tatkalpro;

import android.content.Intent;
import android.net.Uri;
import android.view.View;
import android.view.ViewGroup;
import androidx.core.content.FileProvider;
import defpackage.u00;
import java.io.File;
import java.io.FileOutputStream;
import org.mozilla.geckoview.GeckoView;

// Review source for the release DEX. See RECOVERY_TESTING.md for the javac classpath.
public final class MainActivity extends u00 {
    public static final int o = 0;
    public final String m = "tatkalpro/native_tap";
    public final String n = "tatkalpro/device";

    public static GeckoView m(View view) {
        if (view instanceof GeckoView) return (GeckoView) view;
        if (!(view instanceof ViewGroup)) return null;
        ViewGroup parent = (ViewGroup) view;
        int count = parent.getChildCount();
        for (int i = 0; i < count; i++) {
            View child = parent.getChildAt(i);
            child.getClass();
            GeckoView match = m(child);
            if (match != null) return match;
        }
        return null;
    }

    public final String n(String fileName, byte[] png) {
        try {
            File qr = new File(getCacheDir(), "qr");
            qr.mkdirs();
            File image = new File(qr, fileName);
            // The DEX catch-all calls ea0.h(stream, failure) before rethrowing.
            try (FileOutputStream stream = new FileOutputStream(image)) {
                stream.write(png);
            }
            Uri uri = FileProvider.c(this, getPackageName() + ".fileprovider", image);
            Intent send = new Intent(Intent.ACTION_SEND).setType("image/png")
                    .putExtra(Intent.EXTRA_STREAM, uri)
                    .putExtra(Intent.EXTRA_TEXT, "Scan this QR with any UPI app to pay for the train ticket.")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            send.getClass();
            startActivity(Intent.createChooser(send, "Share payment QR")
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            return "ok";
        } catch (Exception error) {
            return "error:" + error.getMessage();
        }
    }
}
