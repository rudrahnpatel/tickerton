package com.tickerton.google;

import android.accounts.Account;
import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import com.google.android.gms.auth.api.identity.AuthorizationClient;
import com.google.android.gms.auth.api.identity.AuthorizationRequest;
import com.google.android.gms.auth.api.identity.AuthorizationResult;
import com.google.android.gms.auth.api.identity.ClearTokenRequest;
import com.google.android.gms.auth.api.identity.Identity;
import com.google.android.gms.common.api.ApiException;
import com.google.android.gms.common.api.CommonStatusCodes;
import com.google.android.gms.common.api.Scope;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;

/**
 * Asks Google Play services for a pass to the game's own folder in the player's Drive.
 * The game asks with authorize() and then looks for the answer with take(), which gives
 * "" while waiting, "t" and the pass, "c" if the player cancelled, "n" if Google wants to
 * ask the player again, "u" if this app is not registered with Google, or "e" and what went wrong.
 */
public class TickertonGoogle extends GodotPlugin {
    private static final int ASK = 7301;
    private String answer = "";

    public TickertonGoogle(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "TickertonGoogle";
    }

    private synchronized void say(String text) {
        answer = text;
    }

    @UsedByGodot
    public synchronized String take() {
        String a = answer;
        answer = "";
        return a;
    }

    /** With ask, the player picks an account. Without it, nothing is ever shown. */
    @UsedByGodot
    public void authorize(String scope, boolean ask, String account) {
        take();
        Activity activity = getActivity();
        if (activity == null) {
            say("eThe game is not on screen.");
            return;
        }
        activity.runOnUiThread(() -> {
            AuthorizationRequest.Builder b = AuthorizationRequest.builder()
                    .setRequestedScopes(Collections.singletonList(new Scope(scope)));
            if (ask) {
                b.setPrompt(AuthorizationRequest.Prompt.SELECT_ACCOUNT);
            } else if (account.contains("@")) {
                b.setAccount(new Account(account, "com.google"));
            }
            client(activity).authorize(b.build())
                    .addOnSuccessListener(activity, r -> {
                        if (!r.hasResolution()) {
                            got(r);
                        } else if (!ask) {
                            say("n");
                        } else {
                            try {
                                activity.startIntentSenderForResult(r.getPendingIntent().getIntentSender(), ASK, null, 0, 0, 0);
                            } catch (Exception e) {
                                say("e" + e.getMessage());
                            }
                        }
                    })
                    .addOnFailureListener(activity, this::failed);
        });
    }

    /** A pass that Drive no longer takes must also leave the phone's own store of them. */
    @UsedByGodot
    public void drop(String token) {
        Activity activity = getActivity();
        if (activity != null) {
            activity.runOnUiThread(() -> client(activity).clearToken(ClearTokenRequest.builder().setToken(token).build()));
        }
    }

    /** Whether Android lets this app hand over a new version of itself. */
    @UsedByGodot
    public boolean canInstall() {
        Activity activity = getActivity();
        return activity != null && (Build.VERSION.SDK_INT < 26 || activity.getPackageManager().canRequestPackageInstalls());
    }

    /** Opens the page in Android's settings where the player can allow that. */
    @UsedByGodot
    public void askInstall() {
        Activity activity = getActivity();
        if (activity != null && Build.VERSION.SDK_INT >= 26) {
            activity.runOnUiThread(() -> activity.startActivity(
                    new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + activity.getPackageName()))));
        }
    }

    @Override
    public void onMainActivityResult(int request, int result, Intent data) {
        Activity activity = getActivity();
        if (request != ASK || activity == null) {
            return;
        }
        if (result != Activity.RESULT_OK || data == null) {
            say("c");
            return;
        }
        try {
            got(client(activity).getAuthorizationResultFromIntent(data));
        } catch (ApiException e) {
            failed(e);
        }
    }

    private static AuthorizationClient client(Activity activity) {
        return Identity.getAuthorizationClient(activity);
    }

    private void got(AuthorizationResult r) {
        String token = r.getAccessToken();
        say(token == null || token.isEmpty() ? "eno pass came back" : "t" + token);
    }

    private void failed(Exception e) {
        int code = e instanceof ApiException ? ((ApiException) e).getStatusCode() : 0;
        if (code == CommonStatusCodes.CANCELED) {
            say("c");
        } else if (code == CommonStatusCodes.DEVELOPER_ERROR) {
            say("u");
        } else {
            say("e" + e.getMessage());
        }
    }
}
