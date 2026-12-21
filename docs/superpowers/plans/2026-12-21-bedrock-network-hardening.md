# Bedrock Network Hardening and Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Harden Lobby authentication and publish verified Linux/Windows Bedrock server packages as GitHub Releases.

**Architecture:** Keep the existing Axolotl-PM API 5-compatible dual-backend network and WaterdogPE proxy. Add a small command-policy helper used by NetworkSuite, test it in CI, and publish the already verified per-OS archives with checksums after both build jobs succeed.

**Tech Stack:** PHP 8.4, PocketMine API 5, WaterdogPE, Bash, PowerShell, GitHub Actions, GitHub CLI.

**Spec:** `docs/superpowers/specs/2026-12-21-bedrock-network-hardening-design.md`

## Global Constraints

- Xbox Live proxy authentication defaults to OFF.
- PocketMine backend listeners remain bound to 127.0.0.1.
- The two platform ZIP archives must each be <= 500 MiB.
- Each published ZIP must have a matching SHA-256 file.
- Third-party PHAR packages must remain checksum-pinned.
- Public-facing player text remains English.

## Review Focus

- Command variants with case, whitespace, extra arguments, or aliases must not bypass the pre-auth allow-list.
- A player must not invoke proxy transfer, help, plugin or moderation commands before Lobby authentication.
- Release publishing must not run for pull requests or non-main workflow dispatches.
- A partial/missing package or checksum mismatch must fail the release job.
- An existing version tag must refresh assets without creating duplicate release metadata.

---

### Task 1: Enforce Lobby pre-auth command allow-list

**Files:**
- Create: `plugins-src/NetworkSuite/src/network/core/AuthCommandPolicy.php`
- Modify: `plugins-src/NetworkSuite/src/network/core/NetworkSuite.php`
- Create: `tests/AuthCommandPolicyTest.php`

**Interface:** `AuthCommandPolicy::allowsUnauthenticatedCommand(string $message): bool`

- [ ] Test allowed `/login` and `/register` (case-insensitive, optional whitespace/arguments).
- [ ] Test rejection of `/help`, `/plugins`, `/transfer`, `//login`, `/login2`, plain text and empty input.
- [ ] Invoke the policy from `CommandEvent` only for unauthenticated Lobby players, resolving aliases through the command map and requiring NetworkSuite ownership.
- [ ] Run `php tests/AuthCommandPolicyTest.php` and `php -l` on changed PHP files.

### Task 2: Make the command policy a CI requirement

**Files:**
- Modify: `.github/workflows/ci.yml`

- [ ] Add the command-policy test before PHAR packaging.
- [ ] Preserve the existing PHP, Bash and PowerShell checks.
- [ ] Run the test locally and confirm the CI step uses the same command.

### Task 3: Publish OS packages as durable releases

**Files:**
- Modify: `.github/workflows/server-package.yml`

- [ ] Add a release job requiring both `linux-package` and `windows-package`.
- [ ] Download both artifacts and verify all four release assets exist.
- [ ] Reject any ZIP larger than 500 MiB and verify SHA-256.
- [ ] Create a unique versioned release on main; refresh assets on reruns.

### Task 4: Complete operator security and documentation

**Files:**
- Create: `SECURITY.md`
- Create: `.github/dependabot.yml`
- Modify: `README.md`

- [ ] Document Xbox Live offline identity risk, proxy-only public ports, backend loopback binding, least privilege and backups.
- [ ] Link durable Releases and document per-platform assets and checksums.
- [ ] Document plugin pinning and why unverified/packet-internal-dependent plugins are not bundled.
