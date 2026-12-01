# Privacy and security for this public repository

This repository is a public configuration template. Machine-specific CAN UUIDs, printer host addresses, network ranges, Orca credentials, raw diagnostic captures and pre-change backups belong in local files outside Git.

## Public configuration

- Hardware and tool CFGs contain `@VORON_CAN_*@` placeholders. `config/scripts/install.sh` renders them from existing live CFGs into a temporary payload. A first installation may instead use a private JSON file passed as `VORON_IDENTITIES_FILE`. Never commit that file or load the templates directly into Klipper.
- The tracked `config/moonraker.conf` binds to loopback and trusts loopback only. The installer leaves the printer's actual Moonraker file untouched. Configure network access and authorization on the machine; grant `trusted_clients` only to clients that genuinely need unauthenticated access.
- The public Orca machine preset has no `print_host`. Set the printer address in your local Orca profile. The sync script clears host and credential fields before writing JSON to this repository. Its backups live outside Git, and raw G-code/log synchronization is disabled.
- `extras/backups/`, raw `extras/diagnostics/` and audit captures are Git-ignored. Publish only reviewed, redacted reports. Run `python extras/tests/check_public_privacy.py` before committing.

## Previously published history

The public `main` branch was reset to one reviewed root commit after a private mirror backup was made. That removes the old commits from the branch's reachable history; it does not erase forks, existing clones, pull-request refs or cached views. Treat any exposed credentials as compromised and rotate them on the actual service. Existing clones, including printer-side update checkouts, must be recreated or explicitly reset to the new history before future updates. Do not push an old branch or merge an old commit into the clean branch, because that would restore the sensitive history.

Do not paste raw Moonraker responses, Klipper logs or configuration snapshots into a public issue. Redact and review them first.
