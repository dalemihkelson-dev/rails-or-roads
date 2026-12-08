"""Regression tests for the browser/Godot parity comparison guard."""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = os.path.join(os.path.dirname(__file__), "compare.py")


class CompareHarnessTests(unittest.TestCase):
    def run_compare(self, browser, godot):
        with tempfile.TemporaryDirectory() as directory:
            paths = []
            for name, payload in (("browser.json", browser), ("godot.json", godot)):
                path = os.path.join(directory, name)
                with open(path, "w", encoding="utf-8") as output:
                    json.dump(payload, output)
                paths.append(path)
            return subprocess.run(
                [sys.executable, SCRIPT, *paths],
                capture_output=True, text=True, check=False
            )

    def test_identical_histories_pass(self):
        history = {"hist": [{"y": 2026, "pop": 1.2}, {"y": 2027, "pop": 1.3}]}
        result = self.run_compare(history, history)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        self.assertIn("years compared: 2", result.stdout)

    def test_truncated_history_fails_instead_of_silently_truncating_zip(self):
        browser = {"hist": [{"y": 2026, "pop": 1.2}, {"y": 2027, "pop": 1.3}]}
        godot = {"hist": [{"y": 2026, "pop": 1.2}]}
        result = self.run_compare(browser, godot)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("history length mismatch", result.stderr)

    def test_misaligned_years_fail(self):
        browser = {"hist": [{"y": 2026, "pop": 1.2}]}
        godot = {"hist": [{"y": 2027, "pop": 1.2}]}
        result = self.run_compare(browser, godot)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("year mismatch", result.stderr)

    def test_empty_history_fails_with_actionable_error(self):
        result = self.run_compare({"hist": []}, {"hist": []})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("non-empty 'hist' array", result.stderr)


class FreightReliabilityTests(unittest.TestCase):
    def test_zero_investment_is_baseline(self):
        root = Path(__file__).resolve().parents[1]
        source = (root / "game" / "sim" / "freight_model.gd").read_text(encoding="utf-8")
        self.assertIn("rail_target(base_target", source)
        self.assertIn("if invest <= 0.0", source)
        self.assertIn("return base_port", source)

    def test_freight_lever_and_kpi_are_player_visible(self):
        root = Path(__file__).resolve().parents[1]
        panes = (root / "game" / "app" / "panes.gd").read_text(encoding="utf-8")
        advisors = (root / "game" / "ui" / "advisors.gd").read_text(encoding="utf-8")
        self.assertIn('"freight"', panes)
        self.assertIn("Rail freight reliability investment", panes)
        self.assertIn("Freight reliability", panes)
        self.assertIn("Freight rail reliability", advisors)

    def test_cargo_model_and_report_conservation_contract(self):
        root = Path(__file__).resolve().parents[1]
        model = (root / "game" / "sim" / "freight_model.gd").read_text(encoding="utf-8")
        smoke = (root / "game" / "tools" / "smoke.gd").read_text(encoding="utf-8")
        dialogs = (root / "game" / "app" / "dialogs.gd").read_text(encoding="utf-8")
        city3d = (root / "game" / "map" / "city3d.gd").read_text(encoding="utf-8")
        self.assertIn("source_inventory", model)
        self.assertIn("destination_inventory", model)
        self.assertIn("annual_cost", model)
        self.assertIn("congestion", model)
        self.assertIn("cargo conservation violated", smoke)
        self.assertIn('"pct1"', dialogs)
        self.assertIn("LOADING", city3d)
        self.assertIn("IN TRANSIT", city3d)
        self.assertIn("UNLOADING", city3d)


class CompileScopeTests(unittest.TestCase):
    def test_rng_helpers_are_local_to_nested_scope(self):
        root = Path(__file__).resolve().parents[1]
        source = (root / "game" / "sim" / "js.gd").read_text(encoding="utf-8")
        rng = source[source.index("class Rng:"):source.index("## JavaScript truthiness")]
        self.assertIn("static func u32", rng)
        self.assertIn("static func i32", rng)
        self.assertIn("static func imul", rng)
        self.assertNotIn("JS.i32", rng)
        self.assertNotIn("JS.imul", rng)

    def test_smoke_preloads_region_instead_of_relying_on_global_scope(self):
        root = Path(__file__).resolve().parents[1]
        source = (root / "game" / "tools" / "smoke.gd").read_text(encoding="utf-8")
        self.assertIn('const Region = preload("res://ui/region.gd")', source)


if __name__ == "__main__":
    unittest.main()
