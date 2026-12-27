package com.jpttechnologies.tatkalpro;

import android.app.Activity;
import android.app.AlertDialog;
import android.widget.EditText;
import defpackage.v60;
import java.util.ArrayList;
import org.mozilla.geckoview.AllowOrDeny;
import org.mozilla.geckoview.GeckoResult;
import org.mozilla.geckoview.GeckoSession;

/**
 * Reconstructed from defpackage.t60 and listeners m60, n60, o60, p60, q60, r60, s60.
 * Handles GeckoView alert, beforeunload, confirm/button, single/multi choice,
 * and text prompts using native Android AlertDialogs bound to v60.e (Activity ref).
 */
public final class GeckoPromptDelegate implements GeckoSession.PromptDelegate {
    private Activity activeActivity() {
        return (Activity) v60.e.get();
    }

    @Override
    public final GeckoResult<PromptResponse> onAlertPrompt(
            GeckoSession session, AlertPrompt prompt) {
        Activity activity = activeActivity();
        if (activity == null) {
            return GeckoResult.fromValue(prompt.dismiss());
        }
        GeckoResult<PromptResponse> result = new GeckoResult<>();
        new AlertDialog.Builder(activity)
                .setTitle(prompt.title)
                .setMessage(prompt.message)
                .setPositiveButton(android.R.string.ok, (d, w) -> result.complete(prompt.dismiss()))
                .setOnCancelListener(d -> result.complete(prompt.dismiss()))
                .show();
        return result;
    }

    @Override
    public final GeckoResult<PromptResponse> onBeforeUnloadPrompt(
            GeckoSession session, BeforeUnloadPrompt prompt) {
        return GeckoResult.fromValue(prompt.confirm(AllowOrDeny.ALLOW));
    }

    @Override
    public final GeckoResult<PromptResponse> onButtonPrompt(
            GeckoSession session, ButtonPrompt prompt) {
        Activity activity = activeActivity();
        if (activity == null) {
            return GeckoResult.fromValue(prompt.confirm(0));
        }
        GeckoResult<PromptResponse> result = new GeckoResult<>();
        new AlertDialog.Builder(activity)
                .setTitle(prompt.title)
                .setMessage(prompt.message)
                .setPositiveButton(android.R.string.ok, (d, w) -> result.complete(prompt.confirm(0)))
                .setNegativeButton(android.R.string.cancel, (d, w) -> result.complete(prompt.confirm(2)))
                .setOnCancelListener(d -> result.complete(prompt.confirm(2)))
                .show();
        return result;
    }

    @Override
    public final GeckoResult<PromptResponse> onChoicePrompt(
            GeckoSession session, ChoicePrompt prompt) {
        Activity activity = activeActivity();
        if (activity == null) {
            return GeckoResult.fromValue(prompt.dismiss());
        }
        ArrayList<ChoicePrompt.Choice> flattened = new ArrayList<>();
        for (ChoicePrompt.Choice item : prompt.choices) {
            if (item.items != null) {
                for (ChoicePrompt.Choice child : item.items) {
                    if (!child.separator) {
                        flattened.add(child);
                    }
                }
            } else if (!item.separator) {
                flattened.add(item);
            }
        }
        String[] labels = new String[flattened.size()];
        for (int i = 0; i < flattened.size(); i++) {
            labels[i] = flattened.get(i).label;
        }
        GeckoResult<PromptResponse> result = new GeckoResult<>();
        if (prompt.type == 3) {
            boolean[] checked = new boolean[flattened.size()];
            for (int i = 0; i < flattened.size(); i++) {
                checked[i] = flattened.get(i).selected;
            }
            new AlertDialog.Builder(activity)
                    .setTitle(prompt.title)
                    .setMultiChoiceItems(labels, checked, (d, which, isChecked) -> checked[which] = isChecked)
                    .setPositiveButton(android.R.string.ok, (d, w) -> {
                        ArrayList<String> selectedIds = new ArrayList<>();
                        for (int i = 0; i < flattened.size(); i++) {
                            if (checked[i]) {
                                selectedIds.add(flattened.get(i).id);
                            }
                        }
                        result.complete(prompt.confirm(selectedIds.toArray(new String[0])));
                    })
                    .setOnCancelListener(d -> result.complete(prompt.dismiss()))
                    .show();
            return result;
        }
        int selectedIndex = -1;
        for (int i = 0; i < flattened.size(); i++) {
            if (flattened.get(i).selected) {
                selectedIndex = i;
            }
        }
        new AlertDialog.Builder(activity)
                .setTitle(prompt.title)
                .setSingleChoiceItems(labels, selectedIndex, (d, which) -> {
                    result.complete(prompt.confirm(flattened.get(which)));
                    d.dismiss();
                })
                .setOnCancelListener(d -> result.complete(prompt.dismiss()))
                .show();
        return result;
    }

    @Override
    public final GeckoResult<PromptResponse> onTextPrompt(
            GeckoSession session, TextPrompt prompt) {
        Activity activity = activeActivity();
        if (activity == null) {
            return GeckoResult.fromValue(prompt.dismiss());
        }
        GeckoResult<PromptResponse> result = new GeckoResult<>();
        EditText input = new EditText(activity);
        if (prompt.defaultValue != null) {
            input.setText(prompt.defaultValue);
        }
        new AlertDialog.Builder(activity)
                .setTitle(prompt.title)
                .setMessage(prompt.message)
                .setView(input)
                .setPositiveButton(android.R.string.ok,
                        (d, w) -> result.complete(prompt.confirm(input.getText().toString())))
                .setNegativeButton(android.R.string.cancel,
                        (d, w) -> result.complete(prompt.dismiss()))
                .setOnCancelListener(d -> result.complete(prompt.dismiss()))
                .show();
        return result;
    }
}
