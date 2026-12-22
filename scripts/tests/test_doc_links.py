from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from doc_links import ENTRY_POINTS, MAP_PATH, LocalLinks, parse_markdown
sys.path.pop(0)


class MarkdownLinkChecks(unittest.TestCase):
    def test_accepts_existing_relative_and_external_links(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            target = root / "target.md"
            source = root / "README.md"
            target.write_text("# Target\n", encoding="utf-8")
            source.write_text(
                "[local](target.md) [external](https://example.com)\n",
                encoding="utf-8",
            )
            errors: list[str] = []

            LocalLinks(root, errors).read(["README.md", "target.md"])

            self.assertEqual([], errors)

    def test_rejects_missing_relative_link(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            source = root / "README.md"
            source.write_text("[missing](docs/missing.md)\n", encoding="utf-8")
            errors: list[str] = []

            LocalLinks(root, errors).read([source.relative_to(root).as_posix()])

            self.assertEqual(
                ["README.md:1: broken relative link: docs/missing.md"],
                errors,
            )

    def test_rejects_link_escaping_repository(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            source = root / "README.md"
            source.write_text("[outside](../outside.md)\n", encoding="utf-8")
            errors: list[str] = []

            LocalLinks(root, errors).read([source.relative_to(root).as_posix()])

            self.assertEqual(
                ["README.md:1: relative link escapes repository: ../outside.md"],
                errors,
            )

    def test_preserves_verbatim_transcript_links(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            source = root / "docs" / "archive" / "full-conversation-history.md"
            source.parent.mkdir(parents=True)
            source.write_text("[historical](../moved.md)\n", encoding="utf-8")
            errors: list[str] = []

            LocalLinks(root, errors).read([source.relative_to(root).as_posix()])

            self.assertEqual([], errors)

    def test_excludes_ignored_targets_and_git_metadata(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("src/kept.py", ".git/HEAD", "ignored/output.png"):
                (root / name).parent.mkdir()
                (root / name).touch()
            with patch("doc_links.subprocess.run") as run:
                run.return_value.stdout = "src/kept.py\0removed.py\0"
                errors = []
                nav = LocalLinks(root, errors)
            for target in ("src/", "src/kept.py", ".git/HEAD", "ignored/", "ignored/output.png"):
                nav.check("README.md", target, "1")
            self.assertEqual({"src", "src/kept.py"}, nav.edges["README.md"])
            self.assertEqual(3, len(errors), errors)

    def test_unused_definitions_cannot_hide_orphans(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "docs/README.md").write_text(
                "[说明][DOC] [more][] [help] [hidden](more.md)\n"
                "[doc]: doc.md\n[more]: more.md\n[help]: help.md\n"
                "[hidden]: orphan.md\n[unused]: lost.md\n", encoding="utf-8",
            )
            for name in ("doc", "more", "help", "orphan"):
                (root / f"docs/{name}.md").touch()
            errors = []
            nav = LocalLinks(root, errors)
            nav.read()
            nav.check_indexes()
            self.assertEqual(2, len(errors), errors)
            self.assertIn("broken relative link: lost.md", errors[0])
            self.assertIn("unreachable document: docs/orphan.md", errors[1])

    def test_anchors_and_examples(self) -> None:
        errors = []
        anchors, refs = parse_markdown("notes.md", """
# M1 与 `Boot`
## 第一步
## 第一步
<a id="stable-id"></a>
[ok](#第一步-1) [B](dir/a(b).md) `[no](fake.md)`
[spec]: <dir/a b.md>
````markdown
```
## 假标题
[no](missing.md)
````
~~~
[no](more.md)
~~~
""", errors)
        self.assertEqual([], errors)
        self.assertEqual({"m1-与-boot", "第一步", "第一步-1", "stable-id"}, anchors)
        self.assertEqual(["#第一步-1", "dir/a(b).md", "dir/a b.md"], [v for v, _, _ in refs])
        parse_markdown("x.md", '<a id="k"></a>\n<a id="k"></a>', errors)
        self.assertIn("duplicate anchor #k", errors[0])

    def test_archive_and_map_targets(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs/archive").mkdir(parents=True)
            (root / "docs/archive/one.md").write_text(
                "# 归档\n[返回](../README.md#%E6%A0%87%E9%A2%98)\n"
                "[错误章节](#不存在) [失效](lost.md)\n", encoding="utf-8"
            )
            (root / "docs/README.md").write_text(
                "# 标题\n[图](architecture/architecture-map.html#root)\n", encoding="utf-8"
            )
            (root / MAP_PATH).parent.mkdir()
            (root / MAP_PATH).touch()
            (root / "tool.py").write_text("pass\n", encoding="utf-8")
            errors = []
            nav = LocalLinks(root, errors)
            nav.anchors[MAP_PATH] = {"root"}
            nav.read(["docs/README.md", "docs/archive/one.md"])
            nav.check(MAP_PATH, "#bad", "action")
            nav.check(MAP_PATH, "../../tool.py#L1", "probe.code")
            nav.check(MAP_PATH, "../../tool.py#L1-L2", "probe.code")
            nav.check(MAP_PATH, "../README.md#lost", "root.source")
            nav.check(MAP_PATH, "%2e%2e/../../escape", "escape.code")
            self.assertEqual(6, len(errors), errors)
            for text in ("#不存在", "lost.md", "#bad", "probe.code", "root.source", "escapes repository"):
                self.assertTrue(any(text in error for error in errors), errors)


class IndexChecks(unittest.TestCase):
    def test_child_requires_parent_link_and_local_reachability(self) -> None:
        errors = []
        nav = LocalLinks(Path.cwd(), errors)
        index = "docs/planning/README.md"
        parent = "docs/README.md"
        a, b = "docs/planning/a.md", "docs/planning/b.md"
        nav.anchors.update({name: set() for name in (index, parent, a, b)})
        nav.edges[parent].add(a)
        nav.edges[a].add(b)
        nav.edges[b].add(a)
        nav.check_indexes()
        self.assertEqual(3, len(errors), errors)
        self.assertIn("missing child index", errors[0])
        self.assertEqual(2, sum("unreachable document" in e for e in errors))
        errors.clear()
        nav.edges[parent].add(index)
        nav.edges[index].add(a)
        nav.check_indexes()
        self.assertEqual([], errors)
        del nav.anchors[index]
        nav.check_indexes()
        self.assertIn("missing directory index", errors[0])

    def test_unlinked_stable_entry_and_missing_planning_edge(self) -> None:
        errors = []
        nav = LocalLinks(Path.cwd(), errors)
        for page, ids in ENTRY_POINTS.items():
            nav.anchors[page] = ids.copy()
            nav.edges[page] = set(ENTRY_POINTS)
        nav.check_contracts()
        self.assertEqual([], errors)
        nav.anchors["docs/features/capability-map.md"].remove("production")
        nav.edges["docs/planning/roadmap.md"].remove("docs/planning/current.md")
        nav.check_contracts()
        self.assertEqual(2, len(errors), errors)
        self.assertIn("production", errors[0])
        self.assertIn("missing planning link", errors[1])


if __name__ == "__main__":
    unittest.main()
