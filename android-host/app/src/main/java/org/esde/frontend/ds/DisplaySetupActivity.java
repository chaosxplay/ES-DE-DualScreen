package org.esde.frontend.ds;

import android.app.Activity;
import android.os.Bundle;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import java.util.List;

public final class DisplaySetupActivity extends Activity {
    private Spinner upperSpinner;
    private Spinner lowerSpinner;
    private RadioButton defaultLayout;
    private RadioButton inverseLayout;
    private List<DualDisplayManager.DisplayInfo> displays;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        displays = DualDisplayManager.getDisplays(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(28, 28, 28, 28);

        TextView heading = new TextView(this);
        heading.setText("Dual-screen configuration");
        heading.setTextSize(22);
        root.addView(heading);

        TextView description = new TextView(this);
        description.setText("Select which detected Android display is physically upper and lower. Display IDs are discovered at runtime.");
        description.setTextSize(14);
        root.addView(description);

        if (displays.size() < 2) {
            TextView noSecond = new TextView(this);
            noSecond.setText("Only one active display was detected.");
            root.addView(noSecond);
            setContentView(root);
            return;
        }

        upperSpinner = addDisplaySpinner(root, "Upper display");
        lowerSpinner = addDisplaySpinner(root, "Lower display");

        int upperId = DualDisplayManager.getUpperDisplayId(this);
        int lowerId = DualDisplayManager.getLowerDisplayId(this);
        upperSpinner.setSelection(indexOf(upperId));
        lowerSpinner.setSelection(indexOf(lowerId));

        TextView layoutLabel = new TextView(this);
        layoutLabel.setText("Application layout");
        layoutLabel.setTextSize(18);
        root.addView(layoutLabel);

        RadioGroup layouts = new RadioGroup(this);
        layouts.setOrientation(RadioGroup.VERTICAL);
        defaultLayout = new RadioButton(this);
        defaultLayout.setText("ES-DE upper / Companion lower");
        inverseLayout = new RadioButton(this);
        inverseLayout.setText("Companion upper / ES-DE lower");
        layouts.addView(defaultLayout);
        layouts.addView(inverseLayout);
        root.addView(layouts);

        if (DualDisplayManager.getLayout(this)
                == DualDisplayManager.Layout.ESDE_UPPER_COMPANION_LOWER) {
            defaultLayout.setChecked(true);
        } else {
            inverseLayout.setChecked(true);
        }

        Button save = new Button(this);
        save.setText("Save screen configuration");
        save.setOnClickListener(view -> saveSettings());
        root.addView(save, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        setContentView(root);
    }

    private Spinner addDisplaySpinner(LinearLayout root, String label) {
        TextView title = new TextView(this);
        title.setText(label);
        title.setTextSize(16);
        root.addView(title);

        Spinner spinner = new Spinner(this);
        ArrayAdapter<DualDisplayManager.DisplayInfo> adapter = new ArrayAdapter<>(
                this, android.R.layout.simple_spinner_item, displays);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spinner.setAdapter(adapter);
        root.addView(spinner, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return spinner;
    }

    private int indexOf(int displayId) {
        for (int i = 0; i < displays.size(); i++) {
            if (displays.get(i).id == displayId) return i;
        }
        return 0;
    }

    private void saveSettings() {
        DualDisplayManager.DisplayInfo upper =
                (DualDisplayManager.DisplayInfo) upperSpinner.getSelectedItem();
        DualDisplayManager.DisplayInfo lower =
                (DualDisplayManager.DisplayInfo) lowerSpinner.getSelectedItem();
        if (upper == null || lower == null || upper.id == lower.id) {
            Toast.makeText(this, "Choose two different displays.", Toast.LENGTH_LONG).show();
            return;
        }

        try {
            DualDisplayManager.setPhysicalDisplayMapping(this, upper.id, lower.id);
            DualDisplayManager.setLayout(this, defaultLayout.isChecked()
                    ? DualDisplayManager.Layout.ESDE_UPPER_COMPANION_LOWER
                    : DualDisplayManager.Layout.COMPANION_UPPER_ESDE_LOWER);
            Toast.makeText(this,
                    "Saved. Restart ES-DE DualScreen to apply the new display assignment.",
                    Toast.LENGTH_LONG).show();
            finish();
        } catch (IllegalArgumentException exception) {
            Toast.makeText(this, exception.getMessage(), Toast.LENGTH_LONG).show();
        }
    }
}
