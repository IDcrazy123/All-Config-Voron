# StealthChanger operation — current machine

[Tiếng Việt](huong-dan-he-thong-stealthchanger.md) | [Project](../../README.md) | [Open issues](../../KNOWN_ISSUES.md)

KTC-Easy manages five docks and tool pickup. Native Klipper LDC1612 on the Manta I²C3 bus provides bed-referenced Z home, QGL, mesh and nozzle tap. Axiscope handles camera XY and attended coarse relative Z through the removable PF2 switch. Attended first-layer prints establish final production Z.

## Before motion or printing

1. Read current Klipper `print_stats`, homing, toolchanger and heater state. Confirm the plate and travel path are clear. A prior journal's final state is not the current state.
2. Remove the front PF2 holder before G28, QGL, tap, mesh or printing. It is an attended calibration fixture, not a permanent probe.
3. Confirm the requested tool is physically on the shuttle and reported by its presence sensor before tool motion. Stop on a mismatch. T3 has an unresolved pickup-dependent height change; see [open issues](../../KNOWN_ISSUES.md).
4. Do not use an unhomed Z reading as a mechanical coordinate. Keep the Z15 tool-change transit clearance defined in `_CALIBRATION_SWITCH`.

`PRINT_START` owns the print sequence in `config/Printer-Setup/print-macros.cfg`. Review that file and live settings before a new procedure or deployment. Saved LDC calibration, successful homing, QGL, tap and mesh are separate checks; Klipper `ready` does not establish a good first layer. Hot QGL and MCU timing remain under investigation.

## Tool calibration

1. With the holder removed and a clear plate, home and establish the required safe state. Do not start if a print is active.
2. Move to safe Z15, install the PF2 holder and inspect its mechanical fit. The configured switch is X81/Y-7; T0 contact was observed near Z3, and Axiscope begins its switch approach at Z4.
3. Use `QUERY_ENDSTOPS` to verify both released and pressed states. Run `CALIBRATION_STATUS` and an attended `CALIBRATE_MOVE_OVER_PROBE` to check the path without probing.
4. Run `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` only with an attendant able to stop movement. Inspect each pickup and switch contact. The result is relative and preliminary; do not store it as final Z.
5. Use Axiscope's camera workflow for XY, review values, back up the active CFG and apply approved offsets manually. Automatic Axiscope config writes are disabled. Verify every final Z through an attended first layer, then review `CHECK_OFFSETS`.
6. Remove the holder before any subsequent G28, QGL, mesh, tap or print.

The older `CALIBRATE_ALL_OFFSETS`, `CALIBRATE_NOZZLE_PROBE_OFFSET` and KTC automatic offset writers are intentionally blocked. Refer to [LDC scan/tap/mesh](huong-dan-ldc1612-scan-tap-mesh.vi.md), [axis-twist measurement](quy-trinh-do-axis-twist-klipper.vi.md) and [historical failure signatures](legacy-calibration-troubleshooting.md) for their separate purposes.
