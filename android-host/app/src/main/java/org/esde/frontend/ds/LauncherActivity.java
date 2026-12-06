package org.esde.frontend.ds;

import android.app.Activity;
import android.os.Bundle;
import android.view.Display;
import android.widget.Toast;

public final class LauncherActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        DualDisplayManager.refresh(this);
        int esdeDisplay = DualDisplayManager.getEsdeDisplayId(this);
        int companionDisplay = DualDisplayManager.getCompanionDisplayId(this);

        if (companionDisplay != Display.INVALID_DISPLAY && companionDisplay >= 0) {
            DualDisplayManager.launchOnDisplay(
                    this, CompanionPlaceholderActivity.class, companionDisplay);
        } else {
            Toast.makeText(this,
                    "Only one display is available; Companion is not shown.",
                    Toast.LENGTH_LONG).show();
        }

        boolean launched = DualDisplayManager.launchOnDisplay(this, EsdeActivity.class, esdeDisplay);
        if (!launched) {
            startActivity(new android.content.Intent(this, EsdeActivity.class));
        }
        finish();
    }
}
