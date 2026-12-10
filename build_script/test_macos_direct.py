"""Packaging must reject apps whose signature cannot ship as a direct download."""
import contextlib
import io
import pathlib
import plistlib
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = pathlib.Path(__file__).with_name("verify_macos_direct.py")
BASE = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.files.bookmarks.app-scope": True,
}
DEVELOPER_ID = (
    "Executable=%s\nIdentifier=cn.joycai.probe\nCodeDirectory v=20500 size=1 flags=0x10000(runtime)\n"
    "Authority=Developer ID Application: Cai Zhengxu (H9WK585493)\n"
    "Authority=Developer ID Certification Authority\n"
    "Authority=Apple Root CA\nTeamIdentifier=H9WK585493\nTimestamp=Nov 19, 2026 at 14:20:00\n"
)


def run_script(app, *args, entitlements, signing=None):
    """Run verify_macos_direct.py with codesign calls stubbed out."""

    def fake_run(args, **kwargs):
        if args[:2] == ("codesign", "--verify"):
            return subprocess.CompletedProcess(args, 0, b"")
        if args[:2] == ("codesign", "-d"):
            if "--entitlements" in args:
                return subprocess.CompletedProcess(args, 0, plistlib.dumps(entitlements))
            return subprocess.CompletedProcess(args, 0, b"", (signing or DEVELOPER_ID % app).encode())
        raise AssertionError(args)

    with patch.object(sys, "argv", ["verify", str(app), *args]), patch(
        "subprocess.run", side_effect=fake_run
    ), contextlib.redirect_stdout(io.StringIO()):
        runpy.run_path(str(SCRIPT), run_name="__main__")


class DirectPackagingTest(unittest.TestCase):
    def make_app(self, root, **info_overrides):
        app = pathlib.Path(root) / "Test.app"
        (app / "Contents").mkdir(parents=True)
        info = {"CFBundleIdentifier": "cn.joycai.joycaiImageAiToolkits.direct", "CFBundleName": "Joycai Image AI Toolkits Direct"}
        info.update(info_overrides)
        (app / "Contents/Info.plist").write_bytes(plistlib.dumps(info))
        return app

    def test_developer_id_requires_sandbox_bookmarks_and_library_validation(self):
        cases = [
            ("valid", BASE, (), True),
            ("missing sandbox", {"com.apple.security.files.bookmarks.app-scope": True}, (), False),
            ("missing bookmarks", {"com.apple.security.app-sandbox": True}, (), False),
            (
                "library validation disabled",
                {**BASE, "com.apple.security.cs.disable-library-validation": True},
                (),
                False,
            ),
            ("store profile", BASE, ("profile",), False),
            ("wrong team", BASE, ("--team-id", "AAAAAAAAAA"), False),
            ("adhoc mode accepts the dyld exception", BASE, ("--distribution", "adhoc"), True),
        ]
        for name, entitlements, args, expected in cases:
            with self.subTest(name=name), tempfile.TemporaryDirectory() as root:
                app = self.make_app(root)
                if "profile" in args:
                    (app / "Contents/embedded.provisionprofile").write_text("fixture")
                    args = ()
                if name.startswith("adhoc"):
                    entitlements = {
                        **BASE,
                        "com.apple.security.cs.disable-library-validation": True,
                    }
                if expected:
                    run_script(app, *args, entitlements=entitlements)
                else:
                    with self.assertRaises(SystemExit):
                        run_script(app, *args, entitlements=entitlements)

    def test_adhoc_mode_still_requires_the_dyld_exception(self):
        with tempfile.TemporaryDirectory() as root:
            app = self.make_app(root)
            with self.assertRaises(SystemExit):
                run_script(app, "--distribution", "adhoc", entitlements=BASE)

    def test_rejects_non_developer_id_identity_and_missing_hardened_runtime(self):
        variants = {
            "apple distribution": DEVELOPER_ID.replace(
                "Developer ID Application", "Apple Distribution"
            ),
            "no trust chain": DEVELOPER_ID.replace(
                "Authority=Developer ID Certification Authority\n", ""
            ),
            "no hardened runtime": DEVELOPER_ID.replace("flags=0x10000(runtime)", "flags=0x0(none)"),
            "wrong team identifier": DEVELOPER_ID.replace("TeamIdentifier=H9WK585493", "TeamIdentifier=AAAAAAAAAA"),
            "no timestamp": DEVELOPER_ID.replace("Timestamp=Nov 19, 2026 at 14:20:00\n", ""),
        }
        for name, signing in variants.items():
            with self.subTest(name=name), tempfile.TemporaryDirectory() as root:
                app = self.make_app(root)
                with self.assertRaises(SystemExit):
                    run_script(app, entitlements=BASE, signing=signing % app)

    def test_rejects_shared_store_identity_or_install_name(self):
        for key, wrong in (
            ("CFBundleIdentifier", "cn.joycai.joycaiImageAiToolkits"),
            ("CFBundleName", "Joycai Image AI Toolkits"),
        ):
            with self.subTest(key=key), tempfile.TemporaryDirectory() as root:
                app = self.make_app(root, **{key: wrong})
                with self.assertRaises(SystemExit):
                    run_script(app, entitlements=BASE)


if __name__ == "__main__":
    unittest.main()
