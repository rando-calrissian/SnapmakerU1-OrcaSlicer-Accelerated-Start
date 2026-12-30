# Snapmaker U1 accelerated start for OrcaSlicer

A machine start G-code for the Snapmaker U1 that gets to the first layer one to
two and a half minutes sooner than OrcaSlicer's own. It does the same checks in a
different order and lets the nozzle heat and cool while other steps run.

## Use

1. In OrcaSlicer, save a copy of your U1 printer profile.
2. Replace its "Machine start G-code" with the contents of `machine_start.gcode`.
3. Slice again.

OrcaSlicer 2.5.5 has the same start G-code for the 0.2, 0.4, 0.6 and 0.8 mm nozzles.
To go back, select your old profile.

## What is different

The first commit is OrcaSlicer's own start G-code, so
`git log -p machine_start.gcode` shows every change.

| Change | Measured saving |
|---|---|
| Heats to print temperature while homing, purges, then cools down during the camera check of the bed | 33 s |
| Heats for the nozzle cleaning during the build plate check | 14 s |
| Draws the prime line at twice the speed (not for TPU, TPE or nozzles up to 0.3 mm) | 8.5 s |
| Homes Z the first time with fewer probes, the final Z homing is unchanged | 5 s |
| Bed leveling without the scan of the four corners, and without the 60 s soak up to a bed temperature of 70 °C | 94 s |
| Accepts a bed that is up to 5 °C too warm instead of waiting for it to cool down | depends on the bed |
| Cools the nozzle down before the second nozzle cleaning instead of after it, so that nothing oozes before the final Z homing | costs about 7 s |
| Moves to and from the purge position at 400 mm/s instead of 200 | under 2 s, calculated |

Before each step that touches the bed, the G-code waits for the nozzle to be at
most 50 °C below print temperature, and 90 °C below for homing Z, the second nozzle
cleaning and the mesh.
OrcaSlicer's start does the camera check at 140 °C and the plate check at 90 °C
below, so the nozzle is hotter in those two.

## Measured start times

Time from the start of the print to the first layer, from `klippy.log`, one run each.
Measured with commit `739e5da`, before the faster moves and the later second cleaning
were added.

| | OrcaSlicer 2.5.5 | This |
|---|---|---|
| Purge on | 327 s | 266 s |
| Purge off | 319 s | 216 s |
| Purge and bed leveling on | about 480 s, put together from two logs | 323 s |

Tested with firmware 2.2.0 (Extended Firmware with the Print Start mod), a 0.4 mm
nozzle, PLA at 220 °C and one toolhead. I have used this start G-code for all my prints
since December 27, 2026, including one with two toolheads, without problems. Times with other
materials and nozzle sizes have not been measured.

## Why it does not use the side fan

An earlier version (`ff40f0e`) cooled the nozzle at the side fan, at X5 Y140, as the
printer's own toolhead calibration does. It made no difference: with the part cooling
fan on, `fan-test/side_fan_test.cfg` measured 2.0 to 2.1 °C/s with the side fan at
3125 rpm, at four places, and 2.1 to 2.2 °C/s without it.

## Purge at the start

In a print started from OrcaSlicer, Fluidd or Mainsail the stock firmware skips the
purge, because it does not know which toolheads the print uses. The nozzle still
heats up and cools down for it. The Print Start mod in
[SnapmakerU1-Extended-Firmware-Mod-Virtual-Toolheads](https://github.com/rando-calrissian/SnapmakerU1-Extended-Firmware-Mod-Virtual-Toolheads)
fixes that, from version 0.9. It also skips the heating when the purge is turned off, which the
"Purge off" time above needs. Without the mod this start G-code still works.

## Purge test

`purge-test/purge_test.cfg` shortens the purge from 20 mm and a 5 s wait to 5 mm and
1.5 s. It is a Klipper file for testing, separate from the start G-code: copy it to
`extended/klipper/` on the printer and restart Klipper. Soft filament gets 10 mm at a
lower speed and the full wait. Print quality with it has not been checked yet.

## License

AGPL-3.0, like OrcaSlicer, which the start G-code comes from.
