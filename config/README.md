# Active Klipper configuration payload

[English](README.md) | [Tiếng Việt](README.vi.md) | [Project](../README.md)

This is the repository-owned payload for `~/printer_data/config`. `scripts/install.sh` excludes Markdown and generated calibration data, preserves local runtime files, and checks idle state before writing. Live `SAVE_CONFIG` may differ from Git; compare it before deployment.

## Include chain and ownership

`printer.cfg` loads KTC-Easy's readonly include, then `Printer-Setup/calibration-probe.cfg`, `hardware.cfg`, `fans-leds.cfg`, `input-shaper.cfg`, `nozzle-clean.cfg`, `prime-lines.cfg`, `print-macros.cfg`, `filament-dryer.cfg` and `tool-crash.cfg`. Optional `oxplow_runtime.cfg`, `test-speed.cfg` and `tool-temp-bench.cfg` includes are disabled by default. Enable only the needed one and restart while idle.

| Path | Owner |
| --- | --- |
| `printer.cfg` | Git/user: main include, motion limits and saved calibration |
| `Printer-Setup/*.cfg` | Git/user: hardware, probing and operational macros |
| `toolchanger/toolchanger-config.cfg`, `toolchanger/tools/T*.cfg` | Git/user: tool workflow, boards and docks |
| `toolchanger/readonly-configs/` | KTC-Easy; do not hand-edit |
| `scripts/` | Git/user: deployment integration and machine-local CAN rendering |
| `moonraker.conf` | Public loopback-only example; installer preserves the live file |

Axiscope is an external service for camera XY and attended PF2 coarse relative Z. Native Klipper LDC1612 on Manta I²C3 `PA8`/`PC9` with thermistor `PC5` provides Z home, QGL, mesh and nozzle tap. The PF2 holder must be removed for G28, QGL, mesh and printing. Use `QUERY_ENDSTOPS` before an attended `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1`; its result is preliminary. Final Z requires a first layer. Axiscope automatic offset writes and retired combined-XYZ helpers are blocked.

The Git bed mesh base grid is 55 × 55 and `PRINT_START` requests an adaptive region. Live was 15 × 15 during the 2026-12-01 check. Git tap offset, QGL tolerance/method and tool XY offsets have also differed from live. Do not describe one as the other's current value. The X/Y axis-twist coefficients saved on 2026-12-01 are in `printer.cfg`; [measurement limits](../KNOWN_ISSUES.md) still apply.

## Deployment and calibration

Use [machine adaptation](../extras/docs/machine-adaptation.md) before sharing this payload. The [individual CFG guide](../extras/docs/sharing-cfg-files.md) lists module prerequisites. Preview with `VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh` on an idle target host. The installer backs up live files, preserves KTC-Easy links and destination-only runtime data, and refuses a differing live `SAVE_CONFIG` block by default. `VORON_ALLOW_CALIBRATION_REPLACE=1` is only for a reviewed replacement.

Public hardware and tool CFGs use `@VORON_CAN_*@` placeholders. The installer resolves them from existing printer-local CFGs in a private temporary payload. For a first installation, set `VORON_IDENTITIES_FILE` to an absolute path outside Git containing JSON keys `MAIN`, `T0`, `T1`, `T2`, `T3`, and `T4` with unique 12-character hexadecimal CAN values. Never load the public CFG templates directly into Klipper. The installer does not copy `moonraker.conf`; configure its network and authorization locally.

Generated ShakeTune plots remain local under `Generated-Data/` and are not versioned. `oxplow_runtime.cfg` provides optional `_OXPLOW_CHECK` 2.3.2 for matching [Oxplow files](../extras/Printables-Package/README.md); enable its include and restart while idle before running generated G-code.

After deployment, verify Klipper readiness, `CALIBRATION_STATUS`, `CHECK_OFFSETS`, tool detection, heaters and fans. Homing, QGL, tap, tool pickup and printing require separate attended physical verification.
