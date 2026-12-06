package org.esde.frontend.ds;

import android.app.Application;

public final class DualScreenApplication extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        DualDisplayManager.refresh(this);
    }
}
