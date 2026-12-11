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
        "ricochet": ("Sekme", "Ricochet"), "prism": ("Prizma", "Prism"), "current": ("Akıntı", "Current"),
        "sentinel": ("Nöbetçi", "Sentinel"), "bell": ("Çan", "Bell"), "trapper": ("Tuzakçı", "Trapper"), "resonance": ("Rezonans", "Resonance"),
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
    "support_potency": ("Destek kulelerinin gücü", "Support tower potency"), "mana_income": ("Rün dönüşümünden mana", "Mana rune conversion income"),
    "v3_slow_potency": ("yavaşlatma gücü", "slow strength"), "v3_freeze_duration": ("donma süresi", "freeze duration"),
    "v3_chain_hop_power": ("sekme gücü", "bounce power"), "v3_golem_hp": ("golem canı", "golem HP"),
    "v3_electric_vs_wet_damage": ("ıslak düşmanlara hasarı", "damage to wet enemies"),
    "v3_hydrostatic_head_damage": ("Su Basıncı hasarı", "Water Pressure damage"),
    "v3_shred_potency": ("aşındırma gücü", "shred strength"), "v3_wind_gather_radius": ("toplama yarıçapı", "gather radius"),
    "v3_summon_period": ("düşüş aralığı", "strike interval"), "v3_chain_pierce_power": ("sekme ve delme gücü", "bounce and pierce power"),
}


def who(f, tr):
    """The subject a small node changes, from its effect filter."""
    i = 0 if tr else 1
    if "body" in f:
        g = GROUP.get(tuple(f["body"]))
        names = ", ".join(BODY[b][i] for b in f["body"] if b in BODY)
        return f"{g[i]} ({names})" if g else names
    if "mechanic" in f:
        return "Rünlerin ve gövdelerin" if tr else "Rune and body shots’"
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

HAND = {
    'FIRE_N1': ('Yanan düşman ölünce {e0_radius_tiles} karo içindeki düşmanlara {e0_stacks} Yanma yığınına kadar bulaştırır.', 'A burning enemy that dies spreads up to {e0_stacks} Burn stacks within {e0_radius_tiles} tile.'),
    'FIRE_KEY': ('Yanma en çok {e0_max_stacks} yığın tutar ve ×{e1_factor} hasar verir.', 'Burn holds {e0_max_stacks} stack and deals ×{e1_factor} damage.'),
    'ICE_N1': ('Buz rününün dondurduğu düşman ölünce {e0_count} parça saçar. Her parça ×{e0_hit_mult} hasar verir.', 'An enemy frozen by Ice releases {e0_count} shards on death, each at ×{e0_hit_mult} damage.'),
    'ICE_KEY': ('Donma eşiği en çok {e0_value} düşer. Donma süresi ×{e1_factor}.', 'Freeze needs up to {e0_value} fewer Cold stacks. Freeze duration ×{e1_factor}.'),
    'WATER_N1': ('Su boşalmasının yarıçapı ×{e0_factor}.', 'Water decompression radius ×{e0_factor}.'),
    'WATER_KEY': ('Su isabetleri ıslatır ve İletken iz bırakır. Su hasarı ×{e1_factor}.', 'Water hits apply Wet and leave a Conductive trail. Water damage ×{e1_factor}.'),
    'ELECTRIC_N1': ('Elektrik zincirinin ilk sekmesi {e0_targets} hedefe çatallanır.', 'The first Electric chain jump forks to {e0_targets} targets.'),
    'ELECTRIC_KEY': ('Sekme sayısı ×{e0_factor}. Sekme başına aktarılan güç ×{e1_factor}.', 'Jumps ×{e0_factor}. Power passed on per jump ×{e1_factor}.'),
    'POISON_N1': ('Zehirli düşman ölünce yığınları yakındaki {e0_targets} düşmana kadar geçer. Zehir tik hasarı ×{e0_tick_mult}.', 'Poisoned enemies spread their stacks to up to {e0_targets} nearby enemies on death. Poison tick damage ×{e0_tick_mult}.'),
    'POISON_KEY': ('Zehir yığın başına zırhı ek {e0_pp} aşındırır. Zehir hasarı ×{e1_factor}.', 'Poison shreds an extra {e0_pp} of armor per stack. Poison damage ×{e1_factor}.'),
    'BLOOD_N1': ('Yırtılma eşiği ×{e0_factor}.', 'Rupture threshold ×{e0_factor}.'),
    'BLOOD_KEY': ('Kanama doğal yürüyüşte işler ve ×{e1_factor} hasar verir.', 'Bleed ticks on natural movement and deals ×{e1_factor} damage.'),
    'METEOR_N1': ('Meteor düştükten {e0_delay_s} sn sonra ×{e0_dmg_mult} hasarlı bir halka patlar.', '{e0_delay_s} s after impact, a second ring deals ×{e0_dmg_mult} damage.'),
    'METEOR_KEY': ('Meteor en kalabalık noktayı hedefler ve ×{e1_factor} hasar verir.', 'Meteors target the densest group and deal ×{e1_factor} damage.'),
    'VOLCANO_N1': ('Volkan her püskürmede {e0_value} lav sıçraması daha atar.', 'Volcanoes throw {e0_value} more lava splash per eruption.'),
    'VOLCANO_KEY': ('Volkanlar kalıcı olur. Püskürme aralığı ×{e0_period_mult}.', 'Volcanoes become permanent. Eruption interval ×{e0_period_mult}.'),
    'STONE_N1': ('Aşınmış düşmanlar arasındaki çatlak, isabet hasarının ×{e0_hit_mult} kadarını verir.', 'Cracks between Shredded enemies deal ×{e0_hit_mult} of the triggering hit.'),
    'STONE_KEY': ('Taş isabeti {e0_stun_s} sn Sersemletir. Taş kuleleri ×{e1_factor} hızla saldırır.', 'Stone hits Stun for {e0_stun_s} s. Stone towers attack ×{e1_factor} as fast.'),
    'GOLEM_N1': ('Golem yürüdüğü her {e0_every_steps} karoda {e0_radius_tiles} karo içini Yavaşlatır.', 'Every {e0_every_steps} tiles a golem walks, it Slows enemies within {e0_radius_tiles} tiles.'),
    'GOLEM_KEY': ('Golemler düşmanların ilerleyişini engeller. Can ×{e1_factor}, hasar ×{e2_factor}.', 'Golems stop enemies advancing past them. HP ×{e1_factor}, damage ×{e2_factor}.'),
    'WIND_N1': ('Rüzgârın çektiği düşmanlar {e0_wet_s} sn Islak olur.', 'Enemies pulled by Wind become Wet for {e0_wet_s} s.'),
    'WIND_KEY': ('Toplama gücü ×{e0_factor}. Rüzgâr hasarı ×{e1_factor}.', 'Gather strength ×{e0_factor}. Wind damage ×{e1_factor}.'),
    'HIVE_N1': ('Kovan böcekleri aynı hedefe saldırır ve ×{e0_dmg_mult} hasar verir.', 'Hive beetles focus one target and deal ×{e0_dmg_mult} damage.'),
    'HIVE_KEY': ('Kovan {e0_count} dev böcek çıkarır. Can ×{e0_hp_mult}, ısırık ×{e0_dmg_mult}.', 'Hives release {e0_count} giant beetle. HP ×{e0_hp_mult}, bite ×{e0_dmg_mult}.'),
    'LIGHT_N1': ('Her {e0_every} Işık saldırısında {e0_beams} ışın çıkar.', 'Fire {e0_beams} beams every {e0_every} Light attacks.'),
    'LIGHT_KEY': ('Işık delmesi, menzilinde hedef sayısıyla sınırlanmaz. Kamaşma kalkar.', 'Light pierces any number of targets within its pierce range. Removes Blind.'),
    'MANA_N1': ('Mana İşaretli düşman ölünce +{e0_value} mana.', '+{e0_value} mana when a Mana Marked enemy dies.'),
    'MANA_KEY': ('Mana rünü, {e0_mana_per_hit} mana harcayabildiği isabetlerde ×{e1_factor} hasar verir.', 'Mana rune hits deal ×{e1_factor} damage when they can spend {e0_mana_per_hit} mana.'),
    'TW_MARK_N1': ('Nişancı kritikleri hedefi {e0_dur_s} sn işaretler. İşaretli düşman ×{e0_dmg_mult} hasar alır.', 'Marksman crits mark for {e0_dur_s} s. Marked enemies take ×{e0_dmg_mult} damage.'),
    'TW_MULTI_N1': ('Çoklu atış kuleleri isabet başına +%{e0_per_stack_pct} hız kazanır. En çok {e0_max_stacks} yığın.', 'Multi-shot towers gain +{e0_per_stack_pct}% attack speed per hit, up to {e0_max_stacks} stacks.'),
    'TW_SIEGE_N1': ('Kuşatma kulesi isabetleri {e0_dur_s} sn Yavaşlatır.', 'Siege tower hits Slow for {e0_dur_s} s.'),
    'TW_SUP_N1': ('İki Destek kulesinin beslediği saldırgan ×{e0_dmg_mult} hasar verir.', 'An attacker fed by two Support towers deals ×{e0_dmg_mult} damage.'),
    'MERCH_N1': ('Her haritaya {e0_value} gezgin tüccar daha gelir.', '{e0_value} more travelling merchant visits each map.'),
    'EV_N1': ('Şampiyonun eser teklifinde {e0_value} kart daha.', '{e0_value} more card in the champion’s artifact offer.'),
    'EV_N2': ('Yükseltideki kuleler +{e0_value} karo menzil kazanır.', 'Towers on high ground gain +{e0_value} tiles of range.'),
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
        return f"{n} rünü açılır: tezgâh ve tüccar havuzlarına katılır." if tr else f"Unlocks the {n} rune: joins stall and merchant pools."
    if t == "body":
        n = BODY.get(v, (v, v))[i]
        return f"{n} kulesi açılır: gövde havuzlarına katılır." if tr else f"Unlocks the {n} tower: it joins the body pools."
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
        if v == ["ash_ground"]:
            return ("Kül toprağı açılır. Yanındaki zemin alanları ×{ash_duration} uzun sürer." if tr
                    else "Unlocks Ash Ground. Nearby ground fields last ×{ash_duration} as long.")
        vs = v if isinstance(v, list) else [v]
        names = ", ".join(ELEMENTS.get(x, (x, x))[i] for x in vs)
        return f"Haritalarda çıkabilir: {names}." if tr else f"Can appear on maps: {names}."
    return ""


def small_text(n, tr):
    lines = []
    for index, e in enumerate(n.get("effects", [])):
        stat, kind, f = e["stat"], e.get("kind", "inc"), e.get("filter", {})
        unit = "pct" if kind in ("inc", "more") else "pp" if stat == "crit_chance" else "flat"
        val = "{e%d_%s}" % (index, unit)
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
            lines.append(f"Süreli durum etkilerinin süresi {val}." if tr else f"Timed status duration {val}.")
        elif subj:
            lines.append(f"{subj} {noun} {val}." if tr else f"{subj} {noun} {val}.")
        else:
            cap = noun[:1].upper() + noun[1:]
            lines.append(f"Bütün {noun} {val}." if tr else f"All {noun} {val}.")
    if int(n.get("ranks", 1)) > 1:
        suffix = " derece başına." if tr else " per rank."
        lines = [line.rstrip(".") + suffix for line in lines]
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
        "ft_kind_keystone": ("Anahtar taş", "Keystone"),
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
