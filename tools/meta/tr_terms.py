"""Turkish game terms for the Grace Tree / Specialization node texts (2026-11-20).

The GDD (docs/design/archive/GDD_Lutuf_Uzmanlik_v1.md) is written in design Turkish with English jargon (Grade, Rare, event,
merchant, build, stack, …). The game shows `name_tr` / `text_tr` to players, so tools/meta/import_gdd.py runs every node
text through `apply` (the GDD stays the design source, unchanged). Terms follow the game locale (scripts/locale/tr.json:
Sıradan/Sıra Dışı/Nadir/Destansı/Efsanevi, Üşütme, yığın, koşu, tüccar, eser, aşı). Order matters: the suffixed and
multi-word forms come before the bare word. Ability/ids in backticks are design notes, not player text.
"""
import re

RULES = [
    # design-note identifiers
    (r" \(`tower_class_id` registry'den\)", ""),
    (r"`charm_seller` gibi mevcut id eşleştirmesinden doğrulanan", "mevcut tüccar türleriyle doğrulanan"),
    (r"\*\*max_stacks\*\* değerine", "**yığın tavanına**"),
    # grade / rarity
    (r"Kule Grade ", "Kule Derecesi "),
    (r"\bGrade (I|II|III|IV|V)\b", r"Derece \1"),
    (r"\bgrade alanlarını", "derece alanlarını"),
    (r"rün/grade", "rün/derece"),
    (r"\bLegendary\b", "Efsanevi"),
    (r"\bEpic\b", "Destansı"),
    (r"\bepic\b", "destansı"),
    (r"\bRare\b", "Nadir"),
    (r"\brare'dir\b", "nadirdir"),
    (r"\brare\b", "nadir"),
    (r"\bCommon\b", "Sıradan"),
    (r"Efsanevi Mimarlık Defteri", "Efsanevi Kule Defteri"),     # DT19 next to DT14 "Efsanevi Mimari": a distinct name
    (r"Efsanevi Broker", "Efsanevi Simsar"),
    (r"Bastion Gövdesi", "Burç Gövdesi"),
    # statuses / mechanics
    (r"Chill/Freeze", "Üşütme/Donma"),
    (r"\bChill\b", "Üşütme"),
    (r"\bFreeze\b", "Donma"),
    (r"DoT Ritmi", "Süreli Hasar Ritmi"),
    (r"\bDoT\b", "süreli hasar"),
    (r"damage tick", "hasar tiki"),
    (r"\bTick\b", "Tik"),
    (r"tetik/damage-source grafiğini DevMode telemetrisiyle", "tetik/hasar kaynağı grafiğini Geliştirici Modu ölçümleriyle"),
    (r"damage-source", "hasar kaynağı"),
    (r"combat telemetry HUD'da", "savaş ölçüm göstergesinde"),
    (r"Stack threshold'a", "Yığın eşiğine"),
    (r"status stack threshold'u", "durum yığını eşiğini"),
    (r"cap/threshold", "tavan/eşik"),
    (r"threshold'a", "eşiğe"),
    (r"threshold'u", "eşiği"),
    (r"\bStack\b", "Yığın"),
    (r"\bstack\b", "yığın"),
    (r"status/elementin", "durumun/elementin"),
    (r"status'u", "durumu"),
    (r"\bstatus\b", "durum"),
    (r"komşuluk/range", "komşuluk/menzil"),
    (r"boss/elite", "boss/seçkin"),
    # crafting graph
    (r"Host event ↔ donor ability", "Ana olay ↔ donör yetenek"),
    (r"host event", "ana olay"),
    (r"host kök olayının", "ana kök olayının"),
    (r"event'lerinin", "olaylarının"),
    (r"event'leri", "olayları"),
    (r"event'inin", "olayının"),
    (r"event'ine", "olayına"),
    (r"event'ini", "olayını"),
    (r"event'in", "olayın"),
    (r"event'i", "olayı"),
    (r"event'e", "olaya"),
    (r"\bevent\b", "olay"),
    (r"\bGraft\b", "Aşı"),
    (r"\bgraft\b", "aşı"),
    (r"ile craft edilmiş", "ile aşılanmış"),
    (r"\bCraft\b", "Zanaat"),
    (r"\bcraft\b", "zanaat"),
    (r"\bsummon\b", "çağrı"),
    # economy / world
    (r"merchant'ı", "tüccarı"),
    (r"rün/merchant/POI", "rün/tüccar/POI"),
    (r"\bmerchant\b", "tüccar"),
    (r"tag'iyle", "etiketiyle"),
    (r"tag'ine", "etiketine"),
    (r"tag'leri", "etiketleri"),
    (r"tag'ler", "etiketler"),
    (r"tag'i", "etiketi"),
    (r"artifact slotunu", "eser yuvasını"),
    (r"\bslot yerine", "yuva yerine"),
    (r"\bslot\b", "yuva"),
    (r"\bspawn garantisi", "çıkma garantisi"),
    (r"drop ağırlığını", "düşme ağırlığını"),
    (r"drop bonusu", "düşme bonusu"),
    (r"drop kilidini", "düşme kilidini"),
    (r"drop havuzu", "ödül havuzu"),
    (r"drop çarpanı", "düşme çarpanı"),
    (r"kesin drop", "kesin düşme"),
    (r"görev/biome", "görev/biyom"),
    (r"\bbiome\b", "biyom"),
    (r"build'de", "dizilimde"),
    (r"build'e", "dizilime"),
    (r"\bbuild\b", "dizilim"),
    (r"cooldown'lu", "bekleme süreli"),
    (r"\bcooldown\b", "bekleme süresi"),
    (r"run'ları", "koşuları"),
    (r"run'daki", "koşudaki"),
    (r"run'da", "koşuda"),
    (r"\bRun\b", "Koşu"),
    (r"\brun\b", "koşu"),
]
_COMPILED = [(re.compile(p), r) for p, r in RULES]

# English words that must not survive in player-facing Turkish (checked by tests/python/test_meta_trees.py)
FORBIDDEN = re.compile(r"\b(Grade|Rare|Epic|Legendary|Common|Bastion|Chill|Freeze|DoT|craft|Craft|build|stack|Stack|cooldown|"
                       r"event|merchant|threshold|status|damage|donor ability|host|Host|tag|spawn|drop|slot|summon|"
                       r"telemetry|DevMode|biome|[Rr]un)\b")


def apply(text: str) -> str:
    for pat, rep in _COMPILED:
        text = pat.sub(rep, text)
    return text
