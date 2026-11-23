#To enable these settings globally, copy this file to "user_settings.py" in this
#Proton directory (takes effect for all games run with this Proton version).
#
#For per-game / per-prefix overrides, place a "user_settings.py" file directly
#in the game's compatdata directory ($STEAM_COMPAT_DATA_PATH/user_settings.py).
#Precedence: launch environment variables > per-prefix user_settings.py > global user_settings.py.

user_settings = {
    #By default, logs are saved to $HOME/steam-<STEAM_GAME_ID>.log, overwriting any previous log with that name.
    #Log directory can be overridden with $PROTON_LOG_DIR.

    #enable logging
    "PROTON_LOG": "1",

    #custom Wine debug logging
    #"WINEDEBUG": "+timestamp,+pid,+tid,+seh,+unwind,+threadname,+debugstr,+loaddll,+mscoree",

    #DXVK debug logging
    "DXVK_LOG_LEVEL": "info",

    #DXVK-NVAPI debug logging
    "DXVK_NVAPI_LOG_LEVEL": "info",

    #vkd3d debug logging
    "VKD3D_DEBUG": "warn",

    #vkd3d-shader debug logging
    "VKD3D_SHADER_DEBUG": "fixme",

    #wine-mono debug logging (Wine's .NET replacement)
    "WINE_MONO_TRACE": "E:System.NotImplementedException",
    #"MONO_LOG_LEVEL": "info",

    #xalia debug logging
    #"XALIA_DEBUG": "1",
    #"XALIA_DEBUG_INPUT": "1",

    #general purpose media logging
#    "GST_DEBUG": "4",
    #or, verbose converter logging (may impact playback performance):
#    "GST_DEBUG": "4,WINE:7,protonmediaconverter:7",
    "GST_DEBUG_NO_COLOR": "1",

    #Enable DXVK's HUD
#    "DXVK_HUD": "devinfo,fps",

    #Use OpenGL-based wined3d for d3d11, d3d10, and d3d9 instead of Vulkan-based DXVK
#    "PROTON_USE_WINED3D": "1",

    #Disable d3d11 entirely
#    "PROTON_NO_D3D11": "1",

    #Disable eventfd-based in-process synchronization primitives
#    "PROTON_NO_ESYNC": "1",

    #Disable futex-based in-process synchronization primitives
#    "PROTON_NO_FSYNC": "1",

    #Use the dxvk-low-latency fork for improved D3D9/10/11 frame pacing (opt-in)
#    "PROTON_DXVK_LOWLATENCY": "1",

    #Use the vkd3d-low-latency fork for improved D3D12 frame pacing (opt-in)
#    "PROTON_VKD3D_LOWLATENCY": "1",

    #Use the dxvk-sarek fork for older GPUs without Vulkan 1.3 support (opt-in;
    #uses async shader compilation - avoid with EAC/BattlEye anti-cheat games)
#    "PROTON_DXVK_SAREK": "1",

    #Use D7VK (or dxvk-sarek when PROTON_DXVK_SAREK=1) ddraw.dll for D3D7-or-older games
    #(alias for PROTON_USE_D7VK)
#    "PROTON_D7VK_DDRAW": "1",

    #Automatically upgrade FidelityFX 3.1 SDK DLLs (set to "1" or a specific version)
#    "PROTON_FFX3_UPGRADE": "1",

    #Automatically upgrade FidelityFX 4.x SDK DLLs (set to "1" or a specific version)
#    "PROTON_FFX4_UPGRADE": "1",

    #Enable automatic OptiScaler injection (opt-in; avoid with anti-cheat games)
#    "PROTON_USE_OPTISCALER": "1",

    #Enable per-game local shader cache under the Steam library shadercache directory
#    "PROTON_LOCAL_SHADER_CACHE": "1",

    #Disable lsteamclient and Proton's steam.exe stub to run native Windows Steam in-prefix
    #(opt-in; keep disabled for EAC/BattlEye anti-cheat compatibility)
#    "PROTON_NATIVE_STEAM": "1",
}
