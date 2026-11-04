import json, sys
root = "/home/asreonn/uwu/Scripts/games/godot/project-TD/work/army_balance/repo"
dump = json.load(open(f"{root}/tests/artifacts/army_balance/golden-dump.json"))
golden_path = f"{root}/tests/fixtures/craft_explain/golden.json"
golden = json.load(open(golden_path))
changed = 0
for lang in ("en", "tr"):
    for recipe, text in dump[lang].items():
        if isinstance(text, dict):
            continue
        if golden.get(lang, {}).get(recipe) != text:
            golden.setdefault(lang, {})[recipe] = text
            changed += 1
json.dump(golden, open(golden_path, "w"), indent=1, ensure_ascii=False)
print("changed", changed)
