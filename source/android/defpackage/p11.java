package defpackage;

import android.os.Handler;

/**
 * Reconstructed P11 review source for the 6-case Runnable dispatcher `p11`
 * invoked by `ChannelHandlers.rail` (`tatkalpro/rail`: `"pnr"` / `"ntes"`).
 *
 * Verified structurally against `p11.smali` / JADX decompilation.
 * Network implementation inside `q11` (`e`/`f`) is intentionally omitted
 * from public recovery source (no live railway calls or embedded keys).
 */
public final class p11 implements Runnable {
    public final int h;
    public final String i;
    public final a20 j;

    public p11(a20 result, String payload, int mode) {
        this.h = mode;
        this.j = result;
        this.i = payload;
    }

    public p11(String query, a20 result, int mode) {
        this.h = mode;
        this.i = query;
        this.j = result;
    }

    @Override
    public void run() {
        switch (this.h) {
            case 0: {
                Handler handler = q11.b;
                try {
                    handler.post(new p11(this.j, q11.e(this.i), 4));
                } catch (Exception e) {
                    handler.post(new p11(this.j, String.valueOf(e.getMessage()), 5));
                }
                break;
            }
            case 1: {
                Handler handler = q11.b;
                try {
                    handler.post(new p11(this.j, q11.f(this.i), 2));
                } catch (Exception e) {
                    handler.post(new p11(this.j, String.valueOf(e.getMessage()), 3));
                }
                break;
            }
            case 2:
                this.j.c(this.i);
                break;
            case 3:
                this.j.b("pnr", this.i, null);
                break;
            case 4:
                this.j.c(this.i);
                break;
            default:
                this.j.b("ntes", this.i, null);
                break;
        }
    }
}
