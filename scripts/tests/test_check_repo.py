from __future__ import annotations

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path


SCRIPT_PATH = Path(__file__).resolve().parents[1] / "check-repo.py"
SPEC = importlib.util.spec_from_file_location("check_repo", SCRIPT_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("unable to load check-repo.py")
CHECK_REPO = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK_REPO)


class GovernanceContractChecks(unittest.TestCase):
    def test_commit_subject_contract(self) -> None:
        self.assertTrue(CHECK_REPO.is_allowed_commit_subject("docs(repo): add policy"))
        self.assertTrue(CHECK_REPO.is_allowed_commit_subject("Merge pull request #12 from topic"))
        self.assertFalse(CHECK_REPO.is_allowed_commit_subject("update policy"))

    def test_required_file_contract_reports_missing_file(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            errors: list[str] = []

            CHECK_REPO.check_required_files(Path(temp_dir), errors)

            self.assertIn("missing required file: SECURITY.md", errors)
            self.assertIn("missing required file: docs/STANDARDS.md", errors)

    def test_source_document_paths_must_survive_archive_moves(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            tool = root / "tools/check.py"
            tool.parent.mkdir()
            tool.write_text('source = "docs/features/old.md"\n', encoding="utf-8")
            contract = root / "docs/features/old.md"
            contract.parent.mkdir(parents=True)
            contract.touch()
            errors = []
            CHECK_REPO.check_source_doc_paths(root, [tool, contract], errors)
            self.assertEqual([], errors)
            CHECK_REPO.check_source_doc_paths(root, [tool], errors)
            self.assertEqual(["tools/check.py:1: missing documentation input: docs/features/old.md"], errors)

    def test_agent_contract_checks_agents_and_claude_pointer(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            (root / "AGENTS.md").write_text(
                "# Guide\n\n"
                "./scripts/check-repo.sh\n"
                "pwsh ./scripts/check-repo.ps1\n"
                "docs/process/agent-collaboration.md\n"
                "docs/process/image-generation-and-review-workflow.md\n",
                encoding="utf-8",
            )
            (root / "CLAUDE.md").write_bytes(CHECK_REPO.CLAUDE_POINTER)
            errors: list[str] = []

            CHECK_REPO.check_agent_contract(root, errors)
            self.assertEqual([], errors)

            (root / "CLAUDE.md").write_text("Different\n", encoding="utf-8")
            CHECK_REPO.check_agent_contract(root, errors)
            self.assertEqual(["CLAUDE.md must match the @AGENTS.md pointer template"], errors)

    def test_ruleset_accepts_candidate_quality_as_only_required_context(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            path = root / ".github" / "rulesets" / "master-protection.json"
            path.parent.mkdir(parents=True)
            path.write_text(
                json.dumps(self._ruleset_with_context("Candidate Quality")),
                encoding="utf-8",
            )
            errors: list[str] = []

            CHECK_REPO.check_ruleset_contract(root, errors)

            self.assertEqual([], errors)

    def test_ruleset_rejects_repo_hygiene_as_required_context(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            path = root / ".github" / "rulesets" / "master-protection.json"
            path.parent.mkdir(parents=True)
            path.write_text(
                json.dumps(self._ruleset_with_context("Repo Hygiene")),
                encoding="utf-8",
            )
            errors: list[str] = []

            CHECK_REPO.check_ruleset_contract(root, errors)

            self.assertIn(
                "master ruleset must require only Candidate Quality",
                errors,
            )

    @staticmethod
    def _ruleset_with_context(context: str) -> dict[str, object]:
        return {
            "target": "branch",
            "enforcement": "active",
            "conditions": {
                "ref_name": {
                    "include": ["refs/heads/master", "refs/heads/main"],
                }
            },
            "rules": [
                {"type": "deletion"},
                {"type": "non_fast_forward"},
                {
                    "type": "pull_request",
                    "parameters": {
                        "allowed_merge_methods": ["merge", "rebase"],
                        "required_review_thread_resolution": True,
                    },
                },
                {
                    "type": "required_status_checks",
                    "parameters": {
                        "required_status_checks": [{"context": context}],
                        "strict_required_status_checks_policy": True,
                    },
                },
            ],
        }


if __name__ == "__main__":
    unittest.main()
