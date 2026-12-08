# Host / PC viewer

The radar UI lives on the CYD's own 2.8" screen. You do not need a host
app to use it.

Optionally, the firmware also streams a JSON line ~20 times a second
over the CYD's USB-UART (CH340) at 460800 8N1. The upstream Web Serial
viewer in `firmware/viewer/` draws the same radar on a computer
(Chrome or Edge — Web Serial is required; Safari will not work).

```bash
cd `.`
./run.sh
```

That starts a local HTTP server on port 8000 and prints the URL.
Open it in Chrome, click Connect / Verbinden, and pick the CYD's
serial port.

Serial commands the firmware accepts (newline-terminated):

- `sim 1`  — demo simulation (moving fake targets; same as DEMO on the screen or the BOOT button)
- `sim 0`  — simulation off
- `reset`  — clear tracks

The viewer is a convenience, not a requirement. If you only care about
the handheld screen, skip this folder.
