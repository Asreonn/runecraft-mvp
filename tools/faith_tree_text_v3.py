#!/usr/bin/env python3
"""Faith tree node descriptions v3 (Claude, 2026-12-09). User 9 Dec: "bu açıklamalar anlaşılır değil, keywordler yok;
'Hasar +%4' zehirle birleşmiyor; 'Açar: { max_rune_grade … }' ham". Writes `ft_<ID>_desc` (one full sentence: WHAT is
changed and FOR WHOM, with keyword nouns the tooltip decorates) for every node of data/meta/faith_tree_v1.json, plus
the per-rank unit words, through the locked tools/locale_put.py (TR + EN). Numbers come from the node data, so the text
never disagrees with what scripts/meta/faith_tree.gd applies. Run after changing the tree data.
"""
import json, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "meta" / "faith_tree_v1.json"
OUT = ROOT / "tests" / "artifacts" / "faith_tree_text_v3.json"

FAM = {"fire": ("Ateş", "Fire"), "ice": ("Buz", "Ice"), "water": ("Su", "Water"), "electric": ("Elektrik", "Electric"),
       "poison": ("Zehir", "Poison"), "blood": ("Kan", "Blood"), "meteor": ("Meteor", "Meteor"), "volcano": ("Volkan", "Volcano"),
       "stone": ("Taş", "Stone"), "golem": ("Golem", "Golem"), "wind": ("Rüzgâr", "Wind"), "hive": ("Kovan", "Hive"),
       "light": ("Işık", "Light"), "mana": ("Mana", "Mana")}
STATUS = {"burn": ("Yanma", "Burn"), "poison": ("Zehir", "Poison"), "bleed": ("Kanama", "Bleed"), "cold": ("Soğuk", "Cold"),
          "wet": ("Islaklık", "Wet"), "blind": ("Kamaşma", "Blind"), "conductive": ("İletkenlik", "Conductive"),
          "shred": ("Aşındırma", "Shred"), "slow": ("Yavaşlatma", "Slow"), "mana_mark": ("Mana İşareti", "Mana Mark")}
BODY = {"hunter": ("Avcı", "Hunter"), "piercer": ("Delici", "Piercer"), "executioner": ("Cellat", "Executioner"),
        "ricochet": ("Sekme", "Ricochet"), "prism": ("Prizma", "Prism"), "current": ("Akım", "Current"),
        "sentinel": ("Nöbetçi", "Sentinel"), "bell": ("Çan", "Bell"), "trapper": ("Kapan", "Trapper"), "resonance": ("Rezonans", "Resonance"),
        "marker": ("İşaretçi", "Marker"), "rhythm": ("Ritim", "Rhythm"), "harvest": ("Hasat", "Harvest"), "disruptor": ("Bozucu", "Disruptor")}
GROUP = {("hunter", "piercer", "executioner"): ("Nişancı kuleleri", "Marksman towers"),
         ("ricochet", "prism", "current"): ("Çoklu atış kuleleri", "Multi-shot towers"),
         ("sentinel", "bell", "trapper", "resonance"): ("Kuşatma kuleleri", "Siege towers"),
         ("marker", "rhythm", "harvest", "disruptor"): ("Özel kuleler", "Special towers")}
ELEM = {"electric": ("Elektrik", "Electric"), "ice": ("Buz", "Ice"), "fire": ("Ateş", "Fire"), "water": ("Su", "Water")}
STAT = {  # (tr noun, en noun)
    "damage": ("hasarı", "damage"), "area_radius": ("alan yarıçapı", "area radius"), "attack_speed": ("saldırı hızı", "attack speed"),
    "dot_duration": ("süresi", "duration"), "dot_max_stacks": ("en çok yığın sayısı", "max stacks"),
    "field_duration": ("zemin alanı süresi", "ground-field duration"), "field_radius": ("zemin alanı yarıçapı", "ground-field radius"),
    "status_duration": ("durum süresi", "status duration"), "rune_power": ("rün gücü", "rune power"), "range": ("menzili", "range"),
    "crit_chance": ("kritik şansı", "crit chance"), "crit_mult": ("kritik hasarı", "crit damage"),
    "chain_bounces": ("sekme sayısı", "bounces"), "body_targets": ("delip geçtiği hedef sayısı", "pierced targets"),
    "support_potency": ("Destek kulelerinin gücü", "Support tower potency"), "mana_income": ("Mana geliri", "Mana income"),
    "v3_slow_potency": ("yavaşlatma gücü", "slow strength"), "v3_freeze_duration": ("donma süresi", "freeze duration"),
    "v3_chain_hop_power": ("sekme gücü", "bounce power"), "v3_golem_hp": ("golem canı", "golem HP"),
    "v3_electric_vs_wet_damage": ("ıslak düşmanlara hasarı", "damage to wet enemies"),
    "v3_hydrostatic_head_damage": ("Su Basıncı hasarı", "Water Pressure damage"),
    "v3_shred_potency": ("aşındırma gücü", "shred strength"), "v3_wind_gather_radius": ("toplama yarıçapı", "gather radius"),
    "v3_summon_period": ("düşüş aralığı", "strike interval"), "v3_chain_pierce_power": ("sekme ve delme gücü", "bounce and pierce power"),
}


def pct(v, tr):
    p = round(v * 100, 1)
    s = ("%g" % abs(p)).replace(".", "," if tr else ".")
    sign = "+" if p >= 0 else "−"
    return f"{sign}\u2060%\u2060{s}" if tr else f"{sign}{s}\u2060%"


def flat(v, tr):
    s = ("%g" % abs(v)).replace(".", "," if tr else ".")
    return ("+" if v >= 0 else "−") + s


def who(f, tr):
    """The subject a small node changes, from its effect filter."""
    i = 0 if tr else 1
    if "body" in f:
        g = GROUP.get(tuple(f["body"]))
        names = ", ".join(BODY[b][i] for b in f["body"] if b in BODY)
        return f"{g[i]} ({names})" if g else names
    if "mechanic" in f:
        return "Delici kulelerin mermisi" if tr else "Piercing towers' bolt"
    if f.get("dot") and "status" in f:
        s = STATUS[f["status"]][i]
        return f"{s} tikinin" if tr else f"{s} tick"
    if f.get("dot"):
        return "Bütün tiklerin (yanma, zehir, kanama)" if tr else "All ticks (burn, poison, bleed)"
    if "status" in f:
        s = STATUS.get(f["status"], (f["status"], f["status"]))[i]
        return f"{s}" if tr else s
    if "rune" in f:
        r = FAM[f["rune"]][i]
        return f"{r} rünlerinin" if tr else f"{r} runes'"
    if "element" in f:
        e = ELEM[f["element"]][i]
        return f"{e} vuruşlarının" if tr else f"{e} hits'"
    return ""


SPECIAL = {  # small/stat nodes whose sentence reads better hand-made: {stat: (tr, en)} with {v}
    "catalogue_capacity": ("Kale tezgâhına {v} ürün yuvası.", "{v} stall slot in the castle bazaar."),
    "v3_castle_max_hp": ("Kale her koşuya {v} canla fazla başlar.", "The castle starts every run with {v} HP."),
    "v3_start_mana": ("Her koşuya {v} mana fazla başlarsın.", "Start every run with {v} mana."),
    "v3_start_stones": ("Her koşuya {v} taş fazla başlarsın.", "Start every run with {v} stones."),
    "v3_start_artifact_rerolls": ("Başlangıç eseri seçiminde {v} yenileme.", "{v} reroll at the starting-artifact pick."),
    "v3_event_extra_choice": ("Kale mektuplarında {v} ek seçenek: kaynak topla.", "{v} extra choice in castle letters: gather resources."),
    "showcase_extra": ("Tüccarın vitrinine {v} sandık.", "{v} chest in the merchant's showcase."),
    "trade_open_price": ("Gezgin tüccar ürününü tezgâha ekleme fiyatı {v}.", "Price of adding a travelling product to your stall {v}."),
    "shop_price": ("Bütün tüccar fiyatları {v}.", "All merchant prices {v}."),
    "v3_combine_fee": ("Rün birleştirme ücreti {v}.", "Rune combine fee {v}."),
    "v3_graft_fee": ("Aşı ücreti {v}.", "Graft fee {v}."),
    "v3_body_combine_fee": ("Kule gövdesi birleştirme ücreti {v}.", "Tower body combine fee {v}."),
    "v3_rune_pierce_targets": ("Delen rün vuruşları {v} hedefi daha deler.", "Piercing rune hits pierce {v} more target."),
    "v3_cold_stacks_per_hit": ("Her buz isabeti {v} Soğuk yığını ekler.", "Each ice hit adds {v} Cold stack."),
    "v3_bleed_intensity_add": ("Kanama yoğunluğu {v}.", "Bleed intensity {v}."),
    "v3_stone_fragments_add": ("Taş isabeti {v} kaya parçası saçar.", "Stone hits throw {v} more fragment."),
    "v3_hive_beetles_add": ("Kovan {v} böcek daha çıkarır.", "Hives release {v} more beetle."),
}

HAND = {  # notables / keystones (match the node data; TREE.md tables)
    "FIRE_N1": ("Yanan düşman ölünce 1 karo içindeki düşmanlara 2 yığın Yanma bulaşır.", "A burning enemy that dies spreads 2 Burn stacks to enemies within 1 tile."),
    "FIRE_KEY": ("Yanma artık yığılmaz: tek yığın ×2,5 hasar verir.", "Burn no longer stacks: a single stack deals ×2.5 damage."),
    "ICE_N1": ("Donmuş düşman ölünce 3 buz parçası saçar; her biri isabetin yarısı kadar vurur.", "A frozen enemy that dies bursts into 3 shards, each hitting for half."),
    "ICE_KEY": ("Donma eşiği 3 Soğuk yığını düşer; donma süresi yarıya iner.", "Freeze needs 3 fewer Cold stacks; freezes last half as long."),
    "WATER_N1": ("Su boşalmasının yarıçapı ×1,4.", "Water discharge radius ×1.4."),
    "WATER_KEY": ("Her su isabeti ıslatır ve İletken iz bırakır; su hasarı ×0,6.", "Every water hit soaks and leaves a Conductive trail; water damage ×0.6."),
    "ELECTRIC_N1": ("Elektriğin ilk sekmesi iki hedefe çatallanır.", "Electricity's first bounce forks into two targets."),
    "ELECTRIC_KEY": ("Sekme sayısı ×2; her sekmenin gücü %30 düşer.", "Bounces ×2; each bounce loses 30% power."),
    "POISON_N1": ("Zehirli düşman ölünce Zehir yığınları yakındaki 2 düşmana geçer.", "A poisoned enemy that dies passes its Poison stacks to 2 nearby enemies."),
    "POISON_KEY": ("Zehir her yığında zırhı 0,02 Aşındırır; Zehir hasarı ×0,7.", "Poison Shreds armour by 0.02 per stack; Poison damage ×0.7."),
    "BLOOD_N1": ("Yırtılma eşiği %25 düşer.", "Rupture threshold −25%."),
    "BLOOD_KEY": ("Kanama yalnız düşman yürürken işler ama ×2 hasar verir.", "Bleed only ticks while the enemy walks, but deals ×2 damage."),
    "METEOR_N1": ("Meteor düştükten 1 sn sonra yarım hasarlı ikinci bir halka patlar.", "1 s after a meteor lands, a second ring bursts for half damage."),
    "METEOR_KEY": ("Meteor en kalabalık noktaya düşer ve ×1,6 hasar verir.", "Meteors land on the densest spot and deal ×1.6 damage."),
    "VOLCANO_N1": ("Volkan her çağrıda 1 lav sıçraması daha atar.", "Volcanoes throw 1 more lava splash per call."),
    "VOLCANO_KEY": ("Volkan kalıcı olur; çağrı aralığı ×2.", "Volcanoes become permanent; call interval ×2."),
    "STONE_N1": ("Aşınmış düşmanlar arasında çatlak açılır; isabetin yarısı kadar vurur.", "Cracks open between Shredded enemies, hitting for half."),
    "STONE_KEY": ("Taş isabeti 0,4 sn Sersemletir; taş kulesinin saldırı hızı ×0,7.", "Stone hits Stun for 0.4 s; stone towers attack ×0.7 as fast."),
    "GOLEM_N1": ("Golemin her 3. adımı 1,2 karo içini Yavaşlatır.", "Every 3rd golem step Slows everything within 1.2 tiles."),
    "GOLEM_KEY": ("Golem yolu tıkar; canı ×3, hasarı ×0,4.", "Golems block the road; HP ×3, damage ×0.4."),
    "WIND_N1": ("Rüzgârın topladığı düşmanlar 1 sn Islak sayılır.", "Enemies gathered by wind count as Wet for 1 s."),
    "WIND_KEY": ("Toplama gücü ×2; rüzgâr hasarı ×0,5.", "Gather strength ×2; wind damage ×0.5."),
    "HIVE_N1": ("Böcekler aynı hedefe saldırır ve ×1,3 hasar verir.", "Beetles focus one target and deal ×1.3 damage."),
    "HIVE_KEY": ("Kovan tek bir dev böcek çıkarır: canı ve ısırığı ×4.", "Hives release one giant beetle: HP and bite ×4."),
    "LIGHT_N1": ("Işın her 4. saldırıda 3 ışına bölünür.", "Every 4th attack the beam splits into 3."),
    "LIGHT_KEY": ("Işın tek hedefi sonsuz deler; Kamaşma kalkar.", "The beam pierces endlessly through one line; no more Blind."),
    "MANA_N1": ("Mana İşareti taşıyan düşman ölünce +3 mana.", "+3 mana when a Mana Marked enemy dies."),
    "MANA_KEY": ("Mana rünü her vuruşta 5 mana harcar ve ×2 hasar verir.", "Mana runes spend 5 mana per hit and deal ×2 damage."),
    "TW_MARK_N1": ("Nişancı kulelerinin kritik isabeti hedefi 2 sn işaretler; işaretliye ×1,15 hasar.", "Marksman crits mark the target for 2 s; marked enemies take ×1.15 damage."),
    "TW_MULTI_N1": ("Çoklu atış kuleleri her isabet zincirinde %5 hızlanır (en çok 5 kez).", "Multi-shot towers gain 5% speed per hit chain (up to 5 times)."),
    "TW_SIEGE_N1": ("Kuşatma kulelerinin isabeti 0,3 sn Yavaşlatır.", "Siege tower hits Slow for 0.3 s."),
    "TW_SUP_N1": ("İki Destek kulesi aynı saldırganı besliyorsa o saldırgan ×1,15 hasar verir.", "An attacker fed by two Support towers deals ×1.15 damage."),
    "MERCH_N1": ("Her haritada bir gezgin tüccar daha gelir.", "One more travelling merchant comes every map."),
    "EV_N1": ("Şampiyonun eser teklifinde 1 kart daha.", "One more card in the champion's artifact offer."),
    "EV_N2": ("Yükseltideki kuleler +1 menzil kazanır.", "Towers on high ground gain +1 range."),
}

MERCHANT = {"smith": ("Demirci", "Smith"), "runesmith": ("Rün Ustası", "Rune Master"), "packer": ("Paketçi", "Packer"), "keeper": ("Eser Bekçisi", "Artifact Keeper")}
EVGROUP = {"temple": ("Tapınak", "Temple"), "mine": ("Maden", "Mine"), "blood": ("Kan", "Blood")}
ELEMENTS = {"rune_spring": ("rün pınarı", "rune spring"), "mana_crystal": ("mana kristali", "mana crystal"), "old_foundation": ("eski temel", "old foundation"),
            "rock_ridge": ("kaya sırtı", "rock ridge"), "gate": ("geçit", "gate"), "current_stone": ("akım taşı", "current stone"),
            "ash_ground": ("kül toprağı", "ash ground"), "elemental_terrain": ("elemental araziler", "elemental terrain")}
SUPPORT_OLD = {"support_core": ("Çekirdek", "Core"), "support_pulse": ("Nabız", "Pulse"), "support_horizon": ("Ufuk", "Horizon"),
           "support_director": ("Yön Taşı", "Lodestone"), "support_seal": ("Çember Mührü", "Circle Seal"), "support_accumulator": ("Biriktirici", "Accumulator"),
           "support_resonator": ("Alan Rezonatörü", "Field Resonator"), "support_twin": ("İkiz", "Twin"), "support_crossing": ("Kavşak", "Crossing"),
           "support_tracker": ("İz Sürücü", "Tracker"), "support_weaver": ("Bağ Dokuyucu", "Bond Weaver"), "support_threshold": ("Eşik", "Threshold"),
           "support_sacrifice": ("Fedakârlık", "Sacrifice"), "support_constellation": ("Takımyıldız", "Constellation")}


_SB = json.loads((ROOT / "data" / "supporter_bodies_v1.json").read_text(encoding="utf-8"))
SUPPORT = {k: (v.get("tr", k), v.get("en", k)) for k, v in _SB.get("bodies", _SB).items() if isinstance(v, dict)}


def unlock_text(u, tr):
    i = 0 if tr else 1
    t, v = u["type"], u["value"]
    if t == "cap":
        parts = []
        for k, x in v.items():
            x = int(x)
            if k == "max_rune_grade": parts.append(f"Rünler G{x}'e kadar birleşir" if tr else f"Runes combine up to G{x}")
            elif k == "max_graft_depth": parts.append(f"aşı derinliği {x} kat" if tr else f"graft depth {x}")
            elif k == "max_body_grade": parts.append(f"Kule gövdeleri G{x}'e kadar birleşir" if tr else f"Tower bodies combine up to G{x}")
        txt = ", ".join(parts)
        return (txt[:1].upper() + txt[1:] + ".") if parts else ""
    if t == "rune_family":
        n = FAM[v][i]
        return f"{n} rünü açılır: tezgâhta satılır, zanaatta kullanılır." if tr else f"Unlocks the {n} rune: sold at the stall, usable in crafting."
    if t == "body":
        n = BODY.get(v, (v, v))[i]
        return f"{n} kulesi açılır: tezgâhta ve tüccarlarda çıkar." if tr else f"Unlocks the {n} tower: it appears at the stall and merchants."
    if t == "body_group":
        names = ", ".join(SUPPORT.get(b, BODY.get(b, (b, b)))[i] for b in v)
        return f"Açılan kuleler: {names}." if tr else f"Unlocks towers: {names}."
    if t == "merchant":
        n = MERCHANT.get(v, (v, v))[i]
        return f"{n} gezgin tüccarı haritalarda gelebilir." if tr else f"The {n} travelling merchant can visit."
    if t == "event_group":
        vs = v if isinstance(v, list) else [v]
        names = " ve ".join(EVGROUP[x][0] for x in vs) if tr else " and ".join(EVGROUP[x][1] for x in vs)
        return f"{names} mektupları gelmeye başlar." if tr else f"{names} letters start to arrive."
    if t == "map_element":
        vs = v if isinstance(v, list) else [v]
        names = ", ".join(ELEMENTS.get(x, (x, x))[i] for x in vs)
        return f"Haritalarda çıkabilir: {names}." if tr else f"Can appear on maps: {names}."
    return ""


def small_text(n, tr):
    lines = []
    for e in n.get("effects", []):
        stat, kind, v, f = e["stat"], e.get("kind", "inc"), float(e.get("per_rank", 0)), e.get("filter", {})
        val = pct(v, tr) if kind in ("inc", "more") or stat in ("crit_chance", "crit_mult") else flat(v, tr)
        if stat in SPECIAL:
            lines.append(SPECIAL[stat][0 if tr else 1].format(v=val))
            continue
        noun = STAT.get(stat, (stat, stat))[0 if tr else 1]
        subj = who(f, tr)
        if stat in ("support_potency", "mana_income"):
            lines.append(f"{noun} {val}." if tr else f"{noun} {val}.")
        elif stat == "dot_duration" and f.get("status"):
            s = STATUS[f["status"]][0 if tr else 1]
            lines.append(f"{s} süresi {val}." if tr else f"{s} duration {val}.")
        elif stat == "dot_duration":
            lines.append(f"Bütün tik süreleri {val}." if tr else f"All tick durations {val}.")
        elif stat == "dot_max_stacks":
            s = STATUS[f["status"]][0 if tr else 1]
            lines.append(f"{s} en çok yığın sayısı {val}." if tr else f"{s} max stacks {val}.")
        elif stat in ("v3_slow_potency", "v3_shred_potency"):
            lines.append((f"{STATUS[f['status']][0]} gücü {val}.") if tr else f"{STATUS[f['status']][1]} strength {val}.")
        elif stat == "status_duration" and f.get("status"):
            s = STATUS[f["status"]][0 if tr else 1]
            lines.append(f"{s} süresi {val}." if tr else f"{s} duration {val}.")
        elif stat == "status_duration":
            lines.append(f"Bütün durum süreleri {val}." if tr else f"All status durations {val}.")
        elif subj:
            lines.append(f"{subj} {noun} {val}." if tr else f"{subj} {noun} {val}.")
        else:
            cap = noun[:1].upper() + noun[1:]
            lines.append(f"Bütün {noun} {val}." if tr else f"All {noun} {val}.")
    return " ".join(lines)


def main():
    data = json.loads(DATA.read_text(encoding="utf-8"))
    keys = {}
    for n in data["nodes"]:
        nid = n["id"]
        tr_parts, en_parts = [], []
        if nid in HAND:
            tr_parts.append(HAND[nid][0]); en_parts.append(HAND[nid][1])
        elif n["kind"] == "small":
            tr_parts.append(small_text(n, True)); en_parts.append(small_text(n, False))
        u = n.get("unlock")
        if isinstance(u, dict):
            tr_parts.append(unlock_text(u, True)); en_parts.append(unlock_text(u, False))
        if nid == "ROOT":
            tr_parts.append("Ağacın kökü: her şey buradan büyür."); en_parts.append("The tree's root: everything grows from here.")
        tr_s = " ".join(p for p in tr_parts if p).strip()
        en_s = " ".join(p for p in en_parts if p).strip()
        if tr_s:
            keys[f"ft_{nid}_desc"] = {"tr": tr_s, "en": en_s}
    words = {
        "ft_per_rank": ("derece başına", "per rank"), "ft_rank": ("Derece {a}/{b}", "Rank {a}/{b}"),
        "ft_now_next": ("Şu an {now} · sonraki derece {next}", "Now {now} · next rank {next}"),
        "ft_need_parent": ("Önce bağlı taşlardan birini al: {names}", "First take a connected stone: {names}"),
        "ft_run_active": ("Koşu sürerken ağaç değişmez", "The tree cannot change during a run"),
        "ft_mechanic_cost": ("+ 1 mekanik hakkı", "+ 1 mechanic right"),
        "ft_kind_small": ("Güç taşı", "Power stone"), "ft_kind_notable": ("Önemli taş", "Notable stone"),
        "ft_kind_keystone": ("Anahtar taş — kolunda yalnız bir tane", "Keystone — one per arm"),
        "ft_kind_mechanic": ("Mekanik", "Mechanic"), "ft_kind_root": ("Başlangıç", "Start"),
    }
    for k, (t, e) in words.items():
        keys[k] = {"tr": t, "en": e}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(keys, ensure_ascii=False, indent=1), encoding="utf-8")
    subprocess.run([sys.executable, str(ROOT / "tools" / "locale_put.py"), str(OUT)], check=True)
    print(f"{len(keys)} faith tree text keys")


if __name__ == "__main__":
    main()
