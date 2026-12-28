from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path


SCRIPT_PATH = Path(__file__).resolve().parents[1] / "check-game.py"
SPEC = importlib.util.spec_from_file_location("check_game", SCRIPT_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("unable to load check-game.py")
CHECK_GAME = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK_GAME)


class FormalGameStaticChecks(unittest.TestCase):
    def test_valid_game_tree_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "game/scripts/boot").mkdir(parents=True)
            (root / "game/scenes/boot").mkdir(parents=True)
            (root / "game/project.godot").write_text("[application]\n", encoding="utf-8")
            (root / "game/scripts/boot/boot.gd").write_text("extends Control\n", encoding="utf-8")
            (root / "game/scripts/boot/boot.gd.uid").write_text("uid://abc\n", encoding="utf-8")
            (root / "game/scenes/boot/Boot.tscn").write_text(
                '[ext_resource type="Script" path="res://scripts/boot/boot.gd" id="1"]\n',
                encoding="utf-8",
            )
            self.assertEqual([], CHECK_GAME.check_game_project(root))

    def test_rejects_missing_ref_missing_uid_and_legacy_import(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "game/scripts").mkdir(parents=True)
            (root / "game/project.godot").write_text("[application]\n", encoding="utf-8")
            (root / "game/scripts/bad.gd").write_text(
                'const Missing := preload("res://scripts/nope.gd")\n'
                'const Old := preload("../legacy/client-demo/scripts/old.gd")\n',
                encoding="utf-8",
            )
            errors = CHECK_GAME.check_game_project(root)
            self.assertEqual(3, len(errors), errors)
            self.assertTrue(any("missing Godot script uid sidecar" in e for e in errors))
            self.assertTrue(any("must not import legacy/ or client/" in e for e in errors))
            self.assertTrue(any("missing script/resource reference" in e for e in errors))


if __name__ == "__main__":
    unittest.main()
