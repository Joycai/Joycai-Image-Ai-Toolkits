#!/usr/bin/env python3
"""Require a sandboxed non-Store app before direct-download packaging.

Two signing modes exist and each claims only what it can prove:

* ``--distribution developer-id`` (default): a notarizable Developer ID build.
  Every signing identity in a bundle that can be signed by us is checked
  locally here; notarization status is verified by build_macos.sh with
  ``stapler validate`` after this script passes.
* ``--distribution adhoc``: the older unsigned pipeline. It must not contain a
  provisioning profile, and its built-in ``disable-library-validation`` is only
  accepted because an ad-hoc signature has no Team ID.

Usage: verify_macos_direct.py APP_PATH [--team-id TEAM_ID] [--distribution MODE]
"""
import argparse
import pathlib
import re
import plistlib
import subprocess
import sys

BUNDLE_ID = "cn.joycai.joycaiImageAiToolkits.direct"
APP_NAME = "Joycai Image AI Toolkits Direct"
TEAM_ID = "H9WK585493"
SIGNABLE_SUFFIXES = (".app", ".framework", ".xpc", ".appex", ".dylib")


def run(*args, capture_stderr=False):
    return subprocess.run(args, check=True, capture_output=capture_stderr)


def fail(message):
    sys.exit(message)


def entitlements_of(target):
    result = run("codesign", "-d", "--entitlements", ":-", str(target), capture_stderr=True)
    return plistlib.loads(result.stdout) if result.stdout.strip() else {}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("app", type=pathlib.Path)
    parser.add_argument("--team-id", default=None)
    parser.add_argument("--distribution", choices=("developer-id", "adhoc"), default="developer-id")
    options = parser.parse_args()
    app = options.app

    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    if info.get("CFBundleIdentifier") != BUNDLE_ID:
        fail("Direct distribution must use its own bundle identifier and data container")
    if info.get("CFBundleName") != APP_NAME:
        fail("Direct distribution must use its own application name")
    run("codesign", "--verify", "--deep", "--strict", "--all-architectures", str(app))
    if (app / "Contents/embedded.provisionprofile").exists():
        fail("Direct distribution must not contain a provisioning profile")

    entitlements = entitlements_of(app)
    for key in (
        "com.apple.security.app-sandbox",
        "com.apple.security.files.bookmarks.app-scope",
    ):
        if entitlements.get(key) is not True:
            fail(f"Direct distribution must enable {key}")

    if options.distribution == "adhoc":
        # Ad-hoc signatures have no Team ID, so dyld's library validation
        # would reject FlutterMacOS at launch without this exception.
        if entitlements.get("com.apple.security.cs.disable-library-validation") is not True:
            fail("Ad-hoc direct distribution must enable com.apple.security.cs.disable-library-validation")
        print("Verified ad-hoc direct package: App Sandbox enabled, no provisioning profile")
        return

    team_id = options.team_id or TEAM_ID
    if entitlements.get("com.apple.security.cs.disable-library-validation"):
        fail("Developer ID direct distribution must keep library validation enabled")
    for target in [app, *sorted(pathlib.Path(app).rglob("*"))]:
        if not target.name.endswith(SIGNABLE_SUFFIXES) or target.is_symlink():
            continue
        details = run("codesign", "-d", "--verbose=4", str(target), capture_stderr=True).stderr.decode()
        identity = next(
            (line.split("=", 1)[1].strip() for line in details.splitlines()
             if line.startswith("Authority=Developer ID Application")),
            None,
        )
        if identity is None:
            fail(f"{target} is not signed with a Developer ID Application certificate")
        if f"({team_id})" not in identity or f"TeamIdentifier={team_id}" not in details.splitlines():
            fail(f"{target} is signed by {identity}, expected team {team_id}")
        if "Authority=Developer ID Certification Authority" not in details:
            fail(f"{target} has no Developer ID trust chain")
        # flags are printed as "flags=0x10000(runtime)"; a binary built without
        # the Hardened Runtime prints "flags=0x0(none)".
        flag_groups = re.findall(r"flags=0x[0-9a-f]+\(([^)]*)\)", details)
        if not any("runtime" in group.split(",") for group in flag_groups):
            fail(f"{target} does not enable the Hardened Runtime")
        if not any(line.startswith("Timestamp=") for line in details.splitlines()):
            fail(f"{target} has no secure signing timestamp")
    print("Verified Developer ID direct package: App Sandbox, Hardened Runtime, team " + team_id)


if __name__ == "__main__":
    main()
