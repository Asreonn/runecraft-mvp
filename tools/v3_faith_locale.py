#!/usr/bin/env python3
"""Run v3 faith tree texts (Claude, 2026-12-07): node names + stat labels + view keys from data/meta/faith_tree_v1.json.
Notables / keystones carry their docs/design/run_v3/TREE.md names; small nodes are named from their stat and filter;
mechanics from what they open. Writes only missing ft_* keys into scripts/locale/{tr,en}.json (EN/TR parity)."""
import json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
FAM = {"fire": ("Ateş", "Fire"), "ice": ("Buz", "Ice"), "water": ("Su", "Water"), "electric": ("Elektrik", "Electric"),
       "poison": ("Zehir", "Poison"), "blood": ("Kan", "Blood"), "meteor": ("Meteor", "Meteor"), "volcano": ("Volkan", "Volcano"),
       "stone": ("Taş", "Stone"), "golem": ("Golem", "Golem"), "wind": ("Rüzgâr", "Wind"), "hive": ("Kovan", "Hive"),
       "light": ("Işık", "Light"), "mana": ("Mana", "Mana")}
STATUS = {"burn": ("Yanma", "Burn"), "poison": ("Zehir", "Poison"), "bleed": ("Kanama", "Bleed"), "cold": ("Soğuk", "Cold"),
          "wet": ("Islaklık", "Wet"), "blind": ("Kamaşma", "Blind"), "conductive": ("İletkenlik", "Conductive"),
          "shred": ("Aşındırma", "Shred"), "slow": ("Yavaşlatma", "Slow"), "mana_mark": ("Mana İşareti", "Mana Mark")}
STAT = {"damage": ("Hasar", "Damage"), "area_radius": ("Alan Yarıçapı", "Area Radius"), "attack_speed": ("Saldırı Hızı", "Attack Speed"),
        "body_targets": ("Ek Hedef", "Extra Target"), "catalogue_capacity": ("Çarşı Satırı", "Bazaar Lines"), "chain_bounces": ("Sekme", "Bounces"),
        "crit_chance": ("Kritik Şansı", "Crit Chance"), "crit_mult": ("Kritik Hasarı", "Crit Damage"), "dot_duration": ("Tik Süresi", "Tick Duration"),
        "dot_max_stacks": ("En Çok Yığın", "Max Stacks"), "extra_merchant": ("Ek Tüccar", "Extra Merchant"), "field_duration": ("Alan Süresi", "Field Duration"),
        "field_radius": ("Zemin Alanı", "Ground Field"), "mana_income": ("Mana Geliri", "Mana Income"), "range": ("Menzil", "Range"),
        "rune_power": ("Rün Gücü", "Rune Power"), "shop_price": ("Fiyatlar", "Prices"), "showcase_extra": ("Vitrin Paketi", "Showcase Pack"),
        "status_duration": ("Durum Süresi", "Status Duration"), "support_potency": ("Destek Gücü", "Support Potency"),
        "threshold_reduce": ("Donma Eşiği", "Freeze Threshold"), "trade_open_price": ("Ticaret Açma", "Trade Opening"),
        "v3_bleed_intensity_add": ("Kanama Yoğunluğu", "Bleed Intensity"), "v3_body_combine_fee": ("Gövde Birleştirme Ücreti", "Body Combine Fee"),
        "v3_castle_max_hp": ("Kale Canı", "Castle HP"), "v3_chain_hop_power": ("Sekme Gücü", "Bounce Power"), "v3_chain_pierce_power": ("Sekme ve Delme Gücü", "Chain & Pierce Power"),
        "v3_cold_stacks_per_hit": ("Soğuk Yığını", "Cold Stacks"), "v3_combine_fee": ("Birleştirme Ücreti", "Combine Fee"),
        "v3_electric_vs_wet_damage": ("Islağa Elektrik", "Electric vs Wet"), "v3_event_extra_choice": ("Olay Seçeneği", "Event Choice"),
        "v3_freeze_duration": ("Donma Süresi", "Freeze Duration"), "v3_golem_hp": ("Golem Canı", "Golem HP"), "v3_graft_fee": ("Aşı Ücreti", "Graft Fee"),
        "v3_high_ground_range": ("Yükselti Menzili", "High-Ground Range"), "v3_hive_beetles_add": ("Böcek", "Beetles"),
        "v3_hydrostatic_head_damage": ("Su Basıncı", "Water Pressure"), "v3_rune_pierce_targets": ("Delme", "Pierce"),
        "v3_shred_potency": ("Aşındırma Gücü", "Shred Potency"), "v3_slow_potency": ("Yavaşlatma Gücü", "Slow Potency"),
        "v3_start_artifact_rerolls": ("Başlangıç Eseri Yenileme", "Start Artifact Reroll"), "v3_start_mana": ("Başlangıç Manası", "Start Mana"),
        "v3_start_stones": ("Başlangıç Taşı", "Start Stones"), "v3_stone_fragments_add": ("Kaya Parçası", "Stone Fragments"),
        "v3_summon_period": ("Meteor Sıklığı", "Meteor Period"), "v3_wind_gather_radius": ("Toplama Yarıçapı", "Gather Radius")}
NAMED = {"FIRE_N1": ("Köz Sıçraması", "Ember Burst"), "FIRE_KEY": ("Cehennem", "Inferno"), "ICE_N1": ("Buz Kırığı", "Ice Shards"),
         "ICE_KEY": ("Mutlak Sıfır", "Absolute Zero"), "WATER_N1": ("Basınç Dalgası", "Pressure Wave"), "WATER_KEY": ("Sel", "Flood"),
         "ELECTRIC_N1": ("Çatal Ark", "Forked Arc"), "ELECTRIC_KEY": ("Aşırı Yük", "Overload"), "POISON_N1": ("Salgın", "Plague"),
         "POISON_KEY": ("Asit", "Acid"), "BLOOD_N1": ("Açık Yara", "Open Wound"), "BLOOD_KEY": ("Atardamar", "Artery"),
         "METEOR_N1": ("Artçı Halka", "Aftershock"), "METEOR_KEY": ("Gök Kubbe", "Sky Dome"), "VOLCANO_N1": ("Çift Püskürme", "Double Eruption"),
         "VOLCANO_KEY": ("Kızgın Krater", "Searing Crater"), "STONE_N1": ("Çatlak Hat", "Fracture Line"), "STONE_KEY": ("Granit", "Granite"),
         "GOLEM_N1": ("Deprem Adımı", "Quake Step"), "GOLEM_KEY": ("Kaya Duvar", "Rock Wall"), "WIND_N1": ("Rüzgâr Tüneli", "Wind Tunnel"),
         "WIND_KEY": ("Hortum", "Tornado"), "HIVE_N1": ("Sürü Odağı", "Swarm Focus"), "HIVE_KEY": ("Ana Kovan", "Mother Hive"),
         "LIGHT_N1": ("Prizma", "Prism"), "LIGHT_KEY": ("Güneş Mızrağı", "Sun Spear"), "MANA_N1": ("Kristalleşme", "Crystallise"),
         "MANA_KEY": ("Mana Fırtınası", "Mana Storm"), "TW_MARK_N1": ("Avlanma", "The Hunt"), "TW_MULTI_N1": ("Akış", "Flow"),
         "TW_SIEGE_N1": ("Yer Sarsıntısı", "Tremor"), "TW_SUP_N1": ("Bağ", "Bond"), "MERCH_N1": ("Eski Dost", "Old Friend"),
         "EV_N1": ("Kâhin", "Seer"), "EV_N2": ("Yükseklik Bilgisi", "Height Lore"), "ROOT": ("Merkez", "Centre"),
         "TOWER_ROOT": ("Kuleler", "Towers"), "MERCHANT_ROOT": ("Tüccarlar", "Merchants"), "EVENT_ROOT": ("Olaylar ve Harita", "Events & Map"),
         "TW_SUP_M1": ("Temel Destekler", "Basic Supports"), "TW_SUP_M2": ("Alan Destekleri", "Area Supports"), "TW_SUP_M3": ("Birikim", "Accumulation"),
         "TW_SUP_M4": ("Ustalık", "Mastery"), "TW_SUP_M5": ("Efsane Destekler", "Legendary Supports"),
         "CRAFT_L2": ("Rün G4", "Rune G4"), "CRAFT_L4": ("Rün G5", "Rune G5"), "CRAFT_R1": ("Aşı Derinliği 2", "Graft Depth 2"),
         "CRAFT_R3": ("Gövde G3", "Body G3"), "CRAFT_R4": ("Aşı Derinliği 3", "Graft Depth 3"),
         "EV_M1": ("Eski Temel ve Kaya Sırtı", "Old Foundation & Rock Ridge"), "EV_M2": ("Tapınak Olayları", "Temple Events"),
         "EV_M3": ("Geçit ve Akım Taşı", "Gate & Current Stone"), "EV_M4": ("Maden ve Kan Olayları", "Mine & Blood Events"),
         "EV_M5": ("Elemental Araziler", "Elemental Terrain")}
MERCH = {"smith": ("Demirci", "Smith"), "runesmith": ("Rün Ustası", "Runesmith"), "packer": ("Paketçi", "Packer"), "keeper": ("Eser Bekçisi", "Keeper")}
BODY = {"piercer": ("Delici", "Piercer"), "executioner": ("Cellat", "Executioner"), "ricochet": ("Sekme Gövdesi", "Ricochet"),
        "prism": ("Prizma Gövdesi", "Prism"), "current": ("Akım", "Current"), "bell": ("Çan", "Bell"), "trapper": ("Kapan", "Trapper"),
        "resonance": ("Rezonans", "Resonance"), "marker": ("İşaretçi", "Marker"), "rhythm": ("Ritim", "Rhythm"), "harvest": ("Hasat", "Harvest"),
        "disruptor": ("Bozucu", "Disruptor"), "sentinel": ("Nöbetçi", "Sentinel"), "hunter": ("Avcı", "Hunter")}
UI = {"ft_faith": ("İnanç {n}", "Faith {n}"), "ft_level": ("Seviye {n}", "Level {n}"), "ft_rights": ("Mekanik hakkı {n}", "Mechanics {n}"),
      "ft_reset": ("Sıfırla", "Reset"), "ft_cost": ("{n} İnanç", "{n} Faith"), "ft_unlocks": ("Açar", "Opens"),
      "ft_need_faith": ("İnanç yetmiyor", "Not enough faith"), "ft_need_right": ("Mekanik hakkı yok (İnanç seviyesi atla)", "No mechanic right (gain a faith level)"),
      "ft_one_per_run": ("İki koşu arasında bir yeni mekanik", "One new mechanic between runs"), "ft_unreachable": ("Önce bağlı düğümü al", "Take a connected node first"),
      "ft_one_keystone": ("Bu kolda zaten bir anahtar var", "This arm already has a keystone"), "ft_no_node": ("—", "—"), "ft_maxed": ("Tamamlandı", "Maxed")}

def small_name(n, lang):
    e = (n.get("effects") or [{}])[0]
    st = e.get("stat", ""); f = e.get("filter", {}) or {}
    base = STAT.get(st, (st, st))[lang]
    qual = ""
    if "status" in f and f["status"] in STATUS: qual = STATUS[f["status"]][lang]
    elif "rune" in f and f["rune"] in FAM: qual = FAM[f["rune"]][lang]
    elif "element" in f and f["element"] in FAM: qual = FAM[f["element"]][lang]
    elif f.get("dot") is True: qual = ("Tik", "Tick")[lang]
    if st == "damage" and qual: return f"{qual} {'Hasarı' if lang == 0 else 'Damage'}"
    return f"{qual} {base}".strip() if qual and qual not in base else base

def name(n, lang):
    i = n["id"]
    if i in NAMED: return NAMED[i][lang]
    if i.endswith("_ROOT") and i[:-5].lower() in FAM: return FAM[i[:-5].lower()][lang]
    u = n.get("unlock") or {}
    if n["kind"] == "mechanic":
        t, v = u.get("type"), u.get("value")
        if t == "rune_family": return FAM.get(v, (v, v))[lang]
        if t == "body": return BODY.get(v, (v, v))[lang]
        if t == "merchant": return MERCH.get(v, (v, v))[lang]
    return small_name(n, lang)

def main():
    nodes = json.loads((ROOT / "data/meta/faith_tree_v1.json").read_text())["nodes"]
    for lang, li in (("tr", 0), ("en", 1)):
        path = ROOT / f"scripts/locale/{lang}.json"
        raw = path.read_text(encoding="utf-8")
        data = json.loads(raw)
        ui = data["ui"]
        add = {}
        for n in nodes: add[n["name_key"]] = name(n, li)
        for st, lab in STAT.items(): add["ft_stat_" + st] = lab[li]
        for k, v in UI.items(): add[k] = v[li]
        add = {k: v for k, v in add.items() if k not in ui}
        m = re.search(r'\n(\s*)"ev3_[^"]*": [^\n]*\n', raw)
        ind = m.group(1)
        lines = "".join(f'{ind}{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)},\n' for k, v in add.items())
        raw = raw[:m.start() + 1] + lines + raw[m.start() + 1:]
        json.loads(raw)
        path.write_text(raw, encoding="utf-8")
        print(lang, len(add))

if __name__ == "__main__":
    main()
