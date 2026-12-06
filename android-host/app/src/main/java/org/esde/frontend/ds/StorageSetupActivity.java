package org.esde.frontend.ds;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.Settings;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

public final class StorageSetupActivity extends Activity {
    private static final int REQUEST_ALL_FILES = 4107;
    private EditText dataPath;
    private EditText romPath;
    private TextView accessStatus;
    private Button grantButton;
    private boolean saved;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(28, 28, 28, 28);

        TextView heading = new TextView(this);
        heading.setText("ES-DE DualScreen storage setup");
        heading.setTextSize(22);
        root.addView(heading);

        accessStatus = new TextView(this);
        accessStatus.setTextSize(15);
        root.addView(accessStatus);

        grantButton = new Button(this);
        grantButton.setText("Grant all files access");
        grantButton.setOnClickListener(view -> requestAllFilesAccess());
        root.addView(grantButton);

        dataPath = addPathField(root, "ES-DE data directory",
                AndroidPlatformBridge.defaultDataPath(this));
        romPath = addPathField(root, "ROM directory",
                AndroidPlatformBridge.defaultRomPath(this));

        TextView note = new TextView(this);
        note.setText("This build uses normal filesystem paths for ES-DE. Grant Android's all-files access permission, then choose writable directories. You can reuse an existing ROM folder.");
        note.setTextSize(13);
        root.addView(note);

        Button save = new Button(this);
        save.setText("Save and continue");
        save.setOnClickListener(view -> saveSelection());
        root.addView(save, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        setContentView(root);
        refreshPermissionState();
    }

    private EditText addPathField(LinearLayout root, String label, String initial) {
        TextView title = new TextView(this);
        title.setText(label);
        title.setTextSize(16);
        root.addView(title);

        EditText field = new EditText(this);
        field.setSingleLine(true);
        field.setText(initial);
        field.setSelectAllOnFocus(true);
        root.addView(field, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return field;
    }

    @Override
    protected void onResume() {
        super.onResume();
        refreshPermissionState();
    }

    private boolean hasAllFilesAccess() {
        return Build.VERSION.SDK_INT < 30 || Environment.isExternalStorageManager();
    }

    private void refreshPermissionState() {
        boolean granted = hasAllFilesAccess();
        accessStatus.setText(granted
                ? "All-files access: granted"
                : "All-files access: not granted. Android requires this special app permission for normal ROM filesystem paths.");
        grantButton.setVisibility(granted ? View.GONE : View.VISIBLE);
    }

    private void requestAllFilesAccess() {
        if (Build.VERSION.SDK_INT < 30) return;
        try {
            Intent intent = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:" + getPackageName()));
            startActivityForResult(intent, REQUEST_ALL_FILES);
        } catch (RuntimeException exception) {
            Toast.makeText(this, "Open Android Settings and enable All files access for ES-DE DualScreen.",
                    Toast.LENGTH_LONG).show();
        }
    }

    private void saveSelection() {
        if (!hasAllFilesAccess()) {
            Toast.makeText(this, "Grant all-files access before continuing.", Toast.LENGTH_LONG).show();
            return;
        }
        String data = dataPath.getText().toString().trim();
        String roms = romPath.getText().toString().trim();
        if (data.isEmpty() || roms.isEmpty()) {
            Toast.makeText(this, "Both directory paths are required.", Toast.LENGTH_LONG).show();
            return;
        }
        if (!AndroidPlatformBridge.saveStorageSelection(this, data, roms)) {
            Toast.makeText(this, "Could not create or write to one of the selected directories.",
                    Toast.LENGTH_LONG).show();
            return;
        }
        saved = true;
        Toast.makeText(this, "Storage configuration saved.", Toast.LENGTH_SHORT).show();
        EsdeActivity.nativeSetHold(false);
        finish();
    }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        if (!saved) {
            EsdeActivity.nativeSetHold(false);
        }
        super.onBackPressed();
    }
}
