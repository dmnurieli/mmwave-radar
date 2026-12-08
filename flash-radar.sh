#!/usr/bin/env bash
# Flash the mmWave radar-tracker firmware to an ESP32-2432S028 (Cheap Yellow Display).
# Board must be in DOWNLOAD mode: hold BOOT, tap RESET (or RST), release BOOT.
# Do not run this unless you intend to reflash the board. It only writes
# flash over USB; it does not transmit over the air. The LD2450 is not
# involved in this step.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
FW="$ROOT/firmware"
VENV_ROOT="$ROOT"

if [ ! -f "$FW/mmwave_radar.bin" ] && { [ ! -f "$FW/firmware.bin" ] || [ ! -f "$FW/bootloader.bin" ] || [ ! -f "$FW/partitions.bin" ]; }; then
  echo "Firmware images not found in $FW"
  echo "Run:  $FW/build.sh"
  exit 1
fi

if [ -f "$VENV_ROOT/.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$VENV_ROOT/.venv/bin/activate"
elif [ -f "$ROOT/../.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$ROOT/../.venv/bin/activate"
fi
if ! command -v esptool >/dev/null 2>&1 && ! command -v esptool.py >/dev/null 2>&1; then
  echo "esptool not found. Activate $VENV_ROOT/.venv or pip install esptool."
  exit 1
fi
ESPTOOL="$(command -v esptool || true)"
if [ -z "$ESPTOOL" ]; then
  ESPTOOL="$(command -v esptool.py)"
fi

PORT="${1:-}"
if [ -z "$PORT" ]; then
  # CYD boards almost always use a CH340 USB-UART (cu.wchusbserial* / cu.usbserial*).
  # Also accept cu.SLAB_USBtoUART (CP2102) and cu.usbmodem* just in case.
  PORT=$(ls /dev/cu.wchusbserial* /dev/cu.usbserial* /dev/cu.SLAB_USBtoUART* /dev/cu.usbmodem* 2>/dev/null | grep -v blackmagic | head -1 || true)
fi
if [ -z "$PORT" ]; then
  echo "No serial port found. Plug the CYD in with a USB-C *data* cable,"
  echo "put it in download mode (hold BOOT, tap RESET, release BOOT), and retry."
  echo "On macOS the port is usually /dev/cu.wchusbserialXXXX or /dev/cu.usbserial-XXXX."
  exit 1
fi

# Classic ESP32 (WROOM-32 on the CYD): 4MB flash, DIO, 40 MHz.
# Preferred path: one merged image at 0x0. Fallback: the four offset files.
echo "Flashing mmWave radar firmware via $PORT ..."
if [ -f "$FW/mmwave_radar.bin" ]; then
  echo "  merged image        0x0      $FW/mmwave_radar.bin"
  "$ESPTOOL" --chip esp32 --port "$PORT" --baud 460800 --before default-reset --after hard-reset \
    write-flash -z --flash-mode dio --flash-freq 40m --flash-size 4MB \
    0x0 "$FW/mmwave_radar.bin"
else
  BOOT_OFF=0x1000
  PART_OFF=0x8000
  BOOTAPP_OFF=0xe000
  APP_OFF=0x10000
  echo "  bootloader          $BOOT_OFF  $FW/bootloader.bin"
  echo "  partition-table     $PART_OFF  $FW/partitions.bin"
  if [ -f "$FW/boot_app0.bin" ]; then
    echo "  boot_app0           $BOOTAPP_OFF  $FW/boot_app0.bin"
  fi
  echo "  app                 $APP_OFF  $FW/firmware.bin"
  ARGS=(--chip esp32 --port "$PORT" --baud 460800 --before default-reset --after hard-reset
    write-flash -z --flash-mode dio --flash-freq 40m --flash-size 4MB
    "$BOOT_OFF" "$FW/bootloader.bin"
    "$PART_OFF" "$FW/partitions.bin")
  if [ -f "$FW/boot_app0.bin" ]; then
    ARGS+=("$BOOTAPP_OFF" "$FW/boot_app0.bin")
  fi
  ARGS+=("$APP_OFF" "$FW/firmware.bin")
  "$ESPTOOL" "${ARGS[@]}"
fi

echo "Done. The CYD should reboot into the radar UI (320x240 landscape)."
echo "If the screen stays black, retrace the BOOT/RESET dance and flash again."
echo "USB serial (CH340) is 460800 8N1 JSON for the optional PC viewer:"
echo "  $ROOT/host/run.sh"
echo "Wiring for the LD2450 is in $ROOT/wiring.md — connect it after a successful flash, or before; either works."
