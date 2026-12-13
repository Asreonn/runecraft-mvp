# Oyun içi metin cilası, TR + EN (13 Ara 2026)

İstek (asrin): "Bütün [metinleri] oyundaki açıklamaları daha iyi hale getir, özellikle otomatik oluşacak rün crafting yazılarını 2 dilde de elle ayarla."

## Ne değişti
- `production/text/RUNECRAFT_TEXTS.json` kitabında **837 metin** elden geçirildi ve `tools/text_book.py import` ile oyuna aktarıldı (`scripts/locale/{tr,en}.json`, `data/artifacts_v3.json`, kilit: `production/text/book_lock.json`).
- Kategori dağılımı: mekanikler 134, rünler 88, arayüz 152, inanç 133, eserler 108, olaylar 100, düşmanlar 44, kuleler 20, tüccarlar 20, giriş 19, yapılar 13, mühürler 6.
- Terim sözlüğü ve yazım kuralları: `production/text/GLOSSARY.md`.

## Rün crafting (otomatik açıklama) nasıl düzeldi
Craft açıklaması `scripts/rune_describe.gd` ile şablonlardan kurulur; kod değişmedi, şablonlar (`templates.*`, `elements.*`, `statuses.*`, `families.*`, `verbs.*`, `status_ops.*`) ve rün metinleri (`runes.*`) iki dilde elle yazıldı.
- Element ve durum adları cümle içinde de büyük harf: "8 ateş hasarı" → "8 Ateş hasarı", "elektrik yükü etkisini" → "Yük etkisini".
- "konak / Ev sahibi / host" → "ana rün / host rune", "verici / donör / donor" → "aşı rünü / grafted rune".
- "%40 hasarını verir" → "hasarının %40 kadarını verir"; "her basınç için" → "her basınç puanı için".
- Kristal: "%X mana taşı şansı" yanlıştı (birikim, şans değil) → "Mana Taşı ilerlemesine %X ekler".
- Islaklık: "daha az Soğuk Donma başlatır" → "Donma için daha az Soğuk yığını gerekir".
- Golem: "taban can / base health" → "temel can / base HP" (testin istediği "zero health" ve "canı biterse" korundu).
- Delme EN: "Pierces 1 more enemies" → "Pierces up to 1 more enemies…"; TR "En çok N ek düşmanı … deler".
- İngilizce ABD yazımı (armor, center, favor, traveling, neighbor, license).

Örnek (golden, golem3, TR):
- Önce: "Element konaktan gelir: fiziksel." / "sonraki konak darbesini %25 güçlendirir"
- Sonra: "Element ana ründen gelir: Fiziksel." / "ana rünün sonraki isabeti %25 güçlenir"

## Ad değişiklikleri (oyuncunun gördüğü)
- Taş yeteneği "Sendeletme / Stagger" → "Sarsıcı Vuruş / Concussive Blow" (etki adı EN "Concussion"); fiil "sersemletir / stuns".
- Durumlar EN: Illumination, Hold, Prime, Death Watch, Swarm Focus, Charge (TR Yük), Stun (TR Sersemletme).
- Aileler: Zincir Sekmesi / Chain Jump, Her N. Tetik / Every Nth Trigger, Golem/Kovan/Volkan Çağrısı (Call), Mana Emme, Çoklu Atış, Çatlak Hattı.
- Tüccar "Paketçi / Packer" → "Paket Tüccarı / Pack Merchant"; "Holy relic" → "Sacred Relic"; "Extra Link" → "Extra Jump"; "Destekçiler" → "Destek Kuleleri".

## Araç ve test düzeltmeleri
- `tools/text_book.py`: `import`, noktalı locale anahtarlarında (`verbs["carrier.entity_attack"]`) KeyError veriyordu; en uzun eşleşen anahtarı alacak şekilde düzeltildi.
- `tools/meta/trees_v3.py` ve `trees_v3_locale.py`: kitaptaki 32 yeni ST3 metni üreticinin kaynak tablolarına da yazıldı, yoksa `--check` "stale" diyordu.
- `tests/fixtures/craft_explain/golden.json`: 19 tarif × 2 dil yeni şablonlara göre yeniden üretildi (Python ile, şablon eşleme yoluyla).

## Çalıştırılanlar (Godot olmayan ortamda)
- `python3 tools/text_book.py check`: hata yok (import sonrası 0 fark).
- Geçen: test_text_book, test_trees_v3 (1299/1299), test_crafting_v4, test_crafting_v4_130_matrix (130/130), test_golem_defense, test_v3_stats, test_meta_artifacts, test_faith_tree ve diğer Python testleri.
- Çalışmayan (ortam): Godot gerektirenler (test_artifacts Godot parity, test_graft_modes, test_balance_tools, test_phase2_policy, vfx testleri), eksik varlık dosyası olanlar (test_unity_mesh_to_obj, test_model_audit), test_profile_bot. Bunlar metinle ilgili değil.

## PC tarafında yapılacaklar
1. Godot testleri: `test_craft_explain.gd` (golden), `test_golem_defense.gd`, `test_artifact_texts.gd`.
2. Golden'ı Godot ile doğrula: `godot --headless --path . --script res://tools/craft_golden_dump.gd -- --out tests/artifacts/golden-new.json` ve `tests/fixtures/craft_explain/golden.json` ile karşılaştır.
3. Panelde uzunluk: `text_book.py check` 16 uzama uyarısı verdi (ör. `ui.ft_stat_field_radius`, `ui.ev3_curse_bloody_road_effect`); ekranda taşma var mı bak.

## asrin'in kararları uygulandı (1f671445, GLOSSARY.md)
- Kör etme = **Kamaşma** (EN Blind): `ui.support_status_blind` zaten "Kamaşma"; `data/keywords_v1.json` TR anahtar kelimesi "Körlük" → "Kamaşma" (takma ad "kamaşmış" eklendi).
- **Taşıyıcı ≠ ana rün**: `templates.incompatible` yine "'{carrier}' taşıyıcısıyla uyumsuz" / "incompatible with the '{carrier}' carrier" (önceki cilada "tetik" yapmıştım, geri aldım). "ana rün / host rune" geçen 17 şablonun hepsi rünün kendisini anlatıyor, taşıyıcı yerine kullanılmıyor. `ui.structure_empty` EN "the table's base" → "the host rune on the table".
- `GLOSSARY.md`: asrin'in karar bölümü başta, metin cilası sözlüğü altında; terim tablosuna "taşıyıcı / carrier" satırı eklendi.
- `ui.st3_SZE1` "Yük Taşıyıcı", `ui.st3_SE5` "Efsane Taşıyıcısı" (eski Uzmanlık ağacı, v3'te görünmüyor) olduğu gibi bırakıldı.

## Not
- `tools/vnext/locale_vnext.py --check` bu değişiklikten önce de "differs" diyordu; dokunulmadı.
