# Kısa rün ve bağlamsal pasif metinleri

Durum: aday dosyalar hazır; ana ağaç kaynakları bu görev tarafından değiştirilmedi. Parent incelemesi ve Godot kabulü bekleniyor.

## Kapsam ve dosyalar

`work/ui_repair/text_candidate/` altında:

- `scripts/rune_lib.gd`: yeni `ability_short`, kısa `ability_text`, gerçek derlenmiş işlemlerden `rune_summary`. Uzun `ability_desc` ve yapısal `describe` API'leri korunur.
- `ui/hud_towers.gd`: mevcut `passive_tip` API'si korunur; kule verilince derleyici ve pasif bağlamı eklenir.
- `ui/effect_explain.gd`: gerçek `Towers.apply` öncesi/sonrası karşılaştırması; iç slotlar ve `params.native` yükleri dahil. Ayrı mekanik/uygunluk kopyası yoktur.
- `scripts/locale/en.json`, `tr.json`: 47 yeteneğin her dilde kısa sonuç metni, kısa aşı tetik cümleleri, bağlamsal değer etiketleri; uzun yetenek referansları korunur.
- `data/keywords_v1.json`: çarpma parçaları/sekme/donmuş ölüm parçaları ayrımı ve yeni Yayılma kuralı.
- `tests/test_explanations.gd`: gerçek derleyici, seçilmiş Zehir ihracı, etkili doğal kap, yeni Yayılma sayıları, iç slotlar/doğal yükler, kilitli parçalar, takılı pasifin iki kez uygulanmaması, zayıf kopya ve EN/TR sayı regresyonları.
- `tests/test_tips_v2.gd`: kısa UI + tam yapısal referans sözleşmesine uyarlama; yetenek sonucu tetikten önce, dönüşüm gücü, mini/alan sınırları ve tooltip durum kontrolleri korunur. Rün hover kontrolü her yeteneğin uzun açıklaması yerine gerçek kompakt derlenmiş özeti bekler.

Değiştirilen mevcut dosyaların ilk okunan kopyaları `work/ui_repair/text_base/` altında bulunur. Yeni iki dosyanın başlangıç kopyası yoktur. Aday SHA-256 listesi: `work/ui_repair/text-candidate.sha256`.

## Entegrasyon API'leri

```gdscript
# RuneLib örneği üzerinde; kök reçete veya ham derlenmiş sonuç.
func ability_short(rune_id: String, ability_id: String, grade: int) -> String
func rune_summary(text_or_compiled: Variant, max_lines: int = 6) -> String

# HudTowers: compiled = rl.compile_recipe(tower.rune), pasif uygulanmamış program.
static func passive_context(item: Dictionary, compiled: Dictionary, rl,
    passives: Array = [], tower_class: String = "sharpshooter") -> String

# Mevcut API; tower verilince bağlamı kendisi ekler.
static func passive_tip(item: Dictionary, tower = null) -> String
```

`passive_context` mevcut pasif listesinden ilk eş item'i çıkarıp karşılaştırmanın öncesini üretir; sonra item'i ekler. Böylece takılı item kendi katkısını, envanter item'i eklenirse oluşacak katkıyı gösterir. Eşit/güçlü diğer kopya varsa ek kazanç olmadığını belirtir. Oyun içi ölüm/gidiş dönüşüm ölçümü yapmaz.

`rune_summary` UID başına tek derlenmiş işlem gösterir; doğal Poison G2 için tek etkili zehir ve tek kap 5 görünür. İçiçe aşılar yürünür, seçilmiş Toxic Stack kaynak adı korunur. Satır sınırından sonra kalan işlem sayısı belirtilir; mini/alan işlemlerinin mevcut kesin sınır metinleri korunur.

## Somut bulgular

Kullanıcının kaydı yalnız okundu. Dört küçük Python referans derleyici çağrısının çıktısı `work/ui_repair/text-compiler-findings.json` içinde saklandı:

- Doğal `poison2`: tek `ApplyStatus(poison)`, taban DPS 2,46, süre 4 sn, `max_stacks=5`.
- `ice4{ice_hit:[poison2:toxic_stack]}`: seçilmiş Toxic Stack **tek başına Zehir uygular**. Derlenmiş DPS = 2,46 × 0,72 = **1,7712**, süre **4 sn**, kap **5**. Kısa gerçek işlem metni DPS'yi mevcut formatla 1,8 gösterir. Soğuk eşiği 4, donma 1,1 sn, doğal donmuş ölüm parçası 3'tür.
- `ice4{ice_hit:[poison2:poison_tick]}`: aynı zehir DPS/süre, seçilen Poison Tick ihracının kapı **2**. Bu iki sayı ayrı seçilmiş ihracatlara aittir; doğal G2'nin iki ayrı zehri değildir.
- Kayıttaki `electric2{chain:[ice2:chill],electric_hit:[mana2:mana_siphon]}`: ham zincir **1** sekme, güç **0,6**; seçilmiş Chill **%21,25** yavaşlatma, **1,8 sn**; Mana **4,68** ham olay hasarı ve **%21,6** sifon. Ice2 Chill'de Soğuk/donmuş ölüm parçası yoktur.

**Yeni kullanıcı kararı:** görev sürerken Yayılma yayılma sayılarını da artıracak şekilde değiştirildi. Parent `scripts/towers.gd` uygulamasını sahiplenir. Aday metin/testler yeni davranışı bekler: T5'te zincir 1 → **3**, güç 0,6 kalır; var olan `ChainTransfer.hops`, `Pierce.n`, `SpawnFragments.n` ve pozitif `params.shards` sayısına +2. Kilitli/sıfır sayılar açılmaz. Yarıçap bonusu korunur. Bu adayda mekanik kod değiştirilmedi; eski "sekme değişmez" varsayımı kullanıcı kararıyla geçersizdir.

## Doğrulama ve sınırlar

- JSON ayrıştırması ve EN/TR anahtar/placeholder şeması eşitliği geçti.
- 47 yetenek × açık grade kombinasyonları × 2 dil için **324** kısa metnin stat placeholder'ları statik olarak doğrulandı.
- Dört küçük gerçek Python referans derleme çağrısı çalıştırıldı; ayrıntı JSON'dadır. Python kule pasiflerini ve runtime pace/gerçek hasar uygulamasını modellemez.
- Godot, GPU, gamescope, rendered veya uzun test çalıştırılmadı; parent tek motor kilidi altında entegrasyon ve tüm kabulü yapar. Aday GDScript için bu görevde motor parse/runtime kanıtı yoktur. gdlint/gdparse araçları kurulu değildi.
- Ana ağaçta mekanik/spec/Python/save, UI yerleşimi, TODO/DECISIONS veya başka sahibin dosyası değiştirilmedi. Commit/push yapılmadı.
