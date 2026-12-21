#!/usr/bin/env python3
"""Check that every third-party PHAR pin is complete and matches both installers."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "config" / "plugins" / "manifest.yml"
INSTALLERS = [
    ROOT / "scripts" / "install.sh",
    ROOT / "scripts" / "install.ps1",
]

EXPECTED = {
    "RankSystem": {"version": "1.2.2", "scope": "[lobby, roleplay]"},
    "ScoreHud": {"version": "8.0.0", "scope": "[lobby, roleplay]"},
    "BadWordBlocker": {"version": "2.0.4", "scope": "[lobby, roleplay]"},
    "BanSystem": {"version": "3.2.0", "scope": "[lobby, roleplay]"},
    "FloatingText": {"version": "1.0.0", "scope": "[lobby, roleplay]"},
    "WDPEPMTransfer": {"version": "1.0.0", "scope": "[lobby, roleplay]"},
    "MultiWorld": {"version": "2.1.2", "scope": "[roleplay]"},
    "WorldGuardPlugin": {"version": "3.0.2", "scope": "[roleplay]"},
}


def fail(message: str) -> None:
    print(f"Plugin manifest validation failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def parse_manifest(path: Path) -> dict[str, dict[str, str]]:
    text = path.read_text(encoding="utf-8")
    entries: dict[str, dict[str, str]] = {}
    in_plugins = False
    current: str | None = None

    for line in text.splitlines():
        if line == "plugins:":
            in_plugins = True
            continue
        if not in_plugins:
            continue
        plugin_match = re.fullmatch(r"  ([A-Za-z0-9_-]+):", line)
        if plugin_match:
            current = plugin_match.group(1)
            entries[current] = {}
            continue
        field_match = re.fullmatch(r"    ([A-Za-z0-9_-]+):\s*(.*?)\s*", line)
        if current is not None and field_match:
            value = field_match.group(2).strip()
            if len(value) >= 2 and value[0] == value[-1] == '"':
                value = value[1:-1]
            entries[current][field_match.group(1)] = value

    return entries


def main() -> None:
    if not MANIFEST.is_file():
        fail(f"Missing {MANIFEST.relative_to(ROOT)}")

    entries = parse_manifest(MANIFEST)
    if set(entries) != set(EXPECTED):
        fail(
            "manifest plugin set differs from installer stack; "
            f"expected {sorted(EXPECTED)}, found {sorted(entries)}"
        )

    installer_text = []
    for path in INSTALLERS:
        if not path.is_file():
            fail(f"Missing installer: {path.name}")
        installer_text.append(path.read_text(encoding="utf-8"))

    manifest_text = MANIFEST.read_text(encoding="utf-8")
    waterdog_source = "https://github.com/WaterdogPE/WaterdogPE/releases/download/latest/Waterdog.jar"
    waterdog_sha256 = "b62e4984052018b9d18d7cadf338280188bdaef1540123032230e893d7625d33"
    if waterdog_source not in manifest_text or waterdog_sha256 not in manifest_text:
        fail("Waterdog release URL and SHA-256 must be pinned in the manifest")
    for path, content in zip(INSTALLERS, installer_text):
        if waterdog_source not in content or waterdog_sha256 not in content:
            fail(f"Waterdog release URL/SHA-256 pin is missing from {path.name}")
    if "--retry-all-errors" not in installer_text[0]:
        fail("Linux Waterdog download must retry transient HTTP/network errors")
    if "Invoke-WebRequestWithRetry" not in installer_text[1]:
        fail("Windows downloads must use the retry helper")

    for name, metadata in EXPECTED.items():
        entry = entries[name]
        for field, expected_value in metadata.items():
            if entry.get(field) != expected_value:
                fail(f"{name}.{field} must be {expected_value!r}")

        source = entry.get("source", "")
        digest = entry.get("sha256", "")
        if not source.startswith("https://") or not re.fullmatch(r"[a-f0-9]{64}", digest):
            fail(f"{name} must have an HTTPS source and a 64-character SHA-256 pin")

        if name in {"WDPEPMTransfer", "MultiWorld", "WorldGuardPlugin"}:
            for field in ("upstream", "api", "license"):
                if not entry.get(field):
                    fail(f"{name}.{field} metadata is required")

        for path, content in zip(INSTALLERS, installer_text):
            if source not in content:
                fail(f"{name} source is missing from {path.name}")
            if digest not in content:
                fail(f"{name} SHA-256 pin is missing from {path.name}")

    # World management and region protection belong only on Roleplay.
    for roleplay_only in ("MultiWorld", "WorldGuardPlugin"):
        if entries[roleplay_only]["scope"] != "[roleplay]":
            fail(f"{roleplay_only} must be installed only on Roleplay")

    rank_config = ROOT / "config" / "plugins" / "RankSystem" / "ranks.yml"
    rank_text = rank_config.read_text(encoding="utf-8")
    required_world_permissions = (
        "multiworld.command",
        "multiworld.command.create",
        "multiworld.command.delete",
        "multiworld.command.load",
        "multiworld.command.manage",
        "multiworld.command.setspawn",
        "multiworld.command.teleport",
        "multiworld.command.unload",
        "WorldGuardPlugin.permission",
    )
    for permission in required_world_permissions:
        if f"    - {permission}" not in rank_text:
            fail(f"Admin rank is missing {permission}")
    if "claimandprotect." in rank_text:
        fail("Ranks reference ClaimAndProtect permissions, but that plugin is not installed")

    print(f"Plugin manifest validated: {len(entries)} pinned plugins and Admin world permissions match the installers.")


if __name__ == "__main__":
    main()
