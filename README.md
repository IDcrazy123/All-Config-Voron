# Voron 2.4 StealthChanger

[Tiếng Việt](README.vi.md) · [Configuration](config/README.md) · [Operation](extras/docs/huong-dan-he-thong-stealthchanger.en.md) · [Current issues](KNOWN_ISSUES.md)

Public Klipper configuration and OrcaSlicer presets for a 350 mm Voron 2.4. A CM4 and Manta M8P V2.0 run five CAN toolboards. KTC-Easy handles the docks, Cartographer V3 CAN provides the bed reference, and Axiscope measures tool XY.

| Task | Reference |
| --- | --- |
| Inspect hardware, docks or the include tree | [Klipper config](config/README.md) · [Five tool files](config/toolchanger/tools/) |
| Slice a print or check the first layer | [OrcaSlicer presets](Orca%20Config/README.md) · [Oxplow](extras/Printables-Package/README.md) |
| Calibrate Cartographer or offsets | [Cartographer calibration](extras/docs/cartographer-v3-can-commissioning.vi.md) · [Tool calibration](extras/docs/huong-dan-he-thong-stealthchanger.en.md#tool-calibration) |
| Install or update | [Deployment](config/README.md#deployment) · [Adapt to another printer](extras/docs/machine-adaptation.md) |
| Review history | [Engineering journals](extras/Nhat-ky-chinh-sua/) · [Diagnostics](extras/diagnostics/) · [Archive index](extras/history/2026-12-01/README.vi.md) |

## Print sequence

`PRINT_START` homes before picking up T0. With the bed stabilized, it runs QGL, wipes T0, sets Z with `CARTOGRAPHER_TOUCH_HOME`, and scans the adaptive mesh when G-code has defined objects, or scans the full configured mesh area when it has none. It then restores the bed and first purge tool temperature together and primes every used tool before handing control to the sliced file. Manual QGL accepts an empty shuttle or any verified mounted tool (`T0`–`T4`), and maintenance/calibration macros soft-reject during active prints/pauses so KTC is not uninitialized by accidental clicks. Use the [operator guide](extras/docs/huong-dan-he-thong-stealthchanger.en.md) for Orca inputs and checks before movement.

Keep CAN identities, network settings and machine calibration local. Compare the live `SAVE_CONFIG` before deploying. [Privacy policy](extras/docs/privacy-and-security.md)
