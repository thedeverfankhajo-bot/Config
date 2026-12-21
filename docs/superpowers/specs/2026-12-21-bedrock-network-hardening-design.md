# Bedrock Network Hardening and Release Design

**Date:** 2026-12-21

## Intent

Deliver a repeatable, downloadable PocketMine API 5-compatible Bedrock network for Windows Server and Linux VPS with WaterdogPE, Lobby authentication, Roleplay, ranks, moderation, an English-language setup and Xbox Live authentication disabled by default.

## Current state

The repository already has a working two-backend design, WaterdogPE, a custom NetworkSuite plugin, pinned third-party plugins, platform installers, checksum validation and successful Windows/Linux package workflows. The main release gap is that builds are only downloadable as 90-day Actions artifacts. Code review also found that unauthenticated Lobby players were prevented from moving/chatting/interacting but were not blocked from unrelated player commands.

## Approaches considered

1. **Add several new third-party PHAR plugins.** Rejected because some candidate plugins use internal packet APIs, overlap with the custom economy/moderation/transfer systems, or have weak maintenance signals. Adding them would increase startup and supply-chain risk.
2. **Replace the current network architecture.** Rejected because the existing WaterdogPE + Lobby + Roleplay layout already installs successfully on both operating systems and has passing packaging checks.
3. **Harden the existing stack and publish the verified platform packages as GitHub Releases.** Selected because it fixes a concrete access-control gap, preserves the known-good architecture, and gives users durable downloadable packages with checksums.

## Security and operations requirements

- Unauthenticated Lobby users may execute only NetworkSuite-owned `/login` and `/register` commands. Command labels are resolved through PocketMine's command map before applying the allow-list, so aliases cannot bypass it.
- Xbox Live authentication remains OFF by default and the offline identity risk is stated prominently.
- Backends remain loopback-only; only proxy transport ports are exposed.
- Third-party plugins remain version- and SHA-256-pinned.
- Linux and Windows packages remain separately built and verified.
- Release publication must fail if either archive exceeds 500 MiB or either checksum fails.
- English-only player-facing text; no Persian localization files.
- No world/map asset is fabricated. Operators may install licensed maps after deployment.

## Scope

Modify NetworkSuite, add a focused command-policy test, extend CI, add a security policy and weekly GitHub Actions dependency updates, improve README download and deployment guidance, and add an automated GitHub Release job that publishes the Linux/Windows ZIPs and SHA-256 files.

## Non-goals

Do not introduce a new economy, a second ban database, a new proxy, unverified PHARs, paid/private dependencies, or unlicensed world maps. No claim is made that live Bedrock gameplay has been exercised by CI.
