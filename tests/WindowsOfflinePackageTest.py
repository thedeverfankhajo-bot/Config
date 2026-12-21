#!/usr/bin/env python3
"""Guard the self-contained Windows release contents and its 500 MB size contract."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = (ROOT / ".github/workflows/server-package.yml").read_text(encoding="utf-8")
LAUNCHER = (ROOT / "scripts/start-network.ps1").read_text(encoding="utf-8")
README = (ROOT / "README.md").read_text(encoding="utf-8")


def fail(message: str) -> None:
    print(f"Windows offline package validation failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    required_workflow = (
        "$env:JAVA_HOME",
        "tools\\java\\bin\\java.exe",
        "https://aka.ms/vs/17/release/vc_redist.x64.exe",
        "Get-AuthenticodeSignature",
        "CompressionLevel NoCompression",
        "targetPayloadBytes = [long]515000000",
        "tools\\java\\jmods",
        "$archiveBytes -lt 500000000",
        "windows_bytes < 500000000",
        "windows_bytes > 500 * 1024 * 1024",
    )
    for token in required_workflow:
        if token not in WORKFLOW:
            fail(f"Build workflow is missing required Windows offline-pack control: {token}")

    required_launcher = (
        'Join-Path $Root "tools\\java\\bin\\java.exe"',
        "Get-Command java.exe -ErrorAction Stop",
        "& $javaExe -version",
    )
    for token in required_launcher:
        if token not in LAUNCHER:
            fail(f"Windows launcher is missing bundled Java support: {token}")

    if "bedrock-network-multi-platform-offline-bundle.zip" in WORKFLOW:
        fail("The duplicated multi-platform ZIP conflicts with the standalone 500 MB Windows distribution.")
    if "500 MB decimal" not in README:
        fail("README must document the Windows 500 MB decimal download target.")

    print("Windows offline package policy passed: bundled JDK, signed VC++ redistributable, stored ZIP, and 500 MB target guard.")


if __name__ == "__main__":
    main()