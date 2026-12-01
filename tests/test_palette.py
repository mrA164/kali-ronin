"""Tests for scripts/palette.py.

Run: python3 -m unittest discover -s tests -v
Requires matugen in PATH for the integration tests (skipped otherwise).
"""

from __future__ import annotations

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import palette  # noqa: E402

FIXTURES = ROOT / "tests" / "fixtures"
THEME = ROOT / "theme" / "theme.toml"


class ContrastMath(unittest.TestCase):
    """Reference values from the WCAG 2.x definition."""

    def test_black_on_white_is_21(self):
        self.assertAlmostEqual(palette.contrast_ratio("#000000", "#ffffff"), 21.0, places=2)

    def test_same_color_is_1(self):
        self.assertAlmostEqual(palette.contrast_ratio("#777777", "#777777"), 1.0, places=6)

    def test_order_does_not_matter(self):
        a = palette.contrast_ratio("#101418", "#e1e2e8")
        b = palette.contrast_ratio("#e1e2e8", "#101418")
        self.assertAlmostEqual(a, b, places=9)

    def test_known_mid_grey_pair(self):
        # #767676 on white is the classic 4.54:1 AA boundary.
        self.assertAlmostEqual(palette.contrast_ratio("#767676", "#ffffff"), 4.54, places=2)

    def test_luminance_rejects_bad_input(self):
        with self.assertRaises(ValueError):
            palette.luminance("#fff")


class RoleExtraction(unittest.TestCase):
    def test_picks_requested_mode(self):
        raw = {"colors": {"primary": {"dark": {"color": "#A0CAFD"}, "light": {"color": "#35618E"}}}}
        self.assertEqual(palette.extract_roles(raw, "dark"), {"primary": "#a0cafd"})
        self.assertEqual(palette.extract_roles(raw, "light"), {"primary": "#35618e"})

    def test_falls_back_to_default(self):
        raw = {"colors": {"x": {"default": {"color": "#112233"}}}}
        self.assertEqual(palette.extract_roles(raw, "dark"), {"x": "#112233"})


class ContrastCheck(unittest.TestCase):
    def test_pass_and_fail(self):
        roles = {"text": "#ffffff", "bg": "#000000", "dim": "#707070"}
        results = palette.check_contrast(roles, [["text", "bg"], ["dim", "bg"]], 4.5)
        self.assertTrue(results[0]["ok"])
        self.assertFalse(results[1]["ok"])  # #707070 on black is about 4.24

    def test_missing_role_is_a_failure(self):
        results = palette.check_contrast({"text": "#ffffff"}, [["text", "bg"]], 4.5)
        self.assertFalse(results[0]["ok"])
        self.assertEqual(results[0]["reason"], "role missing")


@unittest.skipUnless(shutil.which("matugen"), "matugen not installed")
class MatugenIntegration(unittest.TestCase):
    def setUp(self):
        self.theme = palette_theme()

    def test_same_input_same_output(self):
        wall = FIXTURES / "wall-blue.png"
        a = palette.run_matugen(wall, "dark", "scheme-tonal-spot", "#3a3a4a")
        b = palette.run_matugen(wall, "dark", "scheme-tonal-spot", "#3a3a4a")
        self.assertEqual(json.dumps(a, sort_keys=True), json.dumps(b, sort_keys=True))

    def test_generated_palette_meets_contrast_for_fixtures(self):
        for name in ("wall-blue.png", "wall-warm.png"):
            with self.subTest(wallpaper=name):
                raw = palette.run_matugen(FIXTURES / name, "dark", self.theme["meta"]["matugen_type"],
                                          self.theme["meta"]["fallback_color"])
                roles = palette.extract_roles(raw, "dark")
                results = palette.check_contrast(roles, self.theme["contrast"]["pairs"],
                                                 self.theme["contrast"]["min_ratio"])
                failed = [r for r in results if not r["ok"]]
                self.assertEqual(failed, [], f"contrast failures for {name}: {failed}")

    def test_cli_writes_json(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "palette.json"
            code = palette.main([str(FIXTURES / "wall-blue.png"), "--out", str(out)])
            self.assertEqual(code, 0)
            data = json.loads(out.read_text(encoding="utf-8"))
            self.assertTrue(data["ok"])
            self.assertIn("background", data["roles"])


def palette_theme() -> dict:
    import tomllib
    return tomllib.loads(THEME.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
