#!/usr/bin/env bash
# Build the CYD + LD2450 mmWave radar-tracker firmware (PlatformIO).
# Produces flashable images under this directory. Does not flash anything.
set -euo pipefail
FW="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$FW/.." && pwd)"
HARDWARE_ROOT="$(cd "$ROOT/.." && pwd)"
ENV_NAME="cyd-tracker"

if [ -f "$HARDWARE_ROOT/.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$HARDWARE_ROOT/.venv/bin/activate"
fi
if ! command -v pio >/dev/null 2>&1; then
  echo "platformio (pio) not found. Activate $HARDWARE_ROOT/.venv or: pip install platformio"
  exit 1
fi

cd "$FW"
echo "Building env:$ENV_NAME (esp32dev / Arduino, espressif32@6.9.0) ..."
pio run -e "$ENV_NAME"

BUILD="$FW/.pio/build/$ENV_NAME"
if [ ! -f "$BUILD/firmware.bin" ] || [ ! -f "$BUILD/bootloader.bin" ] || [ ! -f "$BUILD/partitions.bin" ]; then
  echo "Build finished but expected images are missing in $BUILD"
  ls -la "$BUILD" || true
  exit 1
fi

# Stage a stable, documented set of images next to this script (not inside .pio).
cp -f "$BUILD/firmware.bin"   "$FW/firmware.bin"
cp -f "$BUILD/bootloader.bin" "$FW/bootloader.bin"
cp -f "$BUILD/partitions.bin" "$FW/partitions.bin"
if [ -f "$BUILD/boot_app0.bin" ]; then
  cp -f "$BUILD/boot_app0.bin" "$FW/boot_app0.bin"
else
  # Framework copy of boot_app0, used at 0xe000 on classic ESP32 Arduino.
  BOOT_APP0=$(find "$HOME/.platformio/packages" -path '*framework-arduinoespressif32*/tools/partitions/boot_app0.bin' 2>/dev/null | head -1 || true)
  if [ -n "$BOOT_APP0" ]; then
    cp -f "$BOOT_APP0" "$FW/boot_app0.bin"
  else
    echo "WARNING: boot_app0.bin not found; merged image will omit 0xe000."
  fi
fi

# Copy flasher_args if PlatformIO wrote one.
if [ -f "$BUILD/flasher_args.json" ]; then
  cp -f "$BUILD/flasher_args.json" "$FW/flasher_args.json"
fi

ESPTOOL="$(command -v esptool || true)"
if [ -z "$ESPTOOL" ]; then
  ESPTOOL="$(command -v esptool.py || true)"
fi

# Merged image at 0x0, matching the upstream German notes (single-file flash).
# Classic ESP32 (not S2/S3): bootloader at 0x1000, partitions 0x8000,
# boot_app0 0xe000, app 0x10000. Flash: 4MB, DIO, 40 MHz (esp32dev default).
if [ -n "$ESPTOOL" ]; then
  MERGE_ARGS=(--chip esp32 merge-bin -o "$FW/mmwave_radar.bin"
    --flash-mode dio --flash-freq 40m --flash-size 4MB
    0x1000 "$FW/bootloader.bin"
    0x8000 "$FW/partitions.bin")
  if [ -f "$FW/boot_app0.bin" ]; then
    MERGE_ARGS+=(0xe000 "$FW/boot_app0.bin")
  fi
  MERGE_ARGS+=(0x10000 "$FW/firmware.bin")
  # esptool 5.x uses merge-bin; fall back to merge_bin if needed.
  if ! "$ESPTOOL" "${MERGE_ARGS[@]}"; then
    MERGE_ARGS[2]=merge_bin
    "$ESPTOOL" "${MERGE_ARGS[@]}"
  fi
  # Also keep a clearly named app-only copy.
  cp -f "$FW/firmware.bin" "$FW/mmwave_radar_app.bin"
else
  echo "esptool not found; skipped merged image. App image is $FW/firmware.bin"
  cp -f "$FW/firmware.bin" "$FW/mmwave_radar_app.bin"
fi

python3 - << PY
import os, json
fw = os.environ.get("FW", "$FW")
files = [
  "bootloader.bin", "partitions.bin", "boot_app0.bin",
  "firmware.bin", "mmwave_radar_app.bin", "mmwave_radar.bin",
]
print("Staged images in", fw)
for n in files:
    p = os.path.join(fw, n)
    if os.path.isfile(p):
        print(f"  {n:24s} {os.path.getsize(p):8d} bytes")
# Write a small manifest the flash script can read.
manifest = {
  "chip": "esp32",
  "board": "esp32dev",
  "fqbn": "esp32:esp32:esp32",
  "flash_mode": "dio",
  "flash_freq": "40m",
  "flash_size": "4MB",
  "offsets": {
    "bootloader": "0x1000",
    "partition-table": "0x8000",
    "boot_app0": "0xe000",
    "app": "0x10000",
    "merged": "0x0",
  },
}
with open(os.path.join(fw, "flasher_args.json"), "w") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
print("Wrote flasher_args.json")
PY

echo "Build complete. Nothing was flashed."
