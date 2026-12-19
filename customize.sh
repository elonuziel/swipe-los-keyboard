#!/system/bin/sh
# customize.sh - Universal Magisk / KernelSU / APatch installer
# Enables gesture/swipe typing on stock AOSP / LineageOS keyboard (LatinIME)

ui_print "********************************************"
ui_print "  AOSP Swipe Typing (libjni_latinimegoogle) "
ui_print "  Version: v1.1 (Universal)                 "
ui_print "********************************************"

# 1. Detect Android API level & version
SDK_API="${API:-}"
if [ -z "$SDK_API" ]; then
  SDK_API="$(getprop ro.build.version.sdk 2>/dev/null)"
fi
ANDROID_RELEASE="$(getprop ro.build.version.release 2>/dev/null)"
[ -n "$ANDROID_RELEASE" ] || ANDROID_RELEASE="unknown"

case "$SDK_API" in
  ''|*[!0-9]*)
    abort "! Unable to determine a valid Android API level (got: '${SDK_API}')."
    ;;
esac

if [ "$SDK_API" -ge 29 ]; then
  REL_BASE="system/product"
else
  REL_BASE="system"
fi
TARGET_BASE="$MODPATH/$REL_BASE"

ui_print "- Android version : ${ANDROID_RELEASE} (API ${SDK_API})"
ui_print "- Target base dir : /${REL_BASE}"

# 2. Detect supported ARM ABIs (64-bit+32-bit, 64-bit-only, 32-bit-only)
ABILIST64="$(getprop ro.product.cpu.abilist64 2>/dev/null)"
ABILIST32="$(getprop ro.product.cpu.abilist32 2>/dev/null)"
PRIMARY_ABI="$(getprop ro.product.cpu.abi 2>/dev/null)"

ui_print "- ABI list (64)   : ${ABILIST64:-<empty>}"
ui_print "- ABI list (32)   : ${ABILIST32:-<empty>}"
ui_print "- Primary ABI     : ${PRIMARY_ABI:-<empty>}"
[ -n "${ARCH:-}" ] && ui_print "- Installer ARCH  : ${ARCH}"

SUPPORT_ARM64=0
SUPPORT_ARM32=0

case ",$ABILIST64," in
  *,arm64-v8a,*)
    SUPPORT_ARM64=1
    ;;
esac

case ",$ABILIST32," in
  *,armeabi-v7a,*)
    SUPPORT_ARM32=1
    ;;
esac

# Fallback to ro.product.cpu.abi / $ARCH when abilist properties are absent
if [ "$SUPPORT_ARM64" -eq 0 ] && [ "$SUPPORT_ARM32" -eq 0 ]; then
  if [ -z "$ABILIST64" ] && [ -z "$ABILIST32" ]; then
    case "$PRIMARY_ABI" in
      arm64-v8a)
        SUPPORT_ARM64=1
        ;;
      armeabi-v7a)
        SUPPORT_ARM32=1
        ;;
      '')
        case "${ARCH:-}" in
          arm64)
            SUPPORT_ARM64=1
            ;;
          arm)
            SUPPORT_ARM32=1
            ;;
        esac
        ;;
    esac
  fi
fi

if [ "$SUPPORT_ARM64" -eq 0 ] && [ "$SUPPORT_ARM32" -eq 0 ]; then
  abort "! Unsupported CPU architecture (no arm64-v8a or armeabi-v7a support detected). This module only bundles ARM libraries."
fi

# 3. Check kernel page size (warning only)
PAGESIZE=""
if command -v getconf >/dev/null 2>&1; then
  PAGESIZE="$(getconf PAGESIZE 2>/dev/null || true)"
fi

if [ "$PAGESIZE" = "16384" ]; then
  ui_print " "
  ui_print "! WARNING: 16 KB kernel page size detected (PAGESIZE=16384)."
  ui_print "! This legacy libjni_latinimegoogle.so is 4 KB-aligned and may"
  ui_print "! fail to load on 16 KB page-size kernels (e.g. Android 15+)."
  ui_print "! Continuing installation anyway."
  ui_print " "
elif [ -n "$PAGESIZE" ]; then
  ui_print "- Kernel page size: ${PAGESIZE} bytes"
fi

# Install matching native libraries
INSTALLED=""

if [ "$SUPPORT_ARM64" -eq 1 ]; then
  SRC64="$MODPATH/libs/arm64-v8a/libjni_latinimegoogle.so"
  DST64_DIR="$TARGET_BASE/lib64"
  DST64="$DST64_DIR/libjni_latinimegoogle.so"
  if [ ! -f "$SRC64" ]; then
    abort "! Missing bundled library: libs/arm64-v8a/libjni_latinimegoogle.so"
  fi
  mkdir -p "$DST64_DIR" || abort "! Failed to create $DST64_DIR"
  mv -f "$SRC64" "$DST64" || abort "! Failed to install arm64-v8a library to $DST64"
  ui_print "- Installed (64)  : /${REL_BASE}/lib64/libjni_latinimegoogle.so"
  INSTALLED="${INSTALLED} /${REL_BASE}/lib64/libjni_latinimegoogle.so"
fi

if [ "$SUPPORT_ARM32" -eq 1 ]; then
  SRC32="$MODPATH/libs/armeabi-v7a/libjni_latinimegoogle.so"
  DST32_DIR="$TARGET_BASE/lib"
  DST32="$DST32_DIR/libjni_latinimegoogle.so"
  if [ ! -f "$SRC32" ]; then
    abort "! Missing bundled library: libs/armeabi-v7a/libjni_latinimegoogle.so"
  fi
  mkdir -p "$DST32_DIR" || abort "! Failed to create $DST32_DIR"
  mv -f "$SRC32" "$DST32" || abort "! Failed to install armeabi-v7a library to $DST32"
  ui_print "- Installed (32)  : /${REL_BASE}/lib/libjni_latinimegoogle.so"
  INSTALLED="${INSTALLED} /${REL_BASE}/lib/libjni_latinimegoogle.so"
fi

# 4. Clean up temporary libs directory and set permissions + SELinux contexts
rm -rf "$MODPATH/libs"
set_perm_recursive "$MODPATH" 0 0 0755 0644
if [ -d "$TARGET_BASE/lib64" ]; then
  set_perm_recursive "$TARGET_BASE/lib64" 0 0 0755 0644 u:object_r:system_lib_file:s0
fi
if [ -d "$TARGET_BASE/lib" ]; then
  set_perm_recursive "$TARGET_BASE/lib" 0 0 0755 0644 u:object_r:system_lib_file:s0
fi

# 5. Finish & user instructions
ui_print " "
ui_print "- Permissions set (dirs: 0755, files: 0644)"
ui_print "- SELinux context set on lib dirs (system_lib_file)"
ui_print "- Installed files:${INSTALLED}"
ui_print " "
ui_print "********************************************"
ui_print " Installation complete!"
ui_print " 1. Reboot your device."
ui_print " 2. Open Settings -> System -> Languages &"
ui_print "    input -> On-screen keyboard ->"
ui_print "    Android Keyboard (AOSP) -> Gesture typing"
ui_print " 3. Enable 'Gesture typing'."
ui_print "********************************************"
