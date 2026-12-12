#!/usr/bin/env python3
"""Reject common machine-specific values in files selected for Git."""

import json
from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[2]
PRIVATE_HOST = re.compile(
    r"(?<!\d)(?:10\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\."
    r"|100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.)"
    r"(?:\d{1,3}\.){1,2}\d{1,3}(?!\d)"
)
CAN_VALUE = re.compile(r"(?im)^\s*canbus_uuid:\s*[0-9a-f]{12}\b")
CHAT_SHARE = re.compile(r"https?://chatgpt\.com/share/", re.I)
ORCA_PROFILE_PATH = re.compile(r"(?i)OrcaSlicer[/\\]user[/\\][0-9a-f]{8}-")
ALLOW_REFERENCE = {"extras/Axiscope-reference/README.md", "extras/Axiscope-reference/index.html"}


def tracked_paths() -> list[str]:
    result = subprocess.run(
        ["git", "ls-files", "-z", "--cached"], cwd=ROOT, check=True, capture_output=True
    )
    return [path.decode("utf-8") for path in result.stdout.split(b"\0") if path]


def main() -> int:
    errors = []
    for relative in tracked_paths():
        if (ROOT / relative).is_dir():
            # Git submodules are recorded as commit references, not file blobs.
            continue
        staged = subprocess.run(
            ["git", "show", f":{relative}"], cwd=ROOT, check=True, capture_output=True
        ).stdout
        if len(staged) > 5_000_000:
            continue
        try:
            content = staged.decode("utf-8-sig")
        except UnicodeDecodeError:
            continue
        findings = []
        if CAN_VALUE.search(content):
            findings.append("raw CAN UUID")
        if CHAT_SHARE.search(content):
            findings.append("shared conversation URL")
        if ORCA_PROFILE_PATH.search(content):
            findings.append("Orca profile path")
        if relative.startswith("config/") and relative.endswith(".cfg") and re.search(
            r"(?m)^#\*#\s*<[^\r\n]*SAVE_CONFIG", content
        ):
            findings.append("machine-local SAVE_CONFIG block")
        if relative not in ALLOW_REFERENCE and PRIVATE_HOST.search(content):
            findings.append("private host address")
        if findings:
            errors.append(f"{relative}: {', '.join(findings)}")

    if "Orca Config/Voron Stealthchanger.json" in tracked_paths():
        data = json.loads(
            subprocess.run(
                ["git", "show", ":Orca Config/Voron Stealthchanger.json"],
                cwd=ROOT, check=True, capture_output=True
            ).stdout.decode("utf-8-sig")
        )
        if data.get("print_host"):
            errors.append("Orca Config/Voron Stealthchanger.json: print_host must be empty")

    moonraker = subprocess.run(
        ["git", "show", ":config/moonraker.conf"], cwd=ROOT, check=True, capture_output=True
    ).stdout.decode("utf-8-sig")
    if not re.search(r"(?m)^host:\s*127\.0\.0\.1\s*$", moonraker):
        errors.append("config/moonraker.conf: public example must bind loopback")

    if errors:
        print("Public privacy check failed:", *errors, sep="\n- ", file=sys.stderr)
        return 1
    print("Public privacy check passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
