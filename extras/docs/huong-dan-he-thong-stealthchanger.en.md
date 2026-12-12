# StealthChanger operation

[Tiếng Việt](huong-dan-he-thong-stealthchanger.md) · [Cartographer calibration](cartographer-v3-can-commissioning.vi.md) · [Current issues](../../KNOWN_ISSUES.md)

Before motion, check homing, tool detection and the path. Remove the PF2 holder before G28, QGL, touch, mesh or printing. Use a homed Z coordinate for clearance.

## Print

Use the [Orca machine preset](../../Orca%20Config/Voron%20Stealthchanger.json) and enable object labels for adaptive mesh. Pass `TOOL`, `BED_TEMP` and temperatures only for used tools. Set `T0_PURGE_TEMP` and `T0_MATERIAL` for the filament actually loaded in T0, even when another tool prints. An enabled, empty T0 sensor selects a dry wipe.

[`PRINT_START`](../../config/Printer-Setup/print-macros.cfg) checks both saved Cartographer models. It homes, picks up and cleans T0, lets the bed settle, runs QGL, wipes again, sets Z by touch, and runs `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1` when objects have been defined. Unlabeled G-code, including Orca calibration jobs, uses `BED_MESH_CALIBRATE METHOD=scan` over the full configured area. It then restores the bed and first purge tool temperature together, primes each used tool and leaves the print's first tool mounted. Manual `QUAD_GANTRY_LEVEL` works with an empty shuttle or any sensor-verified tool (`T0`–`T4`). If tool presence fails during printing, inspect the shuttle before resuming. After 30 minutes in `PAUSE`, `[idle_timeout]` turns off only tool hotends and keeps the bed heater and XYZ steppers energized for safe `RESUME`. Maintenance and calibration macros soft-reject during active prints or pauses to prevent `gcode:command_error` from uninitializing KTC.

## Tool calibration

1. With the PF2 holder removed, home the idle printer and lift to Z15. Fit the holder at X81/Y−7.
2. Check released and pressed states with `QUERY_ENDSTOPS`. Run `CALIBRATION_STATUS` and supervise `CALIBRATE_MOVE_OVER_PROBE` to check the path.
3. Run `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` with an attendant ready to stop the printer. PF2 gives coarse relative Z. Remove the holder afterward.
4. Measure XY with Axiscope, back up the active CFG before applying approved offsets, and verify each tool's final Z on an attended first layer. Review `CHECK_OFFSETS`.
