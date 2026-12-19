#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

import base64
import contextlib
import importlib.util
import io
import json
import plistlib
import subprocess
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace

import xcode_project

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = Path(__file__).with_name("verify-release-product.py")
spec = importlib.util.spec_from_file_location("verify_release_product", SCRIPT)
vrp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(vrp)

BUNDLE_ID = "com.dibas.NepalKit.NepalKit"
GOOD_ENTITLEMENTS = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.network.client": True,
    "com.apple.security.temporary-exception.mach-lookup.global-name": [
        BUNDLE_ID + "-spks",
        BUNDLE_ID + "-spki",
    ],
}
FILE_ENTITLEMENTS = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.network.client": True,
    "com.apple.security.temporary-exception.mach-lookup.global-name": [
        "$(PRODUCT_BUNDLE_IDENTIFIER)-spks",
        "$(PRODUCT_BUNDLE_IDENTIFIER)-spki",
    ],
}
GOOD_INFO = {
    "CFBundleIdentifier": BUNDLE_ID,
    "SURequireSignedFeed": True,
    "SUVerifyUpdateBeforeExtraction": True,
    "SUEnableInstallerLauncherService": True,
    "SUSignedFeedFailureExpirationInterval": 0.0,
    "SUPublicEDKey": base64.b64encode(bytes(range(32))).decode(),
    "SUFeedURL": "https://dibas-np.github.io/NepalKit/appcast.xml",
}


MCP_ENTITLEMENTS = {"com.apple.security.app-sandbox": True}
WIDGET_ENTITLEMENTS = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.application-groups": ["CA89X9954L.com.dibas.NepalKit"],
}
WIDGET_FILE_ENTITLEMENTS = {
    "com.apple.security.app-sandbox": True,
    "com.apple.security.application-groups": ["$(NEPALKIT_MAC_APP_GROUP)"],
}
SIGNING = """// The release's identity.
DEVELOPMENT_TEAM = CA89X9954L
NEPALKIT_BUNDLE_ID_PREFIX = com.dibas.NepalKit
NEPALKIT_MAC_APP_GROUP = $(DEVELOPMENT_TEAM).$(NEPALKIT_BUNDLE_ID_PREFIX)

#include? "Signing.local.xcconfig"
"""


def mcp_reply(date="2026-04-14"):
    result = {"content": [{"type": "text", "text": json.dumps({"ad": {"date": date}}, indent=2)}], "isError": False}
    lines = [{"jsonrpc": "2.0", "id": 1, "result": {}}, {"jsonrpc": "2.0", "id": 2, "result": result}]
    return "".join(json.dumps(line) + "\n" for line in lines).encode()


def pbxproj(kind="exactVersion", version="2.10.0"):
    return (
        '/* XCRemoteSwiftPackageReference "Sparkle" */ = {\n'
        "\tisa = XCRemoteSwiftPackageReference;\n"
        "\trequirement = {\n"
        f"\t\tkind = {kind};\n\t\tversion = {version};\n\t}};\n}};\n"
    )


class VerifyReleaseProductTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name)

    def run_case(self, signed=None, info=None, sparkle="2.10.0", pin=None, expected=None, codesign_exit=0,
                 source_key=None, helpers=None, helper_signature=None, helper_entitlements=None,
                 mcp=True, mcp_signature=None, mcp_entitlements=None, mcp_stdout=None, mcp_error=None,
                 widget=None, widget_signature=None, widget_entitlements=None):
        app = self.root / "NepalKit.app"
        (app / "Contents/Frameworks/Sparkle.framework/Resources").mkdir(parents=True, exist_ok=True)
        for name in vrp.SPARKLE_HELPERS if helpers is None else helpers:
            (app / vrp.SPARKLE_VERSION_DIR / name).parent.mkdir(parents=True, exist_ok=True)
            (app / vrp.SPARKLE_VERSION_DIR / name).touch()
        mcp_helper = app / vrp.MCP_HELPER
        widget_path = app / vrp.WIDGET_EXTENSION
        if widget == "present":
            widget_path.mkdir(parents=True, exist_ok=True)
        widget_file = self.root / "NepalKitWidgets.entitlements"
        with open(widget_file, "wb") as fh:
            plistlib.dump(WIDGET_FILE_ENTITLEMENTS, fh)
        if mcp:
            mcp_helper.parent.mkdir(parents=True, exist_ok=True)
            mcp_helper.touch()
        source = self.root / "Info.plist"
        with open(source, "wb") as fh:
            plistlib.dump({**GOOD_INFO, **({"SUPublicEDKey": source_key} if source_key else {})}, fh)
        with open(app / "Contents/Info.plist", "wb") as fh:
            plistlib.dump({**GOOD_INFO, **(info or {})}, fh)
        with open(app / vrp.SPARKLE_FRAMEWORK_PLIST, "wb") as fh:
            plistlib.dump({"CFBundleShortVersionString": sparkle}, fh)
        project = self.root / "project.pbxproj"
        project.write_text(pin or pbxproj())
        signing = self.root / "Signing.xcconfig"
        signing.write_text(SIGNING)
        ent = self.root / "NepalKit.entitlements"
        with open(ent, "wb") as fh:
            plistlib.dump(expected or FILE_ENTITLEMENTS, fh)
        xml = plistlib.dumps(signed if signed is not None else GOOD_ENTITLEMENTS)

        app_signature = b"CodeDirectory v=20500 flags=0x10000(runtime)\nTeamIdentifier=CA89X9954L\n"

        def stub(cmd, **kwargs):
            if cmd == [str(mcp_helper)]:
                self.assertEqual(kwargs["input"], vrp.MCP_SMOKE_INPUT)
                self.assertEqual(kwargs["timeout"], 10)
                if mcp_error:
                    raise mcp_error
                return SimpleNamespace(stdout=mcp_stdout or mcp_reply(), stderr=b"", returncode=0)
            self.assertEqual(cmd[:2], ["codesign", "-d"])
            is_app = cmd[-1] == str(app)
            is_mcp = cmd[-1] == str(mcp_helper)
            is_widget = cmd[-1] == str(widget_path)
            if "--verbose=2" in cmd:
                if is_widget:
                    return SimpleNamespace(stdout=b"", stderr=widget_signature or app_signature, returncode=0)
                if is_mcp:
                    signature = mcp_signature or app_signature
                else:
                    signature = app_signature if is_app else (helper_signature or app_signature)
                return SimpleNamespace(stdout=b"", stderr=signature, returncode=0)
            if is_app:
                return SimpleNamespace(stdout=xml, stderr=b"codesign failed", returncode=codesign_exit)
            if is_widget:
                signed = WIDGET_ENTITLEMENTS if widget_entitlements is None else widget_entitlements
                return SimpleNamespace(stdout=plistlib.dumps(signed), stderr=b"", returncode=0)
            if is_mcp:
                entitlements = MCP_ENTITLEMENTS if mcp_entitlements is None else mcp_entitlements
                # codesign prints no plist at all for a binary with no entitlements.
                stdout = plistlib.dumps(entitlements) if entitlements else b"Executable=nepalkit-mcp\n"
                return SimpleNamespace(stdout=stdout, stderr=b"", returncode=0)
            return SimpleNamespace(stdout=plistlib.dumps(helper_entitlements or {}), stderr=b"", returncode=0)

        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            extra = ["--widget-entitlements", str(widget_file)] if widget else []
            code = vrp.main([str(app), "--project", str(project), "--entitlements", str(ent),
                             "--info-plist", str(source), "--signing", str(signing)] + extra, run=stub)
        return code, out.getvalue()

    def test_exact_match_passes_with_five_ok_lines(self):
        code, out = self.run_case()
        self.assertEqual(code, 0, out)
        self.assertEqual(out.count("  ok "), 5, out)
        self.assertIn("MCP helper: team CA89X9954L", out)
        self.assertNotIn("FAIL", out)

    def test_the_widget_extension_is_checked_when_asked(self):
        code, out = self.run_case(widget="present")
        self.assertEqual(code, 0, out)
        self.assertIn("widget extension: team CA89X9954L", out)

    def test_a_missing_widget_extension_fails(self):
        code, out = self.run_case(widget="absent")
        self.assertEqual(code, 1)
        self.assertIn("widget extension Contents/PlugIns/NepalKitWidgetsExtension.appex is missing", out)

    def test_a_widget_with_other_entitlements_or_team_fails(self):
        code, out = self.run_case(widget="present", widget_entitlements={"com.apple.security.app-sandbox": True})
        self.assertEqual(code, 1)
        self.assertIn("com.apple.security.application-groups differs", out)
        code, out = self.run_case(widget="present", widget_entitlements={**WIDGET_ENTITLEMENTS, "com.apple.security.app-sandbox": False})
        self.assertIn("is False, file True", out)
        code, out = self.run_case(widget="present", widget_signature=b"CodeDirectory v=20500 flags=0x0\nTeamIdentifier=OTHER\n")
        self.assertIn("signed by team OTHER", out)
        self.assertIn("lacks the hardened runtime", out)

    def test_a_failed_codesign_run_is_a_failure_even_with_xml(self):
        code, out = self.run_case(codesign_exit=1)
        self.assertEqual(code, 1, out)
        self.assertIn("codesign exited 1", out)

    def test_extra_entitlement_in_product_fails(self):
        extra = {**GOOD_ENTITLEMENTS, "com.apple.security.files.user-selected.read-only": True}
        code, out = self.run_case(signed=extra)
        self.assertEqual(code, 1)
        self.assertIn("com.apple.security.files.user-selected.read-only", out)

    def test_missing_entitlement_fails(self):
        short = {k: v for k, v in GOOD_ENTITLEMENTS.items() if k != "com.apple.security.network.client"}
        code, out = self.run_case(signed=short)
        self.assertEqual(code, 1)
        self.assertIn("com.apple.security.network.client", out)

    def test_the_team_prefix_and_signing_settings_expand_to_the_release_team(self):
        key = "com.apple.developer.ubiquity-kvstore-identifier"
        file = {**FILE_ENTITLEMENTS, key: "$(TeamIdentifierPrefix)$(NEPALKIT_BUNDLE_ID_PREFIX).NepalKit"}
        signed = {**GOOD_ENTITLEMENTS, key: "CA89X9954L.com.dibas.NepalKit.NepalKit"}
        code, out = self.run_case(signed=signed, expected=file)
        self.assertEqual(code, 0, out)
        code, out = self.run_case(signed={**signed, key: "OTHERTEAM.com.dibas.NepalKit.NepalKit"}, expected=file)
        self.assertEqual(code, 1)
        self.assertIn(key, out)

    def test_the_profiles_identifiers_must_name_the_team_and_app(self):
        profile = {"com.apple.application-identifier": f"CA89X9954L.{BUNDLE_ID}",
                   "com.apple.developer.team-identifier": "CA89X9954L"}
        code, out = self.run_case(signed={**GOOD_ENTITLEMENTS, **profile})
        self.assertEqual(code, 0, out)
        wrong = {**profile, "com.apple.developer.team-identifier": "OTHERTEAM"}
        code, out = self.run_case(signed={**GOOD_ENTITLEMENTS, **wrong})
        self.assertEqual(code, 1)
        self.assertIn("com.apple.developer.team-identifier", out)

    def test_a_release_signs_push_and_cloudkit_for_production(self):
        file = {**FILE_ENTITLEMENTS, "com.apple.developer.aps-environment": "development",
                "com.apple.developer.icloud-container-identifiers": ["iCloud.com.dibas.NepalKit"]}
        release = {**GOOD_ENTITLEMENTS, "com.apple.developer.aps-environment": "production",
                   "com.apple.developer.icloud-container-identifiers": ["iCloud.com.dibas.NepalKit"],
                   "com.apple.developer.icloud-container-environment": "Production"}
        code, out = self.run_case(signed=release, expected=file)
        self.assertEqual(code, 0, out)
        for key, value in (("com.apple.developer.aps-environment", "development"),
                           ("com.apple.developer.icloud-container-environment", "Development")):
            code, out = self.run_case(signed={**release, key: value}, expected=file)
            self.assertEqual(code, 1)
            self.assertIn(key, out)
        unpinned = {k: v for k, v in release.items() if k != "com.apple.developer.icloud-container-environment"}
        code, out = self.run_case(signed=unpinned, expected=file)
        self.assertEqual(code, 1)
        self.assertIn("com.apple.developer.icloud-container-environment", out)

    def test_changed_value_fails(self):
        changed = {**GOOD_ENTITLEMENTS, "com.apple.security.app-sandbox": False}
        code, out = self.run_case(signed=changed)
        self.assertEqual(code, 1)
        self.assertIn("com.apple.security.app-sandbox", out)

    def test_get_task_allow_fails(self):
        code, out = self.run_case(signed={**GOOD_ENTITLEMENTS, "com.apple.security.get-task-allow": True})
        self.assertEqual(code, 1)
        self.assertIn("get-task-allow", out)

    def test_require_signed_feed_false_fails(self):
        code, out = self.run_case(info={"SURequireSignedFeed": False})
        self.assertEqual(code, 1)
        self.assertIn("SURequireSignedFeed", out)

    def test_a_signed_feed_failure_expiry_fails(self):
        for value in (1728000.0, True):
            code, out = self.run_case(info={"SUSignedFeedFailureExpirationInterval": value})
            self.assertEqual(code, 1, value)
            self.assertIn("SUSignedFeedFailureExpirationInterval", out)

    def test_wrong_length_public_key_fails(self):
        code, out = self.run_case(info={"SUPublicEDKey": base64.b64encode(b"short").decode()})
        self.assertEqual(code, 1)
        self.assertIn("SUPublicEDKey", out)

    def test_a_public_key_other_than_the_sources_fails(self):
        code, out = self.run_case(source_key=base64.b64encode(bytes(32)).decode())
        self.assertEqual(code, 1)
        self.assertIn("not the source Info.plist's key", out)

    def test_a_missing_sparkle_helper_fails(self):
        code, out = self.run_case(helpers=vrp.SPARKLE_HELPERS[1:])
        self.assertEqual(code, 1)
        self.assertIn("Autoupdate is missing", out)

    def test_a_helper_from_another_team_fails(self):
        code, out = self.run_case(helper_signature=b"CodeDirectory flags=0x10000(runtime)\nTeamIdentifier=OTHER\n")
        self.assertEqual(code, 1)
        self.assertIn("signed by team OTHER", out)

    def test_a_helper_without_the_hardened_runtime_fails(self):
        code, out = self.run_case(helper_signature=b"CodeDirectory flags=0x0(none)\nTeamIdentifier=CA89X9954L\n")
        self.assertEqual(code, 1)
        self.assertIn("lacks the hardened runtime", out)

    def test_a_helper_with_an_extra_entitlement_fails(self):
        code, out = self.run_case(helper_entitlements={"com.apple.security.cs.disable-library-validation": True})
        self.assertEqual(code, 1)
        self.assertIn("disable-library-validation", out)

    def test_a_missing_mcp_helper_fails(self):
        code, out = self.run_case(mcp=False)
        self.assertEqual(code, 1)
        self.assertIn("MCP helper Contents/Helpers/nepalkit-mcp is missing", out)

    def test_an_mcp_helper_from_another_team_fails(self):
        code, out = self.run_case(mcp_signature=b"CodeDirectory flags=0x10000(runtime)\nTeamIdentifier=OTHER\n")
        self.assertEqual(code, 1)
        self.assertIn("MCP helper is signed by team OTHER", out)

    def test_an_mcp_helper_without_the_hardened_runtime_fails(self):
        code, out = self.run_case(mcp_signature=b"CodeDirectory flags=0x0(none)\nTeamIdentifier=CA89X9954L\n")
        self.assertEqual(code, 1)
        self.assertIn("MCP helper lacks the hardened runtime", out)

    def test_an_mcp_helper_with_an_extra_entitlement_fails(self):
        code, out = self.run_case(mcp_entitlements={**MCP_ENTITLEMENTS, "com.apple.security.get-task-allow": True})
        self.assertEqual(code, 1)
        self.assertIn("MCP helper has entitlement com.apple.security.get-task-allow", out)

    def test_an_unsandboxed_mcp_helper_fails(self):
        code, out = self.run_case(mcp_entitlements={})
        self.assertEqual(code, 1)
        self.assertIn("MCP helper entitlement com.apple.security.app-sandbox is None", out)

    def test_an_mcp_helper_may_carry_an_application_identifier(self):
        code, out = self.run_case(mcp_entitlements={**MCP_ENTITLEMENTS, "com.apple.application-identifier": "X.y"})
        self.assertEqual(code, 0, out)

    def test_an_mcp_helper_with_the_wrong_answer_fails(self):
        code, out = self.run_case(mcp_stdout=mcp_reply("2026-04-13"))
        self.assertEqual(code, 1)
        self.assertIn("converts 2083-01-01 BS to 2026-04-13", out)

    def test_an_mcp_helper_without_a_conversion_reply_fails(self):
        code, out = self.run_case(mcp_stdout=b'{"jsonrpc":"2.0","id":1,"result":{}}\n')
        self.assertEqual(code, 1)
        self.assertIn("reply is not a conversion result", out)

    def test_an_mcp_helper_that_hangs_fails(self):
        code, out = self.run_case(mcp_error=subprocess.TimeoutExpired("nepalkit-mcp", 10))
        self.assertEqual(code, 1)
        self.assertIn("did not answer within 10 seconds", out)

    def test_wrong_feed_url_fails(self):
        code, out = self.run_case(info={"SUFeedURL": "http://example.com/appcast.xml"})
        self.assertEqual(code, 1)
        self.assertIn("SUFeedURL", out)

    def test_another_feed_on_the_same_host_fails(self):
        code, out = self.run_case(info={"SUFeedURL": "https://dibas-np.github.io/NepalKit/other.xml"})
        self.assertEqual(code, 1)
        self.assertIn("SUFeedURL", out)

    def test_sparkle_version_mismatch_names_both(self):
        code, out = self.run_case(sparkle="2.9.6")
        self.assertEqual(code, 1)
        self.assertIn("2.9.6", out)
        self.assertIn("2.10.0", out)

    def test_pin_kind_not_exact_fails(self):
        code, out = self.run_case(pin=pbxproj(kind="upToNextMajorVersion"))
        self.assertEqual(code, 1)
        self.assertIn("upToNextMajorVersion", out)

    def test_a_later_package_pin_is_not_read_as_sparkles(self):
        branch_pinned = (
            '/* XCRemoteSwiftPackageReference "Sparkle" */ = {\n'
            "\tisa = XCRemoteSwiftPackageReference;\n"
            "\trequirement = {\n\t\tkind = branch;\n\t\tbranch = 2.x;\n\t};\n};\n"
            '/* XCRemoteSwiftPackageReference "Other" */ = {\n'
            "\tisa = XCRemoteSwiftPackageReference;\n"
            "\trequirement = {\n\t\tkind = exactVersion;\n\t\tversion = 2.10.0;\n\t};\n};\n"
        )
        code, out = self.run_case(pin=branch_pinned)
        self.assertEqual(code, 1, out)
        self.assertIn("Sparkle pin kind is branch", out)

    def test_bundle_identifier_token_is_expanded(self):
        code, out = self.run_case(expected=FILE_ENTITLEMENTS)
        self.assertEqual(code, 0, out)

    def test_the_local_signing_override_is_not_read(self):
        (self.root / "Signing.xcconfig").write_text(SIGNING)
        (self.root / "Signing.local.xcconfig").write_text("DEVELOPMENT_TEAM = OTHERTEAM\n")
        settings = xcode_project.signing_settings(self.root / "Signing.xcconfig")
        self.assertEqual(settings["NEPALKIT_MAC_APP_GROUP"], "CA89X9954L.com.dibas.NepalKit")

    def test_the_checked_in_files_name_the_release_identifiers(self):
        signing = xcode_project.signing_settings()
        groups = "com.apple.security.application-groups"
        containers = "com.apple.developer.icloud-container-identifiers"
        store = "com.apple.developer.ubiquity-kvstore-identifier"
        cases = {
            "NepalKit/NepalKit.entitlements": {groups: ["CA89X9954L.com.dibas.NepalKit"],
                                               containers: ["iCloud.com.dibas.NepalKit"],
                                               store: "CA89X9954L.com.dibas.NepalKit.NepalKit"},
            "NepalKitWidgets/NepalKitWidgets.entitlements": {groups: ["CA89X9954L.com.dibas.NepalKit"]},
            "NepalKitWatch Watch App/NepalKitWatch Watch App.entitlements": {
                groups: ["group.com.dibas.NepalKit"], containers: ["iCloud.com.dibas.NepalKit"],
                store: "CA89X9954L.com.dibas.NepalKit.NepalKit"},
            "NepalKitComplications/NepalKitComplications.entitlements": {groups: ["group.com.dibas.NepalKit"]},
        }
        for path, identifiers in cases.items():
            with self.subTest(path=path):
                expanded = vrp.expected_entitlements(ROOT / path, signing, BUNDLE_ID)
                self.assertEqual({key: expanded.get(key) for key in identifiers}, identifiers)

    def test_every_mismatch_is_reported_at_once(self):
        code, out = self.run_case(
            signed={**GOOD_ENTITLEMENTS, "x.extra": True},
            info={"SURequireSignedFeed": False},
            sparkle="2.9.6",
        )
        self.assertEqual(code, 1)
        self.assertEqual(out.count("FAIL"), 3, out)


if __name__ == "__main__":
    unittest.main()
