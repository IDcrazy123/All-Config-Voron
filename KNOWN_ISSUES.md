# Current production issues

Updated 2026-12-12.

## Open checks

- **Full-area mesh on unlabeled G-code.** The live `PRINT_START` and Git both contain the fallback to `BED_MESH_CALIBRATE METHOD=scan` when no objects have been defined. The branch passed the offline test. Supervised confirmation that an unlabeled Orca calibration job scans the configured area and proceeds through priming remains open. [Mesh fallback journal](extras/Nhat-ky-chinh-sua/2026-12-12-print-start-full-bed-mesh-fallback.md)

- **Tool identity and QGL after restart.** On 2026-12-04 KTC initialized with T4 active while the former guard required T0. On 2026-12-05 and 2026-12-06 QGL rejected an empty shuttle after `PRINT_END`. Because Cartographer V3 CAN is fixed to the shuttle, `_REQUIRE_TOOL_STATE` accepts either an empty shuttle (`active == detected == -1`) or a registered, verified tool (`T0`–`T4`) for manual QGL. The 2026-12-12 print ran startup QGL with T0 before switching to T3. Physical QGL on a clear bed with an empty shuttle or with T1–T4 still needs verification. [Incident journal](extras/Nhat-ky-chinh-sua/2026-12-04-ktc-t4-qgl-and-update-manager.md) · [Live print audit](extras/Nhat-ky-chinh-sua/2026-12-12-live-print-and-dock-safety-audit.md)

- **Park clearance and dock alignment.** Offline replay covers a tall part at `PRINT_END` and cancellation, a contradictory dryer shuttle sensor, and dock alignment at Y0.5. The revised paths still need supervised physical commissioning. [Live print audit](extras/Nhat-ky-chinh-sua/2026-12-12-live-print-and-dock-safety-audit.md)
- **KTC `gcode:command_error` reset on accidental UI commands.** KTC-Easy's `toolchanger.py` (`_handle_command_error`) resets `status='uninitialized'`, `active_tool=None`, and `gcode_transform.tool=None` on any `gcode.CommandError`. On 2026-12-08 an accidental `CLEAN_NOZZLE` press during an ABS print triggered `action_raise_error`, silently uninitializing KTC until the next `T2` command failed and cancelled the job. Production maintenance/calibration/preparation macros now soft-reject with `RESPOND TYPE=error` while printing/paused instead of raising `CommandError`; raw Klipper errors outside project macros can still trigger KTC's handler. [Hardening journal](extras/Nhat-ky-chinh-sua/2026-12-08-ktc-command-error-qgl-and-macro-hardening.md)
- **First layer.** PF2 was repeated at 150 C for all five tools on 2026-12-04 and its median relative Z values were saved as preliminary offsets. ABS Oxplow ramp prints for T0/T2 completed; the operator chose the middle region in both, so no additional Z correction was applied. The fixed-Z confirmation was stopped on request and remains open. T1/T3/T4 require their own first-layer checks later. T1's new PF2 median (-0.1864 mm) differs from the previous stored value (-0.3913 mm) by 0.2049 mm, so inspect seating and verify before printing with T1. [PF2 journal](extras/Nhat-ky-chinh-sua/2026-12-04-pf2-five-tool-z-and-oxplow-abs.md) · [Operator guide](extras/docs/huong-dan-he-thong-stealthchanger.en.md)

## Closed and historical

- **T0 filament sensor drift.** The public configuration now uses `^EBB0:PB8`, as verified in the loaded configuration on 2026-12-12. Git carries the `printer.cfg` body and the installer preserves the existing machine-local `SAVE_CONFIG` in staging. [Sync journal](extras/Nhat-ky-chinh-sua/2026-12-12-sync-live-config-to-git.md)

- **QGL convergence** is fixed with Cartographer. QGL passed at 80 °C before and after tool cycles and at 105 °C during an ABS start. [Measured results](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md)
- **T3 pickup** was repaired by the operator. The earlier PF2 measurements are historical. [PF2 journal](extras/Nhat-ky-chinh-sua/2026-11-27-all-tool-pf2-z-after-dock-alignment.md)
- **Main MCU scheduling shutdowns** occurred during LDC1612 use, as confirmed by the operator. The Cartographer starts reviewed here completed QGL and touch. [Historical LDC1612 incident](extras/diagnostics/2026-11-29-ldc-four-corners/REPORT.vi.md)
