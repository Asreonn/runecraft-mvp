"""Text book (tools/text_book.py, 13 Dec 2026): the exported book round-trips with no change, and an edit that would
break the game (a lost placeholder, an over-long text, a renamed id) is refused before anything is written."""
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import text_book  # noqa: E402

TMP = ROOT / "tests" / "artifacts" / "text_book"


class TextBook(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        TMP.mkdir(parents=True, exist_ok=True)
        src = text_book.load_sources()
        cls.book = {"entries": [{"id": k, "tr": v["tr"], "en": v["en"], "max": text_book._limit(v["tr"], v["en"])}
                                for k, v in src.items()]}

    def _check(self, book):
        path = TMP / "book.json"
        path.write_text(json.dumps(book, ensure_ascii=False), encoding="utf-8")
        return text_book.validate(path)

    def test_unchanged_book_has_no_changes(self):
        errors, _, changes = self._check(self.book)
        self.assertEqual(errors, [])
        self.assertEqual(changes, {})

    def test_reworded_text_is_a_change(self):
        book = json.loads(json.dumps(self.book))
        e = next(x for x in book["entries"] if x["id"] == "ui.ft_end_run")
        e["tr"] = "Koşuyu sonlandır"
        errors, _, changes = self._check(book)
        self.assertEqual(errors, [])
        self.assertIn("ui.ft_end_run", changes)

    def test_lost_placeholder_is_refused(self):
        book = json.loads(json.dumps(self.book))
        e = next(x for x in book["entries"] if "{" in x["tr"])
        e["tr"] = "sayısız"
        errors, _, _ = self._check(book)
        self.assertTrue(any("placeholders" in m for m in errors), errors[:3])

    def test_too_long_and_unknown_ids_are_refused(self):
        book = json.loads(json.dumps(self.book))
        book["entries"][0]["en"] = "x" * 5000
        book["entries"].append({"id": "ui.made_up_key", "tr": "a", "en": "a"})
        errors, _, _ = self._check(book)
        self.assertTrue(any("limit" in m for m in errors))
        self.assertTrue(any("unknown id" in m for m in errors))

    def test_every_category_is_known(self):
        cats = {c[0] for c in text_book.CATEGORIES}
        for key in list(text_book.load_sources())[:4000]:
            self.assertIn(text_book._category(key), cats)


if __name__ == "__main__":
    unittest.main(verbosity=1)
