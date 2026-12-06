package org.esde.frontend.ds;

import android.app.Activity;
import android.app.ActivityOptions;
import android.content.Context;
import android.content.Intent;
import android.hardware.display.DisplayManager;
import android.view.Display;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;

/** Maps logical upper/lower roles to runtime Android display IDs. */
public final class DualDisplayManager {
    public enum Layout {
        ESDE_UPPER_COMPANION_LOWER,
        COMPANION_UPPER_ESDE_LOWER
    }

    public static final class DisplayInfo {
        public final int id;
        public final String name;
        public final int flags;
        public final int state;
        public final int width;
        public final int height;

        DisplayInfo(Display display) {
            id = display.getDisplayId();
            name = display.getName();
            flags = display.getFlags();
            state = display.getState();
            width = display.getMode().getPhysicalWidth();
            height = display.getMode().getPhysicalHeight();
        }

        @Override
        public String toString() {
            return "Display " + id + " — " + name + " (" + width + "×" + height + ")";
        }
    }

    private static final String PREFS = "dual_display_settings";
    private static final String KEY_UPPER = "upper_display_id";
    private static final String KEY_LOWER = "lower_display_id";
    private static final String KEY_LAYOUT = "layout";
    // Shared contract consumed by the integrated Companion library.
    private static final String KEY_ESDE_DISPLAY = "esde_display_id";
    private static final String KEY_COMPANION_DISPLAY = "companion_display_id";

    private DualDisplayManager() {}

    public static List<DisplayInfo> getDisplays(Context context) {
        DisplayManager manager =
                (DisplayManager) context.getSystemService(Context.DISPLAY_SERVICE);
        Display[] displays = manager == null ? new Display[0] : manager.getDisplays();
        Arrays.sort(displays, Comparator.comparingInt(Display::getDisplayId));
        List<DisplayInfo> result = new ArrayList<>();
        for (Display display : displays) {
            if (display != null && display.getState() != Display.STATE_UNKNOWN) {
                result.add(new DisplayInfo(display));
            }
        }
        return result;
    }

    public static synchronized void refresh(Context context) {
        List<DisplayInfo> displays = getDisplays(context);
        if (displays.isEmpty()) return;

        int upper = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getInt(KEY_UPPER, Display.DEFAULT_DISPLAY);
        int lower = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getInt(KEY_LOWER, -1);

        if (!contains(displays, upper) || !contains(displays, lower) || upper == lower) {
            int defaultId = Display.DEFAULT_DISPLAY;
            int secondaryId = -1;
            for (DisplayInfo info : displays) {
                if (info.id != defaultId) {
                    secondaryId = info.id;
                    break;
                }
            }
            upper = contains(displays, defaultId) ? defaultId : displays.get(0).id;
            lower = secondaryId;
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    .edit().putInt(KEY_UPPER, upper).putInt(KEY_LOWER, lower).apply();
        }

        persistLogicalDisplayIds(context, upper, lower);
    }

    private static void persistLogicalDisplayIds(Context context, int upper, int lower) {
        Layout layout = getLayout(context);
        int esde = layout == Layout.ESDE_UPPER_COMPANION_LOWER ? upper : lower;
        int companion = layout == Layout.ESDE_UPPER_COMPANION_LOWER ? lower : upper;
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_ESDE_DISPLAY, esde)
                .putInt(KEY_COMPANION_DISPLAY, companion)
                .apply();
    }

    private static boolean contains(List<DisplayInfo> displays, int id) {
        for (DisplayInfo info : displays) if (info.id == id) return true;
        return false;
    }

    public static int getUpperDisplayId(Context context) {
        refresh(context);
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getInt(KEY_UPPER, Display.DEFAULT_DISPLAY);
    }

    public static int getLowerDisplayId(Context context) {
        refresh(context);
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt(KEY_LOWER, -1);
    }

    public static void setPhysicalDisplayMapping(Context context, int upperId, int lowerId) {
        List<DisplayInfo> displays = getDisplays(context);
        if (upperId == lowerId || !contains(displays, upperId) || !contains(displays, lowerId)) {
            throw new IllegalArgumentException(
                    "Upper and lower displays must be distinct active displays");
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putInt(KEY_UPPER, upperId).putInt(KEY_LOWER, lowerId).apply();
        persistLogicalDisplayIds(context, upperId, lowerId);
    }

    public static Layout getLayout(Context context) {
        String value = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_LAYOUT, Layout.ESDE_UPPER_COMPANION_LOWER.name());
        try {
            return Layout.valueOf(value);
        } catch (IllegalArgumentException exception) {
            return Layout.ESDE_UPPER_COMPANION_LOWER;
        }
    }

    public static void setLayout(Context context, Layout layout) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putString(KEY_LAYOUT, layout.name()).apply();
        refresh(context);
    }

    public static int getEsdeDisplayId(Context context) {
        return getLayout(context) == Layout.ESDE_UPPER_COMPANION_LOWER
                ? getUpperDisplayId(context) : getLowerDisplayId(context);
    }

    public static int getCompanionDisplayId(Context context) {
        return getLayout(context) == Layout.ESDE_UPPER_COMPANION_LOWER
                ? getLowerDisplayId(context) : getUpperDisplayId(context);
    }

    public static boolean launchOnDisplay(Activity source, Class<? extends Activity> target,
                                          int displayId) {
        Intent intent = new Intent(source, target);
        try {
            ActivityOptions options = ActivityOptions.makeBasic();
            options.setLaunchDisplayId(displayId);
            source.startActivity(intent, options.toBundle());
            return true;
        } catch (RuntimeException exception) {
            android.util.Log.e("ESDE-DualDisplay",
                    "Could not launch " + target.getSimpleName() + " on display " + displayId,
                    exception);
            return false;
        }
    }
}
