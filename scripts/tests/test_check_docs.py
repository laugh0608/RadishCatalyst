from __future__ import annotations

import importlib.util
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import patch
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


class DocumentationStandardsChecks(unittest.TestCase):
    def test_requires_docs_standards_file(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            (root / "docs").mkdir()
            errors: list[str] = []
            warnings: list[str] = []

            CHECK_DOCS.check_docs_tree(root, errors, warnings)

            self.assertIn("missing required documentation standard: docs/STANDARDS.md", errors)

    def test_requires_metadata_on_changed_topics_and_freezes_migrated_documents(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            docs = root / "docs"
            old = docs / "archive/pre-formal"
            old.mkdir(parents=True)
            (docs / "STANDARDS.md").write_text("# Standards\n", encoding="utf-8")
            (docs / "README.md").write_text("# Index\n", encoding="utf-8")
            (docs / "new.md").write_text("# New\n", encoding="utf-8")
            (old / "legacy.md").write_text("---\nmaintenance: living\n---\n", encoding="utf-8")
            errors = []
            CHECK_DOCS.check_docs_tree(root, errors, [], {"docs/new.md", "docs/README.md"})
            self.assertEqual(2, len(errors), errors)
            self.assertTrue(any("docs/new.md: missing frontmatter" in e for e in errors))
            self.assertTrue(any("archived document must be frozen" in e for e in errors))

    def test_promotion_checks_only_post_standard_edits_including_local_work(self) -> None:
        def git(args, **kwargs):
            command = args[1]
            if command == "merge-base":
                return SimpleNamespace(stdout="previous\n")
            if command == "ls-tree":
                return SimpleNamespace(stdout="")
            if command == "log":
                self.assertIn("previous..HEAD", args)
                return SimpleNamespace(stdout="standards-added\n")
            if command == "ls-files":
                return SimpleNamespace(stdout="docs/untracked.md\0")
            self.assertIn("standards-added", args)
            if "--diff-filter=A" in args:
                return SimpleNamespace(stdout="docs/devlogs/new.md\0")
            return SimpleNamespace(stdout="docs/a.md\0docs/archive/old.md\0docs/devlogs/old.md\0")

        with patch.object(CHECK_DOCS.subprocess, "run", side_effect=git):
            changed = CHECK_DOCS.changed_documents(Path.cwd(), "upstream")
        self.assertEqual({"docs/untracked.md", "docs/devlogs/new.md", "docs/a.md"}, changed)

    def test_validates_docs_frontmatter_controlled_values(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            docs = root / "docs"
            docs.mkdir()
            (docs / "STANDARDS.md").write_text("---\nmaintenance: normative\n---\n\n# Standards\n", encoding="utf-8")
            (docs / "legacy.md").write_text("# Legacy\n\n---\n\nNo frontmatter.\n", encoding="utf-8")
            (docs / "valid.md").write_text(
                "---\nmaintenance: living\nstatus: partial\nstatusNote: waiting on playtest\nauthority: reference\n---\n\n# Valid\n",
                encoding="utf-8",
            )
            errors: list[str] = []
            warnings: list[str] = []

            CHECK_DOCS.check_docs_tree(root, errors, warnings)

            self.assertEqual([], errors)
            self.assertEqual([], warnings)

            invalid_cases = (
                ("---\nmaintenance: living\n", "unclosed frontmatter"),
                ("---\nstatus: done\n---\n", "missing frontmatter maintenance"),
                ("---\nmaintenance: frozen\nmaintenance: living\n---\n", "duplicate frontmatter key"),
                ("---\nmaintenance: draft\n---\n\n# Bad\n", "invalid frontmatter maintenance"),
                ("---\nstatus: pending\n---\n\n# Bad\n", "invalid frontmatter status"),
                ("---\nstatus: partial\n---\n\n# Bad\n", "requires a non-empty statusNote"),
                ("---\nstatus: blocked\nstatusNote: \"\"\n---\n\n# Bad\n", "requires a non-empty statusNote"),
                ("---\nstatusNote: orphan note\n---\n\n# Bad\n", "statusNote requires status"),
                ("---\nstatus: open\nstatusNote: \"\"\n---\n\n# Bad\n", "statusNote must not be empty"),
                ("---\nauthority: official\n---\n\n# Bad\n", "invalid frontmatter authority"),
            )
            for content, expected in invalid_cases:
                with self.subTest(expected=expected, content=content):
                    (docs / "bad.md").write_text(content, encoding="utf-8")
                    errors, warnings = [], []
                    CHECK_DOCS.check_docs_tree(root, errors, warnings)
                    self.assertTrue(any(expected in error for error in errors), errors)


if __name__ == "__main__":
    unittest.main()
