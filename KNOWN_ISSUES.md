# Current production issues

Updated 2026-12-03. The [Cartographer changeover journal](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md) records the current configuration. Earlier LDC1612 runs remain in the [diagnostic reports](extras/diagnostics/) and [retired procedure](extras/docs/huong-dan-ldc1612-scan-tap-mesh.vi.md).

## QGL convergence at PETG 80 °C — resolved

After recalibrating the scan model at a bed target of 80 °C and a T0 target of 150 °C, the four-point QGL range fell from 0.024496 mm to **0.001728 mm** after two retries. The tolerance stayed at 0.007500 mm. The first cold run also passed at 0.006324 mm. [Calibration journal](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md)

## Cartographer touch and print acceptance

Touch calibration at 80 °C verified threshold 720 with a 0.012 mm range across 10 sample medians. Klipper loaded the saved `default` touch model after restart. The full PETG `PRINT_START` and first-layer sequence remains to be checked. Cartographer QGL at ABS bed temperature also remains unverified.

## Main MCU timing under load — monitor

The main MCU previously shut down during heated work with the retired sensor and during an earlier 80 °C bed motor test. The queued output matched the bed SSR PWM. The error did not recur during the Cartographer calibration and QGL at 80 °C. The timing cause remains unresolved. [Stationary capture](extras/diagnostics/2026-11-29-ldc-four-corners/REPORT.vi.md) · [Z-motor report](extras/diagnostics/2026-11-29-qgl-z-motor/REPORT.vi.md)

## Z repeatability across tool changes

The earlier OptoTap test passed after 20 Z travel cycles and recovered from a +0.150 mm Z2 adjustment. After 10 tool changes back to T0, OptoTap QGL failed at 0.024575 mm, and a separate four-point check measured 0.016402 mm. The fixed Cartographer probe still needs a controlled before/after comparison at the same bed temperature, with T0 mounted for both readings. [OptoTap recovery and tool-cycle test](extras/Nhat-ky-chinh-sua/2026-12-03-optotap-z-recovery-and-tool-cycles.md)

## Tool pickup and final Z offsets

T3 binds even when manually seated on the shuttle. A re-pickup changed its PF2 relative Z by up to 0.0772 mm; three additional pickup cycles spanned 0.0428 mm despite successful presence detection. The saved T3 Z offset `-0.3344` is a requested temporary mean, not mechanical acceptance. Inspect coupling, guide pins and nozzle mount, then repeat pickups before T3 printing. T1/T4 also vary. T1/T2/T4 PF2 values `-0.3913/-0.2902/-0.1943` are preliminary; attended first-layer tests remain necessary. [PF2 measurement journal](extras/Nhat-ky-chinh-sua/2026-11-27-all-tool-pf2-z-after-dock-alignment.md) and [offset application journal](extras/Nhat-ky-chinh-sua/2026-11-27-apply-pf2-z-offsets-temporary-t3.md).
