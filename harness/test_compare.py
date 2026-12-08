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


class WelcomeControlsTests(unittest.TestCase):
    def test_welcome_hint_matches_all_eight_metric_keys(self):
        root = Path(__file__).resolve().parents[1]
        main_source = (root / "game" / "main.gd").read_text(encoding="utf-8")
        dialogs_source = (root / "game" / "app" / "dialogs.gd").read_text(encoding="utf-8")

        metrics_line = next(
            line for line in main_source.splitlines()
            if "const METRICS :=" in line
        )
        metric_count = metrics_line.count('["')
        self.assertEqual(metric_count, 8)
        self.assertIn("keys 1–8 change what the map shows", dialogs_source)


if __name__ == "__main__":
    unittest.main()
