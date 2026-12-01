# Legacy Calibration Troubleshooting Signatures

This index preserves failure signatures from retired ToolVision, kTAMV, TKC/KCC, Cartographer and SexBolt trials. Current calibration uses Axiscope for XY/coarse relative Z, native LDC1612 for bed reference, and an attended first layer for final Z. See the [history summary and recovery manifest](../history/2026-12-01/README.vi.md) and [current issues](../../KNOWN_ISSUES.md).

## Active baseline

- Axiscope: camera XY and preliminary relative Z using PF2 at X81/Y-7, approach Z4 over observed T0 contact near Z3; Z15 for transit/tool changes. Automatic config writes are disabled. Do not load `[tools_calibrate]` alongside Axiscope.
- Native Klipper LDC1612: bed-referenced Z home, QGL, mesh and tap. Cartographer was retired from the active configuration.
- `printer.cfg` `SAVE_CONFIG`: authoritative T1–T4 XYZ offsets.

## Recognizable failure signatures

| Signature | Likely historical cause | Safe response |
| --- | --- | --- |
| `No nozzle found`, multiple bright blobs, or scale outlier near `0.028` vs `0.041–0.044` | kTAMV/ToolVision optical ambiguity, glare, or stretched camera frame | Do not widen tolerance. Treat it as historical camera evidence; current operation uses Axiscope. |
| `NameError: name 'time' is not defined` while reading calibration status | TKC `ce4ca303` status bug | Treat as retired TKC evidence, not CAN/Cartographer failure. Recover Klipper and do not reinstall that revision. |
| Negative elapsed time or toolchanger becomes uninitialized after abort | TKC mixed clocks and incomplete cleanup/recovery | Stop the experiment, verify physical/active tool state, then initialize KTC deliberately. Do not continue automatic motion. |
| Abort command is accepted only after a full calibration finishes | TKC abort shared the serialized G-code queue | Use emergency-safe printer controls; do not treat the old abort command as an immediate stop. |
| Z station move is displaced in the opposite XY direction | TKC applied camera compensation with the wrong sign | Never reuse the old compensation formula. Confirm sign with small attended moves. |
| Same Cartographer value appears for different tool positions or tools differ by about 5 mm Y | Old TKC cache/reference-coordinate defect | Reject the run; verify reference freshness and identical measurement coordinates. |
| T2/T3 Touch spread is large or a single tool fails repeatability | Root cause remains unconfirmed; historical observations do not establish a specific mechanical/sensor fault | Keep the raw evidence; stabilize conditions and collect repeated samples before changing offsets. Do not relax tolerance to force acceptance. |
| Offset differs after cold vs 150 °C measurement | Thermal expansion and/or plastic on nozzle | Keep temperature conditions consistent; current attended PF2 measurements use 150 °C and are preliminary only. Final Z requires first-layer verification. |
| `Expected tool ... but active is ...` | Detection-pin or mechanical state mismatch | Stop motion, inspect the mounted tool and sensor state, then initialize toolchanger. Do not force the requested tool in software. |
| `TMC ... ShortToSupply_A` during homing | Electrical fault on motor phase, connector, cable, or driver | Power down and inspect hardware. A successful Klipper restart does not prove the fault is gone. |
| Cartographer CAN timeout after restart | Unconfirmed CAN/reset issue from earlier operation | Capture `klippy.log`, `can0` state, MCU temperatures, and power state before power-cycling. |
| `heater_bed not heating at expected rate` during initial heat | Historical SSR/ADC noise case | Current `check_gain_time` is 240 s. Verify wiring and temperature trend before changing heater safety settings. |

## KTC command ownership

The old `tools_calibrate` workflow is retired. Current `calibration-probe.cfg` uses Axiscope for tool XY/coarse Z and disables legacy automatic offset writers. `CALIBRATE_NOZZLE_PROBE_OFFSET` remains blocked because no `tool_probe_endstop` is configured. KTC readonly files remain plugin-owned.

## Evidence locations

- Older `extras/experiments/tkc-*` and kTAMV optical data: [history summary](../history/2026-12-01/README.vi.md) and private pre-rewrite backup.
- `extras/retired-configs/README.md`: pointer for earlier off-checkout configuration copies.
- `extras/Nhat-ky-chinh-sua/`: recent chronological machine observations.

Preserve raw evidence locally when the failure mechanism remains uncertain. Remove only confirmed duplicates or files fully represented by a dated private backup.
