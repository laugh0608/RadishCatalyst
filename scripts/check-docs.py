#!/usr/bin/env python3
from __future__ import annotations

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
        fields[key] = value
    return fields


def check_frontmatter(relative_path: str, content: str, errors: list[str]) -> None:
    fields = parse_frontmatter(content)
    if fields is None:
        return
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


def check_docs_tree(repo_root: Path, errors: list[str], warnings: list[str]) -> None:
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
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
    errors: list[str] = []
    warnings: list[str] = []

    check_agent_entries(repo_root, errors, warnings)
    check_docs_tree(repo_root, errors, warnings)

    if warnings:
        print("Documentation budget warnings:", file=sys.stderr)
        for warning in warnings:
            print(warning, file=sys.stderr)

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1

    if warnings:
        print("Documentation budget check passed with warnings.")
    else:
        print("Documentation budget check passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
