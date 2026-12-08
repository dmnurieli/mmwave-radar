# Firmware build notes

Built 15 Nov 2026 (local time).
Nothing was flashed. No radio was transmitted.

## Source

Working copy of Bartuan3600/cyd-radar-tracker (MIT), taken from

  `.`

The reference clone was not edited. This directory is the only place
local copies and build artifacts live.

Why this repo: it already targets the ESP32-2432S028R (CYD), drives
the ILI9341 (TFT_eSPI, USER_SETUP_LOADED pinout in platformio.ini)
and XPT2046 touch, and reads the HLK-LD2450 on Serial2 / IO22 at
256000 8N1, RX-only. eric-rolph/esp32-radar-tracker is ESP32-S3 +
OLED / CircuitPython. jtackentien/mmwave-radar-tracker has no
firmware checked in yet.

## Toolchain

- PlatformIO Core 6.2.0 from `.`
- platform espressif32@6.9.0
- framework-arduinoespressif32 ~3.20017.0 (Arduino-ESP32 2.0.17)
- toolchain-xtensa-esp32 8.4.0+2021r2-patch5
- libs: bodmer/TFT_eSPI ^2.5.43, PaulStoffregen/XPT2046_Touchscreen v1.4
- board: esp32dev  (fqbn esp32:esp32:esp32)
- flash: 4 MB, DIO, 40 MHz; default.csv partitions (1.25 MB app)
- env: cyd-tracker

Reproduce: `./build.sh` in this directory.

## Image check

pio run reported RAM 8.4% (27496 / 327680) and Flash 27.2%
(356721 / 1310720), matching the upstream README.

| File | Bytes | Flash offset |
|---|---|---|
| bootloader.bin | 17536 | 0x1000 |
| partitions.bin | 3072 | 0x8000 |
| boot_app0.bin | 8192 | 0xe000 |
| firmware.bin / mmwave_radar_app.bin | 357088 | 0x10000 |
| mmwave_radar.bin (merged) | 422624 | 0x0 |

ESP32 image magic 0xE9 confirmed at mmwave_radar.bin offset 0x1000
(bootloader) and 0x10000 (app). Merged with esptool 5.6.0
(`merge-bin --flash-mode dio --flash-freq 40m --flash-size 4MB`).

## Host tests (no hardware)

`test/run_host_test.sh`: 6 configs, 86 / 94 / 86 / 94 / 86 / 81
checks, 0 failed. Covers LD2450/LD2410C parsers, fusion, front
filter, outlier gate, and "LD2450 only → no hold of a stationary
target."

`test/run_json_test.sh`: 181 checks + 80 snapshots / 1370
validations, 0 failed. JSON stream sized for 460800 baud.

## Flash (you run this, not the assistant)

See ../flash-radar.sh. Chip is classic ESP32, not S2/S3. CYD USB
is a CH340. Download mode: hold BOOT, tap RESET, release BOOT.
