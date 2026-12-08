# Building Proton Mainstream

This repository targets **Arch Linux `x86_64`** and compiles all Proton binaries inside the official **SteamRT4 Steam Linux Runtime (SLR) SDK container** so the resulting tool remains 100% ABI-compatible with SteamRT4 (`toolmanifest_x86_64.vdf` -> `require_tool_appid "4183110"`) and strict Easy Anti-Cheat (EAC) / BattlEye anti-cheat.

## Prerequisites (Arch Linux)

Install the host packaging and container dependencies:

```bash
sudo pacman -S --needed base-devel git rsync podman autoconf patch wget unzip python
```

Rootless [Podman](https://wiki.archlinux.org/title/Podman) is recommended; [Docker](https://wiki.archlinux.org/title/Docker) is also supported and auto-detected by `configure.sh`.

## Arch Linux SLR Package (`packaging/arch/PKGBUILD`)

1. Clone this repository with submodules:

```bash
git clone --recurse-submodules https://github.com/MainstreamOS/proton-mainstream
cd proton-mainstream
```

2. Apply the upstream Wine/Proton prep patches before packaging (see [Manual out-of-tree SteamRT4 SLR build](#manual-out-of-tree-steamrt4-slr-build)):

```bash
./patches/protonprep-valve-staging.sh &> patchlog.txt
```

3. Build and install the Arch SLR package:

```bash
cd packaging/arch
makepkg -si
```

By default this builds generic `x86-64` binaries (`-O2 -march=nocona -mtune=core-avx2`, Rust `-Copt-level=3 -Ctarget-cpu=nocona`). To build an **`x86-64-v3`** optimized package (`-O3 -march=x86-64-v3 -mtune=core-avx2`, Rust `-Copt-level=3 -Ctarget-cpu=x86-64-v3`):

```bash
cd packaging/arch
_march=v3 makepkg -si
```

You can also pass custom container compiler flags via `HOST_CFLAGS` / `HOST_RUSTFLAGS` (or `_host_cflags` / `_host_rustflags`) and toggle modular `configure.sh` build options via environment variables:

| Environment Variable | Default | Description |
| :------------------- | :------ | :---------- |
| `_srcroot` | `../..` | Path to the local `proton-mainstream` checkout (resolved relative to `packaging/arch/` if not absolute). |
| `_march` | `nocona` | CPU architecture preset: `nocona` (`x86-64`/`generic`), `v3` (`x86-64-v3`), `v4` (`x86-64-v4`), or any custom `-march` value. |
| `_host_cflags` / `HOST_CFLAGS` | from `_march` | Explicit container `HOST_CFLAGS` override (kept isolated from host `/etc/makepkg.conf` flags). |
| `_host_rustflags` / `HOST_RUSTFLAGS` | from `_march` | Explicit container `HOST_RUSTFLAGS` override. |
| `_container_engine` | *(auto)* | Force `podman` or `docker` (`--container-engine=<engine>`). |
| `_proton_sdk_image` | *(SteamRT4 default)* | Override the SteamRT4 SDK container image (`--proton-sdk-image=<image>`). |
| `_enable_ccache` | `1` | Mount ccache inside the SteamRT4 SDK container (`--enable-ccache`). |
| `_enable_wow64` | `0` | Set to `1` to build WoW64-only Wine (`--enable-wow64`, excludes 32-bit Unix libraries). |
| `_without_tts` | `0` | Set to `1` to disable text-to-speech libraries (`--without-tts`: OpenFST, VOSK, Kaldi, Piper). |
| `_without_nvidia_libs` | `0` | Set to `1` to disable alternative NVIDIA libraries (`--without-nvidia-libs`). |
| `_without_extras` | *(empty)* | Disable extras (`--without-extras=<list\|all>`): `all` (or `1`), or comma-separated `dxvk-sarek`, `d7vk`, `dxvk-low-latency`, `vkd3d-low-latency`, `discord-rpc-bridge`. |
| `_without_vklayers` | *(empty)* | Disable Vulkan layers (`--without-vklayers=<list\|all>`): `all` (or `1`), or comma-separated `dxvk-nvapi-vkreflex-layer`, `pyroveil`, `low_latency_layer`, `vkbasalt`, `steam-overlay-wayland`, `hdr-colorspace`. |
| `_relabel_volumes` | `0` | Set to `1` to pass `--relabel-volumes` for SELinux hosts. |
| `_unstripped` | `0` | Set to `1` to build with `UNSTRIPPED_BUILD=1`. |
| `_display_name` | `proton-mainstream (<version>, SLR…)` | Override the Steam `display_name` written into `compatibilitytool.vdf`. Release builds and the `[mainstream]` package show **Proton Mainstream &lt;version&gt;**. |

Example customized build (rootless Podman, `x86-64-v3`, skipping TTS and `dxvk-sarek`):

```bash
_march=v3 _container_engine=podman _without_tts=1 _without_extras=dxvk-sarek makepkg -si
```

The package installs:
- `/usr/share/steam/compatibilitytools.d/proton-mainstream/` (with generated `compatibilitytool.vdf`, SteamRT4 `toolmanifest.vdf`, and pacman `backup` tracking for `user_settings.py`)
- `/usr/lib/modules-load.d/10-proton-mainstream.conf` (autoloads the `ntsync` kernel module)
- `/usr/share/licenses/proton-mainstream/` (`LICENSE`, `LICENSE.OFL`, `PATENTS.AV1`, `LICENSE.proton`)

## Manual Out-of-Tree SteamRT4 SLR Build

1. Clone this repository by executing:

```bash
git clone --recurse-submodules https://github.com/MainstreamOS/proton-mainstream
```

2. Drop any custom patches into `patches/`, then open `patches/protonprep-valve-staging.sh` and add a patch line for them under `#WINE CUSTOM PATCHES` in the same way the others are done.

3. Apply all of the patches in `patches/` by running:

```bash
./patches/protonprep-valve-staging.sh &> patchlog.txt
```

in the main `proton-mainstream` directory. Open `patchlog.txt` and search for "fail" to make sure no patch failures occurred:

```bash
grep -inE '(FAILED|Hunk #[0-9]+ FAILED|aborting)' patchlog.txt
```

4. Create an out-of-tree build directory on disk (outside `proton-mainstream` — avoid `/tmp` tmpfs, as a full build uses ~35–45 GB peak) and configure using `configure.sh`:

```bash
mkdir ../proton-mainstream-build && cd ../proton-mainstream-build
../proton-mainstream/configure.sh --build-name=proton-mainstream --enable-ccache

# Install directly into ~/.steam/root/compatibilitytools.d/proton-mainstream/:
make install 2>&1 | tee build.log

# Or build a redistributable tarball (proton-mainstream.tar.gz):
make redist 2>&1 | tee build.log
```

To build with `x86-64-v3` flags (`HOST_CFLAGS` / `HOST_RUSTFLAGS`) or modular `--without-*` / `--enable-wow64` flags:

```bash
HOST_CFLAGS="-O3 -march=x86-64-v3 -mtune=core-avx2" \
HOST_RUSTFLAGS="-Copt-level=3 -Ctarget-cpu=x86-64-v3" \
../proton-mainstream/configure.sh \
  --build-name=proton-mainstream \
  --enable-ccache \
  --without-tts \
  --without-extras=dxvk-sarek
make redist 2>&1 | tee build.log
```

Available modular `configure.sh` flags include `--enable-ccache`, `--enable-wow64`, `--without-tts`, `--without-nvidia-libs`, `--without-extras=<list|all>`, `--without-vklayers=<list|all>`, and `--container-engine=<podman|docker>` (run `./configure.sh --help` for the full list).

The redistributable build will be placed within the build directory as `proton-mainstream.tar.gz` (and unpacked under `proton-mainstream/`).

To publish a build, see [RELEASING.md](RELEASING.md).
