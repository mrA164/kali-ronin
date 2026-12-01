#!/usr/bin/env python3
"""Generate the kali-ronin palette from a wallpaper.

matugen (GPL-2.0) is called as an external program. Its code is not vendored.
Output is a JSON file with the roles the shell uses, plus a contrast report.

Usage:
    palette.py <wallpaper> [--out palette.json] [--mode dark|light]
                           [--theme theme/theme.toml]
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path


def luminance(hex_color: str) -> float:
    """WCAG relative luminance of a #RRGGBB color."""
    h = hex_color.lstrip("#")
    if len(h) != 6:
        raise ValueError(f"not a #RRGGBB color: {hex_color!r}")
    channels = []
    for i in (0, 2, 4):
        c = int(h[i : i + 2], 16) / 255.0
        channels.append(c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4)
    r, g, b = channels
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast_ratio(a: str, b: str) -> float:
    """WCAG contrast ratio between two colors, always >= 1."""
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def run_matugen(wallpaper: Path, mode: str, matugen_type: str, fallback: str,
                prefer: str = "saturation") -> dict:
    """Call matugen in dry-run mode and return its parsed JSON."""
    exe = shutil.which("matugen")
    if exe is None:
        raise RuntimeError("matugen not found in PATH (install: cargo install matugen --locked)")
    cmd = [
        exe, "image", str(wallpaper),
        "--dry-run", "--json", "hex", "-q",
        "-m", mode, "-t", matugen_type,
        "--prefer", prefer,
        "--fallback-color", fallback,
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"matugen failed: {proc.stderr.strip() or proc.stdout.strip()}")
    return json.loads(proc.stdout)


def extract_roles(raw: dict, mode: str) -> dict[str, str]:
    """Map matugen color roles to #RRGGBB for the chosen mode."""
    roles: dict[str, str] = {}
    for name, value in raw["colors"].items():
        entry = value.get(mode) or value.get("default")
        if entry and "color" in entry:
            roles[name] = entry["color"].lower()
    return roles


def check_contrast(roles: dict[str, str], pairs: list[list[str]], minimum: float) -> list[dict]:
    """Return one result per required pair. Missing roles count as failures."""
    results = []
    for text_role, bg_role in pairs:
        text = roles.get(text_role)
        bg = roles.get(bg_role)
        if text is None or bg is None:
            results.append({"text": text_role, "background": bg_role, "ratio": None, "ok": False,
                            "reason": "role missing"})
            continue
        ratio = contrast_ratio(text, bg)
        results.append({"text": text_role, "background": bg_role,
                        "text_color": text, "background_color": bg,
                        "ratio": round(ratio, 2), "ok": ratio >= minimum})
    return results


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("wallpaper", type=Path)
    parser.add_argument("--out", type=Path, default=None, help="write palette JSON here")
    parser.add_argument("--mode", choices=["dark", "light"], default=None)
    parser.add_argument("--theme", type=Path, default=Path(__file__).resolve().parent.parent / "theme" / "theme.toml")
    args = parser.parse_args(argv)

    theme = tomllib.loads(args.theme.read_text(encoding="utf-8"))
    mode = args.mode or theme["meta"]["mode"]
    raw = run_matugen(args.wallpaper, mode, theme["meta"]["matugen_type"], theme["meta"]["fallback_color"],
                      theme["meta"].get("prefer", "saturation"))
    roles = extract_roles(raw, mode)
    contrast = check_contrast(roles, theme["contrast"]["pairs"], theme["contrast"]["min_ratio"])
    failed = [c for c in contrast if not c["ok"]]

    result = {
        "mode": mode,
        "source": str(args.wallpaper),
        "roles": roles,
        "contrast": contrast,
        "ok": not failed,
    }
    text = json.dumps(result, indent=2, ensure_ascii=False)
    if args.out:
        args.out.write_text(text + "\n", encoding="utf-8")
    else:
        print(text)
    if failed:
        print(f"contrast check failed for {len(failed)} pair(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
