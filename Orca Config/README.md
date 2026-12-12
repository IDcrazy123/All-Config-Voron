# OrcaSlicer Production Profiles

[English](README.md) | [Tiếng Việt](README.vi.md) | [Project overview](../README.md)

This directory contains a public, sanitized copy of the selected OrcaSlicer user profile. The private profile ID, printer host and credentials stay in local AppData. Set the printer host in OrcaSlicer after importing the public machine preset.

## Active inventory

Machine profile:

- `Voron Stealthchanger.json`

Process profiles:

- `0.20mm ABS.json`
- `0.20mm ABS no hole.json`
- `0.20mm Multicolor PetG.json`
- `0.20mm PETG.json`

Inventory verified on 2026-12-12: 25 JSON presets (one machine, four
processes, twenty filaments).

Filament profiles:

- `ABS Tpoimns Black.json`
- `ABS Tpoimns Cyan.json`
- `ABS Tpoimns Pink.json`
- `ABS Tpoimns Purple.json`
- `ABS-Pro Tinmory Black.json`
- `PETG Bambu Basic Black.json`
- `PETG Bambu Basic White.json`
- `PETG Kabber Blue.json`
- `PETG Luminous.json`
- `PETG Noname Antums.json`
- `PETG Starber Cyan.json`
- `PETG Starber Purple.json`
- `PETG Tinmory Black.json`
- `PETG Tinmory.json`
- `PETG TPoimns Black.json`
- `PETG TPoimns Gray.json`
- `PETG TPoimns Orange.json`
- `PETG TPoimns Red.json`
- `PETG TPoimns White.json`
- `PETG TPoimns Yellow.json`

Six repository-only legacy presets were removed during the 2026-09-20 audit after confirming that no active profile inherited from them. Their original bytes remain in a dated private pre-audit backup.

## Latest synchronized changes

- The machine start G-code always sends `T0_PURGE_TEMP` and `T0_MATERIAL` from
  the T0 filament preset for pre-print nozzle cleaning, including jobs using only
  another tool. Keep that preset matched to the physical T0 spool. Used-tool
  `Tn_TEMP` arguments remain conditional, so cleaning metadata does not add T0 to
  prime lines. An older job using another tool can start with a dry wipe when
  it supplies no T0 purge temperature. Reslice with the current preset to use
  a material-specific T0 purge.

- The 2026-12-12 filament sync imported five new presets and updated ABS
  Tpoimns Black's retraction/wipe plus the hot-plate overrides in Bambu Basic
  Black/White, Kabber Blue and TPoimns Red PETG.
- `Voron Stealthchanger.json`: changed all five tools to `0.20 mm`, `Auto Lift`, `All Surfaces` Z-hop while preserving zero restart-extra and the 0.5 s fan lead time.
- The four repository process presets enable object labels for adaptive mesh.
  Unlabeled G-code scans the full configured area. The Klipper guard handles
  attempted multi-tool exclusion.
- Synchronized active cooling overrides for Bambu Basic Black/White, Kabber Blue, and TPoimns Red PETG.
- Retained the retraction/tool-change values and `PETG Bambu Basic White.json` preset from the 2026-09-26 baseline.
- `Voron Stealthchanger.json`: continues to keep all five `retract_restart_extra` values at 0 with a 0.5 s fan lead time.
- `PETG Kabber Blue.json`: changed the no-cooling window from three inherited layers to two, allowing overhang cooling on physical layer 3.
- `0.20mm Multicolor PetG.json`: enabled small-perimeter handling with a 5 mm threshold and 30 mm/s speed.
- An isolated OrcaSlicer 2.4.2 reslice of `RoboOctopus_4Color.3mf` confirmed all 88 Arm1–Arm8 layer-3 restarts now use `E0.5` instead of `E0.7`, with T1 cooling active at 10%/90%.
- Analysis aliases under `extras/Orcasilcer setting/` mirror `Voron Stealthchanger.json` and `0.20mm Multicolor PetG.json`.

## Synchronization

Review-only sync (updates files and writes a journal entry, but does not commit or push):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File ".\Orca Config\Sync-OrcaProfiles.ps1"
```

One-click sync, scoped commit, and push:

```text
Orca Config\Sync-OrcaProfiles.cmd
```

The script selects the most recently edited Orca user profile unless `-ProfileId` is supplied. It parses every machine/process/filament JSON, rejects duplicate flat destination names, clears host/credential fields before writing to Git, and records the operation without publishing the local path or profile ID.

Changed files are backed up under the local AppData directory `VoronOrcaProfileBackups`, outside Git. Raw G-code/log synchronization is disabled. A scoped commit includes only sanitized presets and its public journal entry.

Useful switches:

| Switch | Behavior |
| --- | --- |
| `-ProfileId <id>` | Select an explicit Orca user directory |
| `-SkipAnalysisAliases` | Do not update the two files under `extras/Orcasilcer setting/` |
| `-IncludeDiagnostics` | Rejected: raw diagnostics may contain private machine data |
| `-Commit` | Stage only synchronization-owned paths and commit |
| `-Push` | Implies `-Commit`, then pushes the current branch |

The synchronizer intentionally does not delete repository JSON files that disappear from AppData. Review inheritance and references before manually retiring a preset.

## Sharing with a different printer

Change `print_host`, printable area/height, nozzle/tool arrays, printer compatibility, inherited base presets, and the `Tn_TEMP` start-G-code clauses to match your machine. The Klipper macros enumerate registered tools, but Orca arrays still require one entry per configured extruder. Do not copy measured PA/flow/MVS values without testing your filament and hotend. See the [adaptation guide](../extras/docs/machine-adaptation.md). Current `PRINT_START` requires `EXCLUDE_OBJECT_DEFINE` (`gcode_label_objects` enabled) for `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1`; Klipper's `EXCLUDE_OBJECT` wrapper macro blocks unsafe multi-tool exclusion (soft-rejecting during active prints so KTC is not uninitialized), so re-enable object labels when using `0.20mm Multicolor PetG.json` with adaptive mesh.

## Restore to OrcaSlicer

Close OrcaSlicer. Copy the machine JSON into `machine`, process JSON into `process`, and filament JSON into `filament` under the intended profile ID:

```powershell
$profile = Join-Path $env:APPDATA 'OrcaSlicer\user\<profile-id>'
Copy-Item '.\Orca Config\Voron Stealthchanger.json' (Join-Path $profile 'machine')
Copy-Item '.\Orca Config\0.20mm Multicolor PetG.json' (Join-Path $profile 'process')
Copy-Item '.\Orca Config\PETG Bambu Basic Black.json' (Join-Path $profile 'filament')
```

After opening OrcaSlicer, verify the printer, process, five filament assignments, tool count, start G-code, and prime-tower settings before slicing a production job.
