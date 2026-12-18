from __future__ import annotations

import json
import re
import sys
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

import audit_mirror  # noqa: E402


class CsvMirrorTests(unittest.TestCase):
    def test_placeholder_extraction(self) -> None:
        self.assertEqual(
            audit_mirror.extract_placeholders("Coins: {count} for {name} (%d)"),
            ["%d", "{count}", "{name}"],
        )

    def test_time_parsing(self) -> None:
        self.assertEqual(audit_mirror.parse_time("3.5"), 3.5)
        self.assertEqual(audit_mirror.parse_time("01:02.5"), 62.5)
        self.assertEqual(audit_mirror.parse_time(""), -1.0)

    def test_sample_files_produce_expected_findings(self) -> None:
        report = audit_mirror.build_report([
            ROOT / "samples" / "translations.csv",
            ROOT / "samples" / "subtitles.csv",
        ])
        titles = [item["title"] for item in report["findings"]]
        self.assertIn("Placeholder mismatch", titles)
        self.assertIn("Missing translation", titles)
        self.assertIn("Subtitle reading speed is very high", titles)
        self.assertIn("Subtitle line is long", titles)
        self.assertIn("Subtitle speaker is empty", titles)
        self.assertEqual(report["stats"]["translation_rows"], 5)
        self.assertEqual(report["stats"]["subtitle_rows"], 5)
        self.assertLess(report["score"], 100)

    def test_clean_templates_pass(self) -> None:
        report = audit_mirror.build_report([
            ROOT / "pro" / "templates" / "translations-clean.csv",
            ROOT / "pro" / "templates" / "subtitles-clean.csv",
        ])
        self.assertEqual(report["score"], 100)
        self.assertEqual(report["counts"]["error"], 0)
        self.assertEqual(report["counts"]["warning"], 0)
        self.assertEqual(report["counts"]["pass"], 2)

    def test_duplicate_and_overlap_rules(self) -> None:
        translation = ROOT / "tests" / "fixtures-translations.csv"
        subtitles = ROOT / "tests" / "fixtures-subtitles.csv"
        translation.write_text(
            "key,en,es\nmenu.play,Play,Jugar\nmenu.play,Play again,Jugar otra vez\n",
            encoding="utf-8",
        )
        subtitles.write_text(
            "start,end,speaker,text\n0,3,Mira,First line.\n2,5,Mira,Second line.\n",
            encoding="utf-8",
        )
        try:
            report = audit_mirror.build_report([translation, subtitles])
        finally:
            translation.unlink(missing_ok=True)
            subtitles.unlink(missing_ok=True)
        titles = [item["title"] for item in report["findings"]]
        self.assertIn("Duplicate translation key", titles)
        self.assertIn("Subtitle overlaps the previous line", titles)

    def test_markdown_and_json_reports(self) -> None:
        report = audit_mirror.build_report([ROOT / "samples" / "translations.csv"])
        markdown = audit_mirror.build_markdown(report)
        self.assertIn("# ExportDoctor CSV Report", markdown)
        self.assertIn("Placeholder mismatch", markdown)
        parsed = json.loads(json.dumps(report))
        self.assertEqual(parsed["tool"], "DanielVerse ExportDoctor CSV Mirror")


class ProjectStructureTests(unittest.TestCase):
    def test_required_files_exist(self) -> None:
        required = [
            "project.godot",
            "export_presets.cfg",
            "README.md",
            "CHANGELOG.md",
            "LICENSE",
            "ASSET-LIBRARY-LISTING.md",
            "ITCH-PRO-LISTING.md",
            "addons/export_doctor/plugin.cfg",
            "addons/export_doctor/export_doctor_plugin.gd",
            "addons/export_doctor/export_doctor_dock.gd",
            "addons/export_doctor/audit_engine.gd",
            "addons/export_doctor/accessible_subtitle_panel.gd",
            "addons/export_doctor/accessible_subtitle_panel.tscn",
            "demo/main.gd",
            "demo/main.tscn",
            "samples/translations.csv",
            "samples/subtitles.csv",
            "pro/README-PRO.md",
            "tools/audit_mirror.py",
        ]
        for relative in required:
            self.assertTrue((ROOT / relative).is_file(), relative)

    def test_plugin_metadata_and_gdscript_contract(self) -> None:
        plugin_cfg = (ROOT / "addons/export_doctor/plugin.cfg").read_text(encoding="utf-8")
        self.assertIn('name="DanielVerse ExportDoctor"', plugin_cfg)
        self.assertIn('version="1.0.0"', plugin_cfg)
        self.assertIn('script="export_doctor_plugin.gd"', plugin_cfg)

        plugin = (ROOT / "addons/export_doctor/export_doctor_plugin.gd").read_text(encoding="utf-8")
        self.assertIn("@tool", plugin)
        self.assertIn("extends EditorPlugin", plugin)
        self.assertIn("add_control_to_dock", plugin)
        self.assertIn("remove_control_from_docks", plugin)
        self.assertIn("AccessibleSubtitlePanel", plugin)

        engine = (ROOT / "addons/export_doctor/audit_engine.gd").read_text(encoding="utf-8")
        for token in [
            "application/run/main_scene",
            "export_presets.cfg",
            "InputMap.get_actions",
            "Placeholder mismatch",
            "Subtitle reading speed",
            "TODO/FIXME marker remains",
            "Debug print remains",
            "build_markdown",
            "build_json",
        ]:
            self.assertIn(token, engine)

    def test_project_settings_enable_demo_and_plugin(self) -> None:
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn('run/main_scene="res://demo/main.tscn"', project)
        self.assertIn('config/version="1.0.0"', project)
        self.assertIn('window/stretch/mode="canvas_items"', project)
        self.assertIn("res://addons/export_doctor/plugin.cfg", project)
        self.assertIn("move_left=", project)
        self.assertIn("InputEventJoypadButton", project)

    def test_subtitle_presets_are_valid_json(self) -> None:
        data = json.loads((ROOT / "pro/templates/subtitle-style-presets.json").read_text(encoding="utf-8"))
        self.assertEqual(len(data["presets"]), 3)
        self.assertEqual(data["presets"][0]["name"], "Comfortable")

    def test_buyer_facing_text_has_no_cjk_or_secret_patterns(self) -> None:
        cjk = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\u3040-\u30ff\uac00-\ud7af]")
        secret = re.compile(r"(?i)(api[_-]?key|access[_-]?token|client[_-]?secret|password\s*=|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY)")
        placeholder = re.compile(r"(?i)\b(TODO:?\s*(insert|replace|fill)|YOUR_[A-Z_]+|example\.com|localhost)\b")
        checked = 0
        for path in ROOT.rglob("*"):
            if not path.is_file() or path.suffix.lower() not in {".md", ".gd", ".cfg", ".csv", ".json", ".tscn", ".svg", ".py", ".godot"}:
                continue
            if "tests" in path.parts:
                continue
            text = path.read_text(encoding="utf-8", errors="strict")
            checked += 1
            self.assertIsNone(cjk.search(text), f"CJK found in {path}")
            self.assertIsNone(secret.search(text), f"Secret pattern found in {path}")
            self.assertIsNone(placeholder.search(text), f"Placeholder found in {path}")
        self.assertGreater(checked, 20)


class PackageTests(unittest.TestCase):
    def test_free_zip_contains_only_addon(self) -> None:
        path = ROOT / "UPLOAD-TO-GODOT-ASSET-LIBRARY-exportdoctor-1.0.0.zip"
        self.assertTrue(path.is_file(), "Run tools/build_packages.py before package tests")
        with zipfile.ZipFile(path) as archive:
            names = archive.namelist()
        self.assertIn("addons/export_doctor/plugin.cfg", names)
        self.assertIn("addons/export_doctor/audit_engine.gd", names)
        self.assertIn("addons/export_doctor/LICENSE", names)
        self.assertIn("addons/export_doctor/README.md", names)
        self.assertTrue(all(name.startswith("addons/export_doctor/") for name in names))

    def test_pro_zip_contains_addon_demo_and_extras(self) -> None:
        path = ROOT / "UPLOAD-TO-ITCH-exportdoctor-pro-1.0.0.zip"
        self.assertTrue(path.is_file(), "Run tools/build_packages.py before package tests")
        with zipfile.ZipFile(path) as archive:
            names = set(archive.namelist())
        for expected in [
            "addons/export_doctor/plugin.cfg",
            "demo/main.tscn",
            "samples/translations.csv",
            "samples/subtitles.csv",
            "pro/README-PRO.md",
            "pro/templates/translations-clean.csv",
            "pro/checklists/release-checklist.md",
            "tools/audit_mirror.py",
            "project.godot",
            "export_presets.cfg",
            "LICENSE",
        ]:
            self.assertIn(expected, names)


if __name__ == "__main__":
    unittest.main()
