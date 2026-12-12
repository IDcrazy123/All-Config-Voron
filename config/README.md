# Klipper configuration

[Tiếng Việt](README.vi.md) · [Project](../README.md)

[`printer.cfg`](printer.cfg) is the entry point. It loads the KTC-Easy includes, then [the probe, hardware and macros](Printer-Setup/). The repository owns [the tool profiles and dock paths](toolchanger/). KTC-Easy manages its readonly symlinks. Oxplow, speed tests and the heater benchmark are optional includes.

## Deployment

1. Install the required Klipper modules and verify KTC-Easy links. Cartographer V3 CAN uses the [Cartographer plugin](../extras/docs/cartographer-v3-can-commissioning.vi.md). See [machine adaptation](../extras/docs/machine-adaptation.md) for the full dependency list.
2. From the repository root, run `VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh` on an idle printer host. Review the results and compare the live `SAVE_CONFIG`, including scan/touch models and tool offsets.
3. Run the installer while idle, then restart the affected service and check Klipper readiness and tool detection. The installer backs up files, preserves Moonraker network settings and copies the existing machine-local `SAVE_CONFIG` into the temporary payload. Prepare a private calibrated `printer.cfg` if the machine has no autosave block. A private payload with a different autosave block requires a reviewed `VORON_ALLOW_CALIBRATION_REPLACE=1` opt-in. [Deployment script](scripts/install.sh)

The installer renders `@VORON_CAN_*@` using existing local CFGs. For a first install, set `VORON_IDENTITIES_FILE` to a private JSON file with keys `MAIN`, `CARTOGRAPHER` and `T0` through `T4`. Each value is a unique 12-digit hex UUID. Use rendered files with Klipper and keep the JSON outside Git.

For updates, use Mainsail's All-Config-Voron entry or the [archive update script](scripts/update.sh) while the printer is idle.

[Individual CFG dependencies](../extras/docs/sharing-cfg-files.md) · [Operator checklist](../extras/docs/huong-dan-he-thong-stealthchanger.en.md)
