"""Validate the offline architecture map without running its JavaScript."""
from __future__ import annotations

import json
import re
from collections.abc import Callable
from graphlib import CycleError, TopologicalSorter
from html.parser import HTMLParser
from pathlib import Path


MAP_PATH = "docs/architecture/architecture-map.html"
LinkCheck = Callable[[str, str, str], None]
TEXT_FIELDS = ("title", "status", "stage", "note", "check", "source", "code")

# Review these direct dependencies when changing the M1 acceptance contract.
REQUIRED_UPSTREAM = {
    "step2": {"parity", "pace", "main-resume"},
    "pace": {"manual", "grid"},
    "main-resume": {"store", "grid", "resume", "built-expansion"},
    "resume": {"store", "starter-line"},
    "archive": {"step2"},
    "opening": {"v6"},
    "gather": {"opening"},
    "craft": {"gather"},
    "repair": {"craft"},
    "collector": {"repair"},
    "first-ore": {"distribution"},
    "distribution": {"collector"},
    "starter-line": {"first-ore"},
    "return": {"starter-line"},
    "handoff": {"starter-line", "return"},
    "packs": {"handoff"},
    "built-expansion": {"handoff", "grid"},
}


class _Page(HTMLParser):
    def __init__(self, html: str) -> None:
        super().__init__()
        self.links: list[tuple[str, str]] = []
        self.jumps: set[str] = set()
        self.data_blocks: list[str] = []
        self.javascript = ""
        self.in_script = self.in_data = False
        self.feed(html)
        self.close()

    def handle_starttag(self, tag, attrs):
        fields = dict(attrs)
        if tag == "script":
            self.in_script = True
            self.in_data = fields.get("id") == "map-data"
            if self.in_data:
                if fields.get("type") != "application/json":
                    raise ValueError("script#map-data must have type application/json")
                self.data_blocks.append("")
        if tag == "a" and "href" in fields:
            self.links.append((fields["href"] or "", str(self.getpos()[0])))
        if "data-id" in fields:
            self.jumps.add(fields["data-id"] or "")

    def handle_data(self, data):
        if self.in_data:
            self.data_blocks[-1] += data
        elif self.in_script:
            self.javascript += data

    def handle_endtag(self, tag):
        if tag == "script":
            self.in_script = self.in_data = False

    def nodes(self) -> list[dict]:
        if len(self.data_blocks) != 1:
            raise ValueError("expected exactly one script#map-data")
        nodes = json.loads(self.data_blocks[0])
        if not isinstance(nodes, list) or not nodes or not all(isinstance(n, dict) for n in nodes):
            raise ValueError("map-data must be a non-empty array of objects")
        return nodes


def map_ids(html: str) -> set[str]:
    """Return valid fragment targets. check_map reports malformed map data."""
    try:
        return {n["id"] for n in _Page(html).nodes() if isinstance(n.get("id"), str) and n["id"]}
    except ValueError:
        return set()


def _check_graph(nodes: dict[str, dict], errors: list[str]) -> None:
    parents = {key: [n["parent"]] if n["parent"] else [] for key, n in nodes.items()}
    upstream = {key: n["upstream"] for key, n in nodes.items()}
    roots = [key for key, parent in parents.items() if not parent]
    if roots != [next(iter(nodes))]:
        errors.append(f"{MAP_PATH}: first node must be the only root, found {roots}")
    for field, edges in (("parent", parents), ("upstream", upstream)):
        for key, refs in edges.items():
            for ref in refs:
                if ref not in nodes:
                    errors.append(f"{MAP_PATH}#{key}: unknown {field} {ref!r}")
        try:
            TopologicalSorter(edges).prepare()
        except CycleError as exc:
            errors.append(f"{MAP_PATH}: {field} cycle: {' -> '.join(exc.args[1])}")

    # The renderer only draws root, groups and their immediate children.
    for key, node in nodes.items():
        parent = node["parent"]
        if parent in nodes and nodes[parent]["parent"] not in ("", *roots):
            errors.append(f"{MAP_PATH}#{key}: deeper than the displayed group/leaf hierarchy")

    for key, required in REQUIRED_UPSTREAM.items():
        missing = required.difference(upstream.get(key, []))
        if missing:
            errors.append(f"{MAP_PATH}#{key}: missing required upstream {sorted(missing)}")
    if nodes.get("parity", {}).get("code") != "../../tools/check-formal-catalyst-parity.gd":
        errors.append(f"{MAP_PATH}#parity: expected the two-project parity script")

    visited = set()
    pending = ["step2"]
    while pending:
        key = pending.pop()
        if key not in visited:
            visited.add(key)
            pending.extend(upstream.get(key, []))
    # The old v5 dispatch-before-mining sequence is a compatibility route.
    excluded = {"reward", "solvent", "catalyst", "feed"}
    if visited & excluded:
        errors.append(f"{MAP_PATH}#step2: optional or prebuilt prerequisites {sorted(visited & excluded)}")


def check_map(repo_root: Path, errors: list[str], check_link: LinkCheck) -> None:
    try:
        page = _Page((repo_root / MAP_PATH).read_text(encoding="utf-8"))
        records = page.nodes()
    except (OSError, ValueError) as exc:
        errors.append(f"{MAP_PATH}: invalid map-data: {exc}")
        return

    for href, line in page.links:
        check_link(MAP_PATH, href, line)
    js = page.javascript
    page.jumps.update(re.findall(r"""\b(?:defaultNode\s*=|jump\s*\()\s*['"]([^'"]*)['"]""", js))
    palette = re.search(r"\bcolors\s*=\s*\{([^}]*)\}", js)
    statuses = set(re.findall(r"""['"]([^'"]+)['"]\s*:""", palette[1])) if palette else set()
    nodes = {}
    graph_valid = True
    for index, node in enumerate(records):
        key = node.get("id")
        if not isinstance(key, str) or not re.fullmatch(r"[A-Za-z0-9_-]+", key):
            errors.append(f"{MAP_PATH}: invalid map-data[{index}].id {key!r}")
            continue
        if key in nodes:
            errors.append(f"{MAP_PATH}: duplicate node id {key!r}")
            continue
        nodes[key] = node
        for field in TEXT_FIELDS:
            value = node.get(field)
            if not isinstance(value, str) or not value.strip():
                errors.append(f"{MAP_PATH}#{key}: missing or invalid {field}")
            elif field in ("source", "code"):
                if re.match(r"^(?:/|#|[\w+.-]+:)", value.strip()):
                    errors.append(f"{MAP_PATH}#{key}: {field} must use a relative repository path")
                check_link(MAP_PATH, value, f"{key}.{field}")
            elif field == "status" and value not in statuses:
                errors.append(f"{MAP_PATH}#{key}: status {value!r} not in page legend")
        if not isinstance(node.get("parent"), str):
            errors.append(f"{MAP_PATH}#{key}: invalid parent")
            graph_valid = False
        refs = node.get("upstream")
        if not isinstance(refs, list) or not all(isinstance(ref, str) for ref in refs):
            errors.append(f"{MAP_PATH}#{key}: invalid upstream")
            graph_valid = False
        elif len(set(refs)) != len(refs):
            errors.append(f"{MAP_PATH}#{key}: duplicate upstream")
    for key in sorted(page.jumps.difference(nodes)):
        errors.append(f"{MAP_PATH}: unknown jump target {key!r}")
    if graph_valid and len(nodes) == len(records):
        _check_graph(nodes, errors)
