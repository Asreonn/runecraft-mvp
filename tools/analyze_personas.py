#!/usr/bin/env python3
"""Analyze persona_bot/frozen_fork schema 2 receipts, without running Godot.

Only <tag>-<persona>-s<seed>.json is authoritative for the natural policy study
(default tag: accepted).
final-*, process receipts, saves and plans are never treated as policy results.
Missing experiments remain missing, including in --allow-partial mode.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import math
import re
import statistics
import sys
from collections import Counter, defaultdict
from itertools import combinations
from pathlib import Path

PERSONAS = ("simple", "builder", "crafter", "greedy", "novice")
SEEDS = (3, 17, 42)
EQUAL_PERSONAS = ("simple", "builder", "crafter")
PASSIVE_PERSONAS = ("builder", "crafter", "greedy")
CONTEXTS = ("build", "upgrade", "recipe", "graft", "passive", "waste")
EPS = 1e-5
METRICS = ("hp_lost", "kills", "leaks", "real_damage", "duration")


def read_result(path: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or data.get("schema") != 2:
        raise ValueError(f"{path.name}: schema 2 nesnesi gerekli")
    if data.get("persona") not in PERSONAS or not isinstance(data.get("waves"), list) or not data["waves"]:
        raise ValueError(f"{path.name}: persona/dalga kayıtları eksik")
    required = {"wave", "hp", "hp_lost", "real_damage", "duration", "kills", "leaks", "damage_by_tower"}
    for row in data["waves"]:
        if not required <= row.keys():
            raise ValueError(f"{path.name}: dalga alanları eksik: {sorted(required - row.keys())}")
    return data


def number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def total(rows: list[dict]) -> dict:
    result = {key: sum(float(row.get(key, 0)) for row in rows) for key in METRICS}
    result["real_dps"] = result["real_damage"] / result["duration"] if result["duration"] else None
    result["wave_count"] = len(rows)
    result["wave_ids"] = [int(row["wave"]) for row in rows]
    return result


def mean(values):
    values = [value for value in values if value is not None]
    return statistics.fmean(values) if values else None


def check_result(path, data, errors, expected_end=25):
    """Failures are explicit; do not repair data or substitute offered damage."""
    def check(ok, message):
        if not ok:
            errors.append(f"{path.name}: {message}")

    max_residual = 0.0
    waves = data["waves"]
    ids = [int(row["wave"]) for row in waves]
    origin = int(data.get("origin_wave", 0))
    expected_end = int(data.get("wave_limit", expected_end))
    check(ids == list(range(origin + 1, ids[-1] + 1)), "dalga sırası/kapsamı kesintili")
    check(ids[-1] <= expected_end, f"koşu W{expected_end} ufkunu aştı")
    check(data.get("lost_wave") is not None or ids[-1] == expected_end, f"kayıpsız koşu hedef W{expected_end}'e ulaşmamış")
    check(int(data.get("completed", -1)) == ids[-1] - bool(data.get("lost_wave")), "completed terminal dalgayla uyumsuz")
    check(data.get("lost_wave") is None or int(data["lost_wave"]) == ids[-1], "kayıp dalgası uyumsuz")
    for row in waves:
        for key in METRICS + ("hp",):
            check(number(row.get(key)), f"W{row['wave']} geçersiz {key}")
        damage = float(row["real_damage"])
        shield = float(row.get("real_shield_damage", 0.0))
        if "real_shield_damage" in row:
            check(abs(shield - float(row["combat_stats"].get("real.shield", 0.0))) <= EPS, f"W{row['wave']} kalkan sayacı uyumsuz")
        residual = damage + shield - sum(float(v) for v in row["damage_by_tower"].values())
        max_residual = max(max_residual, abs(residual))
        check(abs(residual) <= EPS, f"W{row['wave']} hasar atıf kalanı {residual:.9g} > {EPS}")
        if "tower_damage_residual" in row:
            check(abs(float(row["tower_damage_residual"]) - residual) <= EPS, f"W{row['wave']} kayıtlı kalan uyumsuz")
        if "class_damage" in row:
            check(abs(sum(row["class_damage"].values()) - damage - shield) <= EPS, f"W{row['wave']} sınıf hasarı korunmuyor")
        if "wallet" in row:
            check(number(row["wallet"]) and row["wallet"] >= -EPS, f"W{row['wave']} negatif/geçersiz cüzdan")
        check(float(row["duration"]) > 0, f"W{row['wave']} süre pozitif değil")
        for key in ("real_damage", "kills", "leaks", "hp_lost"):
            check(float(row[key]) >= -EPS, f"W{row['wave']} negatif {key}")
        if "real_dps" in row:
            check(abs(float(row["real_dps"]) - damage / float(row["duration"])) <= EPS, f"W{row['wave']} DPS uyumsuz")
    if "purchases" in data:
        check(data.get("world") in ("classic", "large") and data.get("dt") == 0.05, "dünya veya 0.05 s simülasyon adımı geçersiz")
        check(not data.get("ablate_passive") and not data.get("substitute_class") and not data.get("replay"), "ana politika koşusunda deney müdahalesi var")
        actions = data["purchases"]
        paid = sum(float(action["mana"]) for action in actions)
        check(abs(paid - float(data["spent"])) <= EPS, f"paid actions toplamı ({paid}) != spent ({data['spent']})")
        check(abs(sum(float(a["stones"]) for a in actions) - float(data["stones_spent"])) <= EPS, "taş harcama makbuzu uyumsuz")
        check(abs(sum(float(r.get("spending", 0)) for r in waves) - paid) <= EPS, "dalga harcamaları makbuzla uyumsuz")
        cumulative = 0.0
        for action in actions:
            cumulative += float(action["mana"])
            check(float(action["mana"]) >= -EPS, "negatif ücretli eylem")
            check(abs(float(action.get("cumulative_spending", cumulative)) - cumulative) <= EPS, "eylem kümülatif harcaması uyumsuz")
        check(not data.get("replay_errors"), "replay hata kaydı var")
    else:
        for key in ("wallet_start", "wallet_end"):
            check(number(data.get(key)) and data[key] >= -EPS, f"negatif/geçersiz {key}")
        check(all(abs(float(row["cumulative_spending"]) - float(data["spent"])) <= EPS for row in waves), "donmuş koşuda harcama değişiyor")
    return {"max_abs_damage_residual": max_residual, "waves": len(waves)}


def economics(data):
    """Context and atomic-kind are alternative partitions. Mana is a subset."""
    atoms, contexts = {}, {}
    mana_towers, mana_frames = set(), set()
    actions_by_frame = defaultdict(list)
    for action in data["purchases"]:
        actions_by_frame[action.get("frame")].append(action)
    for command in data.get("commands", []):
        frame = command.get("frame")
        if command["kind"] == "build" and command.get("rune") == "mana":
            mana_frames.add(frame)
            for action in actions_by_frame[frame]:
                if action["kind"] == "tower":
                    mana_towers.add(int(str(action["detail"]).split(":", 1)[0]))
        elif command["kind"] == "upgrade" and int(command.get("tower", -1)) in mana_towers:
            mana_frames.add(frame)
    subset = []
    for action in data["purchases"]:
        for target, key in ((atoms, action["kind"]), (contexts, action.get("context", "unknown"))):
            bucket = target.setdefault(key, {"count": 0, "mana": 0.0, "stones": 0.0})
            bucket["count"] += 1
            bucket["mana"] += float(action["mana"])
            bucket["stones"] += float(action["stones"])
        if action.get("frame") in mana_frames:
            subset.append(action)
    rune_buys = [a for a in data["purchases"] if a["kind"] == "rune" and re.fullmatch(r"mana\d+", str(a["detail"]))]
    return {"atoms": atoms, "contexts": contexts, "mana_tower_ids": sorted(mana_towers),
            "mana_investment": {"frames": sorted(mana_frames), "actions": len(subset), "mana": sum(a["mana"] for a in subset), "stones": sum(a["stones"] for a in subset)},
            "mana_rune_buys_subset": {"count": len(rune_buys), "mana": sum(a["mana"] for a in rune_buys)},
            "partition_sum": sum(v["mana"] for v in atoms.values())}


def passive_inventory(data, passive_ids):
    """Observed eligibility only: never reconstruct the compiler from rune names."""
    counts = {pid: {"packs_by_tier": Counter(), "equip_events_by_tier": Counter(), "final_equipped_by_tier": Counter(),
                    "final_inventory_by_tier": Counter(), "equipped_tower_wave_slots": 0,
                    "eligible_equipped_tower_wave_slots": 0, "ineligible_equipped_tower_wave_slots": 0,
                    "unknown_equipped_tower_wave_slots": 0} for pid in passive_ids}
    def entry(pid):
        if pid not in counts:
            raise ValueError(f"bilinmeyen pasif kimliği: {pid}")
        return counts[pid]
    for action in data["purchases"]:
        if action["kind"] == "passive_pack":
            item = json.loads(action["detail"])
            entry(item["passive"])["packs_by_tier"][str(item["tier"])] += 1
        elif action["kind"] == "equip_passive":
            item = json.loads(str(action["detail"]).split(":", 2)[2])
            entry(item["passive"])["equip_events_by_tier"][str(item["tier"])] += 1
    for row in data["waves"]:
        for tower in row["setup"]:
            for item in tower.get("passives", []):
                if item is None:
                    continue
                bucket = entry(item["passive"])
                bucket["equipped_tower_wave_slots"] += 1
                flag = tower.get("passive_eligible", {}).get(item["passive"])
                key = "eligible" if flag is True else "ineligible" if flag is False else "unknown"
                bucket[key + "_equipped_tower_wave_slots"] += 1
    for tower in data["waves"][-1]["setup"]:
        for item in tower.get("passives", []):
            if item:
                entry(item["passive"])["final_equipped_by_tier"][str(item["tier"])] += 1
    for item in data.get("inventory", []):
        if isinstance(item, dict) and "passive" in item:
            entry(item["passive"])["final_inventory_by_tier"][str(item["tier"])] += 1
    return counts


def describe(data, passive_ids):
    rows = data["waves"]
    metrics = total(rows)
    end = rows[-1]
    classes, depths, damage = Counter(), Counter(), Counter()
    for tower in end["setup"]:
        classes[tower["class"]] += 1
        depths[str(tower["depth"])] += 1
    for row in rows:
        damage.update(row["class_damage"])
    metrics.update({"persona": data["persona"], "seed": data["seed"], "completed": data["completed"],
                    "lost_wave": data.get("lost_wave"), "hp": data["hp"], "spent": data["spent"],
                    "stones_spent": data["stones_spent"], "wallet": end["wallet"],
                    "gross_mana": end["cumulative_gross"], "rune_income": end["cumulative_rune_income"],
                    "income_sources": end["cumulative_income_sources"], "final_classes": classes,
                    "final_depths": depths, "class_real_damage": damage,
                    "economics": economics(data), "passives": passive_inventory(data, passive_ids)})
    return metrics


def resolve_reference(value, runs):
    p = Path(value)
    for candidate in (p, runs.parent / p, runs / p.name):
        if candidate.is_file():
            return candidate.resolve()
    return None


def fork_metadata(data, runs, warnings, errors):
    """Verify recorded checkpoint identity; no inferred post-topup setup."""
    result = {"checkpoint": data["checkpoint"], "checkpoint_sha256": data["checkpoint_sha256"],
              "removed": data.get("removed", []), "topup_receipt": data.get("topup_receipt", []),
              "runtime_hashes_recorded_in_fork": False}
    cp = resolve_reference(data["checkpoint"], runs)
    if cp:
        raw = cp.read_bytes()
        if hashlib.sha256(raw).hexdigest() != data["checkpoint_sha256"]:
            errors.append(f"{data['checkpoint']}: checkpoint SHA256 değişmiş")
        checkpoint = json.loads(raw)
        result["base_checkpoint_hashes"] = checkpoint.get("hashes")
        result["base_spent"] = checkpoint.get("spent")
        result["base_hp"] = checkpoint.get("save", {}).get("castle_hp")
        if int(checkpoint["origin_wave"]) != int(data["origin_wave"]):
            errors.append(f"{data['checkpoint']}: origin_wave uyumsuz")
        if not data.get("plan") and abs(float(checkpoint["spent"]) - float(data["spent"])) > EPS:
            errors.append(f"{data['checkpoint']}: donmuş devam başlangıç harcaması değişmiş")
    else:
        warnings.append(f"Checkpoint bulunamadı: {data['checkpoint']}; kaynak doğrulaması eksik")
    if data.get("plan"):
        pp = resolve_reference(data["plan"], runs)
        if pp:
            plan = json.loads(pp.read_text())
            result["target_spending"] = plan["target_spending"]
            paid = sum(float(a["mana"]) for a in data.get("topup_receipt", []))
            if abs(float(data["spent"]) - float(plan["target_spending"])) > EPS:
                errors.append(f"{pp.name}: hedef harcamaya ulaşılmamış")
            if abs(float(plan["base_spending"]) + paid - float(data["spent"])) > EPS:
                errors.append(f"{pp.name}: başlangıç + ücretli ek alım != spent")
        else:
            warnings.append(f"Eşit bütçe planı bulunamadı: {data['plan']}")
    return result


def compare(left, right):
    a = {int(r["wave"]): r for r in left["waves"]}
    b = {int(r["wave"]): r for r in right["waves"]}
    shared = sorted(a.keys() & b.keys())
    complete = [w for w in shared if not a[w].get("lost") and not b[w].get("lost")]
    def window(ids):
        x, y = total([a[w] for w in ids]), total([b[w] for w in ids])
        return {"left": x, "right": y, "right_minus_left": {k: y[k] - x[k] if x[k] is not None and y[k] is not None else None for k in METRICS + ("real_dps",)},
                "per_wave": [{"wave": w, "left_partial_lost_wave": bool(a[w].get("lost")), "right_partial_lost_wave": bool(b[w].get("lost")),
                              "left": {k: a[w][k] for k in METRICS + ("real_dps",)},
                              "right": {k: b[w][k] for k in METRICS + ("real_dps",)}} for w in ids]}
    return {"shared_observed": window(shared), "shared_completed": window(complete),
            "different_terminal_windows": list(a) != list(b) or left.get("lost_wave") != right.get("lost_wave"),
            "left_all_observed_unequal_exposure": total(left["waves"]), "right_all_observed_unequal_exposure": total(right["waves"]),
            "left_terminal": {"completed": left["completed"], "lost_wave": left.get("lost_wave"), "hp": left["hp"]},
            "right_terminal": {"completed": right["completed"], "lost_wave": right.get("lost_wave"), "hp": right["hp"]}}


def fmt(value):
    if value is None:
        return "—"
    if isinstance(value, bool):
        return "evet" if value else "hayır"
    if isinstance(value, float):
        return f"{value:.3f}".rstrip("0").rstrip(".")
    return str(value).replace("|", "/").replace("\n", " ")


def table(headers, rows):
    return "\n".join(["| " + " | ".join(headers) + " |", "| " + " | ".join("---" for _ in headers) + " |"] + ["| " + " | ".join(fmt(x) for x in row) + " |" for row in rows]) + "\n"


def markdown(summary):
    runs, averages = summary["study"]["runs"], summary["study"]["persona_averages"]
    text = ["# Persona ölçümleri", "", "Durum: **" + summary["status"] + "**. Ana doğal politika kümesi yalnız `" + summary["source_cohort"] + "-*`; diğer etiketlerin sonuçları karıştırılmadı.",
            "", "DPS = gerçek HP kaybı / gözlenen süre. Koşu ortalaması ve toplam hasar/süre ayrı ölçülerdir. Ölüm dalgası kısmi gözlemdir; toplam hasarı farklı yaşam süreleri arasında güç sırası olarak okumayın. W25 sağ kalanları için sonuç sağdan sansürlüdür (tavan); W25 sonrası üstünlük ölçülmedi.",
            "", "## Persona ortalamaları", "", table(["Persona", "n/3", "Tamamlanan", "HP", "HP kaybı", "Öldürme", "Sızıntı", "Gerçek hasar", "DPS (koşu ort.)", "Mana harcama", "Taş harcama"],
                 [(p, f"{v['n']}/3", v["completed"], v["hp"], v["hp_lost"], v["kills"], v["leaks"], v["real_damage"], v["real_dps"], v["spent"], v["stones_spent"]) for p, v in averages.items()]),
            "## Tekil koşular", "", table(["Persona", "Tohum", "Tamamlanan", "Kayıp W", "HP", "Gerçek hasar", "Süre", "DPS", "Harcama", "Cüzdan", "Rün geliri"],
                 [(r["persona"], r["seed"], r["completed"], r["lost_wave"], r["hp"], r["real_damage"], r["duration"], r["real_dps"], r["spent"], r["wallet"], r["rune_income"]) for r in runs]),
            "## Ekonomi", "", "İşlem türü ve karar bağlamı aynı harcamanın iki ayrı, kendi içinde ayrık dökümüdür. Mana yatırımı ve Mana rünü alımları bu toplamların alt kümeleridir; genel toplama eklenmez. Kule gövdesi taşı ayrı tutulur.", ""]
    for partition in ("atoms", "contexts"):
        grouped = defaultdict(lambda: [0, 0., 0.])
        for r in runs:
            for key, bucket in r["economics"][partition].items():
                for i, field in enumerate(("count", "mana", "stones")):
                    grouped[(r["persona"], key)][i] += bucket[field]
        text += ["### " + ("Atomik işlem türü" if partition == "atoms" else "Karar bağlamı"), "", table(["Persona", "Tür/bağlam", "Eylem", "Mana toplam", "Taş toplam"], [(p, k, *v) for (p, k), v in sorted(grouped.items())])]
    text += [table(["Persona", "Tohum", "Mana yatırımı (tüm karar ücretleri)", "Mana rünü satın alma alt kümesi", "Mana kule kimlikleri"],
                   [(r["persona"], r["seed"], r["economics"]["mana_investment"]["mana"], r["economics"]["mana_rune_buys_subset"]["mana"], r["economics"]["mana_tower_ids"]) for r in runs]),
             "## Son sınıflar ve tarif derinliği", "", "Sınıf gerçek hasarı bütün gözlenen dalgaların toplamıdır; son dalga yerleşimi adetleri ayrıdır. Sınıf hasarı tek başına sınıfın nedensel etkisi değildir (konum, tarif ve kule sayısı da değişir).", "",
             table(["Persona", "Tohum", "Son sınıf/adet", "Tüm koşu sınıf gerçek hasarı", "Son derinlik/adet"], [(r["persona"], r["seed"], dict(r["final_classes"]), dict(r["class_real_damage"]), dict(r["final_depths"])) for r in runs]),
             "## Pasif paketler ve gözlenen uygunluk", "", "Adetler persona içindeki mevcut koşuların toplamıdır. T1…T5 sözlükleri tier adetleridir. Takma olayı tekrar takmayı içerebilir; benzersiz eşya sayısı değildir. Uygun kule×dalga, yalnız takılı eşya için botun kaydettiği `passive_eligible` sonucudur; envanterdeki her eşyanın tüm kulelerde uygunluğu ölçülmedi. Paket gelmemesi veya uygun fırsat bulunmaması etkisizlik kanıtı değildir.", ""]
    passive_rows = []
    for p in PERSONAS:
        selected = [r for r in runs if r["persona"] == p]
        for pid in summary["passive_ids"]:
            bs = [r["passives"][pid] for r in selected]
            tiers = lambda field: dict(sum((Counter(b[field]) for b in bs), Counter()))
            passive_rows.append((p, pid, tiers("packs_by_tier"), tiers("equip_events_by_tier"), tiers("final_equipped_by_tier"), tiers("final_inventory_by_tier"), sum(b["eligible_equipped_tower_wave_slots"] for b in bs), sum(b["ineligible_equipped_tower_wave_slots"] for b in bs)))
    text += [table(["Persona", "Pasif", "Paket tier/adet", "Takma tier/adet", "Son takılı", "Son envanter", "Uygun takılı kule×dalga", "Uygun değil"], passive_rows),
             "## Tam eşit mana harcaması deneyi", "", "W12–W25 donmuş devam; ölüm olursa kayıt o dalgada biter. Eşitlik aynı tohumun simple/builder/crafter grubundadır; farklı tohumların hedefleri farklı olabilir. Taş maliyeti eşitlenmez. Plan sonrası ücretli ek alımlar kaynak checkpoint yerleşimini değiştirebilir; yalnız eski checkpoint'ten son sınıf sayısı çıkarılmaz.", "",
             "### Üç kolun ortak tamamlanmış dalgaları (ana DPS/mana karşılaştırması)", "",
             table(["Tohum", "Persona", "Ortak tam W", "Mana", "HP kaybı", "Öldürme", "Sızıntı", "Gerçek hasar", "Süre", "DPS", "DPS/mana"], [(c["seed"], p, c["common_completed_wave_ids"], v["spent"], *[v[k] for k in ("hp_lost", "kills", "leaks", "real_damage", "duration", "real_dps", "real_dps_per_mana")]) for c in summary["equal"]["three_arm_common_completed"] for p, v in c["arms"].items()]),
             "### Terminal sonuçlar (kapsamlar farklı; bu hasar/DPS güç sırası değildir)", "",
             table(["Persona", "Tohum", "Origin W", "Mana", "Taş", "Tamamlanan", "Kayıp W", "HP", "Ham terminal hasar", "Ham terminal DPS", "Gözlenen W"], [(r["persona"], r["seed"], r["origin_wave"], r["spent"], r["stones_spent"], r["completed"], r["lost_wave"], r["hp"], r["totals"]["real_damage"], r["totals"]["real_dps"], r["totals"]["wave_ids"]) for r in summary["equal"]["runs"]]),
             "### İkili ortak tamamlanmış dalga farkları", "",
             table(["Tohum", "Sol", "Sağ", "Ortak tam W", "ΔHP kaybı", "Δöldürme", "Δsızıntı", "Δgerçek hasar", "ΔDPS", "Terminal pencere farklı"], [(c["seed"], c["left_persona"], c["right_persona"], c["shared_completed"]["left"]["wave_ids"], *[c["shared_completed"]["right_minus_left"][k] for k in ("hp_lost", "kills", "leaks", "real_damage", "real_dps")], c["different_terminal_windows"]) for c in summary["equal"]["pairs"]]),
             "## Pasif çıkarma karşılaştırmaları", "", "`none` takılı pasifleri korur; `all` hepsini, kimlik ise yalnız o pasifi çıkarır. Δ = çıkarılmış − none. Ortak tamamlanmış dalgalar ana karşılaştırmadır; ölüm dalgasını içeren ortak gözlemler ve tüm tekil dalgalar summary.json içindedir. Eşya çıkarma etkisi bu yerleşim, tier ve pencereye aittir; evrensel 'asla değmez' sonucu değildir. Toplam hasar/DPS düşmanların kaçması veya erken ölümden de değişir.", "",
             table(["Persona", "Tohum", "Başlangıç W", "Çıkarılan", "Çıkarılan adet", "Ortak tam W", "ΔHP kaybı", "Δöldürme", "Δsızıntı", "Δgerçek hasar", "ΔDPS", "none kayıp W", "çıkarılmış kayıp W"], [(c["persona"], c["seed"], c["origin_wave"], c["remove_passive"], c["removed_count"], c["shared_completed"]["left"]["wave_ids"], *[c["shared_completed"]["right_minus_left"][k] for k in ("hp_lost", "kills", "leaks", "real_damage", "real_dps")], c["left_terminal"]["lost_wave"], c["right_terminal"]["lost_wave"]) for c in summary["passive_forks"]["pairs"]]),
             "## Kapsam ve doğrulama", "", table(["Kontrol", "Sonuç"], [(k, json.dumps(v, ensure_ascii=False)) for k, v in summary["coverage"].items()]),
             "", "Maksimum mutlak kule hasarı atıf kalanı: " + fmt(summary["validation"]["max_abs_damage_residual"]) + f" (sınır {EPS}).", "",
             "Fork çıktısı çalışma zamanı betik hash'lerini kaydetmiyor; checkpoint SHA256 ve varsa checkpoint kaynak hash'leri kontrol edilir, fork çalıştırma anının kod özdeşliği bu alanlardan kanıtlanamaz. Eşit bütçe deneyi ana persona serisinin önceki satın alma ön kontrolü sürümünden ayrı bir deneydir; ana serinin toplamlarına katılmaz.", "", "### Uyarılar", ""]
    text += ["- " + w for w in summary["warnings"]] or ["- Yok."]
    text += ["", "### Hatalar", ""] + (["- " + e for e in summary["validation"]["errors"]] or ["- Yok."])
    return "\n".join(text) + "\n"


def analyze(runs: Path, allow_partial=False, tag="accepted"):
    if not re.fullmatch(r"[a-z][a-z0-9_-]*", tag):
        raise ValueError("Geçersiz ana veri etiketi")
    warnings, errors, study = [], [], []
    expected = [f"{tag}-{p}-s{s}.json" for p in PERSONAS for s in SEEDS]
    missing = [name for name in expected if not (runs / name).is_file()]
    if missing and not allow_partial:
        raise ValueError(f"15 {tag} sonucu gerekli; çıktı yazılmadı. Eksik: " + ", ".join(missing) + "; inceleme için --allow-partial")
    passive_ids = list(json.loads((Path(__file__).resolve().parents[1] / "data/towers_v1.json").read_text())["passives"])
    validation, wave_csv, purchase_csv = {}, [], []
    raw_study = {}
    for name in expected:
        path = runs / name
        if not path.is_file():
            continue
        data = read_result(path)
        if name != f"{tag}-{data['persona']}-s{int(data['seed'])}.json" or data.get("kind"):
            raise ValueError(f"{name}: dosya kimliği ile veri uyumsuz")
        validation[name] = check_result(path, data, errors)
        record = describe(data, passive_ids)
        record["file"] = name
        study.append(record)
        raw_study[(data["persona"], int(data["seed"]))] = data
        for row in data["waves"]:
            scalar = {k: v for k, v in row.items() if not isinstance(v, (dict, list))}
            scalar.update({"cohort": tag, "file": name, "persona": data["persona"], "seed": data["seed"]})
            scalar.update({"income_" + k: v for k, v in row["income_sources"].items()})
            for key in ("class_damage", "recipe_depth_distribution", "damage_by_tower", "combat_stats"):
                scalar[key] = json.dumps(row.get(key, {}), sort_keys=True, separators=(",", ":"))
            wave_csv.append(scalar)
        frames = set(record["economics"]["mana_investment"]["frames"])
        for action in data["purchases"]:
            purchase_csv.append({"cohort": tag, "file": name, "persona": data["persona"], "seed": data["seed"], **action, "mana_investment_subset": action.get("frame") in frames})
        unknown = set(record["economics"]["contexts"]) - set(CONTEXTS)
        if unknown:
            errors.append(f"{name}: bilinmeyen harcama bağlamları {sorted(unknown)}")
    hash_keys = set().union(*(d.get("runtime_script_sha256", {}) for d in raw_study.values()))
    if len({d["world"] for d in raw_study.values()}) > 1:
        errors.append("study dünya türleri karışık")
    hash_comparison = {}
    for key in sorted(hash_keys):
        values = {d.get("runtime_script_sha256", {}).get(key) for d in raw_study.values()}
        hash_comparison[key] = sorted(str(v) for v in values)
        if len(values) != 1 or None in values:
            errors.append(f"study hash farkı/eksiği: {key}")
    for key in ("effective_spec_sha256", "effective_towers_sha256"):
        values = {d.get(key) for d in raw_study.values()}
        hash_comparison[key] = sorted(str(v) for v in values)
        if len(values) != 1 or None in values:
            errors.append(f"study hash farkı/eksiği: {key}")
    required_hashes = ("res://tools/persona_bot.gd", "res://scripts/game.gd", "res://scripts/combat.gd", "res://scripts/economy.gd", "res://data/rune_mechanics_v1.json")
    if study and any(key not in hash_keys for key in required_hashes):
        errors.append("study zorunlu çalışma zamanı/persona hash'leri eksik")
    averages = {}
    for p in PERSONAS:
        rows = [r for r in study if r["persona"] == p]
        averages[p] = {"n": len(rows), **{k: mean([r[k] for r in rows]) for k in METRICS + ("real_dps", "completed", "hp", "spent", "stones_spent", "wallet", "gross_mana", "rune_income")}}
        averages[p]["survived_to_w25"] = sum(r["lost_wave"] is None and r["completed"] == 25 for r in rows)
        averages[p]["death_waves"] = [r["lost_wave"] for r in rows]
    if missing:
        warnings.append("EKSİK STUDY MATRİSİ: " + ", ".join(missing) + "; ortalamalar yalnız mevcut koşulardır")
    warnings.append("Farklı ölüm pencerelerinin toplamları doğrudan güç karşılaştırması değildir; W25 sağ kalanlar tavanla sansürlüdür")

    equal_raw, equal_records, equal_pairs = {}, [], []
    equal_missing = []
    for p in EQUAL_PERSONAS:
        for s in SEEDS:
            name = f"equal-{p}-s{s}.json"
            path = runs / name
            if not path.is_file():
                equal_missing.append(name)
                continue
            d = read_result(path)
            if d.get("kind") != "frozen_fork" or d["persona"] != p or int(d["seed"]) != s or int(d["origin_wave"]) != 11:
                raise ValueError(f"{name}: W12 başlangıçlı eşit bütçe fork kimliği uyumsuz")
            validation[name] = check_result(path, d, errors)
            equal_raw[(p, s)] = d
            equal_records.append({"file": name, "persona": p, "seed": s, "origin_wave": d["origin_wave"], "spent": d["spent"], "stones_spent": d["stones_spent"], "completed": d["completed"], "lost_wave": d.get("lost_wave"), "hp": d["hp"], "totals": total(d["waves"]), "metadata": fork_metadata(d, runs, warnings, errors)})
            for row in d["waves"]:
                wave_csv.append({"cohort": "equal", "file": name, "persona": p, "seed": s, **{k: v for k, v in row.items() if not isinstance(v, (dict, list))}})
            for action in d.get("topup_receipt", []):
                purchase_csv.append({"cohort": "equal_topup", "file": name, "persona": p, "seed": s, **action})
    equal_seed_checks, equal_common = {}, []
    for s in SEEDS:
        group = {p: equal_raw[(p, s)] for p in EQUAL_PERSONAS if (p, s) in equal_raw}
        spending = [float(d["spent"]) for d in group.values()]
        exact = bool(spending) and max(spending) - min(spending) <= EPS
        equal_seed_checks[str(s)] = {"n": len(group), "exact_same_mana_spent": exact if len(group) > 1 else None, "spending": {p: d["spent"] for p, d in group.items()}}
        if len(group) > 1 and not exact:
            errors.append(f"eşit bütçe tohum {s}: harcamalar eşit değil")
        if exact:
            for a, b in combinations(group, 2):
                equal_pairs.append({"seed": s, "left_persona": a, "right_persona": b, "spent": group[a]["spent"], **compare(group[a], group[b])})
        if len(group) == len(EQUAL_PERSONAS) and exact:
            complete_sets = [{int(r["wave"]) for r in d["waves"] if not r.get("lost")} for d in group.values()]
            common_ids = sorted(set.intersection(*complete_sets))
            arms = {}
            for p, d in group.items():
                metrics = total([r for r in d["waves"] if int(r["wave"]) in common_ids])
                metrics["spent"] = d["spent"]
                metrics["real_dps_per_mana"] = metrics["real_dps"] / float(d["spent"]) if metrics["real_dps"] is not None and float(d["spent"]) else None
                arms[p] = metrics
            equal_common.append({"seed": s, "common_completed_wave_ids": common_ids, "arms": arms})
    if equal_missing:
        warnings.append("EŞİT BÜTÇE MATRİSİ EKSİK: " + ", ".join(equal_missing))

    fork_raw, fork_records, fork_pairs = {}, [], []
    pattern = re.compile(r"passive-(simple|builder|crafter|greedy|novice)-s(3|17|42)-w(15|20)-(none|all|[a-z_]+)\.json")
    for path in sorted(runs.glob("passive-*.json")):
        match = pattern.fullmatch(path.name)
        if not match:
            continue
        p, s, origin, remove = match.groups()
        s, origin = int(s), int(origin)
        d = read_result(path)
        expected_remove = ("", "none") if remove == "none" else (remove,)
        if d.get("kind") != "frozen_fork" or (d["persona"], int(d["seed"]), int(d["origin_wave"])) != (p, s, origin) or d.get("remove_passive", "") not in expected_remove:
            raise ValueError(f"{path.name}: pasif fork kimliği uyumsuz")
        if remove == "none" and d.get("removed"):
            errors.append(f"{path.name}: none baseline eşya çıkarmış")
        if remove not in ("all", "none") and any(item["item"]["passive"] != remove for item in d.get("removed", [])):
            errors.append(f"{path.name}: istenen kimlik dışında pasif çıkarılmış")
        validation[path.name] = check_result(path, d, errors, expected_end=min(25, origin+5))
        primary_checkpoint = runs / f"{tag}-{p}-s{s}-w{origin}.save.json"
        if primary_checkpoint.is_file():
            if hashlib.sha256(primary_checkpoint.read_bytes()).hexdigest() != d["checkpoint_sha256"]:
                errors.append(f"{path.name}: ana {tag} checkpoint kökeniyle uyuşmuyor")
        else:
            warnings.append(f"{path.name}: ana {tag} checkpoint bulunamadı; ana küme kökeni doğrulanamadı")
        fork_raw[(p, s, origin, remove)] = d
        fork_records.append({"file": path.name, "persona": p, "seed": s, "origin_wave": origin, "remove_passive": remove, "removed_count": len(d.get("removed", [])), "completed": d["completed"], "lost_wave": d.get("lost_wave"), "hp": d["hp"], "spent": d["spent"], "harvest_income":d.get("harvest_income"), "rune_income":d.get("rune_income"), "totals": total(d["waves"]), "metadata": fork_metadata(d, runs, warnings, errors)})
        for row in d["waves"]:
            wave_csv.append({"cohort": "passive", "file": path.name, "persona": p, "seed": s, "origin_wave": origin, "remove_passive": remove, **{k: v for k, v in row.items() if not isinstance(v, (dict, list))}})
    expected_forks, missing_forks, opportunities = [], [], []
    for (p, s), d in raw_study.items():
        if p not in PASSIVE_PERSONAS:
            continue
        for origin in (15, 20):
            source_rows = [r for r in d["waves"] if int(r["wave"]) == origin and not r.get("lost")]
            if not source_rows:
                opportunities.append({"persona": p, "seed": s, "origin_wave": origin, "checkpoint_reached": False, "equipped_ids": []})
                continue
            setup = source_rows[0]["setup"]
            ids = sorted({item["passive"] for t in setup for item in t.get("passives", []) if item})
            opportunities.append({"persona": p, "seed": s, "origin_wave": origin, "checkpoint_reached": True, "equipped_ids": ids,
                                  "items": [{"tower": t["id"], "item": item, "eligible": t.get("passive_eligible", {}).get(item["passive"])} for t in setup for item in t.get("passives", []) if item],
                                  "open_slots": sum(item is None for t in setup for item in t.get("passives", []))})
            if not ids:
                continue
            for remove in ["none", "all", *ids]:
                key = (p, s, origin, remove)
                name = f"passive-{p}-s{s}-w{origin}-{remove}.json"
                expected_forks.append(name)
                if key not in fork_raw:
                    missing_forks.append(name)
    for (p, s, origin, remove), right in fork_raw.items():
        if remove == "none":
            continue
        left = fork_raw.get((p, s, origin, "none"))
        if left is None:
            warnings.append(f"Pasif karşılaştırma baseline eksik: {p} s{s} W{origin} {remove}")
            continue
        if left["checkpoint_sha256"] != right["checkpoint_sha256"] or abs(float(left["spent"]) - float(right["spent"])) > EPS:
            errors.append(f"Pasif {p} s{s} W{origin} {remove}: checkpoint/harcama eşit değil")
            continue
        fork_pairs.append({"persona": p, "seed": s, "origin_wave": origin, "remove_passive": remove, "removed_count": len(right.get("removed", [])), "removed": right.get("removed", []), "harvest_income_none":left.get("harvest_income"), "harvest_income_removed":right.get("harvest_income"), "rune_income_none":left.get("rune_income"), "rune_income_removed":right.get("rune_income"), **compare(left, right)})
    if missing_forks:
        warnings.append(f"PASİF MATRİSİ EKSİK: {len(missing_forks)}/{len(expected_forks)} beklenen müdahale eksik; kimlikler coverage içinde")
    if not fork_raw:
        warnings.append("Pasif fork sonucu yok; pasif etkisine ilişkin karşılaştırma sonucu üretilemez")
    effects_by_id = {}
    for pid in ["all", *passive_ids]:
        pairs = [c for c in fork_pairs if c["remove_passive"] == pid]
        informative = [c for c in pairs if c["removed_count"] > 0 and c["shared_completed"]["left"]["wave_count"] > 0]
        effects_by_id[pid] = {"paired_checkpoints": len(pairs), "actually_removed_and_shared_completed": len(informative),
                             "zero_removed_pairs": sum(c["removed_count"] == 0 for c in pairs),
                             "mean_removed_minus_none_on_pair_shared_completed": {k: mean([c["shared_completed"]["right_minus_left"][k] for c in informative]) for k in METRICS + ("real_dps",)},
                             "scope_note": "Farklı checkpoint pencerelerinin koşullu ortalaması; aynı seed/origin kümeleri bağımsız örnek sayılmaz"}
    equal_persona_averages = {p: {"n_seeds": len(equal_common), **{k: mean([c["arms"][p][k] for c in equal_common]) for k in METRICS + ("real_dps", "real_dps_per_mana")}} for p in EQUAL_PERSONAS}
    coverage = {"primary_tag": tag, "study_present": len(study), "study_expected": 15, "study_missing": missing, "equal_present": len(equal_raw), "equal_expected": 9, "equal_missing": equal_missing,
                "passive_present": len(fork_raw), "passive_expected_from_reached_equipped_checkpoints": len(expected_forks), "passive_missing": missing_forks,
                "passive_expected_rule": "builder/crafter/greedy mevcut study W15/W20 sağ checkpoint, en az bir takılı pasif: none/all/her takılı kimlik; eksik study için kapsam bilinmez"}
    status = "DOĞRULAMA HATASI" if errors else "KISMİ / DENEY MATRİSİ EKSİK" if missing or equal_missing or missing_forks or not fork_raw else "TAM MATRİS"
    return {"schema": 1, "status": status, "source_cohort": tag, "allow_partial": allow_partial, "coverage": coverage, "passive_ids": passive_ids,
            "study": {"runs": study, "persona_averages": averages, "hashes": hash_comparison}, "equal": {"runs": equal_records, "seed_checks": equal_seed_checks, "pairs": equal_pairs, "three_arm_common_completed": equal_common, "three_arm_persona_means": equal_persona_averages},
            "passive_forks": {"runs": fork_records, "opportunities": opportunities, "pairs": fork_pairs, "effects_by_removed_id": effects_by_id}, "warnings": warnings,
            "validation": {"errors": errors, "per_file": validation, "primary_complete_same_hashes": len(study) == 15 and not any("hash" in e for e in errors), "max_abs_damage_residual": max((v["max_abs_damage_residual"] for v in validation.values()), default=0), "tolerance": EPS}}, wave_csv, purchase_csv


def csv_text(rows):
    output = io.StringIO(newline="")
    names = list(dict.fromkeys(k for row in rows for k in row))
    writer = csv.DictWriter(output, fieldnames=names)
    writer.writeheader()
    writer.writerows(rows)
    return output.getvalue()


def main():
    from run_personas import WORK

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=Path, default=WORK / "runs")
    parser.add_argument("--allow-partial", action="store_true", help="Eksik study matrisini açık eksik etiketiyle incele")
    parser.add_argument("--tag", default="accepted", help="Ana doğal politika kayıt etiketi (varsayılan: accepted)")
    args = parser.parse_args()
    try:
        summary, waves, purchases = analyze(args.runs.resolve(), args.allow_partial, args.tag)
        outputs = {"summary.json": json.dumps(summary, ensure_ascii=False, indent=2, allow_nan=False) + "\n", "persona-waves.csv": csv_text(waves), "purchases.csv": csv_text(purchases), "tables.md": markdown(summary)}
        for name, content in outputs.items():
            # Atomic replacement prevents a reader seeing half a JSON/table.
            path = args.runs / name
            temporary = path.with_name(path.name + ".new")
            temporary.write_text(content, encoding="utf-8")
            temporary.replace(path)
    except (ValueError, KeyError, TypeError, OSError) as exc:
        print(f"ANALYSIS_ERROR: {exc}", file=sys.stderr)
        return 2
    print(f"{summary['status']}: study={summary['coverage']['study_present']}/15 equal={summary['coverage']['equal_present']}/9 passive={summary['coverage']['passive_present']} errors={len(summary['validation']['errors'])}")
    for error in summary["validation"]["errors"]:
        print("VALIDATION_ERROR: " + error, file=sys.stderr)
    return 1 if summary["validation"]["errors"] else 0


if __name__ == "__main__":
    sys.exit(main())
