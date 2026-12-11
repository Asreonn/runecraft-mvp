> ARCHIVED 2026-12-11: moved from `docs/design/skill_tree_v2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Uzmanlık Ağacı v2 — sade, okunur, gelişim hissi veren ağaç (Claude tasarımı, 22 Kas 2026)
> SUPERSEDED: replaced by ST3 two v3 trees (docs/DECISIONS.md, "İki skill tree v3 — ST3", v2'nin yerini alır) and later docs/design/SKILL_TREE_V4.md. History only; do not implement from this file.

Kullanıcı (22 Kas ~00:10): "Skill tree'deki çoğu şey artefakt olarak oyuna eklenebilir; skill tree daha anlaşılır, basit ve
gelişim hissi vermeli, çok yoğun olmamalı ki göz korkutmasın." Önceki: "path'ler üst üste geçiyor, okunmuyor, eksik/fazla".

## Ölçülen durum (v1)
- Uzmanlık Ağı: **202 düğüm** (5 köken, 65 yol, 104 notable, 28 keystone), 10 sektör, 10 hibrit; yalnız **58 etkinin**
  oyunda karşılığı var (`meta_rules_v1.json` → `spec.ready_effects`), 144 düğüm "planlanan" (etkisiz).
- Ayrıca Lütuf ağacı 143 düğüm. Toplam 345 düğüm → oyuncuyu korkutuyor.
- 58 etkinin çoğu **koşu içi savaş kuralı ince ayarı** (yanma/zincir/zehir/aşı/kule hedefleme kuralları) — bunlar kalıcı
  ağaçta değil, koşuda bulunan **eserler** olarak daha anlamlı (seçim anı, nadirlik, koşu kimliği).

## Uygulanan (23 Kas, Claude — kullanıcı: "skill tree'yi sen düşün")
1. **Ağaç: merkez (U00 Kader Geçidi) + 4 düz dal = 23 düğüm, toplam 37 puan (tavan 48 → ağaç tamamlanabilir).**
   Her dal merkezden tek doğru; maliyet 1→3, son düğüm anahtar taş; kesişen yol yok, hibrit/dışlayıcı grup yok.
   Yeni mekanik eklenmedi: düğümler v1'in **oyunda çalışan** kontrol/bilgi etkileri (aynı kimlikler → ad, metin, etki, kayıt korunur).

   | Dal | Düğümler (merkezden dışa) |
   |---|---|
   | **Komutan** | Açık Hesap · Taktik Değişimi · Uzun Nişan · Boş Atış Yasağı · İlk Tehdit Uyarısı · Tek Hat Savunması · ★ Tek Taç |
   | **Tüccar** | Fiyat Hafızası · Pazar İncelemesi · Eksiği Gör · Teklif Etiketi · ★ Dar Uzmanlık |
   | **Eser Ustası** | Eser Sözlüğü · Bütçe Göstergesi · Yuva Esnekliği · ★ Odak Eseri |
   | **Bilge** | Olay Okuyucu · Birikim Koruyucu · Zehir Hasarı Ayrımı · Toksin İzleri · Kule Saha Planı · ★ Komuta Merkezi |
2. **36 savaş ince ayarı eser oldu** (`X<eski düğüm kimliği>`, `grants_effect`; yanma 8, zincir 9, zehir 5, aşı 4, kule 10),
   nadirlik eski ağırlıktan (yol → common, notable → rare, keystone → epic), adlar/açıklamalar mevcut EN/TR çevirilerden.
   Koşunun etkin etki kümesi = ağaç ∪ sahip olunan eserler (`SpecEffects.sync_artifacts`; Python `World.sync_artifact_effects`).
3. **Etkisiz 144 düğüm ağaçtan çıktı** (v1 dosyaları `specialization_v1.json` / layout v1 arşiv olarak duruyor).
4. **Kayıt uyumu:** beş eski yemin de U00'a bağlanır; v1 düğüm kimlikleri profilden düşer (puan geri gelir), hesap
   `spec_v2_migrated` işaretini alır. Koşu kayıtları kendi `spec_build`'ini okumaya devam eder.
5. **Görünüm:** 4 kollu yıldız, taşlar tier ile büyür, açılan dal altın ışıklanır, sıradaki mavi, uzak koyu; sığdırılmış
   görünümde her düğüm adı ve dal başlığı (anahtar taşın yanında) görünür; yemin seçici gizli (tek merkez).
   Üretici `tools/meta/spec_v2.py`, eserler `tools/meta/spec_artifacts_v2.py`; çekim `tests/ui/spec_tree_shot.gd`.
6. Lütuf ağacı (143) bu turda değişmedi.
