package defpackage;

/** Reconstructed from Lb60;. PaymentKeepAlive.onDestroy queues this with false. */
public final class b60 implements Runnable {
    public final boolean h;

    public b60(boolean active) {
        h = active;
    }

    @Override public final void run() {
        boolean active = h;
        for (Object item : v60.g.values()) {
            u60 entry = (u60) item;
            try {
                entry.b.setPriorityHint(active ? 1 : 0);
                if (active) entry.b.setActive(true);
            } catch (Throwable ignored) {
                // DEX catch-all returns to Iterator.hasNext for the next entry.
            }
        }
    }
}
