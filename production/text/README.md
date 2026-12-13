# RuneCraft text book

Every text the game shows — rune and ability texts, mechanics and statuses, the faith tree, artifacts, enemies, towers,
merchants, structures, castle letters, seals, intros and the interface — in one file: `RUNECRAFT_TEXTS.json`
(user, 13 Dec 2026: "all descriptions reworked by Duet in a way it can edit in one file").

Rules for the editor:

- Change only `tr` and `en` of an entry. Never add, remove or rename an `id`.
- Keep every token in `keep` exactly, in both languages: `{name}` is a number or word the game fills in,
  `[color=…]…[/color]` / `[b]` are keyword colours. They may move inside the sentence.
- Stay under `max` characters: panels have fixed room.
- Turkish is the primary language; English says the same thing. Use the game's terms (Yanma, Soğuk, İletkenlik,
  Kanama, Zehir, Islaklık, Kamaşma, Aşındırma…) the same way everywhere.
- `categories` lists what each group is and where it shows.
- Term decisions (which word for which game concept) are in `GLOSSARY.md`; follow them everywhere.

Tools (Claude runs them; the editor only edits the file):

    python3 tools/text_book.py export   # refresh the book from the game (after code adds texts)
    python3 tools/text_book.py check    # validate an edited book, write nothing
    python3 tools/text_book.py import   # write the changed texts back to scripts/locale/{tr,en}.json (+ artifact data)

Texts changed through the book are listed in `book_lock.json`; `tools/locale_put.py` (used by the text generators)
leaves them alone unless `--force`.
