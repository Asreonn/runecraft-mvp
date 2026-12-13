#!/usr/bin/env python3
"""ST3 skill trees v3: UI / effect-text strings (TR + EN) for ui/meta_trees_view.gd and scripts/meta/tree_text.gd.
Node and sector names come from tools/meta/trees_v3.py. Idempotent: python3 tools/meta/trees_v3_locale.py"""
import argparse
import json
import os
from pathlib import Path

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
P = lambda *a: os.path.join(ROOT, *a)

L = {
    # top bar / actions
    "st3_level": ("Seviye {n}", "Level {n}"),
    "st3_level_row": ("Oyuncu seviyesi", "Player level"),
    "st3_xp": ("{a} / {b} XP → seviye {next}", "{a} / {b} XP → level {next}"),
    "st3_xp_max": ("En yüksek seviye", "Max level"),
    "st3_xp_gain": ("+{n} XP · +{p} Lütuf puanı", "+{n} XP · +{p} Grace points"),
    "st3_grace_points": ("Lütuf puanı: {n}", "Grace points: {n}"),
    "st3_completion": ("Lütuf %{n} tamam", "Grace {n}% complete"),
    "st3_hrp_budget": ("KRP {a} / {b} (kazanılan {earned})", "HRP {a} / {b} (earned {earned})"),
    "st3_reset_all": ("Tümünü sıfırla", "Reset all"),
    "st3_end_run": ("Koşuyu bitir", "End run"),
    "st3_fit": ("Sığdır", "Fit"),
    "st3_buy": ("Aç", "Unlock"),
    "st3_alloc": ("Puan ver", "Allocate"),
    "st3_refund": ("Geri al", "Refund"),
    "st3_refund_branch": ("Dalıyla geri al ({n})", "Refund branch ({n})"),
    "st3_tree_spec": ("Uzmanlık", "Specialization"),
    "st3_tree_grace": ("Lütuf", "Grace"),
    "st3_tier_small": ("küçük", "small"),
    "st3_tier_notable": ("önemli", "notable"),
    "st3_tier_keystone": ("kilit taşı", "keystone"),
    "st3_cost_hrp": ("{n} KRP", "{n} HRP"),
    "st3_cost_gp": ("{n} Lütuf puanı", "{n} Grace points"),
    "st3_start_open": ("başlangıçta açık", "open from the start"),
    "st3_owned_start": ("Başlangıçtan açık", "Open from the start"),
    "st3_owned_bought": ("Açıldı", "Unlocked"),
    "st3_owned_legacy": ("Eski kayıttan açık (ücretsiz)", "Kept from the old save (free)"),
    "st3_hint_buy": ("Açmak için çift tık / Enter", "Unlock: double-click / Enter"),
    "st3_hint_alloc": ("Puan vermek için çift tık / Enter", "Allocate: double-click / Enter"),
    "st3_hint_refund": ("Geri almak için sağ tık / Delete (ücretsiz)", "Refund: right-click / Delete (free)"),
    "st3_more": ("{v} (çarpan)", "{v} (multiplicative)"),
    # refusal reasons
    "st3_err_unknown": ("Bilinmeyen düğüm", "Unknown node"),
    "st3_err_parent": ("Önce bağlı düğümlerden birini seç: {nodes}", "Allocate a connected node first: {nodes}"),
    "st3_err_requirement": ("Deneyim gerekli: {missing}", "Experience needed: {missing}"),
    "st3_err_points": ("Lütuf puanı yetmiyor ({have}/{need}) — seviye atla", "Not enough Grace points ({have}/{need}) — level up"),
    "st3_err_owned": ("Zaten açık", "Already unlocked"),
    "st3_err_root": ("Merkez taş her zaman seçili", "The center stone is always allocated"),
    "st3_err_budget": ("KRP yetmiyor ({need}/{have})", "Not enough HRP ({need}/{have})"),
    "st3_err_disconnected": ("Seçili bir komşu düğüm gerekli", "Needs an active neighboring node"),
    "st3_err_exclusive": ("{other} ile birlikte seçilemez", "Cannot be combined with {other}"),
    "st3_err_feature": ("Lütuf kilidi gerekli: {feature}", "Needs the Grace unlock: {feature}"),
    "st3_err_rune": ("Bu yapıda {rune} rünü havuzda değil", "{rune} is not in this build's rune pool"),
    "st3_err_pool_tag": ("Bu yapıda {tag} rünü kalmıyor", "No {tag} rune left in this build"),
    "st3_err_derived": ("{node}: {stat} en az {need} olmalı (bu değişiklikle {have})", "{node}: {stat} must stay ≥ {need} (this change: {have})"),
    "st3_err_active": ("Zaten seçili", "Already allocated"),
    "st3_err_not_active": ("Seçili değil", "Not allocated"),
    "st3_err_refund_orphans": ("Önce buna bağlı düğümleri geri al: {nodes}", "Refund the nodes that depend on it first: {nodes}"),
    "st3_err_run_active": ("Koşu sürüyor, yapı kilitli. Koşunun bitmesini bekle ya da Koşuyu bitir.", "A run is in progress, so the build is locked. Wait for the run to end or use End run."),
    # requirement lines
    "st3_req_feature": ("Gerekir: {v} (Lütuf)", "Requires: {v} (Grace)"),
    "st3_req_rune": ("Gerekir: havuzda {v} rünü", "Requires: {v} rune in the pool"),
    "st3_req_pool_tag": ("Gerekir: havuzda {v} rünü", "Requires: a {v} rune in the pool"),
    "st3_req_grace": ("Gerekir: {v}", "Requires: {v}"),
    "st3_req_derived_artifact_slots": ("Gerekir: {v} eser yuvası (Lütuf + Uzmanlık)", "Requires: {v} relic slots (Grace + Specialization)"),
    "st3_req_stat": ("Deneyim: {stat} ≥ {v}", "Experience: {stat} ≥ {v}"),
    "st3_req_excludes": ("Dışlar: {v}", "Excludes: {v}"),
    "st3_d_artifact_slots": ("eser yuvası", "relic slots"),
    # preview
    "st3_pv_artifact_slots": ("Eser yuvası: {a} → {b}", "Relic slots: {a} → {b}"),
    "st3_pv_legendary_capacity": ("Efsanevi eser sınırı: {a} → {b}", "Legendary relic limit: {a} → {b}"),
    "st3_pv_tower_limit": ("Kule sınırı: {a} → {b}", "Tower limit: {a} → {b}"),
    "st3_pv_excluded": ("Havuzdan çıkar: {v}", "Removed from pools: {v}"),
    "st3_pv_stat": ("{stat}: {a} → {b}", "{stat}: {a} → {b}"),
    # unlock lines
    "st3_un_rune_family": ("{v} rünü açılır (tüccar, paket, ödül)", "Unlocks the {v} rune (merchants, packs, rewards)"),
    "st3_un_body": ("{v} kule gövdesi açılır", "Unlocks the {v} tower body"),
    "st3_un_rarity": ("{v} kule gövdeleri çıkabilir", "{v} tower bodies can appear"),
    "st3_un_max_rune_grade": ("Rün derecesi en çok {v}", "Rune grade up to {v}"),
    "st3_un_max_body_grade": ("Kule derecesi en çok {v}", "Tower grade up to {v}"),
    "st3_un_max_graft_depth": ("Aşı derinliği {v}", "Graft depth {v}"),
    "st3_un_artifacts": ("Kutsal Eserler açılır ({v})", "Sacred Relics unlock ({v})"),
    "st3_un_artifact_slots": ("Eser yuvası: {v}", "Relic slots: {v}"),
    "st3_un_artifact_rarity": ("{v} eserler düşebilir", "{v} relics can drop"),
    "st3_un_artifact_group": ("Eser ailesi: {v}", "Relic family: {v}"),
    "st3_un_merchant": ("Tüccar: {v} haritada çıkar", "Merchant: {v} appears on maps"),
    "st3_un_merchant_hosts": ("Kaleye katılabilen tüccar: {v}", "Merchants hosted at the castle: {v}"),
    "st3_un_feature": ("Özellik: {v}", "Feature: {v}"),
    "st3_un_flag": ("{v}", "{v}"),
    # modifier lines
    "st3_fx_damage": ("{v} hasar", "{v} damage"),
    "st3_fx_dot_duration": ("{v} süreli hasar süresi", "{v} DoT duration"),
    "st3_fx_dot_tick_rate": ("{v} tik hızı", "{v} tick rate"),
    "st3_fx_dot_max_stacks": ("{v} en çok yığın", "{v} max stacks"),
    "st3_fx_area_radius": ("{v} alan yarıçapı", "{v} area radius"),
    "st3_fx_field_radius": ("{v} zemin alanı yarıçapı", "{v} ground field radius"),
    "st3_fx_field_duration": ("{v} zemin alanı süresi", "{v} ground field duration"),
    "st3_fx_status_duration": ("{v} durum süresi", "{v} status duration"),
    "st3_fx_threshold_reduce": ("Eşiği {v} düşürür (en az 2; tek vuruşa inmez)", "Reduces threshold by {v} (minimum 2; never one hit)"),
    "st3_fx_crit_chance": ("{v} kritik şansı", "{v} crit chance"),
    "st3_fx_crit_chance_set": ("Kritik şansı {v} (kritik yok)", "Crit chance {v} (no crits)"),
    "st3_fx_crit_mult": ("{v} kritik çarpanı", "{v} crit multiplier"),
    "st3_fx_crit_dot": ("{v} kritik yığın çarpanı (süreli hasar)", "{v} crit stack multiplier (DoT)"),
    "st3_fx_crit_status": ("{v} kritik durum süresi bonusu", "{v} crit status-duration bonus"),
    "st3_fx_graft_crit": ("Aşı (ikincil) hasarı da saldırının kritiğini paylaşır", "Graft (secondary) damage also shares the attack's crit"),
    "st3_fx_attack_speed": ("{v} saldırı hızı", "{v} attack speed"),
    "st3_fx_range": ("{v} menzil (karo)", "{v} range (tiles)"),
    "st3_fx_rune_power": ("{v} rün gücü", "{v} rune power"),
    "st3_fx_tower_limit_set": ("En çok {v} kule", "At most {v} towers"),
    "st3_fx_tower_cost": ("{v} kule maliyeti", "{v} tower cost"),
    "st3_fx_chain_range": ("{v} zincir menzili", "{v} chain range"),
    "st3_fx_chain_bounces": ("{v} zincir sekmesi", "{v} chain jump"),
    "st3_fx_support_potency": ("{v} destek gücü (destek kuleleri)", "{v} support potency (supporter towers)"),
    "st3_fx_support_radius": ("{v} destek kapsaması (karo)", "{v} support coverage (tiles)"),
    "st3_fx_body_targets": ("{v} sekme / delme / bölünme hedefi", "{v} bounce / pierce / split target"),
    "st3_fx_shop_first_discount": ("{v} indirim: her dalga, her tüccardan ilk alımda", "{v} off your first purchase from each merchant each wave"),
    "st3_fx_shop_rerolls": ("{v} yenileme hakkı (tüccar başına, dalga başına)", "{v} reroll (per merchant, per wave)"),
    "st3_fx_shop_offer_lock": ("{v} teklif yenilemede sabitlenebilir", "{v} offer can be locked during a reroll"),
    "st3_fx_shop_quality": ("{v} tüccar seviyesi (kalite zarı için)", "{v} merchant level for the quality roll"),
    "st3_fx_shop_price": ("{v} tüccar fiyatı", "{v} merchant prices"),
    "st3_fx_artifact_slots": ("{v} eser yuvası", "{v} relic slot"),
    "st3_fx_legendary_capacity": ("{v} efsanevi eser sınırı", "{v} legendary relic limit"),
    "st3_fx_artifact_power": ("{v} eser etkisi", "{v} relic effects"),
    "st3_fx_artifact_luck": ("{v} eser nadirlik şansı", "{v} relic rarity luck"),
    "st3_fx_artifact_common_weight": ("{v} sıradan eser ağırlığı", "{v} common relic weight"),
    "st3_fx_mana_income": ("{v} rün manası", "{v} rune mana"),
    "st3_fx_kill_mana": ("{v} öldürme manası", "{v} kill mana"),
    "st3_fx_rune_pool_exclude": ("{v} rünleri bu yapıda hiçbir havuzda çıkmaz (Lütuf kilidi kalır)", "{v} runes leave every pool of this build (Grace unlock stays)"),
    # stat names for the preview
    "st3_s_damage": ("Hasar", "Damage"), "st3_s_dot_duration": ("Süreli hasar süresi", "DoT duration"),
    "st3_s_dot_tick_rate": ("Tik hızı", "Tick rate"), "st3_s_dot_max_stacks": ("Ek yığın", "Extra stacks"),
    "st3_s_area_radius": ("Alan yarıçapı", "Area radius"), "st3_s_field_radius": ("Zemin yarıçapı", "Field radius"),
    "st3_s_field_duration": ("Zemin süresi", "Field duration"), "st3_s_status_duration": ("Durum süresi", "Status duration"),
    "st3_s_threshold_reduce": ("Eşik", "Threshold"), "st3_s_crit_chance": ("Ek kritik şansı", "Extra crit chance"),
    "st3_s_crit_mult": ("Ek kritik çarpanı", "Extra crit multiplier"), "st3_s_crit_dot": ("Kritik yığın", "Crit stack"),
    "st3_s_crit_status": ("Kritik durum", "Crit status"), "st3_s_attack_speed": ("Saldırı hızı", "Attack speed"),
    "st3_s_range": ("Menzil", "Range"), "st3_s_rune_power": ("Rün gücü", "Rune power"), "st3_s_tower_cost": ("Kule maliyeti", "Tower cost"),
    "st3_s_chain_range": ("Zincir menzili", "Chain range"), "st3_s_chain_bounces": ("Zincir sekmesi", "Chain jumps"),
    "st3_s_body_targets": ("Ek hedef", "Extra targets"), "st3_s_shop_first_discount": ("İlk alım indirimi", "First-purchase discount"),
    "st3_s_shop_rerolls": ("Yenileme", "Rerolls"), "st3_s_shop_offer_lock": ("Sabit teklif", "Locked offers"),
    "st3_s_shop_quality": ("Kalite seviyesi", "Quality level"), "st3_s_shop_price": ("Fiyat", "Prices"),
    "st3_s_artifact_power": ("Eser etkisi", "Relic effects"), "st3_s_artifact_luck": ("Eser şansı", "Relic luck"),
    "st3_s_artifact_common_weight": ("Sıradan eser", "Common relics"), "st3_s_mana_income": ("Rün manası", "Rune mana"),
    "st3_s_kill_mana": ("Öldürme manası", "Kill mana"),
    # effect flags (existing run effects)
    "st3_flag_tower_long_aim": ("Mermi uçarken hedefi ölürse menzildeki yeni bir hedefe bir kez yönelir", "If a bolt's target dies mid-flight, it turns once to a new target in range"),
    "st3_flag_tower_no_empty_shot": ("Mermi varmadan menzilden çıkacak hedefe değil, menzilde kalacak birine atar", "Shoots a target that will stay in range, not one that will have left it"),
    "st3_flag_tower_first_threat": ("İlk elit çıkınca bir kule ona kilitlenir", "When the first elite appears, one tower locks onto it"),
    "st3_flag_tower_command_post": ("Rezonans auraları +1 karo daha uzanır", "Resonance auras reach +1 tile farther"),
    "st3_flag_merchant_see_missing": ("Sahip olmadığın rünler tekliflerde öne çıkar", "Runes you do not own are favored in offers"),
    "st3_flag_merchant_narrow_specialty": ("En çok sahip olduğun iki rün ailesi öne çıkar", "Your two most-owned rune families are favored"),
    "st3_flag_merchant_offer_tag": ("Yenilerken iki rün ailesinden birini seçebilirsin", "When rerolling, you can pick one of two rune families"),
    "st3_flag_artifact_focus": ("Odak eserin etkisi ×1,2; diğerleri ×0,95", "Focus relic effect ×1.2; the others ×0.95"),
    "st3_flag_target_run_default": ("Koşu için varsayılan hedef önceliği", "A run-wide default target priority"),
    "st3_flag_target_bulk_change": ("Dalga öncesi tüm kulelerin önceliğini birlikte değiştir", "Change every tower's priority at once before a wave"),
    "st3_flag_target_poison_modes": ("Zehir kuleleri: eşiğe yakın / taze hedef kipleri", "Poison towers: near-threshold / fresh target modes"),
    # filter words
    "st3_w_dot": ("süreli hasar", "DoT"), "st3_w_hit": ("vuruş", "hits"), "st3_w_native": ("doğal rün", "native rune"),
    "st3_w_graft": ("aşı", "graft"), "st3_w_summon": ("çağrı", "summon"),
    "st3_w_status_burn": ("Yanma", "Burn"), "st3_w_status_poison": ("Zehir", "Poison"), "st3_w_status_bleed": ("Kanama", "Bleed"),
    "st3_w_status_cold": ("Soğuk", "Cold"), "st3_w_status_charge": ("Yük", "Charge"), "st3_w_status_wet": ("Islaklık", "Wet"),
    "st3_w_status_counter": ("Sayaç", "Counter"),
    "st3_w_element_ice": ("Buz", "Ice"), "st3_w_element_electric": ("Elektrik", "Electric"),
    "st3_w_unit_rune": ("rün ürünleri", "rune products"), "st3_w_unit_tower": ("kule gövdesi ürünleri", "tower body products"),
    "st3_w_mechanic_bounce": ("Sekme", "Bounce"), "st3_w_mechanic_pierce": ("Delme", "Pierce"), "st3_w_mechanic_split": ("Prizma", "Split"),
    "st3_w_tag_summon": ("çağrı (Volkan, Golem, Kovan)", "summon (Volcano, Golem, Hive)"),
    "st3_w_feature_shop_reroll": ("Pazar Yenileme", "Market Reroll"), "st3_w_feature_targeting": ("Nişan Talimatları", "Targeting Orders"),
    "st3_w_feature_speed5": ("5× Hız", "5× Speed"),
    "st3_w_rarity_legendary": ("Efsanevi", "Legendary"), "st3_w_artifacts_common": ("sıradan", "common"),
    "st3_w_artifact_rarity_rare": ("Nadir", "Rare"), "st3_w_artifact_rarity_epic": ("Destansı", "Epic"), "st3_w_artifact_rarity_legendary": ("Efsanevi", "Legendary"),
    "st3_w_artifact_group_basic": ("temel (basit + ekonomi)", "basic (simple + economy)"), "st3_w_artifact_group_combat": ("savaş", "combat"),
    "st3_w_artifact_group_fire": ("kor ustalığı", "ember mastery"), "st3_w_artifact_group_chain": ("zincir ustalığı", "chain mastery"),
    "st3_w_artifact_group_poison": ("zehir ustalığı", "poison mastery"), "st3_w_artifact_group_graft": ("aşı ustalığı", "graft mastery"),
    "st3_w_artifact_group_tower": ("kule ustalığı", "tower mastery"),
    "st3_w_merchant_rune_trader": ("Rün Taciri", "Rune Trader"), "st3_w_merchant_tower_architect": ("Kule Mimarı", "Tower Architect"),
    "st3_w_merchant_relic_dealer": ("Eser Sahafı", "Relic Dealer"), "st3_w_merchant_gambler": ("Kumarbaz", "Gambler"),
    "st3_w_flag_targeting_policies": ("Kule başına hedef önceliği (ilk / son / en güçlü / en zayıf)", "Per-tower target priority (first / last / strongest / weakest)"),
    "st3_w_flag_merchant_relic_dealer": ("Eser Sahafı haritada çıkabilir", "The Relic Dealer can appear on maps"),
    "merchant_join_locked": ("Tüccar ağırlamak için Lütuf düğümü gerekir: Kale Konukluğu", "Hosting merchants needs the Grace node Castle Hosting"),
}
RUNES = {"fire": ("Ateş", "Fire"), "water": ("Su", "Water"), "electric": ("Elektrik", "Electric"), "ice": ("Buz", "Ice"),
         "poison": ("Zehir", "Poison"), "stone": ("Taş", "Stone"), "wind": ("Rüzgâr", "Wind"), "light": ("Işık", "Light"),
         "blood": ("Kan", "Blood"), "meteor": ("Meteor", "Meteor"), "volcano": ("Volkan", "Volcano"), "golem": ("Golem", "Golem"),
         "hive": ("Kovan", "Hive"), "mana": ("Mana", "Mana")}
BODIES = {"hunter": ("Avcı", "Hunter"), "ricochet": ("Sekme", "Ricochet"), "prism": ("Prizma", "Prism"), "sentinel": ("Nöbetçi", "Sentinel"),
          "piercer": ("Delici", "Piercer"), "marker": ("İşaretçi", "Marker"), "resonance": ("Rezonans", "Resonance"), "bell": ("Çan", "Bell"),
          "harvest": ("Hasat", "Harvest"), "trapper": ("Tuzakçı", "Trapper"), "rhythm": ("Ritim", "Rhythm"), "current": ("Akıntı", "Current"),
          "disruptor": ("Bozucu", "Disruptor"), "executioner": ("Cellat", "Executioner")}
for r, (tr, en) in RUNES.items():
    L["st3_w_rune_family_" + r] = (tr, en)
    L["st3_w_rune_" + r] = (tr, en)
for b, (tr, en) in BODIES.items():
    L["st3_w_body_" + b] = (tr, en)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify generated locale values without writing")
    args = parser.parse_args()
    stale = []
    for i, lang in enumerate(("tr", "en")):
        relative = f"scripts/locale/{lang}.json"
        path = Path(P(relative))
        document = json.loads(path.read_text(encoding="utf-8"))
        changed = {key: values[i] for key, values in L.items() if document["ui"].get(key) != values[i]}
        if not changed:
            continue
        if args.check:
            stale.append(f"{relative} ({len(changed)} keys)")
        else:
            document["ui"].update(changed)
            path.write_text(json.dumps(document, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    if stale:
        parser.exit(1, "Stale generated ST3 locale: " + ", ".join(stale) + "\n")
    print("st3 strings:", len(L))


if __name__ == "__main__":
    main()
