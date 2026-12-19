#!/usr/bin/env sh
set -eu

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
cd "$SCRIPT_DIR"

OUT_DIR="$SCRIPT_DIR/dist"
OUT_ZIP="$OUT_DIR/AOSP-Swipe-Typing-Universal.zip"

# Verify required files exist
for f in \
  "module.prop" \
  "customize.sh" \
  "META-INF/com/google/android/update-binary" \
  "META-INF/com/google/android/updater-script" \
  "libs/arm64-v8a/libjni_latinimegoogle.so" \
  "libs/armeabi-v7a/libjni_latinimegoogle.so"
do
  if [ ! -f "$f" ]; then
    echo "ERROR: Missing required file: $f" >&2
    exit 1
  fi
done

mkdir -p "$OUT_DIR"
rm -f "$OUT_ZIP"

# Package module files directly at the root of the zip (no wrapper directory)
if command -v zip >/dev/null 2>&1; then
  zip -r9 "$OUT_ZIP" \
    module.prop \
    customize.sh \
    META-INF \
    libs
elif command -v python3 >/dev/null 2>&1 && python3 -c "import zipfile" >/dev/null 2>&1; then
  python3 - "$OUT_ZIP" <<'EOF'
import os, sys, zipfile

out_zip = sys.argv[1]
entries = ["module.prop", "customize.sh", "META-INF", "libs"]
with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for entry in entries:
        if os.path.isfile(entry):
            zf.write(entry, entry.replace(os.sep, "/"))
        elif os.path.isdir(entry):
            for root, dirs, files in os.walk(entry):
                dirs.sort()
                for name in sorted(files):
                    full = os.path.join(root, name)
                    arc = full.replace(os.sep, "/")
                    zf.write(full, arc)
EOF
elif command -v powershell.exe >/dev/null 2>&1; then
  if command -v cygpath >/dev/null 2>&1; then
    PS_OUT_ZIP="$(cygpath -w "$OUT_ZIP")"
    PS_ROOT="$(cygpath -w "$SCRIPT_DIR")"
  else
    PS_OUT_ZIP="$OUT_ZIP"
    PS_ROOT="$SCRIPT_DIR"
  fi
  powershell.exe -NoProfile -Command "
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    \$root = '$PS_ROOT'
    \$outZip = '$PS_OUT_ZIP'
    if (Test-Path \$outZip) { Remove-Item -Force \$outZip }
    \$fs = [System.IO.File]::Open(\$outZip, [System.IO.FileMode]::Create)
    \$zip = New-Object System.IO.Compression.ZipArchive(\$fs, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
      \$items = @(
        'module.prop',
        'customize.sh',
        'META-INF/com/google/android/update-binary',
        'META-INF/com/google/android/updater-script',
        'libs/arm64-v8a/libjni_latinimegoogle.so',
        'libs/armeabi-v7a/libjni_latinimegoogle.so'
      )
      foreach (\$rel in \$items) {
        \$full = Join-Path \$root \$rel
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(\$zip, \$full, \$rel, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
      }
    } finally {
      \$zip.Dispose()
      \$fs.Dispose()
    }
  "
else
  echo "ERROR: No zip tool found (need zip, python3, or powershell.exe)." >&2
  exit 1
fi

echo "Built: $OUT_ZIP"
