# Wiring: HLK-LD2450 → ESP32-2432S028 (Cheap Yellow Display)

This is the "mini" build: one LD2450 tracking radar plus the CYD. The
firmware also accepts an optional HLK-LD2410C presence module (and an
optional LD2420); those are documented at the bottom. Missing sensors
do not block boot — without the LD2450 you just get the radar screen
and a red "no data" dot for that sensor. You can run DEMO / SIM to
preview the UI before the module is even plugged in.

Pinout is taken from the upstream project
(`firmware/include/config.h` and `docs/CYD-Verkabelung.svg`). The
author flagged the diagram as **not probed on a real board**, so
confirm pin 1 of each JST with a meter before applying power. Logic
on the LD2450 TX pin is 3.3 V (the module itself wants 5 V on VCC).

## Connectors on the CYD

The CYD exposes three 4-pin **JST SH 1.25 mm** connectors (not 2.54 mm
Dupont). Pin 1 is marked on the silk (or is the pin next to the "1" /
notch — check your board).

| Connector | Pin 1 | Pin 2 | Pin 3 | Pin 4 |
|---|---|---|---|---|
| **P1**  | VIN (5 V from USB) | TX = IO1 (leave free) | RX = IO3 (leave free) | GND |
| **CN1** | GND | **IO22** | IO27 | 3V3 |
| **P3**  | GND | IO35 (input-only) | **IO22** (same net as CN1 pin 2) | IO21 |

**IO22 is on both CN1 pin 2 and P3 pin 3.** Use one of those two
sockets for the LD2450, never both.

A breadboard jumper will not plug into a JST SH 1.25 mm housing. Use
a short **JST SH 1.25 mm 4-pin to Dupont** pigtail (commonly sold as
a "CYD JST SH 1.25 cable"), or solder flying leads on the module
side. Do not force a 2.54 mm header into the CYD's JST sockets.

## LD2450 pinout

The module is a 4-pin connector, typically labelled:

| LD2450 pin | Function | Notes |
|---|---|---|
| 5V / VCC | 5 V power | ~120 mA. Do **not** feed this from the CYD's 3V3 pin. |
| GND | ground | Common ground with the CYD is required. |
| TX | UART data out | 256000 8N1, 3.3 V logic. This is the only data wire we use. |
| RX | UART data in | Leave **unconnected**. The firmware is receive-only. |

Default baud is **256000** (not 115200 — some write-ups get this
wrong; eric-rolph's OLED project is one of them). Confirm the
silkscreen on your module; if a vendor pre-sets 115200 you would
have to change `BAUD_LD2450` in `firmware/include/config.h` and
rebuild.

## Required connections (LD2450 only)

```
LD2450 5V   ──→  CYD P1 pin 1   (VIN, 5 V)
LD2450 GND  ──→  CYD P1 pin 4   (GND)     — or CN1 pin 1 / P3 pin 1, same ground
LD2450 TX   ──→  CYD CN1 pin 2  (IO22)    — firmware: Serial2, 256000 8N1, RX-only
LD2450 RX        (no connection)
```

Alternative for the data line: LD2450 TX → CYD P3 pin 3 (also IO22).
Pick one.

Power the CYD from USB (a data-capable USB-C cable, ≥ 1 A supply /
power bank). Total draw is the CYD plus ~120 mA for the LD2450; a
phone-charger-grade 5 V / 1 A source is enough. Measure 5 V on P1
pin 1 before connecting the module the first time.

### What this looks like in the firmware

```c
#define PIN_RX_LD2450     22      // Serial2, CN1/P3 (IO22), 256000 Baud
Serial2.begin(256000, SERIAL_8N1, /*rx=*/22, /*tx=*/-1);
```

The ESP32 never drives a TX pin toward the sensor, so a wiring
mistake on the unused LD2450 RX pin cannot fry the module that way.
A 5 V / GND swap still can — double-check those two first.

## Orientation and range

Mount the LD2450 at the top (or "front") of the CYD, antenna facing
the room, roughly in the plane of the display. The firmware throws
away targets behind the device (`y <= 150 mm`), closer than **0.8 m**
(`MIN_RANGE_MM` 800), or outside a **±60°** front sector. Honest
working envelope:

- up to **3 moving targets**
- real X/Y (distance + angle), not just "something moved"
- about **6–8 m** forward, **60°** horizontal field of view
- ~10 Hz updates
- standing-still people can drop off the LD2450 after a short time
  (that's what the optional LD2410C is for — it "holds" a static
  target)

If left and right are mirrored on the screen, the on-device Settings
page has an "X spiegeln / mirror X" toggle (saved in flash).

## Optional: HLK-LD2410C (presence, holds still targets)

Only if you bought the cheap presence module too. It does not give
angle, it only confirms "something is still there at about this
range," which lets the firmware keep a stationary person on screen
after the LD2450 stops reporting them.

```
LD2410C VCC  ──→  CYD P1 pin 1   (VIN, 5 V)   ~79 mA
LD2410C GND  ──→  common GND
LD2410C TX   ──→  CYD CN1 pin 3  (IO27)       Serial1, 256000 8N1, RX-only
LD2410C RX, OUT   (no connection)
```

Without it, moving targets still track normally. Stationary ones may
fade after a few hundred milliseconds. That is expected.

## Optional: HLK-LD2420

Not in the core kit. If you add one later: **3.3 V only** (never 5 V)
to CN1 pin 4, OT2 (UART TX) to P3 pin 2 (IO35), 115200 baud, and
rebuild with `-DENABLE_LD2420=1`. That steals UART0, so the USB JSON
viewer is disabled in that build.

## Pins you must not reuse

Already taken by the display, backlight, and touch controller:

- TFT (ILI9341): IO12, 13, 14, 15, 2, 21 (backlight)
- Touch (XPT2046): IO25, 32, 33, 36, 39
- BOOT button: IO0

IO22, IO27, and IO35 are the free ones brought out on CN1 / P3,
which is why the firmware uses them.

## Quick checks before first power-up

1. 5 V is on P1 pin 1, **not** on CN1 pin 4 (3V3).
2. LD2450 TX goes to IO22, not to IO27 (IO27 is the optional LD2410C).
3. IO22 is used on only one connector.
4. Common ground is connected.
5. The CYD is powered from a USB data cable, not a charge-only cable.
