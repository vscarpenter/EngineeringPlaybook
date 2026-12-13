"""Check the install guide's copyable contracts without external tools or services."""

from pathlib import Path
import json
import re
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
GUIDE = (ROOT / "INSTALL.md").read_text()
README = (ROOT / "README.md").read_text()
SETTINGS_PATH = ROOT / ".claude/settings.json"


class InstallationContractTests(unittest.TestCase):
    def test_documented_imports_resolve_to_the_same_core(self) -> None:
        rows = re.findall(r"\| `(CLAUDE\.md|\.claude/CLAUDE\.md)` \| `(@[^`]+)` \|", GUIDE)
        self.assertEqual({path for path, _ in rows}, {"CLAUDE.md", ".claude/CLAUDE.md"})
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            core = root / "AGENTS.md"
            core.write_text("shared rules")
            for location, imported in rows:
                bridge = root / location
                bridge.parent.mkdir(parents=True, exist_ok=True)
                bridge.write_text(imported + "\n")
                self.assertEqual((bridge.parent / imported[1:]).resolve(), core.resolve())
                self.assertEqual((bridge.parent / imported[1:]).read_text(), "shared rules")

    def test_manual_recipe_cannot_mix_versions_or_overwrite_provenance(self) -> None:
        self.assertNotRegex(README, r"cp -[Rn]+|rev-parse HEAD\s*>")
        self.assertIn("INSTALL.md", README)
        self.assertIn("same guide for upgrades", README)

    def test_upgrades_replace_only_reviewed_kit_owned_hooks(self) -> None:
        self.assertIn("three-way comparison", GUIDE)
        self.assertIn("previous kit", GUIDE)
        self.assertIn("replace", GUIDE)
        self.assertIn("unrelated project hooks", GUIDE)
        self.assertNotIn("Append each kit matcher group", GUIDE)
        self.assertNotIn("added lines only", GUIDE)

    def test_provenance_is_written_after_verification(self) -> None:
        verify = GUIDE.index("## 5. Verify")
        record = GUIDE.index("## 6. Record and report")
        self.assertLess(verify, record)
        self.assertIn("INSTALLED_FROM", GUIDE[record:])
        self.assertIn("Do not update provenance", GUIDE[verify:record])

    def test_core_only_adoption_does_not_require_hook_dependencies(self) -> None:
        self.assertIn("optional", GUIDE)
        self.assertIn("Only check jq", GUIDE)
        self.assertIn("when installing hooks", GUIDE)

    def test_no_install_commit_or_package_install_is_implicit(self) -> None:
        self.assertIn("Do not commit, push, or install packages", GUIDE)
        self.assertIn("before writing", GUIDE)
        self.assertIn("pre-existing", GUIDE)

    def test_install_guide_covers_modular_hooks_companions_and_examples(self) -> None:
        self.assertIn(".claude/hooks/", GUIDE)
        self.assertIn("examples/hooks/", GUIDE)
        self.assertIn("code-reviewer", GUIDE)
        self.assertIn("/qspec", GUIDE)
        self.assertIn("/qcheck", GUIDE)
        self.assertRegex(GUIDE, r"inline.*hook|earlier.*inline|v2\.0")

    def test_symlinked_claude_bridge_fixture_resolves_without_self_import(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            core = root / "AGENTS.md"
            core.write_text("# AGENTS.md\nShared rules.\n")
            bridge = root / "CLAUDE.md"
            bridge.symlink_to("AGENTS.md")
            self.assertTrue(bridge.is_symlink())
            self.assertEqual(bridge.resolve(), core.resolve())
            self.assertNotIn("@AGENTS.md", core.read_text())

    def test_settings_json_upgrade_merge_preserves_custom_hooks_and_permissions(self) -> None:
        kit_settings = json.loads(SETTINGS_PATH.read_text())
        existing_project = {
            "permissions": {"deny": ["Bash(curl *)"]},
            "hooks": {
                "PostToolUse": [
                    {
                        "matcher": "Edit|Write",
                        "hooks": [
                            {"type": "command", "command": "echo legacy-kit-biome; b=node_modules/.bin/biome"},
                            {"type": "command", "command": "echo project-custom-lint"},
                        ],
                    }
                ]
            },
        }
        # Simulate replacing only the kit-owned handler while preserving custom hooks and permissions.
        kit_post = kit_settings["hooks"]["PostToolUse"][0]["hooks"]
        kept_custom = [
            h for h in existing_project["hooks"]["PostToolUse"][0]["hooks"]
            if "legacy-kit-biome" not in h["command"]
        ]
        merged = {
            **existing_project,
            "hooks": {
                **kit_settings["hooks"],
                "PostToolUse": [{"matcher": "Edit|Write", "hooks": [*kit_post, *kept_custom]}],
            },
        }
        parsed = json.loads(json.dumps(merged))
        self.assertEqual(parsed["permissions"], {"deny": ["Bash(curl *)"]})
        post_cmds = [h["command"] for h in parsed["hooks"]["PostToolUse"][0]["hooks"]]
        self.assertIn("echo project-custom-lint", post_cmds)
        self.assertTrue(any("format-biome.sh" in c for c in post_cmds))
        self.assertFalse(any("legacy-kit-biome" in c for c in post_cmds))


if __name__ == "__main__":
    unittest.main()
