# StealthChanger operation

[Tiếng Việt](huong-dan-he-thong-stealthchanger.md) · [Cartographer calibration](cartographer-v3-can-commissioning.vi.md) · [Current issues](../../KNOWN_ISSUES.md)

Check the travel path and keep the PF2 holder and cable secured clear of moving parts.

## Print

Use the [Orca machine preset](../../Orca%20Config/Voron%20Stealthchanger.json) and enable object labels for adaptive mesh. Pass `TOOL`, `BED_TEMP` and temperatures only for used tools. Set `T0_PURGE_TEMP` and `T0_MATERIAL` for the filament actually loaded in T0, even when another tool prints. The macro dry-wipes when the enabled T0 sensor reports empty or when older G-code supplies neither a T0 purge temperature nor a T0 print temperature.

[`PRINT_START`](../../config/Printer-Setup/print-macros.cfg) checks both saved Cartographer models. It homes, picks up and cleans T0, lets the bed settle, runs QGL, wipes again, sets Z by touch, and runs `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1` when objects have been defined. Unlabeled G-code, including Orca calibration jobs, uses `BED_MESH_CALIBRATE METHOD=scan` over the full configured area. It then restores the bed and first purge tool temperature together, primes each used tool and leaves the print's first tool mounted. Manual `QUAD_GANTRY_LEVEL` works with an empty shuttle or any sensor-verified tool (`T0`–`T4`). If tool presence fails during printing, inspect the shuttle before resuming. After 30 minutes in `PAUSE`, `[idle_timeout]` turns off only tool hotends and keeps the bed heater and XYZ steppers energized for safe `RESUME`. Maintenance and calibration macros soft-reject during active prints or pauses to prevent `gcode:command_error` from uninitializing KTC.

## Tool calibration

With the printer idle and the PF2 holder secured at X81/Y−7, choose one command and watch the measurement.

| Measure | Command |
| --- | --- |
| All tools | `CALIBRATE_ALL_Z_OFFSETS` |
| T1 relative to T0 | `CALIBRATE_Z_OFFSETS TOOLS=T1` |
| T4 and T2 relative to T0 | `CALIBRATE_Z_OFFSETS TOOLS=T4,T2` |

The macro initializes KTC, homes if needed and probes T0 first. Read the preliminary relative Z values in the console. Confirm each tool's final Z on an attended first layer. Use the Axiscope camera to measure XY.

## Dock alignment

With the machine idle, XYZ homed and a tool mounted, run `TOOL_ALIGN_START` to approach the dock with mesh and offsets cleared. Jog slowly to the dock position, run `TOOL_ALIGN_TEST` to exercise pickup and dropoff, then use `TOOL_ALIGN_DONE` to save the tested coordinates. Watch the machine during jogs and the dock test.
