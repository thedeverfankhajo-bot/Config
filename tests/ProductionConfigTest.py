#!/usr/bin/env python3
"""Check the shipped production configuration stays aligned with the security baseline."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]


def fail(message: str) -> None:
    print(f"Production configuration validation failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def read(relative: str) -> str:
    path = ROOT / relative
    if not path.is_file():
        fail(f"Missing required file: {relative}")
    return path.read_text(encoding="utf-8")


def require(text: str, pattern: str, label: str) -> None:
    if re.search(pattern, text, re.MULTILINE) is None:
        fail(f"Missing or unsafe setting: {label}")


def main() -> None:
    proxy = read("config/waterdog/config.yml")
    lobby = read("config/lobby/network-suite.yml")
    roleplay = read("config/roleplay/network-suite.yml")
    ranks = read("config/plugins/RankSystem/ranks.yml")
    bans = read("config/plugins/BanSystem/config.yml")
    filter_config = read("config/plugins/BadWordBlocker/config.yml")
    plugin_resource = read("plugins-src/NetworkSuite/resources/config.yml")

    require(proxy, r"^online_mode: false$", "Xbox Live must default to OFF")
    require(proxy, r"^\s*enabled: true$", "NetherNet must be enabled")
    require(proxy, r"^\s*signaling_mode: builtin$", "Waterdog built-in signaling")
    require(proxy, r"^\s*signaling_port: 0$", "Waterdog signaling must mirror listener port")
    require(proxy, r"^\s*udp_port: 19135$", "NetherNet media UDP port")
    require(proxy, r"^\s*address: 127\.0\.0\.1:19133$", "Lobby backend loopback bind")
    require(proxy, r"^\s*address: 127\.0\.0\.1:19134$", "Roleplay backend loopback bind")
    require(proxy, r"^\s*- lobby$", "Lobby must be first proxy priority")

    require(lobby, r"^mode: lobby$", "Lobby NetworkSuite mode")
    require(roleplay, r"^mode: roleplay$", "Roleplay NetworkSuite mode")
    for label, config in (("Lobby", lobby), ("NetworkSuite packaged defaults", plugin_resource)):
        require(config, r"^\s*minimum-password-length: 12$", f"{label} password minimum must be 12")
        require(config, r"^\s*max-failures: 5$", f"{label} failed-login limit")
        require(config, r"^\s*timeout-seconds: 120$", f"{label} authentication timeout")

    require(roleplay, r"^\s*starting-balance: 250$", "Roleplay starter economy")
    require(roleplay, r"^\s*miner-block-reward: 2$", "Miner job reward")
    require(roleplay, r"^\s*builder-block-reward: 1$", "Builder job reward")

    for setting in ("ban_system", "mute_system", "warn_system"):
        require(bans, rf"^\s*{setting}: false$", f"BanSystem {setting} must stay disabled (NetworkSuite is the shared source)")
    require(filter_config, r"^\s*kick: 0$", "Chat filter must not auto-kick")
    require(filter_config, r"^\s*ban: 0$", "Chat filter must not auto-ban")

    require(ranks, r"(?m)^Guest:\s*$", "Guest default rank")
    require(ranks, r"(?m)^VIP:\s*$", "VIP rank")
    require(ranks, r"(?m)^Helper:\s*$", "Helper rank")
    require(ranks, r"(?m)^Moderator:\s*$", "Moderator rank")
    require(ranks, r"(?m)^Admin:\s*$", "Admin rank")
    require(ranks, r"(?m)^Owner:\s*$", "Owner rank")
    require(ranks, r"    - WorldGuardPlugin\.permission", "Region management belongs to staff ranks")

    # Keep shipped player-facing configuration English/Finglish only.
    for relative in (
        "config/waterdog/config.yml",
        "config/lobby/network-suite.yml",
        "config/roleplay/network-suite.yml",
        "config/plugins/RankSystem/ranks.yml",
        "plugins-src/NetworkSuite/resources/config.yml",
    ):
        content = read(relative)
        if re.search(r"[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]", content):
            fail(f"Non-English right-to-left script found in {relative}")

    print("Production configuration checks passed: offline Xbox default, loopback backends, NetherNet, 12-character passwords, staff ranks and duplicate-sanction controls.")


if __name__ == "__main__":
    main()