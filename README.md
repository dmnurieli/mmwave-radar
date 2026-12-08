# mmwave-radar

A real position-tracking radar for the **ESP32-2432S028** ("Cheap Yellow
Display" — ESP32-WROOM-32 with a 2.8" 320×240 ILI9341 touchscreen) plus an
**HLK-LD2450** 24 GHz mmWave module. The CYD draws a top-down radar sweep on
its own screen, with a blip per tracked body — distance and angle, up to
three targets at once.

> **Scope notice.** Lab use on hardware you own. Nothing is flashed unless
> you run the flash script yourself. The LD2450 transmits a low-power 24 GHz
> signal in the license-free ISM band; treat it like any other radio module
> you are responsible for.

## What this can and cannot do

This is actual radar, not Wi-Fi CSI. The LD2450 times the echo, so you get a
real X/Y for each moving person (range + azimuth).

Honest envelope (Hi-Link datasheet + firmware filters):

- up to **3 moving targets** at once
- about **6–8 m** forward, **±60°** horizontal field of view
- updates ~10 times a second
- targets closer than **0.8 m**, behind the device, or outside the 60° sector
  are dropped
- a person who stands completely still can drop off the LD2450 after a short
  time (an optional LD2410C presence module "holds" stationary targets)
- **not** a through-wall camera, and it will not draw a floor-plan

The firmware runs fully offline: no Wi-Fi, no passwords.

## Upstream

Working copy of
[Bartuan3600/cyd-radar-tracker](https://github.com/Bartuan3600/cyd-radar-tracker)
(MIT). Packaging, wiring notes, flash script, and host helper in this repo are
local additions. See `LICENSE` (upstream copyright) and `docs/SOURCE.md`.

## Layout

```
mmwave-radar/
  firmware/          PlatformIO project
  firmware/build.sh  reproduce the build
  flash-radar.sh     write firmware to the CYD (you run this)
  wiring.md          LD2450 → CYD pin map
  host/run.sh        optional Chrome/Edge Web Serial viewer
  docs/              upstream wiring diagram + screenshots
```

Board / flash: `esp32dev` (fqbn `esp32:esp32:esp32`), Arduino framework,
espressif32@6.9.0, **4 MB**, **DIO**, **40 MHz**. Offsets: bootloader
`0x1000`, partitions `0x8000`, boot_app0 `0xe000`, app `0x10000`.

## 1. Wire the LD2450

See [`wiring.md`](wiring.md). Confirm pin 1 of each JST with a meter before
applying power. Logic on the LD2450 TX pin is 3.3 V; the module wants 5 V on
VCC.

## 2. Build

```bash
cd firmware
./build.sh
```

Requires PlatformIO (`pip install platformio` or a local `.venv`).

## 3. Flash

Put the CYD in download mode (**hold BOOT, tap RESET, release BOOT**):

```bash
./flash-radar.sh          # or pass a port: ./flash-radar.sh /dev/cu.wchusbserialXXXX
```

## 4. Optional host viewer

```bash
cd host
./run.sh
```

## License

MIT © 2026 Bartuan3600 (upstream). See `LICENSE`.
