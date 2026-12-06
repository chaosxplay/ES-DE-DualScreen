package org.esde.frontend.ds;

import android.app.Activity;
import android.app.ActivityOptions;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.view.Display;
import android.widget.Toast;

public final class LauncherActivity extends Activity {
    private static final String COMPANION_ACTIVITY =
            "com.esde.companion.ui.MainActivity";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        DualDisplayManager.refresh(this);
        int esdeDisplay = DualDisplayManager.getEsdeDisplayId(this);
        int companionDisplay = DualDisplayManager.getCompanionDisplayId(this);

        if (companionDisplay != Display.INVALID_DISPLAY && companionDisplay >= 0) {
            launchCompanion(companionDisplay);
        } else {
            Toast.makeText(this,
                    "Only one display is available; Companion is not shown.",
                    Toast.LENGTH_LONG).show();
        }

        boolean launched = DualDisplayManager.launchOnDisplay(
                this, EsdeActivity.class, esdeDisplay);
        if (!launched) {
            startActivity(new Intent(this, EsdeActivity.class));
        }
        finish();
    }

    private void launchCompanion(int displayId) {
        Intent intent = new Intent();
        intent.setClassName(getPackageName(), COMPANION_ACTIVITY);
        try {
            ActivityOptions options = ActivityOptions.makeBasic();
            options.setLaunchDisplayId(displayId);
            startActivity(intent, options.toBundle());
        } catch (ActivityNotFoundException exception) {
            // Host-only probes intentionally omit the Companion module.
            DualDisplayManager.launchOnDisplay(
                    this, CompanionPlaceholderActivity.class, displayId);
        } catch (RuntimeException exception) {
            android.util.Log.e("ESDE-DualDisplay",
                    "Could not launch Companion on display " + displayId, exception);
            DualDisplayManager.launchOnDisplay(
                    this, CompanionPlaceholderActivity.class, displayId);
        }
    }
}
