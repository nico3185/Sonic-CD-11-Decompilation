// C-callable entry point for embedding RSDKv3 inside another macOS process
// (the Sonic Genesis launcher). Lets the launcher dlopen libRSDKv3 and run
// Sonic CD in-process instead of fork/exec'ing the .app.
//
// The existing main.cpp main() is preserved; this file simply adds a
// parallel entry point. Both link against the same engine sources.

#include "RetroEngine.hpp"

#if !RETRO_USE_ORIGINAL_CODE && RETRO_PLATFORM == RETRO_OSX

#include <string.h>
#include <SDL_syswm.h>

typedef void (*RetroEngineWindowReadyFn)(void *nsWindowPtr);
extern "C" RetroEngineWindowReadyFn gRetroEngineWindowReadyCallback = nullptr;

extern "C" char gRetroEngineResourcesPathOverride[1024];

// Host NSWindow* (opaque to C) the engine should render into instead of
// creating its own. Set by RetroEngine_SetHostWindow before RetroEngine_Run;
// consulted by InitRenderDevice in Drawing.cpp (RETRO_OSX only).
extern "C" void *gRetroEngineHostWindow = nullptr;

extern "C" {

/// Set the directory the engine should treat as its asset / writable root.
/// Pass the directory containing Data.rsdk, settings.ini, SData.bin, etc.
void RetroEngine_SetResourcesPath(const char *path)
{
    if (!path) {
        gRetroEngineResourcesPathOverride[0] = 0;
        return;
    }
    strncpy(gRetroEngineResourcesPathOverride, path,
            sizeof(gRetroEngineResourcesPathOverride) - 1);
    gRetroEngineResourcesPathOverride[sizeof(gRetroEngineResourcesPathOverride) - 1] = 0;
}

/// Run the engine to completion. Returns when the game exits normally.
/// `dataDir` is the directory containing Data.rsdk (and settings.ini,
/// save files, etc). Pass NULL to fall back to bundle / ~/Library auto-
/// detection (same as launching the .app standalone).
int RetroEngine_Run(const char *dataDir)
{
    if (dataDir && *dataDir)
        RetroEngine_SetResourcesPath(dataDir);
    SDL_SetHint(SDL_HINT_WINRT_HANDLE_BACK_BUTTON, "1");
    Engine.Init();
    Engine.Run();
    gRetroEngineHostWindow = nullptr;
    return 0;
}

void RetroEngine_SetHostWindow(void *nsWindowPtr)
{
    gRetroEngineHostWindow = nsWindowPtr;
}

int RetroEngine_RunInWindow(const char *dataDir, void *hostNSWindow)
{
    RetroEngine_SetHostWindow(hostNSWindow);
    return RetroEngine_Run(dataDir);
}

void RetroEngine_SetWindowReadyCallback(RetroEngineWindowReadyFn cb)
{
    gRetroEngineWindowReadyCallback = cb;
}

void RetroEngine_ToggleFullscreen()
{
    Engine.isFullScreen ^= 1;
    SetFullScreen(Engine.isFullScreen);
}

void RetroEngine_NotifyWindowReady(SDL_Window *window)
{
    if (!gRetroEngineWindowReadyCallback || !window) return;
    SDL_SysWMinfo info;
    SDL_VERSION(&info.version);
    if (SDL_GetWindowWMInfo(window, &info) && info.subsystem == SDL_SYSWM_COCOA) {
        gRetroEngineWindowReadyCallback((void *)info.info.cocoa.window);
    }
}

} // extern "C"

#endif
