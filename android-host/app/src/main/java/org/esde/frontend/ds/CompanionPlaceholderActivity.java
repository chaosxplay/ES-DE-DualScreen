package org.esde.frontend.ds;

import android.app.Activity;
import android.os.Bundle;
import android.view.Gravity;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

/** Temporary display-routing test UI; replace with the integrated Companion activity. */
public final class CompanionPlaceholderActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(32, 32, 32, 32);

        TextView title = new TextView(this);
        title.setText("ES-DE DualScreen");
        title.setTextSize(24);
        title.setGravity(Gravity.CENTER);
        root.addView(title, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        TextView details = new TextView(this);
        details.setText("Companion integration placeholder\nCurrent display: "
                + getWindowManager().getDefaultDisplay().getDisplayId()
                + "\n\nTemporary UI to validate secondary-display placement.");
        details.setTextSize(16);
        details.setGravity(Gravity.CENTER);
        root.addView(details, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        Button swap = new Button(this);
        swap.setText("Switch screen layout");
        swap.setOnClickListener(view -> {
            DualDisplayManager.Layout current = DualDisplayManager.getLayout(this);
            DualDisplayManager.setLayout(this,
                    current == DualDisplayManager.Layout.ESDE_UPPER_COMPANION_LOWER
                            ? DualDisplayManager.Layout.COMPANION_UPPER_ESDE_LOWER
                            : DualDisplayManager.Layout.ESDE_UPPER_COMPANION_LOWER);
            android.content.Intent restart =
                    new android.content.Intent(this, LauncherActivity.class);
            restart.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK
                    | android.content.Intent.FLAG_ACTIVITY_CLEAR_TASK);
            startActivity(restart);
        });
        root.addView(swap, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        Button configure = new Button(this);
        configure.setText("Configure physical displays");
        configure.setOnClickListener(view ->
                startActivity(new android.content.Intent(this, DisplaySetupActivity.class)));
        root.addView(configure, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        setContentView(root);
    }
}
