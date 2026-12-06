package org.esde.frontend.ds;

import android.app.Activity;
import android.app.ActivityOptions;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothManager;
import android.content.ActivityNotFoundException;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.Uri;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Environment;
import android.os.Looper;
import android.provider.Settings;
import android.util.Log;
import android.view.Display;
import android.graphics.Point;

import java.io.File;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.lang.reflect.Field;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

final class AndroidPlatformBridge {
    private static final String TAG = "ESDE-Android";
    private static final String PREFS = "esde_android_platform";
    private static final String KEY_DATA = "data_directory";
    private static final String KEY_ROMS = "rom_directory";
    private static final String KEY_BUILD = "resource_build";
    private static final String KEY_CREATE_SYSTEM_DIRS = "create_system_directories";

    private final EsdeActivity activity;
    private final Context appContext;

    AndroidPlatformBridge(EsdeActivity activity) {
        this.activity = activity;
        this.appContext = activity.getApplicationContext();
    }

    private SharedPreferences preferences() {
        return appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private File defaultDataDirectory() {
        return new File(Environment.getExternalStorageDirectory(), "ES-DE-DualScreen");
    }

    private File defaultRomDirectory() {
        return new File(Environment.getExternalStorageDirectory(), "ROMs");
    }

    private File dataDirectory() {
        return new File(preferences().getString(KEY_DATA, defaultDataDirectory().getAbsolutePath()));
    }

    private File romDirectory() {
        return new File(preferences().getString(KEY_ROMS, defaultRomDirectory().getAbsolutePath()));
    }

    private boolean hasAllFilesAccess() {
        return Build.VERSION.SDK_INT < 30 || Environment.isExternalStorageManager();
    }

    private boolean usableDirectory(File directory) {
        return directory.isDirectory() && directory.canRead() && directory.canWrite();
    }

    boolean checkConfigurationNeeded() {
        return !hasAllFilesAccess() || !usableDirectory(dataDirectory())
                || !usableDirectory(romDirectory());
    }

    void startConfigurator() {
        activity.runOnUiThread(() -> {
            Intent intent = new Intent(activity, StorageSetupActivity.class);
            intent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
            activity.startActivity(intent);
        });
    }

    String getInternalDataDirectory() {
        return activity.getFilesDir().getAbsolutePath();
    }

    String getInternalDirectory() {
        File parent = activity.getFilesDir().getParentFile();
        return parent != null && parent.getParentFile() != null
                ? parent.getParentFile().getAbsolutePath() : activity.getFilesDir().getAbsolutePath();
    }

    @SuppressWarnings("deprecation")
    String getExternalDirectory() {
        return Environment.getExternalStorageDirectory().getAbsolutePath();
    }

    String getAppDataDirectory() {
        return dataDirectory().getAbsolutePath();
    }

    String getRomDirectory() {
        String path = romDirectory().getAbsolutePath();
        return path.endsWith("/") ? path : path + "/";
    }

    boolean getCreateSystemDirectories() {
        boolean result = preferences().getBoolean(KEY_CREATE_SYSTEM_DIRS, false);
        preferences().edit().remove(KEY_CREATE_SYSTEM_DIRS).apply();
        return result;
    }

    boolean checkNeedResourceCopy(String buildIdentifier) {
        File dataRoot = dataDirectory();
        return !buildIdentifier.equals(preferences().getString(KEY_BUILD, ""))
                || !new File(dataRoot, "resources").isDirectory()
                || !new File(dataRoot, "themes").isDirectory()
                || !new File(activity.getFilesDir(), "fonts").isDirectory()
                || !new File(activity.getFilesDir(), "locale").isDirectory();
    }

    void setupFontFiles() {
        try {
            copyAssetTree("fonts", new File(activity.getFilesDir(), "fonts"));
        } catch (IOException exception) {
            Log.e(TAG, "Could not copy bundled font assets", exception);
        }
    }

    void setupLocalizationFiles() {
        try {
            copyAssetTree("locale", new File(activity.getFilesDir(), "locale"));
        } catch (IOException exception) {
            Log.e(TAG, "Could not copy bundled locale assets", exception);
        }
    }

    boolean setupResources(String buildIdentifier) {
        try {
            File root = dataDirectory();
            if (!root.exists() && !root.mkdirs()) {
                throw new IOException("Cannot create application data directory: " + root);
            }
            copyAssetTree("resources", new File(root, "resources"));
            copyAssetTree("themes", new File(root, "themes"));
            if (!new File(activity.getFilesDir(), "fonts").isDirectory()
                    || !new File(activity.getFilesDir(), "locale").isDirectory()) {
                throw new IOException("Bundled fonts or locale assets are missing");
            }
            preferences().edit().putString(KEY_BUILD, buildIdentifier).apply();
            return false;
        } catch (IOException exception) {
            Log.e(TAG, "Resource installation failed", exception);
            return true;
        }
    }

    private void copyAssetTree(String assetPath, File destination) throws IOException {
        String[] children;
        try {
            children = activity.getAssets().list(assetPath);
        } catch (IOException exception) {
            children = new String[0];
        }

        if (children != null && children.length > 0) {
            if (!destination.isDirectory() && !destination.mkdirs()) {
                throw new IOException("Cannot create directory: " + destination);
            }
            for (String child : children) {
                copyAssetTree(assetPath + "/" + child, new File(destination, child));
            }
            return;
        }

        try (InputStream input = activity.getAssets().open(assetPath)) {
            File parent = destination.getParentFile();
            if (parent != null && !parent.isDirectory() && !parent.mkdirs()) {
                throw new IOException("Cannot create directory: " + parent);
            }
            try (OutputStream output = new java.io.FileOutputStream(destination)) {
                byte[] buffer = new byte[65536];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    output.write(buffer, 0, count);
                }
            }
        } catch (FileNotFoundException exception) {
            throw new IOException("Missing bundled asset: " + assetPath, exception);
        }
    }

    boolean checkEmulatorInstalled(String packageName, String activityName) {
        try {
            PackageManager pm = activity.getPackageManager();
            if (activityName == null || activityName.isEmpty()) {
                getPackageInfo(pm, packageName);
                return true;
            }
            String className = activityName.startsWith(".")
                    ? packageName + activityName
                    : (activityName.contains(".") ? activityName : packageName + "." + activityName);
            pm.getActivityInfo(new ComponentName(packageName, className), 0);
            return true;
        } catch (PackageManager.NameNotFoundException | RuntimeException exception) {
            return false;
        }
    }

    private PackageInfo getPackageInfo(PackageManager pm, String packageName)
            throws PackageManager.NameNotFoundException {
        if (Build.VERSION.SDK_INT >= 33) {
            return pm.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0));
        }
        //noinspection deprecation
        return pm.getPackageInfo(packageName, 0);
    }

    int checkRACoreInstalled(String packageName, String coreFile) {
        // The experimental RetroArch core query is optional. Return the upstream
        // "unknown/timeout" code so a package/provider variation never blocks launch.
        return -1;
    }

    String[] getInstalledApps(boolean gamesOnly, boolean includeMedia) {
        PackageManager pm = activity.getPackageManager();
        List<ApplicationInfo> apps;
        if (Build.VERSION.SDK_INT >= 33) {
            apps = pm.getInstalledApplications(PackageManager.ApplicationInfoFlags.of(
                    PackageManager.GET_META_DATA));
        } else {
            //noinspection deprecation
            apps = pm.getInstalledApplications(PackageManager.GET_META_DATA);
        }
        List<String[]> rows = new ArrayList<>();
        for (ApplicationInfo info : apps) {
            if (gamesOnly && info.category != ApplicationInfo.CATEGORY_GAME) continue;
            String label = String.valueOf(pm.getApplicationLabel(info));
            rows.add(new String[] { label, info.packageName });
        }
        rows.sort(Comparator.comparing(row -> row[0].toLowerCase(java.util.Locale.ROOT)));
        List<String> flattened = new ArrayList<>();
        for (String[] row : rows) {
            flattened.add(row[0]);
            flattened.add(row[1]);
        }
        return flattened.toArray(new String[0]);
    }

    int getBluetoothStatus() {
        try {
            BluetoothManager manager =
                    (BluetoothManager) appContext.getSystemService(Context.BLUETOOTH_SERVICE);
            BluetoothAdapter adapter = manager == null ? null : manager.getAdapter();
            return adapter != null && adapter.isEnabled() ? 1 : 0;
        } catch (SecurityException exception) {
            return 0;
        }
    }

    private NetworkCapabilities activeCapabilities() {
        ConnectivityManager manager =
                (ConnectivityManager) appContext.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (manager == null) return null;
        Network network = manager.getActiveNetwork();
        return network == null ? null : manager.getNetworkCapabilities(network);
    }

    int getWifiStatus() {
        NetworkCapabilities capabilities = activeCapabilities();
        return capabilities != null && capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
                ? 1 : 0;
    }

    int getCellularStatus() {
        NetworkCapabilities capabilities = activeCapabilities();
        return capabilities != null
                && capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ? 1 : 0;
    }

    int[] getBatteryStatus() {
        Intent battery = appContext.registerReceiver(null,
                new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        if (battery == null) return new int[] { -1, -1 };
        int level = battery.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
        int scale = battery.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
        int status = battery.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
        if (level < 0 || scale <= 0) return new int[] { -1, -1 };
        int percent = Math.round(level * 100.0f / scale);
        int charging = (status == BatteryManager.BATTERY_STATUS_CHARGING
                || status == BatteryManager.BATTERY_STATUS_FULL) ? 1 : 0;
        return new int[] { charging, percent };
    }

    int[] getWindowSize() {
        Point size = new Point();
        activity.getWindowManager().getDefaultDisplay().getSize(size);
        return new int[] { size.x, size.y };
    }

    String getDeviceInfo() {
        return Build.MANUFACTURER + " " + Build.MODEL + " (Android API " + Build.VERSION.SDK_INT + ")";
    }

    void onNativeFrontendResume() {
        DualDisplayManager.refresh(activity);
    }

    int launchGame(String[] base, String[] stringExtras, String[] stringArrayExtras,
                   String[] integerExtras, String[] booleanExtras, String[] activityFlags,
                   boolean launchOnOtherScreen) {
        if (base == null || base.length < 8) return -1;
        final Intent intent;
        try {
            String packageName = base[0];
            String activityName = base[1];
            String action = base[2];
            intent = new Intent(action == null || action.isEmpty() ? Intent.ACTION_MAIN : action);
            if (packageName != null && !packageName.isEmpty()) {
                if (activityName != null && !activityName.isEmpty()) {
                    String className = activityName.startsWith(".") ? packageName + activityName
                            : (activityName.contains(".") ? activityName : packageName + "." + activityName);
                    intent.setComponent(new ComponentName(packageName, className));
                } else {
                    intent.setPackage(packageName);
                    intent.addCategory(Intent.CATEGORY_LAUNCHER);
                }
            }
            if (base[3] != null && !base[3].isEmpty()) intent.addCategory(base[3]);
            String mime = base[4];
            String data = base[5];
            if (data != null && !data.isEmpty()) {
                Uri uri = Uri.parse(data);
                if (mime != null && !mime.isEmpty()) intent.setDataAndType(uri, mime);
                else intent.setData(uri);
            } else if (mime != null && !mime.isEmpty()) {
                intent.setType(mime);
            }

            addStringExtras(intent, stringExtras);
            addStringArrayExtras(intent, stringArrayExtras);
            addIntegerExtras(intent, integerExtras);
            addBooleanExtras(intent, booleanExtras);
            intent.addFlags(parseActivityFlags(activityFlags));
        } catch (RuntimeException exception) {
            Log.e(TAG, "Invalid Android game launch intent", exception);
            return -1;
        }

        AtomicInteger result = new AtomicInteger(-1);
        CountDownLatch completed = new CountDownLatch(1);
        Runnable launch = () -> {
            try {
                if (launchOnOtherScreen) {
                    int targetDisplay = DualDisplayManager.getCompanionDisplayId(activity);
                    int currentDisplay = activity.getWindowManager().getDefaultDisplay().getDisplayId();
                    if (targetDisplay >= 0 && targetDisplay != currentDisplay) {
                        ActivityOptions options = ActivityOptions.makeBasic();
                        options.setLaunchDisplayId(targetDisplay);
                        activity.startActivity(intent, options.toBundle());
                    } else {
                        activity.startActivity(intent);
                    }
                } else {
                    activity.startActivity(intent);
                }
                result.set(0);
            } catch (RuntimeException exception) {
                Log.e(TAG, "Android game launch failed", exception);
                result.set(-1);
            } finally {
                completed.countDown();
            }
        };

        if (Looper.myLooper() == Looper.getMainLooper()) {
            launch.run();
        } else {
            activity.runOnUiThread(launch);
            try {
                if (!completed.await(8, TimeUnit.SECONDS)) return -1;
            } catch (InterruptedException exception) {
                Thread.currentThread().interrupt();
                return -1;
            }
        }
        return result.get();
    }

    private void addStringExtras(Intent intent, String[] values) {
        if (values == null) return;
        for (int i = 0; i + 1 < values.length; i += 2) {
            intent.putExtra(values[i], values[i + 1]);
        }
    }

    private void addStringArrayExtras(Intent intent, String[] values) {
        if (values == null) return;
        for (int i = 0; i + 1 < values.length; i += 2) {
            String value = values[i + 1];
            String[] parts = value.split("[,;]");
            intent.putExtra(values[i], parts);
        }
    }

    private void addIntegerExtras(Intent intent, String[] values) {
        if (values == null) return;
        for (int i = 0; i + 1 < values.length; i += 2) {
            try {
                intent.putExtra(values[i], Integer.parseInt(values[i + 1]));
            } catch (NumberFormatException exception) {
                Log.w(TAG, "Skipping invalid integer extra: " + values[i]);
            }
        }
    }

    private void addBooleanExtras(Intent intent, String[] values) {
        if (values == null) return;
        for (int i = 0; i + 1 < values.length; i += 2) {
            intent.putExtra(values[i], Boolean.parseBoolean(values[i + 1]));
        }
    }

    private int parseActivityFlags(String[] values) {
        int flags = 0;
        if (values == null) return flags;
        for (String value : values) {
            try {
                if (value.startsWith("0x")) {
                    flags |= (int) Long.parseLong(value.substring(2), 16);
                } else if (value.matches("\\d+")) {
                    flags |= Integer.parseInt(value);
                } else {
                    String name = value.startsWith("FLAG_ACTIVITY_")
                            ? value : "FLAG_ACTIVITY_" + value;
                    Field field = Intent.class.getField(name);
                    flags |= field.getInt(null);
                }
            } catch (ReflectiveOperationException | NumberFormatException exception) {
                Log.w(TAG, "Skipping unknown activity flag: " + value);
            }
        }
        return flags;
    }

    static boolean saveStorageSelection(Context context, String dataPath, String romPath) {
        File data = new File(dataPath.trim());
        File roms = new File(romPath.trim());
        if (!data.isAbsolute() || !roms.isAbsolute()) return false;
        try {
            if ((!data.isDirectory() && !data.mkdirs()) || (!roms.isDirectory() && !roms.mkdirs())) {
                return false;
            }
            if (!data.canRead() || !data.canWrite() || !roms.canRead() || !roms.canWrite()) {
                return false;
            }
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                    .putString(KEY_DATA, data.getCanonicalPath())
                    .putString(KEY_ROMS, roms.getCanonicalPath())
                    .apply();
            return true;
        } catch (IOException exception) {
            Log.e(TAG, "Cannot save storage selection", exception);
            return false;
        }
    }

    static String defaultDataPath(Context context) {
        return new File(Environment.getExternalStorageDirectory(), "ES-DE-DualScreen").getAbsolutePath();
    }

    static String defaultRomPath(Context context) {
        return new File(Environment.getExternalStorageDirectory(), "ROMs").getAbsolutePath();
    }
}
