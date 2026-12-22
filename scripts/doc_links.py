"""Local Markdown links, directory indexes and stable documentation entry points."""
from __future__ import annotations

import os
import re
import subprocess
import unicodedata
from collections import defaultdict
from pathlib import Path, PurePosixPath
from urllib.parse import unquote

from doc_map import MAP_PATH, check_map, map_ids


# Public entry points still need to exist if the last inbound link is accidentally removed.
CAPABILITIES = {"production", "energy", "progression", "interaction", "world-save", "visual-delivery"}
ENTRY_POINTS = {
    "docs/planning/current.md": {"next-actions", "progress", "第一里程碑"},
    "docs/planning/daily-start.md": {"review-copy", "next-day-tasks"},
    "docs/planning/roadmap.md": {f"m{i}" for i in range(1, 7)},
    "docs/features/README.md": CAPABILITIES | {"legacy"},
    "docs/features/capability-map.md": CAPABILITIES,
    "docs/features/factory-first-journey-core-start-v1.md": {
        "batches", "first-ore", "third-batch", "batch-3a", "batch-3b", "batch-3c",
    },
    "docs/architecture/formal-game-runtime-v1.md": {"runtime", "facts", "save-contract"},
    "docs/process/agent-collaboration.md": {"planning-hierarchy", "godot-启动授权"},
    "docs/STANDARDS.md": {"derived-views"},
}
# A verbatim transcript, including non-repository Windows paths.
TRANSCRIPT = "docs/archive/full-conversation-history.md"
FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")
HEADING = re.compile(r"^ {0,3}#{1,6}\s+(.*)")
ELEMENT = re.compile(r"""<(?:a|span|h[1-6])\s+[^>]*?\b(?:id|name)=["']([^"']+)["']""", re.I)
LINK = re.compile(r"""\]\(\s*(<[^>]+>|(?:[^()\s]|\([^()]*\))+)(?:\s+["'][^"']*["'])?\s*\)""")
DEFINITION = re.compile(r"^ {0,3}\[([^\]]+)\]:\s*(<[^>]+>|\S+)")
REFERENCE = re.compile(r"(?<![!\\])\[([^\[\]]+)\](?:\[([^\[\]]*)\])?(?!\()")
LINE_RANGE = re.compile(r"L(\d+)(?:-L(\d+))?")


def repository_paths(root: Path) -> set[str] | None:
    """Git checkouts may only link to files that can travel with the project."""
    if not (root / ".git").exists():
        return None
    result = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=root, capture_output=True, text=True, check=True,
    )
    paths = {p for p in result.stdout.split("\0") if p and (root / p).is_file()}
    directories = {parent.as_posix() for name in paths for parent in PurePosixPath(name).parents}
    return paths | directories


def label(text: str) -> str:
    return " ".join(text.casefold().split())


def slug(heading: str) -> str:
    heading = re.sub(r"\s+#+\s*$", "", heading.strip())
    heading = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", heading)
    heading = re.sub(r"<[^>]+>", "", heading)
    return "".join(
        ch for ch in heading.lower()
        if ch in " _-" or unicodedata.category(ch)[0] in "LNM"
    ).replace(" ", "-")


def parse_markdown(name: str, text: str, errors: list[str]) -> tuple[set[str], list[tuple[str, str, bool]]]:
    """Parse the repository's single-line Markdown subset, ignoring code examples."""
    anchors: set[str] = set()
    links = []
    definitions = {}
    used = set()
    fence = ""
    for number, line in enumerate(text.splitlines(), 1):
        if fence:
            if re.fullmatch(r" {0,3}" + fence[0] + "{" + str(len(fence)) + r",}\s*", line):
                fence = ""
            continue
        opening = FENCE.match(line)
        if opening:
            fence = opening[1]
            continue
        heading = HEADING.match(line)
        if heading:
            base = slug(heading[1])
            key = base
            suffix = 0
            while key in anchors:
                suffix += 1
                key = f"{base}-{suffix}"
            anchors.add(key)

        line = re.sub(r"(`+).*?\1", "", line)
        for key in ELEMENT.findall(line):
            if key in anchors:
                errors.append(f"{name}:{number}: duplicate anchor #{key}")
            anchors.add(key)
        definition = DEFINITION.match(line)
        if definition:
            key = label(definition[1])
            if key in definitions:
                errors.append(f"{name}:{number}: duplicate reference definition [{key}]")
            definitions[key] = (definition[2].strip("<>"), str(number))
            continue
        for match in LINK.finditer(line):
            links.append((match[1].strip("<>"), str(number), True))
        for ref in REFERENCE.finditer(line):
            used.add(label(ref[2] or ref[1]))
    # An unused definition still needs a valid target, but provides no clickable route.
    for key, (target, number) in definitions.items():
        links.append((target, number, key in used))
    return anchors, links


class LocalLinks:
    def __init__(self, root: Path, errors: list[str]):
        self.root = root.resolve()
        self.paths = repository_paths(self.root)
        self.errors = errors
        self.anchors: dict[str, set[str]] = {}
        self.edges: dict[str, set[str]] = defaultdict(set)
        self.count = 0
        self.fragments = 0

    def read(self, names: list[str] | None = None) -> None:
        if names is None:
            if self.paths is None:
                names = sorted(p.relative_to(self.root).as_posix() for p in self.root.rglob("*.md") if p.is_file())
            else:
                names = sorted(p for p in self.paths if p.lower().endswith(".md") and (self.root / p).is_file())
        pending = []
        for name in names:
            if name == TRANSCRIPT:
                self.anchors[name] = set()
                continue
            try:
                text = (self.root / name).read_text(encoding="utf-8")
            except (ValueError, OSError) as exc:
                self.errors.append(f"{name}: cannot read Markdown: {exc}")
                continue
            self.anchors[name], links = parse_markdown(name, text, self.errors)
            pending.extend((name, *link) for link in links)
        for args in pending:
            self.check(*args)

    def check(self, source: str, target: str, where: str, navigation: bool = True) -> None:
        if re.match(r"^(?:https?://|mailto:|tel:|//)", target, re.I):
            return
        site = f"{source}:{where}"
        raw_path, _, fragment = target.partition("#")
        path = unquote(raw_path.split("?", 1)[0])
        fragment = unquote(fragment)
        self.count += 1
        if not target or path.startswith("/") or "\\" in path or "\0" in path or re.match(r"^[\w+.-]+:", path):
            self.errors.append(f"{site}: expected a relative repository link: {target!r}")
            return
        dest = os.path.normpath(os.path.join(os.path.dirname(source), path)).replace(os.sep, "/") if path else source
        file = self.root / dest
        if not file.resolve().is_relative_to(self.root):
            self.errors.append(f"{site}: relative link escapes repository: {target}")
            return
        absent = self.paths is not None and dest not in self.paths
        if absent or not file.exists() or (dest.lower().endswith(".md") and dest not in self.anchors):
            self.errors.append(f"{site}: broken relative link: {target}")
            return
        if navigation:
            self.edges[source].add(dest)
        if not fragment:
            return
        self.fragments += 1
        if dest in self.anchors:
            if fragment not in self.anchors[dest]:
                self.errors.append(f"{site}: unknown anchor: {target}")
        elif (lines := LINE_RANGE.fullmatch(fragment)) and file.is_file():
            start, end = int(lines[1]), int(lines[2] or lines[1])
            with file.open("rb") as stream:
                if not 1 <= start <= end <= sum(1 for _ in stream):
                    self.errors.append(f"{site}: invalid line range: {target}")
        else:
            self.errors.append(f"{site}: unsupported fragment: {target}")

    def check_indexes(self) -> None:
        """No orphan can hide behind a backlink from a different domain or the archive."""
        groups = defaultdict(set)
        for name in self.anchors:
            if name.startswith("docs/"):
                directory = str(PurePosixPath(name).parent)
                groups[directory].add(name)
        for directory, members in sorted(groups.items()):
            index = directory + "/README.md"
            if index not in members:
                self.errors.append(f"missing directory index: {index}")
                continue
            if directory != "docs":
                parent = str(PurePosixPath(directory).parent / "README.md")
                if index not in self.edges[parent]:
                    self.errors.append(f"{parent}: missing child index link: {index}")
            reached = {index}
            pending = [index]
            while pending:
                for page in (self.edges[pending.pop()] & members) - reached:
                    reached.add(page)
                    pending.append(page)
            for orphan in sorted(members - reached):
                self.errors.append(f"{index}: unreachable document: {orphan}")

    def check_contracts(self) -> None:
        for page, required in ENTRY_POINTS.items():
            missing = required - self.anchors.get(page, set())
            if missing:
                self.errors.append(f"{page}: missing stable entry points: {sorted(missing)}")
        plans = {"docs/planning/current.md", "docs/planning/roadmap.md", "docs/features/capability-map.md"}
        for name in sorted(plans):
            for missing in sorted(plans - {name} - self.edges[name]):
                self.errors.append(f"{name}: missing planning link: {missing}")


def check_navigation(root: Path, errors: list[str]) -> str:
    try:
        graph = LocalLinks(root, errors)
        graph.anchors[MAP_PATH] = map_ids((root / MAP_PATH).read_text(encoding="utf-8"))
        graph.read()
    except (ValueError, OSError, subprocess.CalledProcessError) as exc:
        errors.append(f"cannot read documentation inventory or map: {exc}")
        return ""
    check_map(root, errors, graph.check)
    graph.check_indexes()
    graph.check_contracts()
    return f"{len(graph.anchors)} files, {graph.count} local links, {graph.fragments} fragments"
