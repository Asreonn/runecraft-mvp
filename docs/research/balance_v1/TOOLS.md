# Denge ölçüm takımı — Phase 1

Bu araçlar dengeyi değiştirmez. Phase 2 aynı koşullarla aday sayıları karşılaştırır.
Bütün dosyalar proje içinde kalır. Godot yalnız başsız, ortak mutlak `work/locks/godot.lock`
kilidi altında, `nice -n 10` ve kesin süre sınırıyla çalışır. Koşucunun tamamını `flock`
ile sarmalamayın: alt aşamalar aynı kilidi kendileri alır. Mevcut kilidin beklenmesi
çalışma süresine eklenir; görsel/GPU takımları bu işin kapsamında çalıştırılmaz.

```bash
bash tools/bg.sh start balance-candidate 3600 -- bash tools/balance_suite.sh --quick --out tests/artifacts/balance_v1/candidate
bash tools/bg.sh wait balance-candidate 60
# Bekleme 124 dönerse aynı NAME için wait/status kullanın; yeni kopya başlatmayın.
```

Quick koşucu profil başına seed3 ile 120sn motor sınırı kullanır; uzun kampanyanın
sonucu süre sonunda **sansürlüdür**, ölüm veya başarılmış hedef diye yazılmaz. Bu hızlı
regresyon örneklemidir. Bağımsız profil komutunun varsayılan üç tohumu ve full koşucu
dokuz tam ufuklu koşuyu korur. Phase1 temel raporu dokuz koşuyu ayrıca içerir.

Dört aşama sırayla çalışır: sayı denetimi → savaş metrikleri → crafting → profil kampanyaları.
`SUMMARY.md`, `snapshot.json`, `deltas.json`, `run.json` ve aşama JSON/CSV dosyaları üretilir.
Bir aşama başarısızsa suite sıfır olmayan kod döner; o aşamanın eski çıktısı karşılaştırmada
kullanılmaz. Önceki temel `docs/research/balance_v1/baseline_data.json` dosyasıdır; quick için mevcutsa
`baseline_quick.json` seçilir (aynı örnekleme ve süre sınırı);
`--baseline FILE` ile başka snapshot seçilebilir. Yeni koşu saklı temeli değiştirmez.
Aynı koşul kimliğinin bütün sayısal alanları önce → sonra karşılaştırılır; örneklenmeyen
koşullar için başarı veya sıfır delta varsayılmaz.
Profil sayısal deltaları aynı motor süre bütçesi, mod, harita ve girişim sınırını gerektirir. `wall_time_cap`
sonuçları host yüküyle değiştiği için sayısal delta hesabına alınmaz; ham sonuç
ve ilerleme tablosunda sansürlü olarak kalır.

## Dosyasız override

Proje içindeki bir aday dosyası örneği (bu bir öneri veya uygulanmış denge değildir):

```json
{
  "files": {
    "data/rune_mechanics_v1.json": {
      "scale": {"hit_damage": 0.5}
    },
    "data/towers_v1.json": {
      "classes": {"volley": {"targets": 4}}
    },
    "data/world_v1.json": {
      "campaign": {"ramp": {"per_map": {"hp": 1.7}}}
    }
  }
}
```

```bash
bash tools/balance_suite.sh --override tests/artifacts/balance_v1/candidate.json --quick --out tests/artifacts/balance_v1/ab
bash tools/balance_suite.sh --override tests/artifacts/balance_v1/candidate.json --full --out tests/artifacts/balance_v1/full
```

Sözlükler özyinelemeli birleştirilir; dizi ve skalerler bütünüyle değiştirilir.
`files` sarmalayıcısı olmadan `data/*.json` haritası veya yalnız mechanics yaması da kabul edilir.
`RUNECRAFT_BALANCE_OVERRIDE` mutlak dosya yolunu taşır; kaynağın hiçbir JSON'u yazılmaz.
Bütün `data/*.json` SHA256 değerleri koşu öncesi/sonrası kontrol edilir. Python `resolver`
modülü import anında SPEC önbelleği kurduğundan ortam değişkeni **importtan önce** ayarlanmalıdır.
Kule/paket/tüccar veri önbellekleri de süreç başına sabittir: yeni aday için yeni süreç açılır.

Desteklenen çalışma zamanı denge kaynakları mechanics, towers, world, shop, merchants ve structures'tır.
`keywords_v1.json`, `rune_colors_v4.json`, `prop_meta.json` sanat/metin/üretim verisidir;
bunların envanteri alınır ama bu takım onların arayüz/üretim tüketicilerini değiştirmez.
Phase 2'de `enemies.<tür>.{hp,speed,armor,control_resist,mana}` değerleri gerçek düşman
kurulumunda okunur; eksik alanlar özgün tür tanımını korur. `economy.stones_per_kill`
gerçek taş ödülünün kaynağıdır (kullanıcının normal/hızlı 1, iri 3, boss 10 kararı korunur).
`enemies.<tür>.mana` yoksa `economy.mana_per_kill` kullanılır; runtime sayı denetimi tür
başına gerçek mana/taşı yazar. `waves.army` ve isteğe bağlı `camp_patterns`, sayı/karışım/
aralık adaylarını açar; eksik alanlar eski schedule ile aynıdır. `sequence` türlerin
karışımını belirler; oyun sürekli ordudaki normal → hızlı → iri blok düzenini korur.
Yeni rün kimliği/silme veya şema geçişi bir sayısal
A/B deneyi değildir; mevcut tüccar kayıt doğrulayıcısının özgün kimlik listesi korunur.

### Yapı ölçekleme ve beklenen değer (Phase 2)

`structures_v1.json` yeni isteğe bağlı alanları:

- `progression.rewards.<ödül>.amount/grade/tier/rarity`: her alan bir ölçekleme kuralıdır.
- `progression.tribe_stones_cost`, `cave_mana_cost`, `cave_stones_cost`: aynı kuralla maliyet.
- `cave.depth_stones_costs`: mana bedeline ek taş bedelleri; kısa liste son değeri yineler.
- `pools_by_depth.<yapı>`: sıfır tabanlı kat başına havuz listesi; son havuz yinelenir.

Kural `base × max(0, 1 + per_map × (harita−1) + per_camp × (kamp−1) +
per_depth × derinlik)` sonucunu en yakın tamsayıya yuvarlar (yarım yukarı); `min`/`max`
isteğe bağlıdır. Harita/kamp 1, derinlik 0 ile başlar. Rün/pasif 1–5'e, gövde nadirliği
mevcut nadirlik sırasına sınırlanır. Eksik veya sıfır kural özgün ödül değerini ve tipini
korur. Hazırlıkta bir sonraki dalganın gerçek kamp sahibi, savaşta mevcut dalga kullanılır.
Mana ve taş bedeli aynı `costs()` çağrısından ekrana ve işleme gider; kayıtlı bekleyen
ödül yeniden atılmaz. Yeni isteğe bağlı `history.stone_cost` alanı eski kayıtları geçersiz kılmaz.

```bash
python3 tools/structure_value.py --maps 1,2 --camps 1,3,5 --exploration-tiles 20 --mana-per-stone 5,10,20 --output tests/artifacts/structure-value.json
```

Godot'suz araç aynı override yükleyicisini kullanır. Kervan ve her mağara katı için
ayrı mana/taş beklentisi, tuzak kaybı, eşya alım fiyatı göstergesi ve maliyet sonrası
vektör çıkarır. Rün göstergesi gerçek ardışık G1 fiyat artışı ve birleştirme ücretini;
pasif/gövde göstergesi lanetsiz doğrudan tüccar liste fiyatını kullanır. Bunlar savaş
gücü veya satış değeri değildir. `--mana-per-stone` yalnız duyarlılık varsayımıdır;
oyunda mana/taş değişimi varmış gibi yorumlanmaz. Keşif bedeli varsayılan dünyadaki
karo başı ücretle veya açık `--mana-per-tile` değeriyle hesaplanır; seyahat paylaşımı,
envanter uygunluğu, sunağın lanet/kutsama ve kabilenin bilgi faydası fiyatlandırılmaz.
Mağara raporu bütün durma katlarını karşılaştırır; son kata ödül garantisi eklemez.

## Ölçüm sözleşmesi ve sınırlar

- `python3 tools/balance_audit.py --out DIR`: bütün sayısal JSON yaprakları ve
  `scripts/**/*.gd` sayısal sabit adayları kaynak/satır/ifade ile; görsel ve indeks sabitleri
  kod adayı olarak ayrıca etiketlidir. `numbers.json/runtime` gerçek Godot düşman/dalga,
  yeni common kule, rün G1–G5 derleme ve fiyat tablolarıdır. `--source-only` açıkça eksik
  bir kaynak denetimidir; gerçek runtime yerine kullanılmaz.
- `python3 tools/balance_metrics.py --quick --out DIR`: 13 rün × 5 grade × 6 sınıf ×
  tek/kalabalık = 780 gerçek savaş deneyi. Dalga 1/5/10/15/20/25, harita 1–3 ve
  normal/brute/boss eksenleri döndürülerek örneklenir. `--full`: her rün/grade/sınıfta
  altı dalga bandı, toplam 4.680 satır. Tam Kartezyen matris değildir; manifest kapsamı
  yazar. Süre 20 simülasyon saniyesi, 0,05sn adım. Harita2/3 kampanya çarpanı gerçek,
  geometri karşılaştırma için classic seed3 sabittir. TTK ilk hedefin doğuşundan gerçek
  ölümüne kadardır; kaçak/süre sonu `null` + sansürdür. `control_share` engellenen hareket
  payıdır; `control_time_share` yavaş/donmuş/sersemlemiş zaman birleşimidir;
  `slowed_share` ve `frozen_share` ayrıca süre paylarını verir. Normalleştirilmiş güç
  gerçek ödenen G1 + combine fiyatına ve ilk kule taşına bölünür; `dps_per_mana ×100`
  100 mana başına DPS'tir. Aktörler sandbox bağışıklığıyla teşhis edilir; kampanya zaferi değildir.
- `python3 tools/craft_value_ab.py --quick --out DIR`: A/B/C/D + altı tam niyet buildi,
  W5: 4.000 mana/100 taş ve W15: 12.000 mana/300 taş, aynı classic seed3/ortak kule
  erişimi. Bu tanısal bütçeler gerçek W5/W15 oyuncu kazancı iddiası değildir. G5 için
  bütün G1 alışları ve combine bedelleri; seçilmiş aşıların bütün ücretleri gerçek
  oyun çağrılarıyla ödenir. A–D bütçe bitene kadar tekrar alır; tam niyet buildleri
  bir kere alınır. A kalan manasını gerçek birleştirmelerle aşısız kuleleri yükseltmeye
  harcar. Ek üç kontrol, C ile aynı sığ tarif ve B/sığ C üzerine bir fazla kule
  alternatifini ölçer: quick26/full78 vaka. Bütçeler `--early-mana`, `--early-stones`,
  `--mid-mana`, `--mid-stones` ile seçilebilir. Harcanmayan para raporlanır, gelir yeniden yatırılmaz. Eşit tavan
  altında farklı gerçek harcamalar, aynı harcanan tutar iddiası değildir. Quick bir dalga,
  full en çok beş dalga ve harita1–3, her kurulum için toplam120sn simülasyon sınırı.
  Classic haritanın tek kampından sonraki otomatik seyahat yalnız bu testte bastırılır;
  sabit geometride sonraki gerçek dalgaya geçilir. Bu, kampanya haritası zaferi değildir.
  Bitmemiş dalga başarı sayılmaz. Donma süresi gözlenen kesintisiz üst dilimdir;
  graft firing hem UID yolu birliğini hem ölçüme özel Combat gözlemcisiyle
  kule başına ayrı tarif düğümü sayısını verir (`graft_instance_firing_share`).
  Derlenmiş op üretmeyen yazılı düğüm de paydaya dahildir.
- `python3 tools/profile_bot.py --quick --out DIR`: üç profil × seed3/7/11, sırayla
  gerçek büyük dünyada ölüm veya üç harita/120 girişim sınırı. `--quick` kampanyayı
  iki dalgada kesmez; 0,05sn kaba gerçek savaş örneklemesi kullanır. Full ve smoke
  oyuncu sunucusunun 1/60sn adımını korur. Eşleştirilmiş kısa testte HP/kaçak eşit
  kalsa da ortalama politikanın alışverişi +29,042 mana / −14 taş farklılaştı;
  hızlı profil sonucu 60Hz doğruluk kabulü değildir. `--smoke --seeds 3 --repeat-check` kısa deterministik regresyondur.
  Ayrıntılar `tools/profile_bot.md`; politikalar kör insan/LLM testi veya en iyi strateji
  kanıtı değildir. Bir profil erken ölürse derin tarif ve tüccar davranışına sıra gelmez.
  Kalede hiç paket olmayan sürümde paketler yalnız aktif gezgin tüccar stoğundan
  alınır; yer sınırını yerel satın alma/onay API'si denetler. Bu uyumluluk dalının
  birleştirilmiş main üzerinde kabulü ayrıca gerekir; bu kopya main ile eşitlenmez.

Tekil deneyler `--limit N --seconds S` ile daraltılabilir. Bunlar örneklem sınırlarıdır;
normal suite kapsamını gizlice değiştirmez. Süre sınırı ve script hataları başarısızlıktır.
Dummy renderer kapanış RID/ObjectDB uyarıları ham logda ve ölçüm metaverisinde saklanır;
üretim görüntü/GPU kabulü sayılmaz.

## Yeniden kullanılan araçlar

`balance_metrics.gd`, `army_combo_probe.gd` sıfırlama ve `sandbox.gd` kule yerleştirmesini
kullanır; savaş motorunu yeniden yazmaz. Craft testi aynı sandbox tabanını ve gerçek
buy/combine/craft/socket API'lerini kullanır. Profil botu `persona_bot.gd` → `econ_bot.gd`
satın alma politikalarını ve `player_session.gd` deterministik tick/kampanya geçişini
kullanır. `play_turn.sh --serve/--send`, observation/action şeması ve `tests/player_server.py`
değiştirilmemiştir.

Eski `econ_bot` ve `persona_bot` classic/25 dalga varsayımıyla geçmiş ekonomi deneyleri
olarak korunur. `army_econ_bot`/`army_persona_bot` bunların tarihsel schedule alt sınıfıdır;
yeni büyük dünya kampanyası için profil aracı gerekir. `intent_combo_probe` tek W20,
sabit sınıf/ücretsiz kurulum testidir; eşit bütçe sorusu için tek başına yeterli değildir.
`army_*probe*`, bot_v2/v3, economy_v2, army_balance raporları tarihsel karşılaştırma olarak
kalır; bugünkü kamp/şampiyon/tüccar/armory/AZ fiyat kabulü yerine geçmez.

## Hız (BA8, 2026-11-05)

- `python3 tools/profile_bot.py ... --jobs 3`: üç kampanya aynı anda (yuva 1 ortak Godot kilidi,
  yuva 2..N `work/locks/sim_slotK.lock`, en çok 4). Sonuçlar sıralı koşuyla birebir aynıdır.
- `--dt 1/30` veya `--dt 0.05` (=1/20) yalnız keşif içindir: tek gidişat 1/60'tan ayrılır, çok
  tohumlu ortalamalar birkaç yüzde içinde kalır (`tools/dt_equivalence.py`). Kabul sayıları 1/60.
- `tools/sim_profile.gd`: bir profil kampanyasının duvar süresini bölüm bölüm yazar
  (`<out>.prof.json`); `SIM_PROFILE_LANES=1` şerit çağrı sayılarını ekler.
