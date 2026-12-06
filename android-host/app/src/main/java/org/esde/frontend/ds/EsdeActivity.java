package org.esde.frontend.ds;

import android.content.Intent;
import android.content.pm.ResolveInfo;
import android.os.Bundle;
import android.util.Log;

import org.libsdl.app.SDLActivity;

/**
 * SDL2 Activity that loads the ES-DE native module and exposes the Java
 * platform methods called by PlatformUtilAndroid.cpp through JNI.
 */
public final class EsdeActivity extends SDLActivity {
    private static final String TAG = "ESDE-DualScreen";
    private AndroidPlatformBridge platformBridge;

    @Override
    protected String[] getLibraries() {
        return new String[] { "SDL2", "main" };
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        platformBridge = new AndroidPlatformBridge(this);
        try {
            nativeSetHomeApp(isDefaultHomeApp());
        } catch (UnsatisfiedLinkError error) {
            Log.e(TAG, "Native home-app bridge is not loaded", error);
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (platformBridge != null) {
            platformBridge.onNativeFrontendResume();
        }
        try {
            nativeSetHomeApp(isDefaultHomeApp());
        } catch (UnsatisfiedLinkError error) {
            Log.w(TAG, "Native lifecycle bridge is not available yet", error);
        }
    }

    private boolean isDefaultHomeApp() {
        Intent home = new Intent(Intent.ACTION_MAIN);
        home.addCategory(Intent.CATEGORY_HOME);
        ResolveInfo resolved = getPackageManager().resolveActivity(
                home, android.content.pm.PackageManager.MATCH_DEFAULT_ONLY);
        return resolved != null && resolved.activityInfo != null
                && getPackageName().equals(resolved.activityInfo.packageName);
    }

    public boolean checkConfigurationNeeded() {
        return platformBridge != null && platformBridge.checkConfigurationNeeded();
    }

    public boolean checkEmulatorInstalled(String packageName, String activityName) {
        return platformBridge != null
                && platformBridge.checkEmulatorInstalled(packageName, activityName);
    }

    public boolean checkNeedResourceCopy(String buildIdentifier) {
        return platformBridge == null || platformBridge.checkNeedResourceCopy(buildIdentifier);
    }

    public int checkRACoreInstalled(String packageName, String coreFile) {
        return platformBridge == null ? -1
                : platformBridge.checkRACoreInstalled(packageName, coreFile);
    }

    public int[] getBatteryStatus() {
        return platformBridge == null ? new int[] { -1, -1 } : platformBridge.getBatteryStatus();
    }

    public int getBluetoothStatus() {
        return platformBridge == null ? 0 : platformBridge.getBluetoothStatus();
    }

    public int getCellularStatus() {
        return platformBridge == null ? 0 : platformBridge.getCellularStatus();
    }

    public boolean getCreateSystemDirectories() {
        return platformBridge != null && platformBridge.getCreateSystemDirectories();
    }

    public String getExternalDirectory() {
        return platformBridge == null ? "" : platformBridge.getExternalDirectory();
    }

    public String[] getInstalledApps(boolean gamesOnly, boolean includeMedia) {
        return platformBridge == null ? new String[0]
                : platformBridge.getInstalledApps(gamesOnly, includeMedia);
    }

    public String getInternalDirectory() {
        return platformBridge == null ? getFilesDir().getAbsolutePath()
                : platformBridge.getInternalDirectory();
    }

    public int getWifiStatus() {
        return platformBridge == null ? 0 : platformBridge.getWifiStatus();
    }

    public int[] getWindowSize() {
        return platformBridge == null ? new int[] { 0, 0 } : platformBridge.getWindowSize();
    }

    public String getDeviceInfo() {
        return platformBridge == null ? android.os.Build.MODEL : platformBridge.getDeviceInfo();
    }

    public String getInternalDataDirectory() {
        return platformBridge == null ? getFilesDir().getAbsolutePath()
                : platformBridge.getInternalDataDirectory();
    }

    public String getAppDataDirectory() {
        return platformBridge == null ? "" : platformBridge.getAppDataDirectory();
    }

    public String getROMDirectory() {
        return platformBridge == null ? "" : platformBridge.getRomDirectory();
    }

    public int launchGame(String[] base, String[] strings, String[] stringArrays,
                          String[] integers, String[] booleans, String[] flags,
                          boolean launchOnOtherScreen) {
        return platformBridge == null ? -1
                : platformBridge.launchGame(base, strings, stringArrays, integers,
                        booleans, flags, launchOnOtherScreen);
    }

    public void setupFontFiles() {
        if (platformBridge != null) platformBridge.setupFontFiles();
    }

    public void setupLocalizationFiles() {
        if (platformBridge != null) platformBridge.setupLocalizationFiles();
    }

    public boolean setupResources(String buildIdentifier) {
        return platformBridge == null || platformBridge.setupResources(buildIdentifier);
    }

    public void startConfigurator() {
        if (platformBridge != null) platformBridge.startConfigurator();
    }

    public void onNativeFrontendResume() {
        if (platformBridge != null) platformBridge.onNativeFrontendResume();
    }

    public static native void nativeSetHold(boolean hold);
    public static native void nativeWaitForConfiguration();
    public static native void nativeSetHomeApp(boolean home);
    public static native void nativeSetResetTouchOverlay(boolean reset);
}
