from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from doc_map import MAP_PATH, check_map, map_ids
sys.path.pop(0)


class ArchitectureMapChecks(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.path = self.root / MAP_PATH
        self.path.parent.mkdir(parents=True)
        self.links = []
        dependencies = {
            "rc": [], "checks": [], "opening": ["v6"], "manual": [], "grid": ["packs"], "store": [], "parity": [],
            "pace": ["manual", "grid"], "main-resume": ["grid", "store", "resume", "built-expansion"],
            "step2": ["pace", "parity", "main-resume"], "archive": ["step2"],
            "gather": ["opening"], "craft": ["gather"], "repair": ["craft"],
            "collector": ["repair"], "distribution": ["collector"], "first-ore": ["distribution"],
            "starter-line": ["first-ore"], "return": ["starter-line"], "handoff": ["starter-line", "return"],
            "packs": ["handoff"], "resume": ["store", "starter-line"], "feed": [],
            "built-expansion": ["handoff", "grid"], "reward": ["grid"], "v6": [],
        }
        self.nodes = {
            key: dict(id=key, title=key, parent="checks", status="待复核", stage="M1",
                      note="note", check="proof", source="spec.md#test", code="README.md",
                      upstream=deps)
            for key, deps in dependencies.items()
        }
        self.nodes["rc"]["parent"] = ""
        self.nodes["checks"]["parent"] = "rc"
        self.nodes["opening"]["parent"] = "rc"
        self.nodes["built-expansion"]["parent"] = "opening"
        self.nodes["parity"]["code"] = "../../tools/check-formal-catalyst-parity.gd"

    def check(self, content=None, extra="") -> list[str]:
        data = json.dumps(list(self.nodes.values())) if content is None else content
        self.path.write_text(
            '<a href="../README.md">Docs</a><button data-id="step2">M1</button>\n'
            f'<script type="application/json" id="map-data">{data}</script>\n'
            "<script>const colors={'待复核':'#fff'}, defaultNode='manual'; jump('collector')</script>"
            + extra, encoding="utf-8",
        )
        errors = []
        check_map(self.root, errors, lambda *args: self.links.append(args))
        return errors

    def test_ids_and_link_dispatch(self):
        self.assertEqual([], self.check())
        self.assertEqual(set(self.nodes), map_ids(self.path.read_text(encoding="utf-8")))
        self.assertEqual(len(self.nodes) * 2 + 1, len(self.links))
        self.assertIn((MAP_PATH, "../README.md", "1"), self.links)
        self.assertIn((MAP_PATH, "spec.md#test", "grid.source"), self.links)
        self.assertIn((MAP_PATH, "README.md", "grid.code"), self.links)

    def test_invalid_payloads_and_duplicate_ids(self):
        for data in ("[", "[]", "{}", "[null]"):
            with self.subTest(data=data):
                self.assertIn("invalid map-data", self.check(data)[0])
                self.assertEqual(set(), map_ids(self.path.read_text(encoding="utf-8")))
        self.nodes["grid"]["id"] = "manual"
        self.assertIn("duplicate node id", self.check()[0])

    def test_map_data_is_required_and_unique(self):
        errors = []
        check_map(self.root, errors, lambda *args: self.fail("unexpected link"))
        self.assertIn("invalid map-data", errors[0])
        extra = '<script id="map-data" type="application/json">[]</script>'
        self.assertIn("expected exactly one", self.check(extra=extra)[0])

    def test_offline_evidence_requires_a_local_path(self):
        self.nodes["grid"]["code"] = "https://example.invalid/game.gd"
        self.assertIn("relative repository path", self.check()[0])

    def test_invalid_fields_and_legend(self):
        self.nodes["grid"].update(status="unknown", parent=None, upstream=[None], title="", source=1)
        errors = "\n".join(self.check())
        for term in ("page legend", "invalid parent", "invalid upstream", "invalid title", "invalid source"):
            self.assertIn(term, errors)

    def test_invalid_edges_and_hidden_nodes(self):
        self.nodes["store"]["parent"] = "manual"
        self.nodes["grid"]["parent"] = "grid"
        self.nodes["pace"]["parent"] = "unknown"
        self.nodes["manual"]["upstream"] = ["absent", "pace", "pace"]
        errors = "\n".join(self.check())
        for term in ("deeper than", "unknown parent", "unknown upstream", "duplicate upstream",
                     "parent cycle", "upstream cycle"):
            self.assertIn(term, errors)

    def test_unknown_navigation_targets(self):
        errors = "\n".join(self.check(extra=(
            '<button data-id="bad-button"></button>'
            "<script>const defaultNode = 'bad-default'; jump('bad-jump')</script>"
        )))
        for target in ("bad-button", "bad-default", "bad-jump"):
            self.assertIn(f"unknown jump target '{target}'", errors)

    def test_requires_default_opening_and_continuation(self):
        for node, dependency in (("opening", "v6"), ("handoff", "return"), ("packs", "handoff"),
                                 ("main-resume", "resume"), ("main-resume", "built-expansion")):
            with self.subTest(node=node, dependency=dependency):
                edges = self.nodes[node]["upstream"]
                edges.remove(dependency)
                self.assertIn(f"#{node}: missing required upstream ['{dependency}']", self.check()[0])
                edges.append(dependency)

    def test_separates_main_path_and_optional_evidence(self):
        self.nodes["manual"]["upstream"] = ["reward", "feed"]
        self.nodes["step2"]["upstream"].remove("main-resume")
        self.nodes["parity"]["code"] = "README.md"
        errors = "\n".join(self.check())
        for term in ("optional or prebuilt", "reward", "feed", "main-resume", "parity script"):
            self.assertIn(term, errors)


if __name__ == "__main__":
    unittest.main()
