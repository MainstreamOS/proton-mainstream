# Proton Mainstream

Proton Mainstream is the compatibility tool [Mainstream OS](https://mainstreamos.org) uses to run Windows games. It builds on [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) and incorporates features and patches from [Proton-CachyOS](https://github.com/CachyOS/proton-cachyos) (`proton-cachyos-slr`), and it's built in the Steam Linux Runtime 4 SDK so Easy Anti-Cheat and BattlEye keep working.

On Mainstream OS, the `proton-mainstream` package comes from the signed `[mainstream]` repository, is Steam's default compatibility tool, and updates with the system. Steam lists it as **Proton Mainstream &lt;version&gt;**. Prebuilt archives with SHA-512 checksums are also on [GitHub Releases](https://github.com/MainstreamOS/proton-mainstream/releases) for other `x86_64` Linux systems.

[Releases](https://github.com/MainstreamOS/proton-mainstream/releases) · [Installation](#installation) · [Using it in Steam](#using-proton-mainstream-in-steam) · [Launch options](#launch-options) · [Anti-cheat](#anti-cheat-compatibility) · [Troubleshooting](#troubleshooting-and-reporting-issues) · [Credits](#credits)

> [!IMPORTANT]
> Proton Mainstream is an independent project, not affiliated with Valve, GloriousEggroll or CachyOS. If a game has a problem on Proton Mainstream that doesn't happen on Valve's Proton, GE-Proton or Proton-CachyOS, report it on [this repository's issue tracker](https://github.com/MainstreamOS/proton-mainstream/issues), not upstream. [Troubleshooting](#troubleshooting-and-reporting-issues) explains how to capture a log first.

## What's included

### Built on GE-Proton

- A newer Proton Experimental Wine base with upstream backports and wine-staging patches
- Video playback fixes (Media Foundation, FFmpeg, GStreamer) and automatic per-game fixes from `protonfixes`
- DualSense and DualShock 4 over Bluetooth presented as wired controllers, with haptics, and a native PipeWire audio driver
- D8VK and D7VK for older Direct3D games, NVIDIA CUDA, NVENC and OptiX libraries, NTSync support, and Wine Wayland with HDR

### Added from Proton-CachyOS

- Opt-in low-latency forks: [dxvk-low-latency](https://github.com/netborg-afps/dxvk-low-latency) for Direct3D 9 to 11 and [vkd3d-low-latency](https://github.com/netborg-afps/vkd3d-low-latency) for Direct3D 12
- [DXVK-Sarek](https://github.com/pythonlover02/DXVK-Sarek) for older GPUs limited to Vulkan 1.1 and 1.2
- A per-game `user_settings.py`, safe registration of optional Vulkan layers, and FidelityFX upscaler options
- vkBasalt ReShade compatibility fixes and an opt-out for DXVK's Unreal Engine 4 HDR workaround

### Mainstream additions

- A patch in [`patches/extras/vkd3d-low-latency/`](patches/extras/vkd3d-low-latency/) that bounds vkd3d-low-latency's present waits the way GE's vkd3d-proton does, fixing a Path of Exile 2 freeze with `PROTON_VKD3D_LOWLATENCY=1`
- With `PROTON_USE_OPTISCALER=1` on AMD or Intel GPUs, OptiScaler's Vulkan extension spoofing is turned on (unless set otherwise), so games that mix DXGI, Vulkan and Streamline, such as Path of Exile 2, don't fall back to DirectX 11
- Arch Linux packaging that loads the `ntsync` kernel module automatically, and a release build that Steam names **Proton Mainstream &lt;version&gt;**

## Installation

### Mainstream OS

Nothing to do. Proton Mainstream is installed from the `[mainstream]` repository into `/usr/share/steam/compatibilitytools.d/proton-mainstream/`, set as Steam's default on new installs and switched to on update, and updated alongside the rest of the system.

### Other x86_64 Linux systems

Working Vulkan drivers with both 32-bit and 64-bit Vulkan ICDs are required; VKD3D on AMD needs Mesa 22.0.0 or newer. The [Lutris driver guide](https://github.com/lutris/docs/blob/master/InstallingDrivers.md) covers most distributions.

1. Download `proton-mainstream-<version>.tar.gz` and `proton-mainstream-<version>.sha512sum` from [Releases](https://github.com/MainstreamOS/proton-mainstream/releases).
2. Check the download in the same folder:

   ```bash
   sha512sum -c proton-mainstream-<version>.sha512sum
   ```

3. Extract it into Steam's compatibility tools folder. The archive unpacks into `proton-mainstream-<version>/`.

   ```bash
   # Steam from your distribution
   mkdir -p ~/.steam/steam/compatibilitytools.d
   tar -xf proton-mainstream-<version>.tar.gz -C ~/.steam/steam/compatibilitytools.d/

   # Steam from Flathub
   mkdir -p ~/.var/app/com.valvesoftware.Steam/data/Steam/compatibilitytools.d
   tar -xf proton-mainstream-<version>.tar.gz -C ~/.var/app/com.valvesoftware.Steam/data/Steam/compatibilitytools.d/
   ```

4. Restart Steam.

On Arch Linux, the package can also be built locally with the `PKGBUILD`; see [Building from source](#building-from-source).

### Outside Steam (Heroic, Lutris and umu)

Proton runs inside Steam's container, which provides the libraries it was built against. Started directly outside that container, Wine looks for host system libraries instead and breaks. To run Proton Mainstream outside Steam, use [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher), which runs the same container the way Steam does. [Heroic](https://heroicgameslauncher.com/) and [Lutris](https://lutris.net/) both use umu for this.

## Using Proton Mainstream in Steam

- **For every game:** on Mainstream OS this is already set. Elsewhere, open Steam's **Settings → Compatibility** and choose **Proton Mainstream &lt;version&gt;** as the default tool.
- **For one game:** right-click the game, open **Properties → Compatibility**, check **Force the use of a specific Steam Play compatibility tool**, and choose **Proton Mainstream &lt;version&gt;**.
- **Options:** add them to the game's **Launch Options** before `%command%`, for example `PROTON_ENABLE_WAYLAND=1 %command%`. To keep options for a game in a file, create `user_settings.py` in its prefix (`$STEAM_COMPAT_DATA_PATH`, usually `<SteamLibrary>/steamapps/compatdata/<APPID>/`):

  ```python
  user_settings = {
      "PROTON_DXVK_LOWLATENCY": "1",
      "PROTON_LOCAL_SHADER_CACHE": "1",
  }
  ```

  Launch options win over the per-game file, which wins over the global `user_settings.py` in the install folder. Keep them in the per-game file rather than the global `user_settings.py` in the install folder: on Mainstream OS a package update replaces it, and a new release archive unpacks into a new folder.

## Launch options

The options most people need. [docs/OPTIONS.md](docs/OPTIONS.md) lists all of them.

| Option | What it does |
| :--- | :--- |
| `PROTON_LOG=1` | Writes a debug log to `$HOME/steam-<APPID>.log` |
| `PROTON_ENABLE_WAYLAND=1` | Uses Wine's native Wayland driver instead of XWayland |
| `PROTON_FORCE_HDR=1` | Reports HDR on every Wayland output, for compositors that switch to HDR only when a game asks (per game, HDR monitors only) |
| `DXVK_NO_HDR=1` | Turns HDR reporting off |
| `PROTON_DXVK_LOWLATENCY=1` | Uses dxvk-low-latency for Direct3D 9 to 11 |
| `PROTON_VKD3D_LOWLATENCY=1` | Uses vkd3d-low-latency for Direct3D 12 |
| `PROTON_DXVK_SAREK=1` | Uses DXVK-Sarek on older GPUs (not with anti-cheat) |
| `PROTON_FSR4_UPGRADE=1` | FSR 4 in compatible FSR 3.1 games, RDNA 3 included; a version or a path to your own DLL also works, and `0` turns it off |
| `PROTON_MLFG_UPGRADE=1` | AMD frame generation alongside FSR 4 |
| `PROTON_FFX3_UPGRADE=1`, `PROTON_FFX4_UPGRADE=1` | Newer AMD FidelityFX SDK DLLs |
| `PROTON_DLSS_UPGRADE=1` | Newer NVIDIA DLSS DLLs |
| `PROTON_XESS_UPGRADE=1` | Newer Intel XeSS DLLs |
| `PROTON_STREAMLINE_UPGRADE=1` | A newer NVIDIA Streamline for games too old for driver DLSS overrides |
| `PROTON_USE_OPTISCALER=1` | Injects [OptiScaler](https://github.com/optiscaler/OptiScaler) (not with anti-cheat) |
| `PROTON_ENABLE_NVAPI=1` | Turns on NVIDIA's NVAPI library |
| `PROTON_USE_PIPEWIRE=1` | Talks to PipeWire directly instead of through pipewire-pulse |
| `PROTON_LOCAL_SHADER_CACHE=1` | Keeps a per-game shader cache even when Steam's pre-caching is off |
| `PROTON_NO_NTSYNC=1` | Stops using the ntsync kernel module |

**HDR.** HDR is detected automatically in Direct3D 11 and 12 games, so `PROTON_ENABLE_HDR=1`, `PROTON_USE_HDR=1` and `DXVK_HDR=1` can come out of your launch options. On a Wayland desktop outside Gamescope, add `PROTON_ENABLE_WAYLAND=1`. On Hyprland with `render:cm_auto_hdr`, the desktop stays SDR until a game asks for HDR, so add `PROTON_FORCE_HDR=1` as well. Use it per game and only on monitors that can show HDR; on an SDR monitor, colors look washed out and some games hang.

**FSR 4.** The launcher sets up AMD's FSR 4 DLL for compatible FSR 3.1 games, with exceptions for specific games. `PROTON_FSR4_UPGRADE` asks for it explicitly, picks a version from the [upscaler manifest](https://loathingkernel.github.io/proton-upscalers/manifest.json), points to a local `amdxcffx64.dll`, or turns it off with `0`. `FSR4_MODEL` forces a model (`fp8`, `int8`, `int8_lite` or `int8_rdna2`).

**NTSync.** Requires kernel 6.14 or newer with NTSync built in or as a module. Mainstream OS and the Arch package load the `ntsync` module automatically; elsewhere, [docs/OPTIONS.md](docs/OPTIONS.md#enabling-ntsync) shows how to enable it.

More in [docs/](docs/): [controllers](docs/CONTROLLERS.md), [hybrid graphics](docs/PRIME.md) and [thread priority](docs/THREAD_PRIORITY.md).

## Anti-cheat compatibility

Proton Mainstream keeps Easy Anti-Cheat and BattlEye working the way Valve's Proton does:

- It's built in the official Steam Linux Runtime 4 SDK container, and its tool manifest requires that runtime, so its libraries match what Steam expects.
- Proton's Steam client bridge (`lsteamclient`) stays on unless you turn it off with `PROTON_NATIVE_STEAM=1`.
- Optional Vulkan layers are added alongside the ones already present, never in place of them, so host, Steam and anti-cheat layers stay loaded.

Don't use `PROTON_USE_OPTISCALER=1`, `PROTON_DXVK_SAREK=1` or `PROTON_NATIVE_STEAM=1` in multiplayer games with anti-cheat, and don't swap in custom DLLs or inject overlays there either.

## Troubleshooting and reporting issues

1. Check whether the problem also happens on Valve's Proton, GE-Proton or Proton-CachyOS. If it does, report it there.
2. Remove custom launch options and any per-game `user_settings.py` overrides, especially `PROTON_USE_OPTISCALER=1` and `PROTON_DXVK_SAREK=1`, and try again.
3. Capture a log by launching with `PROTON_LOG=1 %command%`. It's written to `$HOME/steam-<APPID>.log`. [docs/DEBUGGING.md](docs/DEBUGGING.md) goes further.
4. [Open an issue](https://github.com/MainstreamOS/proton-mainstream/issues) with the game and its AppID, the **Proton Mainstream** version, OS and GPU driver, launch options, what happened, and the log.

## Building from source

Proton Mainstream builds on Arch Linux `x86_64` inside the Steam Linux Runtime 4 SDK container, using rootless Podman (recommended) or Docker. A full build needs about 40 GB of free disk space outside `/tmp`.

```bash
git clone --recurse-submodules https://github.com/MainstreamOS/proton-mainstream
cd proton-mainstream
./patches/protonprep-valve-staging.sh &> patchlog.txt
cd packaging/arch
makepkg -si
```

Use `_march=v3 makepkg -si` for an `x86-64-v3` build. A local package shows in Steam as **proton-mainstream (&lt;version&gt;, SLR…)** unless you set `_display_name`. [docs/BUILDING.md](docs/BUILDING.md) covers every package option, the out-of-tree `configure.sh` build, `make install` and `make redist`; [docs/RELEASING.md](docs/RELEASING.md) covers publishing a release.

## Credits

Proton Mainstream builds on and incorporates work from these projects and people.

- **[GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)** by GloriousEggroll: the base Proton Mainstream is forked from, including its Wine base, video playback work, `protonfixes`, controller and PipeWire improvements, and Wine Wayland fixes. GE-Proton in turn credits [TKG (Etienne Juvigny)](https://github.com/Frogging-Family/wine-tkg-git), [Derek Lesho](https://github.com/Guy1524), [Joshua Ashton](https://github.com/Joshua-Ashton), [Philip Rebohle](https://github.com/doitsujin/dxvk), [Hans-Kristian Arntzen](https://github.com/HansKristian-Work), [Ethan Lee](https://fna-xna.github.io/), [Chris Simmons](https://github.com/simons-public) (the original `protonfixes`), the wine-staging maintainers Alistair Leslie-Hughes, Zebediah Figura and Paul Gofman, and Andrew Eikum and kisak for their Proton work. See [GE-Proton's credits](https://github.com/GloriousEggroll/proton-ge-custom#credits).
- **[Proton-CachyOS](https://github.com/CachyOS/proton-cachyos)** (`proton-cachyos-slr`): the low-latency and DXVK-Sarek integration, per-game `user_settings.py`, Vulkan layer registration, FidelityFX upscaler options, the vkBasalt and Unreal Engine 4 HDR patches, `PROTON_NATIVE_STEAM`, and the modular build switches.
- **Valve's [Proton](https://github.com/ValveSoftware/Proton)** and the Steam Linux Runtime, **[Wine](https://www.winehq.org/)** and **wine-staging**, **[DXVK](https://github.com/doitsujin/dxvk)** and **[VKD3D-Proton](https://github.com/HansKristian-Work/vkd3d-proton)**: the core of every Proton build.
- **netborg-afps** for [dxvk-low-latency](https://github.com/netborg-afps/dxvk-low-latency) and [vkd3d-low-latency](https://github.com/netborg-afps/vkd3d-low-latency), **pythonlover02** for [DXVK-Sarek](https://github.com/pythonlover02/DXVK-Sarek), the [OptiScaler](https://github.com/optiscaler/OptiScaler) contributors, **loathingkernel** for the [upscaler manifest](https://loathingkernel.github.io/proton-upscalers/manifest.json), and [Open Wine Components](https://github.com/Open-Wine-Components) for [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) and [umu-protonfixes](https://github.com/Open-Wine-Components/umu-protonfixes).
- The bundled Vulkan layers [vkBasalt](https://github.com/DadSchoorse/vkBasalt) by DadSchoorse, [low_latency_layer](https://github.com/Korthos-Software/low_latency_layer) by Korthos Software and [pyroveil](https://github.com/HansKristian-Work/pyroveil) by Hans-Kristian Arntzen, and M0n7y5's `winepipewire.drv`, from CachyOS.
- **S. Christian Collins** for the [GeneralUser GS](https://www.schristiancollins.com/generaluser.php) sound font used by the built-in MIDI synth (license in `soundfonts/GeneralUser-GS-LICENSE.txt`).

### Support

To support the upstream projects and maintainers: [GloriousEggroll on Patreon](https://www.patreon.com/gloriouseggroll) or [Ko-fi](https://ko-fi.com/gloriouseggroll), [CachyOS on Patreon](https://www.patreon.com/CachyOS), [TKG on Patreon](https://www.patreon.com/tkglitch), and [Ethan Lee on GitHub Sponsors](https://github.com/sponsors/flibitijibibo). To support Mainstream itself, see [Support Mainstream](https://mainstreamos.org/donate.html).

## License

Proton Mainstream is distributed under the same terms as Valve's Proton; see [LICENSE](LICENSE). Bundled components keep their own licenses, which ship with every build; for example, GeneralUser GS is licensed under [soundfonts/GeneralUser-GS-LICENSE.txt](soundfonts/GeneralUser-GS-LICENSE.txt).
