from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path


SCRIPT_PATH = Path(__file__).resolve().parents[1] / "check-docs.py"
SPEC = importlib.util.spec_from_file_location("check_docs", SCRIPT_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("unable to load check-docs.py")
CHECK_DOCS = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK_DOCS)


class AgentEntryChecks(unittest.TestCase):
    GUIDE = b"# Project guide\n\nProject intro.\n\n## Rules\n"
    POINTER = b"# Claude Code Entry\n\nSee @AGENTS.md\n"

    def test_accepts_valid_agents_and_claude_pointer(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            (root / "AGENTS.md").write_bytes(self.GUIDE)
            (root / "CLAUDE.md").write_bytes(self.POINTER)
            errors: list[str] = []
            warnings: list[str] = []

            CHECK_DOCS.check_agent_entries(root, errors, warnings)

            self.assertEqual([], errors)
            self.assertEqual([], warnings)

    def test_rejects_claude_pointer_drift(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            (root / "AGENTS.md").write_bytes(self.GUIDE)
            for invalid in (
                self.GUIDE,
                b"# Claude Entry\n\nSee @AGENTS.md\n",
                b"# Claude Code Entry\n\nSee @OTHER.md\n",
                b"# Claude Code Entry\r\n\r\nSee @AGENTS.md\r\n",
                b"# Claude Code Entry\n\nSee @AGENTS.md\n\nextra\n",
            ):
                with self.subTest(invalid=invalid):
                    (root / "CLAUDE.md").write_bytes(invalid)
                    errors: list[str] = []
                    warnings: list[str] = []

                    CHECK_DOCS.check_agent_entries(root, errors, warnings)

                    self.assertEqual(["CLAUDE.md must match the @AGENTS.md pointer template"], errors)

    def test_enforces_agents_line_and_byte_limits(self) -> None:
        self.assertEqual(180, CHECK_DOCS.AGENT_ENTRY_SOFT_LIMIT)
        self.assertEqual(300, CHECK_DOCS.AGENT_ENTRY_HARD_LIMIT)
        self.assertEqual(20480, CHECK_DOCS.AGENT_ENTRY_MAX_BYTES)
        header = b"# Project guide\n\nProject intro.\n\n"
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            (root / "CLAUDE.md").write_bytes(self.POINTER)

            (root / "AGENTS.md").write_bytes(header + b"line\n" * (CHECK_DOCS.AGENT_ENTRY_HARD_LIMIT - 4))
            errors: list[str] = []
            warnings: list[str] = []
            CHECK_DOCS.check_agent_entries(root, errors, warnings)
            self.assertEqual([], errors)
            self.assertTrue(any("over 180 line soft limit" in w for w in warnings), warnings)

            (root / "AGENTS.md").write_bytes(header + b"line\n" * (CHECK_DOCS.AGENT_ENTRY_HARD_LIMIT - 3))
            errors, warnings = [], []
            CHECK_DOCS.check_agent_entries(root, errors, warnings)
            self.assertTrue(any("over 300 line hard limit" in e for e in errors), errors)
            self.assertEqual([], warnings)

            (root / "AGENTS.md").write_bytes(header + b"a" * (CHECK_DOCS.AGENT_ENTRY_MAX_BYTES - len(header) - 1) + b"\n")
            errors, warnings = [], []
            CHECK_DOCS.check_agent_entries(root, errors, warnings)
            self.assertEqual([], errors)
            self.assertEqual([], warnings)

            (root / "AGENTS.md").write_bytes(header + b"a" * CHECK_DOCS.AGENT_ENTRY_MAX_BYTES + b"\n")
            errors, warnings = [], []
            CHECK_DOCS.check_agent_entries(root, errors, warnings)
            self.assertTrue(any("over 20480 byte hard limit" in e for e in errors), errors)


if __name__ == "__main__":
    unittest.main()
