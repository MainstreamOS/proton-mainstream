# Proton Mainstream options

Set an option for one game in Steam: right-click the game, open **Properties**, and add it to **Launch Options** before `%command%`, for example `PROTON_LOG=1 %command%`. Options can also live in a `user_settings.py` file (see below). The [README](../README.md#launch-options) lists the ones most people need; this page has all of them.

On Mainstream OS, keep your own settings in the per-game `user_settings.py`: a package update replaces the global file in the install folder.



## HDR

HDR is detected automatically; `PROTON_ENABLE_HDR=1` and `PROTON_USE_HDR=1`
are no longer required. The game, monitor, compositor, and Vulkan presentation
path must support HDR, and HDR must be enabled in the desktop or Gamescope.

This covers DX11 through DXVK and DX12 through VKD3D-Proton: both use the
DXVK-provided DXGI for output queries, with their respective Vulkan presenters
checking HDR surface support.

- Detection is per monitor: the game sees HDR only on the monitor it is
  displayed on, and other connected monitors (HDR or SDR) do not affect it.
- Native Wine Wayland uses the compositor's color-management information for
  each output. Select that driver with `PROTON_ENABLE_WAYLAND=1` when using a
  native Wayland desktop outside Gamescope.
- Gamescope's XWayland path uses its HDR output feedback. Ordinary X11/XWayland
  paths without HDR feedback default to SDR; this does not add HDR support to them.

For native Wine Wayland without Gamescope, use:

```bash
PROTON_ENABLE_WAYLAND=1 %command%
```

Remove `PROTON_ENABLE_HDR=1`, `PROTON_USE_HDR=1`, and `DXVK_HDR=1` from the
game's launch options to use automatic detection. This applies to both DX11
and DX12. When using Gamescope, keep its HDR configuration and use Wine's
default XWayland driver instead of adding the Wayland option above.

Use `DXVK_NO_HDR=1 %command%` to disable HDR reporting. The old Proton HDR
options are still accepted for compatibility; setting either to `0` disables
HDR (if both are set, `PROTON_USE_HDR` takes precedence). Setting them to `1`
no longer forces HDR on Wayland; use `PROTON_FORCE_HDR=1` for that. Explicit
HDR opt-in is retained for older X11 HDR WSI implementations without output
feedback.

> [!NOTE]
> Automatic detection does not change your desktop's HDR setting, select Wine
> Wayland automatically, or force the game's own HDR setting on. Gamescope's
> HDR mode and WSI support still need to be configured normally.

### How native Wayland decides whether a monitor is HDR

Wayland has no "HDR on/off" flag that applications can read. Wine instead
compares two luminance values the compositor reports for each output through
the standard color-management protocol: the maximum luminance, and the
reference luminance (the brightness of SDR white). The output is treated as HDR
only when the maximum is above the reference, i.e. when there is headroom for
highlights brighter than SDR white. This is the same check on every compositor.

### KDE Plasma: HDR enabled but the game only offers SDR

If Plasma's SDR brightness is set to your monitor's peak brightness, KWin
reports the same value for reference and maximum luminance. That has no HDR
headroom, so Wine reports the monitor as SDR, even though Plasma's HDR toggle
is on. This is common on monitors with a low peak (DisplayHDR 400/600 class,
around 400-600 nits), where raising SDR brightness to the peak makes the
desktop look as bright as it did in SDR mode.

To get HDR in games, either:

- Lower Plasma's SDR brightness below the monitor's peak brightness
  (System Settings → Display & Monitor), then restart the game, or
- Launch with `PROTON_FORCE_HDR=1` (see below).

GE-Proton11-10 and 11-11 read Plasma's HDR toggle through KWin's `kde-output-device-v2` protocol ([#838](https://github.com/GloriousEggroll/proton-ge-custom/issues/838)). That was removed: the protocol is a private interface for Plasma's own display settings and can change without notice, and with SDR brightness at the peak there is no headroom for HDR highlights, so reporting SDR there is correct by the Wayland definition of HDR. KDE now uses the same standard check as every other compositor. `PROTON_FORCE_HDR=1` remains for anyone who wants HDR offered regardless, for example for its wider color gamut.

### Forcing HDR: `PROTON_FORCE_HDR=1`

`PROTON_FORCE_HDR=1` reports every Wine Wayland output as HDR-enabled, whatever
the compositor reports. Use it when:

- KDE Plasma reports SDR because SDR brightness is at the monitor's peak (see
  above).
- Your compositor switches a monitor to HDR when a fullscreen game presents
  HDR content, and you keep the desktop in SDR, e.g. Hyprland's
  `render:cm_auto_hdr`. Without the override the game sees an SDR monitor,
  never requests HDR, and the compositor never switches.

```bash
PROTON_ENABLE_WAYLAND=1 PROTON_FORCE_HDR=1 %command%
```

> [!WARNING]
> Only use it per game, on monitors you know can display HDR. On a monitor
> that is really SDR, games may show washed-out or faded colors, and some games
> hang or fail to start (for example Saints Row on NVIDIA,
> [#541](https://github.com/GloriousEggroll/proton-ge-custom/issues/541)).
> That is why `PROTON_ENABLE_HDR=1` no longer forces HDR. `DXVK_NO_HDR=1`
> still takes precedence. The override applies to native Wine Wayland only;
> under Gamescope, Gamescope's own HDR state is used.

## Enabling NTSync
For NTSync to work, your kernel must be version 6.14 or newer and built with `CONFIG_NTSYNC=y` or `CONFIG_NTSYNC=m`. On non-systemd systems, you must also have a `ulimit -Hn` of 524288 or higher.

If you install via the Arch Linux package (`packaging/arch/PKGBUILD`), `/usr/lib/modules-load.d/10-proton-mainstream.conf` is installed automatically. Otherwise, if using `CONFIG_NTSYNC=m`, a module loading configuration is required followed by a reboot:

/etc/modules-load.d/ntsync.conf
```
ntsync
```
You can also manually enable the module without reboot, just keep in mind the above configuration is needed for it to persist after reboots:
```
sudo modprobe ntsync
```
If on a non-systemd system with an inadequate `ulimit -Hn`, adjusting limits is required followed by a reboot:

/etc/security/limits.d/26-steam-nofile.conf
```
*               hard    nofile             524288
```

## Per-game and global `user_settings.py`

In addition to per-game Steam Launch Options (e.g., `PROTON_DXVK_LOWLATENCY=1 %command%`), Proton loads Python dictionary overrides from `user_settings.py` in the following precedence order (highest to lowest):

1. **Launch options / process environment variables** (highest priority)
2. **Per-prefix configuration**: `$STEAM_COMPAT_DATA_PATH/user_settings.py` (for example, `~/.steam/steam/steamapps/compatdata/<APPID>/user_settings.py`)
3. **Global Proton configuration**: `<proton-install-dir>/user_settings.py` (for example, `/usr/share/steam/compatibilitytools.d/proton-mainstream/user_settings.py`, copied from `user_settings.sample.py`)

Example `$STEAM_COMPAT_DATA_PATH/user_settings.py`:

```python
user_settings = {
    "PROTON_DXVK_LOWLATENCY": "1",
    "PROTON_LOCAL_SHADER_CACHE": "1",
}
```

## Enabling FSR 4

To explicitly enable `FSR4_UPGRADE=1` (extended GPU support, including RDNA 3) or pin a specific `amdxcffx64.dll` version for FSR 4 upgrades in compatible FSR 3.1 games, use:

```bash
PROTON_FSR4_UPGRADE=1 %command%
```

Use the same option for RDNA 3 GPUs. The old `PROTON_FSR4_RDNA3_UPGRADE` option is obsolete and has no effect; replace it with `PROTON_FSR4_UPGRADE`. GPU, driver, and game compatibility are still required.

The default DLL version is selected from the `fsr_40_drv` entries in the [upscaler manifest](https://loathingkernel.github.io/proton-upscalers/manifest.json), not pinned to a version in Proton. To request a specific available version, use, for example, `PROTON_FSR4_UPGRADE=4.1.1 %command%`. If the requested version is absent from the manifest, the downloader falls back to the latest non-development entry.

Following `proton-cachyos-slr`'s upscaler wiring, `amdxcffx64.dll` staging is enabled automatically unless you opt out with `PROTON_FSR4_UPGRADE=0` (or `WINEDLLOVERRIDES="amdxc64=d"`), while explicitly setting `PROTON_FSR4_UPGRADE=1` sets `FSR4_UPGRADE=1` for extended GPU support. `PROTON_FSR4_INDICATOR=1` enables the FSR upscaling and frame-generation watermarks.

On AMD GPUs the FSR 4 model follows the GPU. To force one, set `FSR4_MODEL` (or `PROTON_FSR4_MODEL`) to `fp8`, `int8`, `int8_lite` or `int8_rdna2`, for example `PROTON_FSR4_UPGRADE=1 FSR4_MODEL=int8 %command%`. The value is not checked against the GPU. `DXIL_SPIRV_CONFIG=wmma_rdna3_workaround` makes RDNA3 use the FP8 model through emulation; with one of the `int8` values set, the INT8 model is kept. `int8_lite` needs an FSR 4.1.2 or newer `amdxcffx64.dll`; if the manifest doesn't offer one, point the upgrade option at your own copy with `PROTON_FSR4_UPGRADE=/absolute/path/to/amdxcffx64.dll`.

## All options

Disable Steam Input for the game before using the Sony controller compatibility options below. This allows Wine to use the physical controller's HIDRAW interface instead of Steam's virtual controller.

Wired [VitaPad v.2.0.0](https://github.com/carlelieser/vitapad/releases/tag/v.2.0.0) (`054c:1337`) is exposed as a DualShock 4 v2 by default through HIDRAW, without an opt-in variable or SDL mapping. This maps the face buttons, both sticks, D-pad, Select/Start to Share/Options, and rear-touch L2/R2 and L3/R3. L2/R2 remain digital; rumble, motion and DS4 touchpad input are not available. The existing `PROTON_SONY_DUALSHOCK4_V2_AS_V1=1` option also applies to VitaPad. Unreleased VitaPad builds with a different button layout are not supported by this mapping.

VitaPad DS4 emulation requires read/write access to its `/dev/hidraw*` device. If your distribution's controller rules do not include VitaPad, a system administrator can add this udev rule to `/etc/udev/rules.d/70-vitapad.rules`, reload the rules, and reconnect the device:

```udev
KERNEL=="hidraw*", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="1337", MODE="0660", TAG+="uaccess"
```

Without HIDRAW access, Wine retains its normal SDL fallback, which does not provide this DS4 emulation. Explicit `PROTON_USE_SDL`/`PROTON_PREFER_SDL` or HIDRAW-disable options also bypass the emulation. Disable Steam Input when testing native DS4 detection and PlayStation button icons.

| Compat config string  | Environment Variable           | Description  |
| :-------------------- | :----------------------------- | :----------- |
|                       | <tt>PROTON_LOG</tt>            | Convenience method for dumping a useful debug log to `$HOME/steam-$APPID.log`. For more thorough logging, use `user_settings.py`. |
|                       | <tt>PROTON_DUMP_DEBUG_COMMANDS</tt> | When running a game, Proton will write some useful debug scripts for that game into `$PROTON_DEBUG_DIR/proton_$USER/`. |
|                       | <tt>PROTON_DEBUG_DIR</tt>      | Root directory for the Proton debug scripts, `/tmp` by default. |
| <tt>wined3d</tt>      | <tt>PROTON_USE_WINED3D</tt>    | Use OpenGL-based wined3d instead of Vulkan-based DXVK for d3d11 and d3d10. This used to be called `PROTON_USE_WINED3D11`, which is now an alias for this same option. |
| <tt>nod8vk</tt>       | <tt>PROTON_NO_D8VK</tt>        | Use OpenGL-based wined3d instead of DXVK's d8vk for d3d8 games. d8vk is the default, and is also disabled by `PROTON_USE_WINED3D`. `PROTON_DXVK_D3D8` is no longer needed. |
| <tt>nod7vk</tt>       | <tt>PROTON_NO_D7VK</tt>        | Use Wine's ddraw instead of D7VK for 32-bit D3D7/6/5/3 games. D7VK is the default (DirectDraw-only calls are passed through to Wine's ddraw), and is also disabled by `PROTON_USE_WINED3D`. `PROTON_USE_D7VK` is no longer needed. |
| <tt>nod3d12</tt>      | <tt>PROTON_NO_D3D12</tt>       | Disables DX12. |
| <tt>nod3d11</tt>      | <tt>PROTON_NO_D3D11</tt>       | Disables DX11. |
| <tt>nod3d10</tt>      | <tt>PROTON_NO_D3D10</tt>       | Disables DX10. |
| <tt>nod3d9</tt>      | <tt>PROTON_NO_D3D9</tt>        | Disables DX9.  |
| <tt>noesync</tt>      | <tt>PROTON_NO_ESYNC</tt>       | Do not use eventfd-based in-process synchronization primitives. |
| <tt>nofsync</tt>      | <tt>PROTON_NO_FSYNC</tt>       | Do not use futex-based in-process synchronization primitives. (Automatically disabled on systems with no `FUTEX_WAIT_MULTIPLE` support.) |
| <tt>nontsync</tt>      | <tt>PROTON_NO_NTSYNC</tt>       | Do not use the ntsync kernel module for in-process synchronization primitives. |
| <tt>forcelgadd</tt>   | <tt>PROTON_FORCE_LARGE_ADDRESS_AWARE</tt> | Force Wine to enable the LARGE_ADDRESS_AWARE flag for all executables. |
|                       | <tt>WINE_DISABLE_EXE_ASLR</tt> | Set to `1` to disable ASLR for executable images while leaving DLL relocation enabled. Use this for applications that require the main executable to remain at its preferred base address, such as some 32-bit applications that store data in otherwise unused code-pointer bits. |
| <tt>heapdelayfree</tt>| <tt>PROTON_HEAP_DELAY_FREE</tt>| Delay freeing some memory, to work around application use-after-free bugs. |
| <tt>noxim</tt>        | <tt>PROTON_NO_XIM</tt>         | Don't use the X input method (XIM) in the X11 driver. Games then receive every key press, dead keys included, so keys such as <tt>&#96;</tt>, <tt>'</tt> and <tt>^</tt> can be bound, and dead keys combine like Windows for Latin letters. Leave it unset for Chinese, Japanese or Korean input methods, and for dead keys of other scripts, such as Greek. Has no effect with the Wayland driver. |
|                       | <tt>HOST_LC_ALL</tt>           | Set value to a locale to override all other system locale settings for a game.  This variable should be used instead of `LC_ALL`. |
| <tt>enablenvapi</tt>  | <tt>PROTON_ENABLE_NVAPI</tt>   | Enable NVIDIA's NVAPI GPU support library. |
| <tt>noforcelgadd</tt> |                                | Disable forcelgadd. If both this and `forcelgadd` are set, enabled wins. |
| <tt>oldglstr</tt>     | <tt>PROTON_OLD_GL_STRING</tt>  | Set some driver overrides to limit the length of the GL extension string, for old games that crash on very long extension strings. |
| <tt>cmdlineappend:</tt>|                               | Append the string after the colon as an argument to the game command. May be specified more than once. Escape commas and backslashes with a backslash. |
| <tt>xalia or noxalia</tt>               | <tt>PROTON_USE_XALIA</tt>                 | Enable Xalia, a program that can add a gamepad UI for some keyboard/mouse interfaces, or set to 0 to disable. The default is to enable it dynamically based on window contents. |
| <tt>seccomp</tt>      | <tt>PROTON_USE_SECCOMP</tt>    | Enable seccomp-bpf filter to emulate native syscalls, required for some DRM protections to work. |
| <tt>nowritewatch</tt> | <tt>PROTON_NO_WRITE_WATCH</tt> | Disable support for memory write watches in ntdll. This should only be applied if you have verified that the game can operate without write watches. This can improve performance for some very specific games. |
|                       | <tt>WINE_FULLSCREEN_FSR</tt>   | Enable AMD FidelityFX Super Resolution (FSR), use in conjunction with `WINE_FULLSCREEN_FSR_STRENGTH`. Only works in Vulkan games (DXVK and VKD3D-Proton included). |
|                       | <tt>WINE_FULLSCREEN_FSR_STRENGTH</tt> | AMD FidelityFX Super Resolution (FSR) strength, the default sharpening of 5 is enough without needing modification, but can be changed with 0-5 if wanted. 0 is the maximum sharpness, higher values mean less sharpening. 2 is the AMD recommended default and is set by GE-Proton by default. |
|                       | <tt>WINE_FULLSCREEN_FSR_CUSTOM_MODE</tt> | Set fake resolution of the screen. This can be useful in games that render in native resolution regardless of the selected resolution. Parameter `WIDTHxHEIGHT` |
|                       | <tt>WINE_DO_NOT_CREATE_DXGI_DEVICE_MANAGER</tt> | Set to 1 to enable. Required for video playback in some games to not be miscolored (usually tinted pink) |
|                       | <tt>COPYPREFIX</tt> | Set to 1 to enable. If -steamdeck is used on steam (or SteamDeck=1 is set), copies the game's prefix and shader cache from the game partition to the local steam steamapps folder. Logic is reversed if -steamdeck not enabled (or SteamDeck=0) |
| `dxvklowlatency` (or `dxvkllasync`) | `PROTON_DXVK_LOWLATENCY` | *(Added from `proton-cachyos-slr`)* Use the opt-in [dxvk-low-latency](https://github.com/netborg-afps/dxvk-low-latency) fork for improved D3D9/D3D10/D3D11 low-latency frame pacing and input lag stability. Automatically sets CPU-aware `dxvk.numCompilerThreads`, `dxvk.enableGraphicsPipelineLibrary=Auto`, and forces `DXVK_ASYNC=0` (`dxvk.enableAsync=False`) for safety. Ignored when `PROTON_DXVK_SAREK=1` is set. See [dxvk-low-latency options](https://github.com/netborg-afps/dxvk-low-latency#options). |
| `vkd3dlowlatency`    | `PROTON_VKD3D_LOWLATENCY`      | *(Added from `proton-cachyos-slr`)* Use the opt-in [vkd3d-low-latency](https://github.com/netborg-afps/vkd3d-low-latency) fork of VKD3D-Proton for low-latency D3D12 frame pacing, native Reflex, and waitable DXGI swapchains. See [vkd3d-low-latency documentation](https://github.com/netborg-afps/vkd3d-low-latency#status--limitations). |
| `dxvksarek`          | `PROTON_DXVK_SAREK`            | *(Added from `proton-cachyos-slr`)* Use the opt-in [DXVK-Sarek](https://github.com/pythonlover02/DXVK-Sarek) fork for older GPUs limited to Vulkan 1.1–1.2 (disables NVAPI, auto-tunes compiler/async/dyasync threads, and supplies `ddraw.dll` when D7VK is enabled). **Warning:** uses the `async` shader branch — **do not use with EAC/BattlEye or anti-cheat multiplayer games.** |
| `d7vkddraw`          | `PROTON_D7VK_DDRAW` or `PROTON_USE_D7VK` | *(Compatibility alias from `proton-cachyos-slr`)* D7VK `ddraw.dll` is now enabled by default for 32-bit D3D7/6/5/3 games (using `dxvk-sarek` when `PROTON_DXVK_SAREK=1` is set). Set `PROTON_NO_D7VK=1`, `PROTON_D7VK_DDRAW=0`, or `PROTON_USE_D7VK=0` to revert to Wine's builtin `ddraw`. |
| `nativesteam`        | `PROTON_NATIVE_STEAM`          | *(Added from `proton-cachyos-slr`)* Opt-in flag to disable `lsteamclient` (`PROTON_DISABLE_LSTEAMCLIENT=1`) and Proton's `steam.exe` stub so a native Windows Steam client can run inside the prefix. **Keep disabled (default) for strict EAC/BattlEye anti-cheat compatibility.** |
| `nativeags`          | `PROTON_NATIVE_AGS`            | Enable native `amd_ags_x64.dll` (with builtin `atiadlxx`/`atidxx64`). Automatically enabled on AMD GPUs unless `PROTON_NATIVE_AGS=0` or `amdxc64` is overridden in `WINEDLLOVERRIDES`. In `proton-mainstream`, also defaults `DXVK_NO_UE4_WORKAROUND=1`. |
|                      | `DXVK_NO_UE4_WORKAROUND`       | *(Added from `proton-cachyos-slr`)* Set to `1` (or `dxgi.disableUe4Workarounds = True` in `dxvk.conf`) to opt out of DXVK's forced HDR opt-out on Unreal Engine 4 DX11 games. Supported in both stock `dxvk` and `dxvk-low-latency`; defaulted to `1` when `PROTON_NATIVE_AGS=1` is active. |
| `localshadercache`   | `PROTON_LOCAL_SHADER_CACHE`    | Enable a per-game shader cache under `<steamlibrary>/shadercache/<appid>` even when Steam's Shader Pre-Caching is disabled. Any explicitly set driver cache variables take precedence. |
| `fsr4`               | `PROTON_FSR4_UPGRADE`          | Configure `amdxcffx64.dll` for FSR 4 upgrades in compatible FSR 3.1 games, including on RDNA 3. Set to `1` to force `FSR4_UPGRADE=1` with the manifest default, specify a version such as `4.1.1`, or set to `0` to disable `amdxcffx64.dll` staging (`FSR4_UPGRADE=0`, `MLFG_UPGRADE=0`). See [Enabling FSR 4](#enabling-fsr-4). |
| `fsr4hud`            | `PROTON_FSR4_INDICATOR`        | Enable the FSR upscaling and frame-generation watermarks (`FSR_WATERMARK=1` and `FSR_FG_WATERMARK=1`). |
| `mlfg`               | `PROTON_MLFG_UPGRADE`          | Control AMD MLFG frame generation alongside FSR 4 (`>= 4.0.3`). Sets `MLFG_UPGRADE=1` when enabled (e.g. `1` or a version) or `MLFG_UPGRADE=0` when set to `0`. |
| `ffx3`               | `PROTON_FFX3_UPGRADE` (alias: `PROTON_FSR3_UPGRADE`) | *(Added from `proton-cachyos-slr`)* Automatically download and upgrade AMD FidelityFX SDK 1.x / FSR 3.1 DLLs (defaults to `1.0.1.41314`, or specify a version from the upscaler manifest). Strictly opt-in. |
| `ffx4`               | `PROTON_FFX4_UPGRADE`          | *(Added from `proton-cachyos-slr`)* Automatically download and upgrade AMD FidelityFX SDK 2.x / FSR 4 DLLs (set to `1` for the manifest default, or specify a version). Strictly opt-in. |
| `dlss`               | `PROTON_DLSS_UPGRADE`          | Automatically download and use newer versions of `nvngx_dlss(d\|g).dll` DLLs. Version to download can be specified by supplying it as a value, like so `PROTON_DLSS_UPGRADE="310.2"`, instead of `1`, to download version `310.2.1.0`. This option also sets `DXVK_NVAPI_DRS_SETTINGS` to use the latest preset. If you provide your own config for it through this environment variable, your configuration is going to be applied. |
| `dlsshud`            | `PROTON_DLSS_INDICATOR`        | Enable the DLSS indicator through DXVK-NVAPI. This is separate from `PROTON_FSR4_INDICATOR`. |
| `xess`               | `PROTON_XESS_UPGRADE`          | Automatically download and use newer Intel XeSS DLLs. Set to `1` for the manifest default or specify a version. Strictly opt-in. |
| `streamline`         | `PROTON_STREAMLINE_UPGRADE`    | Download a newer NVIDIA Streamline (`sl.*.dll`) and load it instead of the game's copy, for games whose Streamline is too old for driver DLSS overrides (e.g. DLSS Multi Frame Generation). A specific version can be given instead of `1`. Not combined with OptiScaler. |
| `optiscaler`         | `PROTON_USE_OPTISCALER`        | Enable automatic [OptiScaler](https://github.com/optiscaler/OptiScaler) injection. On non-NVIDIA (AMD/Intel) GPUs, `proton-mainstream` automatically flips `[Spoofing] VulkanExtensionSpoofing=auto` to `true` in `OptiScaler.ini` (unless explicitly overridden) to avoid `VK_NVX_binary_import` crashes in hybrid DXGI+Vulkan+Streamline games. Strictly opt-in; **avoid with anti-cheat games.** |
|                      | `PROTON_OPTISCALER_NAME`       | Override the proxy DLL filename used by OptiScaler (defaults to `dxgi.dll`, e.g. `version.dll`, `winmm.dll`, `d3d12.dll`). Used with `PROTON_USE_OPTISCALER=1`. |
|                      | `PROTON_OPTISCALER_CONFIG`     | Pass semicolon-separated `Section.Key=Value` overrides directly into `OptiScaler.ini` (for example, `Spoofing.VulkanExtensionSpoofing=false;Menu.OverlayMenu=true`). Used with `PROTON_USE_OPTISCALER=1`. |
|                      | `PROTON_ENABLE_NGX_UPDATER`    | NVIDIA driver R620 or newer: let the driver's NGX updater (`nvngx_update.exe`) download newer DLSS versions and use them instead of the game's copies. Also sets `DXVK_NVAPI_DRS_SETTINGS` to the same DLSS overrides as `PROTON_DLSS_UPGRADE`, unless you set it yourself. Does not update Streamline, see `PROTON_STREAMLINE_UPGRADE`. |
| `sdlinput`           | `PROTON_USE_SDL` or `PROTON_PREFER_SDL` | Uses SDL input instead of HIDRAW/Steam Input. |
|                      | `PROTON_SONY_DUALSENSE_EDGE_AS_DUALSENSE` | Expose a native DualSense Edge as a regular DualSense to games without Edge support. Enabled automatically for Diablo IV; set to `0` to disable. Skipped when a Steam Input virtual controller is present. Physical controller identity and native reports are preserved for audio, haptics, and hotplug handling. |
|                      | `PROTON_DUALSENSE_BT_AS_USB` | Enabled by default when Steam Input is disabled for the game: a Bluetooth-connected DualSense or DualSense Edge is presented to games as a wired (USB) controller, so games that only support the USB protocol get adaptive triggers, lightbar, player LEDs, rumble, motion and touchpad over Bluetooth. Set to `0` to keep the Bluetooth report layout. |
|                      | `PROTON_DUALSENSE_BT_HAPTICS` | Enabled by default together with `PROTON_DUALSENSE_BT_AS_USB`: games get the controller's four-channel audio endpoint and its HD haptics (channels 3 and 4) are sent to the Bluetooth controller. Controller speaker audio is not sent over Bluetooth. Set to `0` to disable. |
|                      | `PROTON_DUALSHOCK4_BT_AS_USB` | Enabled by default when Steam Input is disabled for the game: a Bluetooth-connected DualShock 4 is presented to games as a wired (USB) controller with the USB report layout, so games that only handle a wired DualShock 4 get correct input, rumble, lightbar, motion and touchpad over Bluetooth. Set to `0` to keep the Bluetooth report layout. |
|                      | `PROTON_DUALSHOCK4_BT_AUDIO` | Enabled by default together with `PROTON_DUALSHOCK4_BT_AS_USB`: games get the controller's stereo speaker and headset microphone endpoints. Speaker audio is sent to the Bluetooth controller's speaker, or to a headset plugged into the controller, and the microphone of a plugged-in headset is captured over Bluetooth. Set to `0` to disable. |
|                      | `PROTON_SONY_BT_STEADY_REPORTS` | Enabled by default: when a Bluetooth DualShock 4 or DualSense is presented to the game as a wired DualShock 4, the last controller state is repeated whenever a Bluetooth report is late, so the game gets a steady report stream like from a wired controller. This stops games such as God of War from releasing held buttons over Bluetooth. Repeats stop after 200 ms without a real report. Set to `0` to disable. |
|                      | `PROTON_SONY_DUALSENSE_AS_DUALSHOCK4` | Set to `1` to expose a DualSense or DualSense Edge as a DualShock 4 v2. Use this for older games that support DS4 correctly but have missing or broken DualSense mappings. This preserves the game's DS4 button mappings and icons while translating input, rumble, lightbar, and feature reports. When the Steam Input fallback is active, it also advertises the detected DualSense as a DS4 profile. It is enabled by default for a list of games with good DS4 support; set it to `0` to turn it off for those. |
|                      | `PROTON_SONY_DUALSHOCK4_V2_AS_V1` | Set to `1` to expose a DualShock 4 v2 as a DualShock 4 v1. When combined with `PROTON_SONY_DUALSENSE_AS_DUALSHOCK4=1`, a DualSense or DualSense Edge is exposed directly as DS4 v1. Input, output, feature reports, controller audio, haptics, and hotplug handling continue to use the physical controller internally. |
|                      | `PROTON_STEAM_INPUT_XBOX_PROMPTS` | Set to `1` to report a Steam Deck or Steam Controller to the game as an Xbox One controller through Steam Input, for games that otherwise show keyboard prompts. Enabled by default for Rune Factory 5. |
|                      | `PROTON_SONY_HIDRAW_XINPUT` | Set to `1` to translate a DualShock 4, DualSense, or DualSense Edge HIDRAW device to XInput, including conventional two-motor rumble. Use this when a game has missing or incorrect native Sony mappings. The controller mappings are corrected, but the game's displayed button icons may not change. |
|                      | `PROTON_SONY_AUTO_XINPUT` | Enabled by default, replacing the general per-game forced-XInput list. Provide a Sony XInput fallback and matching Xbox DirectInput VID/PID while keeping native HID available; withdraw that controller's automatic fallback and identity projection when the process consumes native HID input. Where available, Steam Input queries report DS4 or DS5 identity and button origins. Real Steam Input and explicit Sony compatibility overrides take priority. Set to `0` to disable. See [controller details](docs/CONTROLLERS.md#automatic-sony-xinput-fallback). |
|                      | `PROTON_ENABLE_KEYBOARD_GAMEPADS` | Set to `1` to keep the joystick that some keyboards with analog keys (for example Keychron HE boards) expose on their keyboard interface, over USB or Bluetooth. By default it is not presented to games as a controller, because it takes XInput slot 0 from the real controller and games can switch to it when the real one is unplugged. Controllers and mice are not affected. |
|                      | `PROTON_STEAMINPUT_FALLBACK` | Set to `1` to provide an XInput-backed replacement for the Steam Input interface required by some games. This allows controller support outside Steam and can work around unavailable Steam Input profile switching under Wine-Wayland. When native Steam Input is enabled for the current session, the native Steam controller and mappings remain authoritative and the fallback stays inactive. Combine it with `PROTON_SONY_HIDRAW_XINPUT=1` for Sony controllers; Xbox controllers can use the fallback directly. When active, the fallback detects connected DS4 and DualSense/Edge devices dynamically, updates the advertised profile after hotplugging, and defaults to Xbox for other controllers or when none are connected. `PROTON_STEAMINPUT_XINPUT_FALLBACK=1` remains supported as a compatibility alias. |
|                      | `PROTON_STEAMINPUT_LAYOUT_XBOX` | Force the fallback controller to use the Xbox One profile instead of automatic layout detection. |
|                      | `PROTON_STEAMINPUT_LAYOUT_DS4` | Force the fallback controller to use the DualShock 4 profile instead of automatic layout detection. |
|                      | `PROTON_STEAMINPUT_LAYOUT_DS5` | Force the fallback controller to use the DualSense profile instead of automatic layout detection. |
| `pipewire`           | `PROTON_USE_PIPEWIRE` or `PROTON_ENABLE_PIPEWIRE` | Use `winepipewire.drv` (by M0n7y5, from CachyOS) to talk to PipeWire directly instead of through pipewire-pulse. Opt-in for now. Supports audio device hotplug, USB DualSense/DualSense Edge haptics and speaker routing and the DualShock 4 USB endpoints (sent straight to the controller's PipeWire node, with the same endpoint ids and Sony modes as `winepulse.drv`), and the Bluetooth DualSense haptics/speaker and DualShock 4 speaker/microphone audio (`PROTON_DUALSENSE_BT_HAPTICS`, `PROTON_DUALSHOCK4_BT_AUDIO`). Falls back to PulseAudio and ALSA when PipeWire is not available. `WINE_AUDIO_DRIVER` (e.g. `pulse`) overrides the driver list. Note: with a USB DualSense on a profile that exposes the controller as one four-channel output (the default ALSA 4.0 profile, UCM "Direct" or Pro Audio), that output's volume also scales the haptics and speaker. New devices often start at 40%, so set the controller's output to 100% in your sound settings (or `wpctl set-volume <id> 1.0`) for full strength. UCM's split "Default"/"HiFi" profiles are not affected. |
| `wayland`            | `PROTON_USE_WAYLAND` or `PROTON_ENABLE_WAYLAND` | Enables the Wayland driver. |
| `hdr`                | `PROTON_ENABLE_HDR` or `PROTON_USE_HDR` | Legacy HDR overrides; no longer required for automatic detection in DX11 or DX12, and `1` no longer forces HDR on Wayland (use `PROTON_FORCE_HDR`). Set to `0` to disable HDR reporting. If both are set, `PROTON_USE_HDR` takes precedence. Does not select the Wayland driver. See [HDR](#hdr). |
| `forcehdr`           | `PROTON_FORCE_HDR` | Report HDR on every Wine Wayland output even when the compositor reports SDR, e.g. KDE Plasma with SDR brightness at the monitor's peak, or Hyprland's `render:cm_auto_hdr` switching. Can cause faded colors or hangs on real SDR monitors. `DXVK_NO_HDR=1` takes precedence. See [Forcing HDR](#forcing-hdr-proton_force_hdr1). |
|                      | `DXVK_NO_HDR` | Set to `1` to disable HDR reporting on both Wine display drivers, including for DX12 through the shared DXGI implementation. Takes precedence over HDR opt-in flags. |
|                      | `PROTON_USE_X11_EXCLUSIVE` | Under Wine-Wayland, use `winex11.drv` only for the executable specified by this value. Accepts an exact executable basename such as `Launcher.exe` or a case-insensitive Windows path fragment such as `Vendor\\Launcher.exe`; other processes remain on Wine-Wayland. |
| `winebth`            | `PROTON_ENABLE_WINEBTH`        | Enables `winebth.sys`, Wine's Bluetooth driver, which is disabled by default. Needed for Bluetooth LE devices such as smart trainers and controllers in Zwift or Rouvy. Requires BlueZ. |
| `wow64`              | `PROTON_USE_WOW64`             | Enables wow64. |
|                      | `WAYLANDDRV_PRIMARY_MONITOR`   | Specify primary monitor where the value is something like `eDP-1`. Requires the Wayland driver. |
|                      | `PROTON_ENABLE_MEDIACONV`      | Enable media converter for winegstreamer. This is not needed for winedmo, since the mediaconverter implementation of the codecs doesn't override the underlying implementation. |
|                      | `WAYLANDDRV_RAWINPUT`          | A value of 0 disables unaccelerated input and uses accelerated input. Any positive real number (like 0.5) adjusts the sensitivity of rawinput. Requires the Wayland driver. |
|                      | `PROTON_KEEP_UBISOFT_LAUNCHER` | Don't close Ubisoft Connect after the game exits. By default, Proton Mainstream closes it once no Ubisoft Connect window is showing, so Steam no longer shows the game as running. It also stays open if Ubisoft Connect itself is what you launched, for example when added to Steam as a non-Steam game. When it is launched with a `uplay://launch/<id>` argument, as Lutris starts Ubisoft games, it is closed after that game exits, even if its main window is open; its dialogs, such as a cloud save conflict, still keep it open. |
|                      | `PROTON_NO_MIDI_SYNTH`         | Disables the built-in MIDI synth, used for MIDI music when the host has no MIDI device or synth of its own. |
|                      | `PROTON_MIDI_SOUNDFONT`        | Absolute path to an uncompressed `.sf2` sound font for the built-in MIDI synth. Defaults to the bundled GeneralUser GS. `.sf3` files aren't supported. |
| `lowlatencylayer`    | `LOW_LATENCY_LAYER`            | Enables [low_latency_layer](https://github.com/Korthos-Software/low_latency_layer) (registered safely via `VK_ADD_IMPLICIT_LAYER_PATH`). Opt-in. |
| `vkreflex`           | `DXVK_NVAPI_VKREFLEX`          | Enables the bundled `dxvk-nvapi-vkreflex-layer` Vulkan Reflex implicit layer on NVIDIA GPUs when NVAPI is enabled (registered safely via `VK_ADD_IMPLICIT_LAYER_PATH`). Opt-in. |
| `vkbasalt`           | `ENABLE_VKBASALT`              | Enables the bundled `vkBasalt` Vulkan post-processing layer (built with `proton-cachyos-slr` ReShade compatibility patches `#221`, `#226`, `#243` and registered safely via `VK_ADD_IMPLICIT_LAYER_PATH`). Opt-in. |
| `pyroveil`           | `PYROVEIL` / `PYROVEIL_CONFIG` | Enables the bundled `pyroveil` Vulkan workaround layer (registered safely via `VK_ADD_IMPLICIT_LAYER_PATH`). `PYROVEIL_CONFIG` accepts an absolute path or a filename under `share/pyroveil/hacks/`. Opt-in. |
