# Recovery snapshots

Keep a timestamped pre-change copy and README for CFG/CONF/SH edits. Backup subdirectories are local and ignored by Git. Do not stage or publish raw printer snapshots, CAN identifiers, host addresses, credentials or logs. The 2026-12-01 cleanup indexed older snapshots in the [historical summary](../history/2026-12-01/README.vi.md); old blobs are retained only in a private local Git backup.

The previous 2026-10-12 cleanup also moved older local snapshots to external recovery storage. Restore old configuration into a separate inspection directory and compare with live `configfile` before using any value. See [privacy and security](../docs/privacy-and-security.md) before sharing a recovery copy.
