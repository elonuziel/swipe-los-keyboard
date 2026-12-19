# AOSP Swipe Typing (Universal Module)

A universal flashable **Magisk**, **KernelSU**, and **APatch** module that enables gesture/swipe typing on the stock AOSP / LineageOS keyboard (`LatinIME`) by dynamically installing `libjni_latinimegoogle.so` for your device's Android API level and CPU architecture.

## Compatibility

| Feature | Support |
| --- | --- |
| Root managers | Magisk v20.4+, KernelSU, APatch |
| Android 10–17+ (API ≥ 29) | Installs to `/system/product/lib{64,}` |
| Android 9 and older (API ≤ 28) | Installs to `/system/lib{64,}` |
| 64-bit + 32-bit ARM devices | Installs both `arm64-v8a` and `armeabi-v7a` |
| 64-bit-only ARM devices | Installs `arm64-v8a` only |
| 32-bit-only ARM devices | Installs `armeabi-v7a` only |
| Non-ARM (`x86` / `x86_64`) | Not supported (aborts cleanly during install) |
| 16 KB kernel page size | Prints a non-fatal warning; legacy library is 4 KB-aligned |

## Installation

1. Download or build `dist/AOSP-Swipe-Typing-Universal.zip`.
2. **KernelSU (v3.0+ / KernelSU-Next) only:** Make sure you have **one** active metamodule installed (for example, [`meta-overlayfs`](https://github.com/KernelSU-Modules-Repo/meta-overlayfs), Magic Mount, or Hybrid Mount) and **reboot once *before* flashing this module**. *(If you flashed `aosp_swipe_lib` before installing `meta-overlayfs`, re-flash `aosp_swipe_lib` so `meta-overlayfs` copies its files into `modules.img`.)* *(Magisk handles mounting natively and does not need a metamodule.)*
3. Open **Magisk**, **KernelSU**, or **APatch** → **Modules** → **Install from storage** and select the zip.
4. Reboot your device.
5. Enable gesture typing in keyboard settings:
   **Settings → System → Languages & input → On-screen keyboard → Android Keyboard (AOSP) → Gesture typing → Enable gesture typing**.

## How It Works

During flashing, `customize.sh`:

1. Detects the Android API level (`$API`, falling back to `ro.build.version.sdk`) to choose `$MODPATH/system/product` (API ≥ 29) or `$MODPATH/system` (API ≤ 28).
2. Inspects `ro.product.cpu.abilist64`, `ro.product.cpu.abilist32`, `ro.product.cpu.abi`, and `$ARCH` to move only the matching ARM shared library (or libraries) into place.
3. Checks `getconf PAGESIZE` (if available) and logs a warning if running on a 16 KB page-size kernel (`16384`).
4. Removes the temporary `$MODPATH/libs` directory so unused binaries are not left behind.
5. Sets ownership, permissions (`0755` / `0644`), and SELinux contexts (`u:object_r:system_file:s0` globally, and `u:object_r:system_lib_file:s0` on `lib/` and `lib64/` to match stock Android).

## Tested On

- **Samsung Galaxy Tab A 10.5 Wi-Fi (SM-T590 / `gta2xlwifi`)** — LineageOS 24 (Android 17, API 37), kernel `4.9.337-perf+`, SELinux `Enforcing`, KernelSU + `meta-overlayfs` v1.3.1 (confirmed loading cleanly via `nativeloader` and persisting across reboot alongside other modules such as `stevenblock`).

> **Note for older kernels (e.g., 4.9) with `meta-overlayfs`:** Running `metamount.sh` manually *after* boot when another module has already bind-mounted a child path under `/system` (like `/system/etc/hosts`) can fail with `ENOSYS` (`Function not implemented`). At normal boot this does not occur because `metamount.sh` runs before `post-mount.sh`.

## Repository Structure

```text
.
├── .github/workflows/build.yml        # CI syntax check, ELF verification, build & release
├── META-INF/com/google/android/
│   ├── update-binary                  # Magisk v20.4+ installer stub
│   └── updater-script                 # #MAGISK marker
├── libs/
│   ├── arm64-v8a/
│   │   └── libjni_latinimegoogle.so   # 64-bit ARM AArch64 gesture typing library
│   └── armeabi-v7a/
│       └── libjni_latinimegoogle.so   # 32-bit ARM EABI5 gesture typing library
├── .gitattributes                     # Enforces LF line endings for scripts & binary mode for .so
├── .gitignore                         # Ignores build output (dist/), zip archives, OS/IDE junk
├── LICENSE                            # MIT License (module scripts & repository files)
├── README.md
├── build.sh                           # Packages the flashable module zip
├── customize.sh                       # POSIX installer logic
└── module.prop                        # Module metadata
```

## Building From Source

Run the build script from the repository root (works on Linux, macOS, and Windows Git Bash):

```sh
./build.sh
```

This creates `dist/AOSP-Swipe-Typing-Universal.zip` with `module.prop`, `customize.sh`, `META-INF/`, and `libs/` directly at the root of the archive (no extra wrapper folder). `build.sh` uses `zip` when available and falls back to `python3` or PowerShell `.NET ZipArchive`.

### Verifying the Build

```sh
sh -n customize.sh build.sh META-INF/com/google/android/update-binary
unzip -l dist/AOSP-Swipe-Typing-Universal.zip
unzip -t dist/AOSP-Swipe-Typing-Universal.zip
```

## Credits & Third-Party Notice

The bundled `libjni_latinimegoogle.so` binaries are proprietary libraries originally from Google, sourced from the [OpenBoard](https://github.com/erkserkserks/openboard) repository:

- `arm64-v8a`: `app/src/main/jniLibs/arm64-v8a/libjni_latinimegoogle.so`
- `armeabi-v7a`: `app/src/main/jniLibs/armeabi-v7a/libjni_latinimegoogle.so`

They are **not** covered by the MIT License of this repository and remain the property of their respective copyright holder.

## License

The module scripts and repository files are licensed under the [MIT License](LICENSE).
