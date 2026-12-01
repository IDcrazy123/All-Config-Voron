# Voron 2.4 StealthChanger: five-tool production project

[**Tiếng Việt — hướng dẫn đầy đủ**](README.vi.md) · [Configuration details](config/README.md) · [Operating guides](extras/docs/README.md) · [Open issues](KNOWN_ISSUES.md)

This repository contains a **public template** for the working Klipper configuration, five-tool KTC-Easy integration, sanitized OrcaSlicer presets, deployment scripts, first-layer toolkit, operating guides and redacted diagnostic reports for one **Voron 2.4 350 mm CoreXY**. Machine CAN identities and network settings stay local and are rendered or preserved during installation. The printer has completed real prints; the [open issues](KNOWN_ISSUES.md) describe what still needs physical verification.

> **Before using a machine value:** compare this checkout with Klipper's live `configfile`. Live tap, QGL, mesh and tool offsets have differed from Git. This README explains the project and its workflow; it is not a substitute for a live-state check.

## Contents

- [System overview](#system-overview)
- [Hardware and tool map](#hardware-and-tool-map)
- [Repository layout](#repository-layout)
- [How the configuration is assembled](#how-the-configuration-is-assembled)
- [Print and tool-calibration workflows](#print-and-tool-calibration-workflows)
- [OrcaSlicer and first-layer tools](#orcaslicer-and-first-layer-tools)
- [Install and update](#install-and-update)
- [Diagnostics, history and current limits](#diagnostics-history-and-current-limits)
- [Using this project on another printer](#using-this-project-on-another-printer)

## System overview

```mermaid
flowchart LR
    Orca[OrcaSlicer profiles] --> Gcode[PRINT_START / G-code]
    Gcode --> Klipper[Klipper on CM4 + Manta M8P V2.0]
    Klipper --> KTC[KTC-Easy: T0–T4 pickup and docks]
    Klipper --> LDC[Native LDC1612: Z home, QGL, tap, mesh]
    Klipper --> Axiscope[Axiscope: camera XY + attended PF2 coarse Z]
    Klipper --> Macros[Cleaning, priming, dryer, fans, LEDs, recovery]
    KTC --> EBB[Five EBB36 CAN toolboards]
```

| Subsystem | This machine's implementation | Source |
| --- | --- | --- |
| Host and controller | BTT CM4 on Manta M8P V2.0; CAN `can0` to five EBB36 V1.2 toolboards | [Hardware](config/Printer-Setup/hardware.cfg), [tools](config/toolchanger/tools/) |
| Motion | CoreXY; four belted Z drives; Git limits XY 350 mm/s and 7000 mm/s², Z 80 mm/s and 1000 mm/s² | [Main config](config/printer.cfg), [hardware](config/Printer-Setup/hardware.cfg) |
| Tool changes | KTC-Easy, five docks and per-tool presence sensing; user-owned paths and geometry are separate from KTC's readonly files | [Toolchanger](config/toolchanger/toolchanger-config.cfg) |
| Bed reference | Native Klipper LDC1612 on Manta I²C3 `PA8`/`PC9`, thermistor `PC5`, coil offset X0/Y+35; nozzle tap after QGL | [Probe and mesh](config/Printer-Setup/calibration-probe.cfg) |
| Tool XY and relative Z | Axiscope camera for XY; removable `^PF2` switch at X81/Y-7 for preliminary relative Z; attended first layer for final Z | [Calibration](config/Printer-Setup/calibration-probe.cfg) |
| Bed and chamber | AC bed via SSR `PA5`, sensor `PB0`, Git bed maximum 120 °C; chamber sensor `PB1` | [Hardware](config/Printer-Setup/hardware.cfg) |
| Cooling and lighting | Manta controller/chamber/bed fans; chamber WS2812B strip and toolhead LEDs | [Fans and LEDs](config/Printer-Setup/fans-leds.cfg) |
| Input shaping | Klipper shaper with T0 ADXL345 and Shake&Tune integration | [Input shaper](config/Printer-Setup/input-shaper.cfg) |

### Hardware and tool map

The table records the **Git configuration**, not a promise about a tool currently mounted or a live offset. All five tool files specify 0.4 mm nozzles and 1.75 mm filament. Saved XYZ tool offsets live in `printer.cfg` and may differ on the printer.

| Tool | Klipper extruder | Public CAN placeholder | Git dock X/Y/Z (mm) |
| --- | --- | --- | --- |
| T0 | `extruder` | `@VORON_CAN_T0@` | 30.70 / 0 / 333 |
| T1 | `extruder1` | `@VORON_CAN_T1@` | 102 / 0 / 330 |
| T2 | `extruder2` | `@VORON_CAN_T2@` | 175 / 0 / 331 |
| T3 | `extruder3` | `@VORON_CAN_T3@` | 247 / 0.5 / 331 |
| T4 | `extruder4` | `@VORON_CAN_T4@` | 319.5 / 0.5 / 332 |

Each [T0–T4 file](config/toolchanger/tools/) owns its EBB pinout, heater/extruder, fans, LEDs, filament sensor, presence input and measured dock. T3's pickup-dependent Z remains an [open mechanical issue](KNOWN_ISSUES.md); a saved offset does not establish repeatability.

## Repository layout

| Directory | Keep/use it for |
| --- | --- |
| [`config/`](config/README.md) | Production Klipper/Moonraker payload, optional diagnostics and protected install/update scripts |
| [`Orca Config/`](Orca%20Config/README.md) | Machine, process and filament presets; Windows profile synchronizer |
| [`extras/Printables-Package/`](extras/Printables-Package/README.md) | Oxplow 2.3.2 upstream source, machine profiles, generated examples and reports |
| [`extras/docs/`](extras/docs/README.md) | Current operating, calibration, adaptation and deployment guides |
| [`extras/diagnostics/`](extras/diagnostics/) | Redacted reports supporting open issues; raw captures stay local |
| [`extras/Nhat-ky-chinh-sua/`](extras/Nhat-ky-chinh-sua/) | Recent dated engineering journal |
| [`extras/backups/`](extras/backups/README.md) | Local, Git-ignored pre-change recovery copies |
| [`extras/history/2026-12-01/`](extras/history/2026-12-01/README.vi.md) | Consolidated retired incidents and per-file Git recovery manifest |

## How the configuration is assembled

`config/printer.cfg` is the Klipper entry point. It includes Mainsail, KTC-Easy's readonly include, then the project-owned modules below. The tracked `config/moonraker.conf` is a safe public example; the install script preserves the printer's live network and authorization settings instead of overwriting them.

| Path | Role |
| --- | --- |
| [`config/Printer-Setup/calibration-probe.cfg`](config/Printer-Setup/calibration-probe.cfg) | LDC1612, mesh, native tap helper, axis-twist section, Axiscope/PF2 and calibration guards |
| [`hardware.cfg`](config/Printer-Setup/hardware.cfg) | Main MCU, CoreXY/Z steppers, TMC drivers, bed and chamber sensors |
| [`fans-leds.cfg`](config/Printer-Setup/fans-leds.cfg) | Electronics/bed fans, chamber/tool LEDs and print-state indications |
| [`input-shaper.cfg`](config/Printer-Setup/input-shaper.cfg) | Input shaping, ADXL345 resonance point and Shake&Tune |
| [`nozzle-clean.cfg`](config/Printer-Setup/nozzle-clean.cfg) | T0 purge bucket and silicone-pad cleaning |
| [`prime-lines.cfg`](config/Printer-Setup/prime-lines.cfg) | Front-bed priming for the tools actually used by the sliced job |
| [`print-macros.cfg`](config/Printer-Setup/print-macros.cfg) | `PRINT_START/END`, G32, QGL/mesh wrappers, pause/resume/cancel and runout handling |
| [`filament-dryer.cfg`](config/Printer-Setup/filament-dryer.cfg) | Bed/chamber drying cycle and ownership handoff to printing |
| [`tool-crash.cfg`](config/Printer-Setup/tool-crash.cfg) | Presence-based tool-crash detection and no-XYZ-motion pause |
| [`config/toolchanger/`](config/toolchanger/) | KTC workflow and T0–T4; `readonly-configs/` belongs to KTC-Easy |
| [`config/scripts/`](config/scripts/) | Protected install/update, maintenance tooling and reviewed runtime patches |

`oxplow_runtime.cfg`, `test-speed.cfg` and `tool-temp-bench.cfg` are **optional includes**, commented out in `printer.cfg`. Enable only the needed module and restart while idle. The isolated files in [`config/diagnostics/`](config/diagnostics/) are diagnostic profiles, not part of the production include chain.

`printer.cfg` contains Klipper's generated `SAVE_CONFIG` block: probe calibration, axis-twist coefficients, PID and tool offsets. Treat it as machine-owned calibration. Public hardware/tool CFGs contain CAN placeholders; [the installer](config/scripts/install.sh) renders them from the printer's existing local CFGs or an explicitly supplied private identity file. Do not load the public templates directly into Klipper. Generated ShakeTune files and other runtime data are not versioned or copied by the installer. See [configuration ownership](config/README.md) and [individual CFG sharing](extras/docs/sharing-cfg-files.md).

**Observed Git/live difference on 2026-12-01:** the Git base mesh was 55 × 55 and `tap_z_offset` was -0.06 mm, while live `configfile` reported 15 × 15 and -0.05 mm. This dated comparison illustrates why deployment requires a fresh live read. It does not authorize replacing either value. The generated `SAVE_CONFIG` block needs its own comparison, as do QGL and tool offsets.

`config/KlipperScreen.conf` and `config/crowsnest.conf` hold host-side UI/camera settings. `config/moonraker.conf` is a public Moonraker example and is excluded from deployment. None of them are Klipper `[include]` files.

## Print and tool-calibration workflows

### A normal OrcaSlicer print

The canonical machine start G-code is stored in [`Voron Stealthchanger.json`](Orca%20Config/Voron%20Stealthchanger.json). It passes `TOOL`, `BED_TEMP`, the selected tool temperature, `Tn_TEMP` only for used tools, plus `T0_PURGE_TEMP` and `T0_MATERIAL` for the filament physically loaded in T0. The latter still matter when the model prints only with T1–T4: T0 is used for the pre-probe clean. Do not use an old sliced file after changing this contract.

`PRINT_START` in [`print-macros.cfg`](config/Printer-Setup/print-macros.cfg) performs these phases:

1. Check saved LDC scan/tap calibration, object labels for adaptive mesh, requested tools and temperatures, filament sensors, pause/recovery state and bed limit.
2. Initialize the toolchanger, clear old mesh/offsets, preheat, then home all axes **before** selecting T0.
3. Select T0 at safe Z, purge and clean it for probing; wait for the bed and complete the selected heat soak.
4. Run QGL with the bed held at temperature, wipe T0 again, perform native nozzle tap, then rapid-scan the adaptive object mesh.
5. Restore bed/tool print temperatures, prime each used tool, leave the selected first tool mounted and enable crash detection.

`PRINT_END` owns heater/fan shutdown and a guarded dock/park sequence. Normal pause and resume check the mounted tool and filament. A tool-presence crash uses a pause without XYZ parking, so recovery starts with physical inspection. Filament-runout handling includes a debounce path. Multi-tool object exclusion is guarded because the audited Klipper runtime can share extrusion state incorrectly; object labels are still needed to define the adaptive mesh. Read [current limitations](KNOWN_ISSUES.md) before relying on a recovery path.

| Operator task | Entry point |
| --- | --- |
| Print lifecycle | `PRINT_START`, `PRINT_END`, `PAUSE`, `RESUME`, `CANCEL_PRINT`, `G32` |
| Cleaning/priming | `CLEAN_NOZZLE`, `PURGE_AND_CLEAN`, `PRIME_LINES` |
| Drying | `START_DRYER`, `DRYER_STATUS`, `STOP_DRYER` |
| Calibration status | `CALIBRATION_STATUS`, `CHECK_OFFSETS`, `QUERY_ENDSTOPS` |
| Motion/thermal diagnostics | Optional `TEST_SPEED`, `TEST_Z_SPEED`, `MEASURE_TOOL_HEATUP` modules |

### Tool offsets, PF2 and axis twist

Axiscope's camera workflow measures tool XY. The removable front PF2 switch gives **coarse relative Z**, with a supervised `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` run; its holder must be removed before G28, QGL, tap, mesh or printing. Verify released and pressed states with `QUERY_ENDSTOPS` and inspect the tool path first. The switch result does not replace a first-layer Z test. Automatic Axiscope config writes and retired combined-XYZ offset commands are disabled. Follow the [StealthChanger procedure](extras/docs/huong-dan-he-thong-stealthchanger.en.md).

Native Klipper LDC1612 supplies the bed reference. The [scan/tap/mesh guide](extras/docs/huong-dan-ldc1612-scan-tap-mesh.vi.md) covers its separate calibration and validation steps. On 2026-12-01, attended paper-wizard passes saved X/Y `[axis_twist_compensation]` coefficients; the [measurement report](extras/diagnostics/2026-12-01-axis-twist/REPORT.vi.md) explains why that trend alone does not prove a bent rail or failed Z motor. Use the [axis-twist workflow](extras/docs/quy-trinh-do-axis-twist-klipper.vi.md) before changing those coefficients.

## OrcaSlicer and first-layer tools

[`Orca Config/`](Orca%20Config/README.md) contains sanitized machine, process and filament JSON presets plus a Windows synchronization script. The public machine preset leaves `print_host` empty; set it locally in OrcaSlicer. It defines the five extruders and `PRINT_START` argument contract; process presets cover ABS and PETG. Inspect inheritance, temperatures, tool assignments, object labels and prime tower before slicing. The sync tool clears host/credential fields and keeps its backup outside Git; it does not deploy Klipper configuration.

[`extras/Printables-Package/`](extras/Printables-Package/README.md) integrates the published Oxplow 2.3.2 first-layer calibration toolkit. Its upstream source is preserved separately from this machine's profiles, generated G-code, SVG previews and reports. Enable the optional `oxplow_runtime.cfg` include and restart while idle before running its G-code. Match the report to the **exact generated file**, begin with an attended single-tool print and regenerate after changing nozzle, material, prime contract or offsets. The toolkit does not write tool offsets automatically.

## Install and update

### Requirements

- A commissioned Klipper/Moonraker host for this machine, with the five configured CAN toolboards and verified wiring.
- Compatible KTC-Easy with its six installer-managed readonly symlinks; Axiscope and `tool_crash` installed as external runtimes. The project also includes a Shake&Tune section. [Moonraker update entries](config/moonraker.conf) manage the external checkouts.
- On the host: Bash, Python 3, `rsync`, `patch` and a reachable Moonraker API for the **same printer**. Do not copy this payload onto a different printer before [adapting its hardware and calibration](extras/docs/machine-adaptation.md).

### Protected deployment

The printer can use a shallow sparse checkout to keep historical blobs out of its working tree:

```bash
git clone --depth=1 --filter=blob:none --sparse \
  https://github.com/IDcrazy123/All-Config-Voron.git ~/All-Config-Voron
cd ~/All-Config-Voron
git sparse-checkout set config
VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh
```

Review the dry-run output and live `configfile`. Only while the printer is verified idle, run `bash config/scripts/install.sh` without the dry-run assignment. The installer refuses printing, pause, tool changes, dryer/benchmark activity or unknown state; checks live `SAVE_CONFIG`; verifies KTC readonly links and the reviewed `tool_crash` patch; saves a timestamped printer-side backup; and copies repository-owned files without `rsync --delete`. It preserves destination-only files, generated data and external Axiscope/KTC runtimes. `VORON_ALLOW_CALIBRATION_REPLACE=1` is reserved for an explicitly reviewed live-calibration replacement.

The installer resolves `@VORON_CAN_MAIN@` and `@VORON_CAN_T0@` through `@VORON_CAN_T4@` from existing machine-local CFGs, renders them in a private temporary payload and removes it on exit. A first installation without live CFGs requires a private JSON file with keys `MAIN`, `T0` … `T4` and 12-character hexadecimal values; pass its absolute path as `VORON_IDENTITIES_FILE`. Keep that file outside Git. The tracked `moonraker.conf` is a loopback-only example and is **not** copied by the installer; configure Moonraker network access on the printer.

After reviewing the copied files, restart the affected services **while idle** and verify Klipper readiness, tool registration/detection, `CALIBRATION_STATUS`, `CHECK_OFFSETS`, heaters and fans. Home, QGL, tap, pickup and a first layer each need attended physical checks; an offline parse or `ready` state is not physical acceptance.

For ordinary updates use **Mainsail → Settings → Machine → Update Manager → All-Config-Voron → Update** while idle. The [archive updater](config/scripts/update.sh) is an alternative source path that downloads a temporary archive and calls the same protected installer.

## Diagnostics, history and current limits

The repository retains recent [engineering journals](extras/Nhat-ky-chinh-sua/), redacted [diagnostic reports](extras/diagnostics/), [operating documents](extras/docs/README.md) and the [local-backup policy](extras/backups/README.md). Raw machine captures and configuration backups remain local and are ignored by Git. The [2026-12-01 history summary](extras/history/2026-12-01/README.vi.md) consolidates older incidents; its manifest indexes retired files held only in a private backup. The public `main` branch starts from the reviewed tree. See the [privacy note](extras/docs/privacy-and-security.md) for the limits of history removal.

The current [issue list](KNOWN_ISSUES.md) tracks: main-MCU `Missed scheduling of next digital out event` during heated LDC work; LDC drift and inconsistent fine QGL; uncertainty in the mechanical interpretation of axis-twist measurements; T3 binding/pickup height variation; and remaining first-layer/tap acceptance. Do not infer a hardware root cause from a saved coefficient, a single successful QGL, or Klipper `ready`.

## Using this project on another printer

This is **not** a universal Voron profile. Before reusing it, map MCU/CAN identities, wiring, build area, motor and heater ratings, tool docks, probe/switch geometry, nozzle/filament hardware, slicer arrays and every saved calibration to the destination printer. Regenerate PID, LDC model/tap, mesh, tool offsets, input shaping and axis-twist data there. Keep the receiver's KTC readonly files under its own installer. The [machine adaptation guide](extras/docs/machine-adaptation.md) and [individual CFG guide](extras/docs/sharing-cfg-files.md) list the ownership and prerequisites.

Project foundations: [Voron Design](https://vorondesign.com/), [StealthChanger](https://stealthchanger.com/), [KTC-Easy](https://github.com/jwellman80/klipper-toolchanger-easy), [Axiscope](https://github.com/nic335/Axiscope), [Klipper Eddy Probe](https://www.klipper3d.org/Eddy_Probe.html), [Mainsail](https://mainsail.xyz/) and [Klippain Shake&Tune](https://github.com/Frix-x/klippain-shaketune).
