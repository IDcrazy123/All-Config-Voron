# Documentation index

[English](README.md) | [Tiếng Việt](README.vi.md)

Current operating rules are in [AGENTS.md](../../AGENTS.md); active issues are in [KNOWN_ISSUES.md](../../KNOWN_ISSUES.md). The [2026-12-01 history summary](../history/2026-12-01/README.vi.md) consolidates older incidents; its manifest indexes retired files held in the private pre-rewrite backup.

## Current guides

| Topic | Guide |
| --- | --- |
| Project and active config | [Project English](../../README.md), [Vietnamese](../../README.vi.md); [config English](../../config/README.md), [Vietnamese](../../config/README.vi.md) |
| Machine adaptation and individual CFG sharing | [Adaptation](machine-adaptation.md), [individual CFG](sharing-cfg-files.md) |
| Privacy and security | [Public repository policy](privacy-and-security.md) |
| StealthChanger operation | [English](huong-dan-he-thong-stealthchanger.en.md), [Vietnamese](huong-dan-he-thong-stealthchanger.md) |
| Cartographer V3 CAN | [Calibration and checks](cartographer-v3-can-commissioning.vi.md) |
| Klipper axis twist | [Measurement workflow](quy-trinh-do-axis-twist-klipper.vi.md), [2026-12-01 result](../diagnostics/2026-12-01-axis-twist/REPORT.vi.md) |
| Mainsail update cross-check | [Vietnamese guide](danh-sach-doi-chieu-va-huong-dan-update-mainsail.md) |
| Oxplow 2.3.2 | [Comprehensive method](Oxplow-Z-Offset-Comprehensive-Method.md), [quick guide](Oxplow-Z-Offset-Guide.md), [package](../Printables-Package/README.md) |
| Legacy failure signatures | [Troubleshooting](legacy-calibration-troubleshooting.md); historical examples only |

## Evidence and recovery

The [former LDC1612 procedure](huong-dan-ldc1612-scan-tap-mesh.vi.md) is archived for reference.

Recent engineering journals remain under `extras/Nhat-ky-chinh-sua/`; redacted LDC/MCU/QGL and axis-twist reports remain under `extras/diagnostics/`. Raw captures and pre-change backups are retained only in local Git-ignored directories. The active Oxplow package, current sanitized Orca presets and M8P pinout images remain. Older material is indexed in the [historical summary](../history/2026-12-01/README.vi.md) and held in a private backup. The public branch has a new clean root; see the [privacy policy](privacy-and-security.md).

Keep dated evidence immutable. When an active behavior changes, update the appropriate guide, [open issues](../../KNOWN_ISSUES.md) and a Vietnamese journal entry. Do not use an archived procedure as a current instruction.
