# Current production issues

Updated 2026-12-03.

## Open checks

- **First layer.** Verify the restored Cartographer `PRINT_START` in a supervised print. It heats the first purge tool during adaptive mesh. T1–T4 still need final first-layer Z verification. [Operator guide](extras/docs/huong-dan-he-thong-stealthchanger.en.md) · [Saved offsets](extras/Nhat-ky-chinh-sua/2026-11-27-apply-pf2-z-offsets-temporary-t3.md)

## Closed and historical

- **QGL convergence** is fixed with Cartographer. QGL passed at 80 °C before and after tool cycles and at 105 °C during an ABS start. [Measured results](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md)
- **T3 pickup** was repaired by the operator. The earlier PF2 measurements are historical. [PF2 journal](extras/Nhat-ky-chinh-sua/2026-11-27-all-tool-pf2-z-after-dock-alignment.md)
- **Main MCU scheduling shutdowns** occurred during LDC1612 use, as confirmed by the operator. The Cartographer starts reviewed here completed QGL and touch. [Historical LDC1612 incident](extras/diagnostics/2026-11-29-ldc-four-corners/REPORT.vi.md)
