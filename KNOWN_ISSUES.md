# Current production issues

Updated 2026-12-04.

## Open checks

- **Tool identity and QGL after restart.** At 16:53 on 2026-12-04, KTC initialized with T4 active and the former project guard required T0; an immediate T0 request also failed while KTC was uninitialized. The deployed guard now accepts any registered, detected mounted tool, with the KTC state check retained. Physical tool identity at the time of the error was not observed, and actual QGL with T1–T4 remains to be checked on a clear bed. Inspect the mounted tool and detection switch if the reported identity is wrong. [Incident journal](extras/Nhat-ky-chinh-sua/2026-12-04-ktc-t4-qgl-and-update-manager.md) · [QGL change](extras/Nhat-ky-chinh-sua/2026-12-04-qgl-any-mounted-tool.md)
- **First layer.** PF2 was repeated at 150 C for all five tools on 2026-12-04 and its median relative Z values were saved as preliminary offsets. ABS Oxplow ramp prints for T0/T2 completed; the operator chose the middle region in both, so no additional Z correction was applied. The fixed-Z confirmation was stopped on request and remains open. T1/T3/T4 require their own first-layer checks later. T1's new PF2 median (-0.1864 mm) differs from the previous stored value (-0.3913 mm) by 0.2049 mm, so inspect seating and verify before printing with T1. [PF2 journal](extras/Nhat-ky-chinh-sua/2026-12-04-pf2-five-tool-z-and-oxplow-abs.md) · [Operator guide](extras/docs/huong-dan-he-thong-stealthchanger.en.md)

## Closed and historical

- **QGL convergence** is fixed with Cartographer. QGL passed at 80 °C before and after tool cycles and at 105 °C during an ABS start. [Measured results](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md)
- **T3 pickup** was repaired by the operator. The earlier PF2 measurements are historical. [PF2 journal](extras/Nhat-ky-chinh-sua/2026-11-27-all-tool-pf2-z-after-dock-alignment.md)
- **Main MCU scheduling shutdowns** occurred during LDC1612 use, as confirmed by the operator. The Cartographer starts reviewed here completed QGL and touch. [Historical LDC1612 incident](extras/diagnostics/2026-11-29-ldc-four-corners/REPORT.vi.md)
