# Current production issues

Updated 2026-12-03. The [Cartographer changeover journal](extras/Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md) records the current configuration. Earlier LDC1612 runs remain in the [diagnostic reports](extras/diagnostics/) and [retired procedure](extras/docs/huong-dan-ldc1612-scan-tap-mesh.vi.md).

## Cartographer scan and print acceptance

Cartographer V3 CAN firmware 6.1.0 and plugin 1.11.0 loaded the new scan model. The first cold QGL converged to 0.006324 mm at a 0.007500 mm tolerance. Repeatability after tool changes, warmed-bed QGL, touch calibration and the first layer remain open. PRINT_START requires saved scan and touch models.

## Main MCU timing under load

The main MCU previously shut down during heated work with the retired sensor. A similar failure occurred during an earlier 80 °C bed motor test. The queued output matched the bed SSR PWM, and the timing cause remains unresolved. See the [stationary capture](extras/diagnostics/2026-11-29-ldc-four-corners/REPORT.vi.md) and [Z-motor report](extras/diagnostics/2026-11-29-qgl-z-motor/REPORT.vi.md).

## Z repeatability across tool changes

On 2026-12-03, OptoTap QGL passed at 0.0075 mm tolerance after 20 Z travel cycles and after an intentional +0.150 mm Z2 motor adjustment. After a subsequent 10 verified tool changes that returned to T0, OptoTap QGL aborted at 0.024575 mm, and an independent four-point check measured 0.016402 mm. A Z2 spot reading also moved 0.051 mm between visits without individual Z motor commands. The Z drives demonstrated recovery from controlled tilt, while the tool mount, tap mechanism and actual bed gap remain possible contributors to repeatability after tool changes. See the [OptoTap recovery and tool-cycle test](extras/Nhat-ky-chinh-sua/2026-12-03-optotap-z-recovery-and-tool-cycles.md).

## Tool pickup and final Z offsets

T3 binds even when manually seated on the shuttle. A re-pickup changed its PF2 relative Z by up to 0.0772 mm; three additional pickup cycles spanned 0.0428 mm despite successful presence detection. The saved T3 Z offset `-0.3344` is a requested temporary mean, not mechanical acceptance. Inspect coupling, guide pins and nozzle mount, then repeat pickups before T3 printing. T1/T4 also vary. T1/T2/T4 PF2 values `-0.3913/-0.2902/-0.1943` are preliminary; attended first-layer tests remain necessary. [PF2 measurement journal](extras/Nhat-ky-chinh-sua/2026-11-27-all-tool-pf2-z-after-dock-alignment.md) and [offset application journal](extras/Nhat-ky-chinh-sua/2026-11-27-apply-pf2-z-offsets-temporary-t3.md).
