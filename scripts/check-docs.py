#!/usr/bin/env python3
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path


AGENT_ENTRY_FILES = ("AGENTS.md", "CLAUDE.md")
CLAUDE_POINTER = b"# Claude Code Entry\n\nSee @AGENTS.md\n"
AGENT_ENTRY_SOFT_LIMIT = 180
AGENT_ENTRY_HARD_LIMIT = 300
AGENT_ENTRY_MAX_BYTES = 20480
DOCS_STANDARDS_FILE = "docs/STANDARDS.md"
VALID_FRONTMATTER_MAINTENANCE = {"frozen", "living", "normative"}
VALID_FRONTMATTER_STATUS = {"open", "partial", "done", "blocked", "closed"}
FRONTMATTER_STATUS_REQUIRING_NOTE = {"partial", "blocked"}
VALID_FRONTMATTER_PROJECT_LIFECYCLE = {"active", "maintenance", "paused", "frozen"}
FRONTMATTER_LIFECYCLE_REQUIRING_NOTE = {"paused", "frozen"}


def doc_kind(relative_path: str) -> str:
    if (
        relative_path == "docs/README.md"
        or relative_path == "docs/planning/current.md"
        or relative_path == "docs/planning/daily-start.md"
        or (relative_path.startswith("docs/") and relative_path.endswith("/README.md"))
    ):
        return "entry"
    if relative_path.startswith("docs/archive/"):
        return "archive"
    if relative_path.startswith("docs/devlogs/"):
        return "devlog"
    if relative_path.startswith("docs/reference/"):
        return "reference"
    return "active"


def line_count(content: str) -> int:
    if not content:
        return 0
    count = len(content.split("\n"))
    if content.endswith("\n"):
        count -= 1
    return count


def check_agent_entries(repo_root: Path, errors: list[str], warnings: list[str]) -> None:
    agents_path = repo_root / "AGENTS.md"
    if not agents_path.is_file():
        errors.append("missing Agent root entry: AGENTS.md")
    else:
        raw = agents_path.read_bytes()
        content = raw.decode("utf-8")
        lines = line_count(content)
        if lines > AGENT_ENTRY_HARD_LIMIT:
            errors.append(
                f"AGENTS.md: Agent root entry has {lines} lines, "
                f"over {AGENT_ENTRY_HARD_LIMIT} line hard limit"
            )
        elif lines > AGENT_ENTRY_SOFT_LIMIT:
            warnings.append(
                f"AGENTS.md: Agent root entry has {lines} lines, "
                f"over {AGENT_ENTRY_SOFT_LIMIT} line soft limit; "
                "move task-specific detail into docs"
            )
        size_bytes = len(raw)
        if size_bytes > AGENT_ENTRY_MAX_BYTES:
            errors.append(
                f"AGENTS.md: Agent root entry is {size_bytes} bytes, "
                f"over {AGENT_ENTRY_MAX_BYTES} byte hard limit"
            )
        if len(content.split("\n", 3)) < 4:
            errors.append(
                "AGENTS.md: Agent root entry must have a title, blank line, "
                "intro line, and shared body"
            )

    claude_path = repo_root / "CLAUDE.md"
    if not claude_path.is_file():
        errors.append("missing Agent root entry: CLAUDE.md")
    elif claude_path.read_bytes() != CLAUDE_POINTER:
        errors.append("CLAUDE.md must match the @AGENTS.md pointer template")


def parse_frontmatter(content: str) -> dict[str, str] | None:
    normalized = content.replace("\r\n", "\n")
    if not normalized.startswith("---\n"):
        return None
    lines = normalized.split("\n")
    end_index = None
    for index in range(1, len(lines)):
        if lines[index] == "---":
            end_index = index
            break
    if end_index is None:
        return None
    fields: dict[str, str] = {}
    for raw_line in lines[1:end_index]:
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        if ":" not in raw_line or raw_line[0].isspace():
            continue
        key, value = raw_line.split(":", 1)
        key = key.strip()
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
            value = value[1:-1].strip()
        if key in fields:
            raise ValueError(f"duplicate frontmatter key: {key}")
        fields[key] = value
    return fields


def check_frontmatter(relative_path: str, content: str, errors: list[str]) -> None:
    try:
        fields = parse_frontmatter(content)
    except ValueError as exc:
        errors.append(f"{relative_path}: {exc}")
        return
    if fields is None:
        if content.startswith("---\n"):
            errors.append(f"{relative_path}: unclosed frontmatter")
        return
    if "maintenance" not in fields:
        errors.append(f"{relative_path}: missing frontmatter maintenance")
    if relative_path.startswith("docs/archive/pre-formal/") and fields.get("maintenance") != "frozen":
        errors.append(f"{relative_path}: archived document must be frozen")
    if "maintenance" in fields and fields["maintenance"] not in VALID_FRONTMATTER_MAINTENANCE:
        errors.append(
            f"{relative_path}: invalid frontmatter maintenance {fields['maintenance']!r}; "
            f"expected one of {', '.join(sorted(VALID_FRONTMATTER_MAINTENANCE))}"
        )
    if "status" in fields and fields["status"] not in VALID_FRONTMATTER_STATUS:
        errors.append(
            f"{relative_path}: invalid frontmatter status {fields['status']!r}; "
            f"expected one of {', '.join(sorted(VALID_FRONTMATTER_STATUS))}"
        )
    if fields.get("status") in FRONTMATTER_STATUS_REQUIRING_NOTE and not fields.get("statusNote"):
        errors.append(
            f"{relative_path}: frontmatter status {fields['status']!r} requires a non-empty statusNote"
        )
    if "statusNote" in fields:
        if "status" not in fields:
            errors.append(f"{relative_path}: frontmatter statusNote requires status")
        if not fields["statusNote"]:
            errors.append(f"{relative_path}: frontmatter statusNote must not be empty")
    if "authority" in fields and fields["authority"] != "reference":
        errors.append(
            f"{relative_path}: invalid frontmatter authority {fields['authority']!r}; "
            "expected 'reference'"
        )
    if (
        "projectLifecycle" in fields
        and fields["projectLifecycle"] not in VALID_FRONTMATTER_PROJECT_LIFECYCLE
    ):
        errors.append(
            f"{relative_path}: invalid frontmatter projectLifecycle {fields['projectLifecycle']!r}; "
            f"expected one of {', '.join(sorted(VALID_FRONTMATTER_PROJECT_LIFECYCLE))}"
        )
    if (
        fields.get("projectLifecycle") in FRONTMATTER_LIFECYCLE_REQUIRING_NOTE
        and not fields.get("lifecycleNote")
    ):
        errors.append(
            f"{relative_path}: frontmatter projectLifecycle {fields['projectLifecycle']!r} "
            "requires a non-empty lifecycleNote"
        )
    if "lifecycleNote" in fields:
        if "projectLifecycle" not in fields:
            errors.append(
                f"{relative_path}: frontmatter lifecycleNote requires projectLifecycle"
            )
        if not fields["lifecycleNote"]:
            errors.append(
                f"{relative_path}: frontmatter lifecycleNote must not be empty"
            )


def changed_documents(root: Path, base_ref: str | None) -> set[str]:
    """Enforce metadata on new files and edited topics without rewriting old logs."""
    if not (root / ".git").exists() and not base_ref:
        return set()

    def git(*args: str) -> str:
        return subprocess.run(
            ["git", *args], cwd=root, capture_output=True, text=True, check=True
        ).stdout

    def paths(*args: str) -> set[str]:
        return set(git(*args, "--", "docs/*.md").split("\0")) - {""}

    base = "HEAD"
    if base_ref:
        # A promotion PR may span the introduction of the metadata standard.
        # Never apply the new authoring requirement to the preceding history.
        base = git("merge-base", base_ref, "HEAD").strip()
        if not git("ls-tree", "--name-only", base, "--", DOCS_STANDARDS_FILE):
            introductions = git(
                "log", "--reverse", "--diff-filter=A", "--format=%H", f"{base}..HEAD",
                "--", DOCS_STANDARDS_FILE,
            ).splitlines()
            if introductions:
                base = introductions[0]
    # Diff against the working tree, so a local PR rehearsal includes pending edits too.
    diff = ("diff", "--name-only", "-z", "--no-renames")
    created = paths(*diff, "--diff-filter=A", base)
    created.update(paths("ls-files", "-z", "--others", "--exclude-standard"))
    modified = paths(*diff, "--diff-filter=M", base)
    return created | {p for p in modified if not p.startswith(("docs/devlogs/", "docs/archive/"))}


def check_docs_tree(
    repo_root: Path, errors: list[str], warnings: list[str], changed: set[str] | None = None,
) -> None:
    standards_path = repo_root / DOCS_STANDARDS_FILE
    if not standards_path.is_file():
        errors.append(f"missing required documentation standard: {DOCS_STANDARDS_FILE}")

    docs_dir = repo_root / "docs"
    if not docs_dir.is_dir():
        return

    for full_path in sorted(docs_dir.rglob("*.md")):
        relative_path = full_path.relative_to(repo_root).as_posix()
        content = full_path.read_text(encoding="utf-8")
        lines = line_count(content)
        chars = len(content)
        kind = doc_kind(relative_path)

        exempt = full_path.name in {"README.md", "CHANGELOG.md", "SKILL.md", "AGENTS.md", "CLAUDE.md"}
        mandatory = relative_path.startswith("docs/archive/pre-formal/") or relative_path in (changed or ())
        if mandatory and not exempt and not content.startswith("---\n"):
            errors.append(f"{relative_path}: missing frontmatter maintenance")
        check_frontmatter(relative_path, content, errors)

        if kind == "entry":
            if lines > 120:
                errors.append(f"{relative_path}: entry document has {lines} lines, over 120 line hard limit")
            if chars > 6000:
                warnings.append(
                    f"{relative_path}: entry document has {chars} chars, over 6000 char budget; "
                    "trim detail or link to source documents"
                )
        elif kind == "active":
            if lines > 280:
                warnings.append(
                    f"{relative_path}: active document has {lines} lines, over 280 line soft limit; "
                    "split into overview and child documents"
                )
        elif kind == "devlog":
            if lines > 350:
                warnings.append(
                    f"{relative_path}: development log has {lines} lines, over 350 line soft limit; "
                    "tighten the summary or split long retrospectives"
                )
        elif kind == "reference":
            if lines > 350:
                warnings.append(
                    f"{relative_path}: reference document has {lines} lines, over 350 line soft limit; "
                    "split by topic or move raw material to archive"
                )


def main() -> int:
    from doc_links import check_navigation

    parser = argparse.ArgumentParser(description="Check documentation metadata, navigation and dependencies.")
    parser.add_argument("root", type=Path, nargs="?", default=Path(__file__).resolve().parents[1])
    parser.add_argument("--base-ref", help="PR base commit or ref for the metadata check")
    args = parser.parse_args()
    repo_root = args.root.resolve()
    errors: list[str] = []
    warnings: list[str] = []

    check_agent_entries(repo_root, errors, warnings)
    try:
        changed = changed_documents(repo_root, args.base_ref)
    except (OSError, subprocess.CalledProcessError) as exc:
        errors.append(f"cannot identify documentation changes: {exc}")
        changed = set()
    check_docs_tree(repo_root, errors, warnings, changed)
    coverage = check_navigation(repo_root, errors)

    if warnings:
        print("Documentation budget warnings:", file=sys.stderr)
        for warning in warnings:
            print(warning, file=sys.stderr)

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1

    suffix = " with warnings" if warnings else ""
    print(f"Documentation checks passed{suffix} ({coverage}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
