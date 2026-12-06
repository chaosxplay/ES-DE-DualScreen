package org.esde.frontend.ds;

import org.libsdl.app.SDLActivity;

/** SDL2 Activity that loads the ES-DE native module. */
public final class EsdeActivity extends SDLActivity {
    @Override
    protected String[] getLibraries() {
        return new String[] { "SDL2", "main" };
    }
}
