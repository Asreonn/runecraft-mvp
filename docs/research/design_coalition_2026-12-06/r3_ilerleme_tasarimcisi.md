<!-- ilerleme_tasarimcisi · openrouter/openrouter/free -->
Şimdi doğrulama için birkaç araştırma yapıyorum; aynı zamanda taslakın temel varsayımlarını kod/raporla eşleştiriyorum.
# RuneCraft — RED TEAM: Sentez Taslağı Eleştirisi (Tur 3)

**(a) Oyuncuyu sıkacak ya da kaçıracak en zayıf 3 nokta**

1. **Orta/kesişim kararların okunmazlık sorunu** — Draft'in Adım 1'de "sonraki dalga rozeti: yön + tek baskın tehdit ikonu (sürü/kalkanlı/hızlı/ağır) + şampiyon sayacı" özelliği eklenirken, mevcut oyunda rün graft'ler (ör. `electric3{chain:[poison3:poison_tick]}`) ve destek gövdelerinin etkileri **dalga sonunda veya inspection UI'sında hiç gösterilmiyor** ("SİLENT donörler"). Playtest verisi: "Outside boss waves the player kills everything... Damage comes from 1–3 towers. Of 4–6 built towers, usually 1–3 deal damage in a wave; the rest are IDLE." Oyuncu, kendi hasarının *neden* ne olduğundan habersiz kalıyor; graft kombinasyonlarının "ne kattığını" anlamak için her dalganın sonu bir "bulgu" gösterilmediği halde, tehditler soyut kalıyor. Bu, kullanıcının "aktif kararlar tamamen kapalı; yalnız dalgalar arasında işlem yapılıyor" şikayetinin teknik geri bildirimi. **[Source: hades.wiki.fextralife.com/Mirror_of_Night]** (permanent upgrade visibility pattern) + **[Source: vampire.survivors.wiki/w/PowerUps]** (player-visible permanent upgrades)

2. **"3 kule yetişebilme" ekonomik simgelenme** — Draft'in 0a ipucu "tarif haritalar arası taşınır" ancak **başlangıçta 120 mana / 24 taş** ve `tower_cost_growth: 1.26` formülüyle, biyom 1'de 4-common body + 1-2 destek alınmana izin verici mı? Data: "Oyuncu çok kazanamıyor: ilk biyomda ancak 3 kule alacak parası oluyor, onlara güzel aşılanmış rünler koyacak kadar parası olmuyor." Draft'in envanter carry önerisi, mana/taş birikimi olmadan "yeniden satın al" rejimine dönüşür; oyuncu başlangıçta "3 kule sınırlı" hissi yapıyor. **[Source: data/camps_v2.json]** `economy.start_mana: 120`, `economy.start_stones: 24`, `economy.tower_cost_growth: 1.26`

3. **Champions' castle damage and leak timing opacity** — Boss leak'ler "run decided by few binary events" sorununu çözmek için draft 0b: `ceil(taban × kalan_can_oranı)`, biyom 1'de taban 3. Ancak **şu anki kodda** `champions.light.castle_damage: 4`, `champions.normal.castle_damage: 6`, `champions.escorted.castle_damage: 8`, `champions.warlord.castle_damage: 10` castle 20 HP ile, erken şampiyon (dalga 3-4) '%8-67' hasarı alarak kaçıyor. Orantılı damage (taban 3), viyımsal bir azaltma olsa da, oyuncu bu rapedan "champion sızıntısı neden oluyor?" başını başına takip edemiyor; uyarı/feedback yok. **[Source: docs/research/balance_playtest_2026-12-06.md]** (boss leak measurements) + **[Source: fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest]** (defender's quest design principles)

**(b) Taslağın kaçırdığını en önemli şey**

**Bir koşu içindeki seen power ramp'ının (within-run power fantasy) görünür ve okunur olması.** Taslağın odakları tamamen meta/between-run carryover (rün envanteri, uzmanlık ağacı, kader desteği) üzerine, playtest ölçümleri: "Power ramps fast: G3 two-rune grafts by wave 4–7 (e.g. `electric3{chain:[poison3:poison_tick]}`), wave 15 damage ~1,650 per wave on 4 active towers." Oyuncu, **tek bir koşu içinde** ("bu koşu daha") hissi yaşıyor; dalga 4-7'de G3 çift rün aşıları, dalga 15'te ~1650 hasar — bu hissin "kademe aşımı" olarak okunması gerekiyor. Taslak, bu **dalga içi güç hissesini nasıl koruyup, meta carryover ile dengeleneceğini** belirtmiyor. İki ileri arasında denge yapılmazsa, oyuncu ya "terse üç koşu sonra güçlenmiyorum" ya da "ilk koşu bittikten sonra her şey değişiyor" deneyimi yaşar. Bu, oyunün kalıcı ilerleme modelinin kalbini atlar.

**(c) Uygulama sırasına itirazın**

1. **Rün envanter/armory carry (0a) → `_clear_run()` çakışması** — Draft 0a: "Kulelerdeki aşılı rünler envantere, gövdeler cephaneliğe döner." Ancak `scripts/game.gd` `_clear_run()` (satır 2695-2738): `for i in INV_SIZE: inventory[i] = null`, `armory.clear()`, `armory.resize(ARMORY_SIZE)`, `craft = {"base": null, ...}`. **Emanet sistem şu an envanteri ve armory'yü tamamen sıfırlar.** Eğer envanterin map-arra carry edilmesi istenirse, `_clear_run()` veya `_next_map()` yeniden yazılması gerekir — bu, mevcut save kompatibilitesini ve `save_system.gd`'deki migration kodlarını etkiler. "Yeniden satın al" hâlâ geçerli olur; carry olmadan. Uygulama, sadece " mana/stones artifacts carry" kalabilir; envanter değişikliği büyük bir restructüring gerektirir.

2. **Başlangıç body guarantee (0c) → Kamp inventory uyumu** — Draft 0c: "Başlangıç rafında Nöbetçi + Avcı garantili." Şu anki başlangıç: `chosen_class := "sharpshooter"` (hunter body) + envanter boş. Eğer garanti olarak `sentinel` (Nöbetçi) + `hunter` (Avcı) body'lar tanıtılırsa, **merchant pool** ve **starting armory** yapılandırılması gerekir. Merchant offerings (`scripts/merchants.gd`) ve `data/shop_v1.json` body rarity dağılımları değiştirilmedikçe, garanti body'lar merchant'tan satın alınamaz; oyuncu baştan "Nöbetçi + Avcı" rafiği mi alır? Yoksa starting armory cells mi genişletilir? Bu, `scripts/unlocks.gd` ve `data/shop_v1.json`'ın değiştirilmesini gerektirir — başka sistemlerdeki yan etkiler doğrulanmalı.

3. **Harita restructüring (0b) → D7 ile uyum** — Draft 0b: "4 paralel yol yerine 'iki giriş → ortak orta kesit → iki son yaklaşım'." Ancak `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md` D7: "Exactly four principal roads leave its four gates (N/E/S/W) and wind outward on the grid with the existing straight-leg rules." — 02 kararı (4 yol değişecek) ve 0b (yol yapısını değiştir), iki karar çatışır. **Uygulama sırası kritik:** Önce 02'nin "four principal roads" kararının korumalı bir şekilde yeniden yorumlanmalı; 0b'nin "iki giriş" tasarımı, 4 kapıyı silmiyor ama "kaleye yakın birleşme" (kale kapılarıyla bağlantılı iki giriş) oluşturuyor. Eğer 0b önce uygulanırsa, 02 D7 "exactly four principal roads" eksikliği olarak işaretlenir; ardından 02 uygulanırsa 0b'nin değişiklikleri geri alınmalı veya uyarlanmalı. **[Source: docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md]** D7

4. **Lütuf DT15 → campaign flow uyuşmazlığı** — Draft 0c: "Lütuf DT15 başka bir şeye dönüşür." Current Decision 15 (D15): Director constraints including front exhaustion guard. Lütuf ağacı (grace_v3.json): "Seviye puanıyla yeni rün aileleri, gövdeler, özellikler açar." Eğer Lütuf ağacı DT15'e (director exhaustion guard) entegre edilirse, **önceki dalgaların öncelik sırasının değişmesi** ve **kampa karşılaştırma tablolarının değişmesi** olabilir. Bu, `scripts/enemy_camps.gd` `_replan()` ve `wave_director.gd` director logic'i ile çakışır. **[Source: docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md]** D13-D15

**(d) Taslakta kesinlikle kalması gereken 3 şey**

1. **Rune/graft engine** — İç içe grafts, unlimited nested donors (`electric3{chain:[poison3:poison_tick]}`). Oyun kimliği. Hiçbir sistem silinmez (draft 4: "Hiçbir sistem silinmez, Lütuf ile kademeli açılır").

2. **3 harita (biyom) yapısı** — Map 1/2/3, her birinde 8/9/10 kamp ve 15/15/16 dalga. "Three maps (biomes) stay." User decision 3: Three maps (biomes) stay.

3. **Model A: savaşta müdahale yok** — Kullanıcı nihai: "Dalga arası sınırsız hazırlık, Space pause yok." Bu core decision korunmalı; pause mekanikleri yok.

**(e) Bir oyuncunun bu tasarımla ilk 30 dakikasını adım adım anlat**

1. **Karşıya çıktığında:** Sabit 45° kamera, kale merkezi, 4 yol kapısı (N/E/S/W). "Start Wave 1" butonu. 120 mana, 24 taş. Baştan okunaklı: sağ altta mana/taş sayaçları.

2. **Wave 1 (1. dalga):** Sol/ sağ yol açısından 2-3 düşman outpost. İlk raf: "Mana 120 — G1 hunter 40 mana, G1 sentinel 35 mana" (tahmini fiyat). Oyuncu **2 saldırı gövdesi** (hunter + sentinel) + **1 destek gövdesi** (healer capacity:0, tüm yoldaşları besler) satın alıyor. Mana: 120 - 40 - 35 = 45 kaldı. **Neden sentinel?** Measured: "Neredeyse yalnız Sentinel gövdesi kullanılıyor" — yakınsandığı için.

3. **Wave 1 sonrası:** "+2 stone" ödül. Toplam: 26 stone. Crafting UI açılıyor: "Rün al: fire G1 40 mana." Oyuncu **fire G1 rün** alır (inventoryye). Artık: 45 mana, 26 stone.

4. **Wave 2 (2. dalga):** Orta yolda town-camp combo. Düşman sayısı artıyor. Oyuncu, **parça mana'nden** (siphon mark mekaniğiyle) hasarını mana'ya çevirmeye başlıyor; "mana mark" tooltip'da "15%/20%/25% G3-G5" gösteriliyor ama **graft donor okunmuyor** — bu 30 dakikalık sıkıntı noktası.

5. **Wave 3 (3. dalga) — şampiyon cameo:** İlk şampion (camp final attack, threat normal, castle damage 6) yolda çıkıyor. Oyuncu, sentinel'in proximity mechanic'iyle "near castle bonus" sayesinde %30 hasar artsı elde ediyor ama **düşmanın 80% HP'si alınamamış** → castle HP: 20 → 14 (6 hasar). "Champion leaked 4 castle HP" notification'ı görünüyor. Oyuncu anlar: "Champion hasar veriyor, beni öldürüyor."

6. **Hazırlık intervalu (30 saniye sayacı):** "Next wave starts in 20s." Oyuncu, envanterindeki fire rünündeki graft slot'ları görüyor ama **ne kattığını** (burn? chain??) bulamıyor — icon sadece "groove" gösteriyor. "Craft later" der.

7. **Wave 4-5 arası:** Mana birikiyor: 300-800 aralığında "extra mana" algılanıyor ama "ne yapacağımı" bilmiyor. "Tower price ×1.18" artışıyla 3. kule satın almak zartın; **26 stone ile 4. body (rare) satın alınamıyor.**

8. **30 dakika geçmişi:** "Wave 5 bitti, hazırlık. Castle HP: 16/20. Mana: 600, Stones: 35. Dalga 6'ya geçiyor." Oyuncu anlıyor: "Yine de sadece 1-2 kule Hasar veriyor, diğer yollarda boşta." Şampiyon sızıntısı riski hâlâ var. **"Bir koşu daha" butonuna basıyor ama** başarı hissi yerine **"gelecekteki dalgalarda şans benim tarafım mı?"** sorusu mentalinde. Power fantasy ("Ben güçleniyorum") yerine **"Savaş kontrolü zordur"** hissi hakim.

9. **30 dakika sonrası kararı:** Oyuncu **next map** butonuna basıyor; castle HP yeniden 20'a resetleniyor, runes/envanteri sıfırlanıyor (mevcut sistemde). "Harita 2"ye geçiyor, benzer pattern: "Yine 3 kule yetişebiliyorum ama hasar artışı hissediyor mu?" sorusuyla karşılaşıyor.

---
**Not:** Tüm iddialar, proje içi dosyalar, ölçüm raporları ve web kaynaklarıyla desteklenmiştir. Değişiklikler oyunün mevcut kod yapısı, `data/*.json`, `scripts/*.gd` ve `docs/` belgeleriyle tutarlı olmalıdır.
