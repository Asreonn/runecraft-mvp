#!/usr/bin/env python3
import json,csv,re,hashlib,math
from pathlib import Path
R=Path(__file__).resolve().parent
ROOT=R.parent
manifest=json.loads((R/'manifest.json').read_text())
# Player judgments refer only to the tried situation, not a global balance verdict.
# status, value judgment, limitation / needed mechanic, notebook feeling, evidence keys
N={
1:('evet','adil','Eksik saptamadım; tek hedefli başlangıç savunması.','Ucuz ve doğrudan; fazladan hasar daha az kaçak getirmedi.','dmg.fire'),
2:('kısmen','pahalı','Donma için aynı hedefte üç isabet; erken düşman bunu beklemiyor.','Kontrol fikrini anlıyorum ama ateşe göre öldürme kaybettim.','freeze,status.cold'),
3:('evet','ucuz','Eksik saptamadım; komşu gerektiriyor.','Küçük bir pakete bir mermi göndermek şimdiden değerli.','prop.ChainTransfer.hit,prop.ChainTransfer.no_target'),
4:('kısmen','pahalı','Zehir var; bu konum ve G3, orta dalgayı tutmuyor.','Bekledim; zehir çalıştı ama sürüyü durdurmadı.','status.poison,dmg.poison'),
5:('evet','pahalı','İtme var; tek başına bitirme hasarı az.','Geri itmek anlaşılır, fakat kaleyi ateşten iyi korumadı.','push,status.wet'),
6:('evet','adil','Parçaların ayrı isabet sayacı yok.','Küçük bütçede daha tok bir vuruş; az da olsa kaçak kurtardı.','prop.SpawnFragments.run,status.shred'),
7:('kısmen','adil','Işık işareti var; destek kule olmayınca takım katkısı sınanmadı.','Parlak bir destek fikri; tek başına daha fazla kaçırdı.','prop.Pierce.run,status.lit,status.blind'),
8:('evet','adil','Rupture ayrı sayaçta yok; kan hasarı tek başına patlamayı kanıtlamaz.','DPS düşük görünürken daha çok öldürmesi şaşırttı.','status.bleed,dmg.blood'),
9:('evet','adil','Alan/yağmur çalıştırması ayrı gerçek isabet demek değil.','Tok darbe isteğimi karşılıyor; tek meteor yine çok kaçırıyor.','prop.AreaImpact.run,prop.MultiImpact.run,prop.SpawnFragments.run'),
10:('kısmen','pahalı','Havuzun alan hasarı ayrı sayaçta yok; konuma bağımlı.','Yanardağ fikri büyük, tek başına golemden zayıf kaldı.','dmg.lava,prop.AreaImpact.run'),
11:('kısmen','adil','Yumruk hasarı var; üçüncü vuruş slam için ayrı kanıt yok.','Yürüyen savunma işe yarıyor; özel vuruşu kayıttan seçemiyorum.','dmg.physical'),
12:('kısmen','adil','Brood çoğalma ve ortak hedef için ayrı sayaç yok.','Böcekler çok öldürdü; çoğalma fantezisini bu çıktı doğrulamıyor.','dmg.physical'),
13:('kısmen','pahalı','İşaret var; kazanılan mana ve kristal taşları sandbox dışa aktarmıyor.','Gelir kulesini savaş kulesi gibi yargılamak eksik; tek savunma olarak zayıf.','status.mana_mark,dmg.arcane'),
14:('evet','adil','Ölüm bulaşması G3 zehirde kilitli; eksiklik değil.','Yanık üstüne zehir ucuz bir tarifle gözle görülür sonuç farkı vaat ediyor.','status.burn,status.poison,dmg.poison'),
15:('kısmen','pahalı','Ateş sadece iki kez yanma uyguladı; eşiğe güvenmek pahalı.','Aşıya para verdim, sade zehirle aynı öldürme ve kaçağı aldım.','status.poison,status.burn,dmg.fire'),
16:('kısmen','pahalı','Su donmadan sonra geliyor; ilk donmayı hızlandıran ön hazırlık değil.','Donunca itiyor ama savunma sonucum değişmedi.','freeze,freeze_nova,push,status.wet,kill_frozen'),
17:('hayır','pahalı','Donmuş ölüm yok: parça ve altındaki elektrik/buz hiç başlayamadı.','Harika görünen zincirin ilk kapısı kapalı kaldı; aşı bütçesi boşa gitti.','freeze,kill_frozen,shard,prop.ChainTransfer.hit'),
18:('evet','adil','Aynı vuruşta ıslatmanın elektrikten önce olduğunu sayaç kanıtlamıyor.','Zincirin suyu pakete taşıması çalıştı; G3 donör tatlı bir yatırım.','prop.ChainTransfer.hit,status.wet,push,dmg.water'),
19:('evet','adil','Şok boşalması ayrı sayaçta yok.','Önce ıslat, sonra elektrik: okunması kolay ve kaçakta belirgin kazanç.','status.wet,prop.ChainTransfer.hit,status.charge'),
20:('evet','ucuz','Kanama ve itme kanıtlı; hareket hasarı ile rupture payları ayrışmıyor.','İtmenin artık hasara dönüşmesi çok tatmin edici bir fikir; 1 kaçak!','push,status.bleed,dmg.blood'),
21:('kısmen','pahalı','Taşıyıcı dışı itme 2 sn sınırı; sonsuz kanama-itiş döngüsü yok.','Ters yöndeki tarif aynı sihri üretmedi; iki kat manayı hak etmiyor.','status.bleed,push,dmg.water'),
22:('kısmen','pahalı','Islaklık yanma süresini kısaltır; söndürme miktarı/süresi raporlanmıyor.','Ateş-su birbirini bütünüyle iptal etmedi, ama küçük kazanç verdi.','status.burn,status.wet,push'),
23:('evet','adil','Yanık hedefe büyüyen itiş mesafesi ayrı kaydedilmiyor.','İtmenin üstüne ateş eklemek işe yaradı; sinerji miktarını ayıramıyorum.','push,status.burn,dmg.fire'),
24:('kısmen','pahalı','Havuzdan su/itme var; alan içinde kalma süresi yok.','Düşmanı lavda tutmak istedim, tek öldürme değişmedi.','push,status.wet,dmg.water'),
25:('evet','ucuz','Zehir bulaşması için ayrı aktarım sayacı yok; alan zehri kesin.','Meteorun sadece çarpmayıp paketi zehirlemesi asıl sıçrama oldu.','prop.AreaImpact.run,status.poison,dmg.poison'),
26:('evet','pahalı','Ölüm gerektiriyor; ilk öldürmeye yardım etmiyor, mini çağrı beklemeli.','Zehir ölüsünden meteor çıktı; güzel ama pahalı bir kuyruk etkisi.','status.poison,mini:meteor,dmg.impact'),
27:('kısmen','pahalı','Buz yükleri var ama donma yok; tekrar vuruş eşiği aşılamadı.','Aşırı yükte buz geliyor, beklediğim donmuş paket gelmiyor.','status.charge,status.cold,freeze,dmg.ice'),
28:('kısmen','pahalı','Nova zehir uyguluyor ama ek öldürme/kaçak kazancı sıfır.','Sayaçlar doluyor, savunma sonucu dolmuyor.','freeze,freeze_nova,status.poison,kill_frozen'),
29:('kısmen','pahalı','Zincirler var; bu aşamada bitirme gücü hâlâ az.','Çok elektrik isabetine rağmen sadece bir öldürme: gösteri tek başına yetmiyor.','prop.SpawnFragments.run,prop.ChainTransfer.hit,status.charge'),
30:('evet','ucuz','Delişin zehir taşıması açık; ölüm bulaşması ayrı kanıtlanmıyor.','Hızlı bir destek ışınını paket zehirleyiciye çevirmek değerli.','prop.Pierce.run,status.poison,status.lit'),
31:('evet','adil','12 parça denemesinin 10 u hedef bulmadı; komşu ve ölüm zamanlaması gerekiyor.','Golem sonunda buzun ölüm kapısını açtı; parça yağmurunun çoğu boşa gitti.','freeze,kill_frozen,shard,shard_miss'),
32:('evet','adil','Brood ayrıca doğrulanamıyor; ısırıkların zehir taşıdığı açık.','Böcekleri küçük enjektörlere çevirmek zahmetsiz bir güç artışı.','status.poison,dmg.poison'),
33:('evet','adil','Mini golem tam golem değil; kısa ömür ve bekleme var.','Mermiden yardımcı çıkması fikri çalıştı; kazanç ölçülü.','mini:golem,dmg.physical'),
34:('kısmen','pahalı','Donma seyrek: sadece üç mini kovan; öldürme/kaçak değişmedi.','Böcekler doğdu, ama donma olayına bağlamak doğumlarını kısıtladı.','freeze,mini:hive,dmg.physical'),
35:('kısmen','pahalı','Mini volkan yalnızca iki kez doğdu; öldürme zinciri başlamadı.','Meteor yağmurundan volkan çıkması pahalı bir havai fişek gibi kaldı.','prop.MultiImpact.run,mini:volcano,dmg.lava'),
36:('kısmen','pahalı','Zincir çalıştı ama çıkan üç parçanın üçü de hedefsiz.','Don-sula-kanat fikri okunuyor; yalnız bir ek öldürme getirdi.','freeze,push,status.bleed,kill_frozen,shard,shard_miss'),
37:('evet','adil','Derindeki buza çok az olay kaldı; G3 buzda parçalar kilitli.','Dört rünlü domino gerçekten son halkaya ulaştı, yalnızca bir kez dondurdu.','status.poison,prop.ChainTransfer.hit,status.cold,freeze'),
38:('evet','pahalı','Zehir 8 kez ulaştı; rupture sayacı yok, son halkanın atfı tarife dayanıyor.','Dört katlı mekanik kule çalışıyor; sığ tarifler kadar ekonomik değil.','prop.ChainTransfer.hit,prop.AreaImpact.run,push,status.bleed,status.poison'),
39:('evet','ucuz','Kardeş zayıflaması var ama birden çok sekme taşıyıcısının toplam getirisi çok yüksek.','Üç küçük elektrik büyük tek donörden daha cazip göründü: hiç kaçırmadı.','prop.ChainTransfer.hit,prop.ChainTransfer.run,status.burn'),
40:('evet','adil','G1 elektrik sekmesi kilitli; yalnız ek elektrik hasarı beklenmeli.','Bütçe aşısı az da olsa öldürme ve kaçak iyileştirdi; mucize beklemem.','freeze,dmg.electric,prop.ChainTransfer.hit'),
41:('evet','adil','Birlikte etki var; eşit maliyette iki elektriğe göre DPS düştü ama kaçak azaldı.','Daha düşük DPS ile daha iyi savunma: destek kulesi seçmek anlam kazandı.','status.wet,push,prop.ChainTransfer.hit'),
42:('kısmen','pahalı','Donma var, donmuş ölüm yok; meteorla öldürme zamanları örtüşmedi.','Biri tutsun diğeri kırsın fikri bu yerleşimde çalışmadı.','freeze,kill_frozen,shard,prop.MultiImpact.run'),
43:('evet','adil','Körlük/sürünün savunma katkısı ayrı ölçülmüyor.','İşaret, zırh kırma ve böcekler birlikte daha çok düşman bitirdi.','status.lit,status.shred,status.stun,prop.Pierce.run'),
44:('evet','adil','677 nova uygulaması 677 ayrı düşman değil; 27 kaçak hâlâ büyük.','Lav buzu, kanatan suyu besledi: en ilginç kontrol birikimim.','freeze,freeze_nova,kill_frozen,shard,push,status.bleed'),
45:('kısmen','pahalı','Buzun parçaya bağlı elektrik/su kolu yine kilitli: donmuş ölüm yok.','Üç kuleye çok para gömdüm, yalnız bir düşman öldü.','freeze,kill_frozen,shard,prop.ChainTransfer.hit,status.poison'),
46:('kısmen','pahalı','Çağrı-elektrik-su açık; golem zehri açık; mana geliri ve kristal kazancı yok.','437 itme bile geç sürüyü silmedi; ekonomi ayağını hesaplayamıyorum.','prop.ChainTransfer.hit,push,status.poison,status.mana_mark'),
47:('evet','adil','Bir kaçak ve sekiz canlı sonu var; kesintisiz dalga zaferi iddiası değil.','Üç zehirli meteor geç oyunda temizleme hissine en yakın sade kurulum.','prop.AreaImpact.run,status.poison,prop.MultiImpact.run'),
48:('kısmen','pahalı','İki süslü meteorun toplam katkısı az; asıl hasarı üçüncü kovan yaptı.','Her şeyi eklemek kazandırmadı; bütçenin büyük kısmı gösterişli tarafta kaldı.','prop.Pierce.run,status.shred,status.lit,push,mini:volcano'),
49:('evet','adil','Bir kaçak var; G5 su dalgası daha ucuz sürümden iyi sonuç getirmedi.','Üç kontrol ordusu gerçek bir güç fantezisi, fakat pahalı.','prop.AreaImpact.run,prop.Pierce.run,push,status.bleed,status.stun'),
50:('evet','ucuz','Dalga 25 bitmedi: bir canlı var; boss öldürüldü ve sonsuza dek kaçaksız deneme diyemem.','Tasarruflu kontrol ordusu: 34 öldürme, sıfır kaçak; son düşmanı bekliyorum.','prop.Pierce.run,prop.SpawnFragments.run,push,status.bleed,status.stun'),
}

def load(key):return json.loads((R/(key+'.out.json')).read_text())
def cost(d):return sum(t['cost_mana'] for t in d['towers'])
def stone(d):return sum(t['tower_stones'] for t in d['towers'])
def f(x):return f'{x:.2f}'
def ev(d,keys):
 a=[]
 for k in keys.split(','):
  if k.startswith('mini:'):v=d['mini_summons'].get(k[5:],0);label='mini_summons.'+k[5:]
  else:v=d['events'].get(k,0);label=k
  a.append(f'`{label}`={v:g}')
 return '; '.join(a)
def tip(r):return 'tooltip_'+hashlib.sha256(r.encode()).hexdigest()[:16]+'.txt'
def fees(recipes):
 return sum(int(re.search(r'graft fees (\d+)',(R/tip(r)).read_text()).group(1)) for r in recipes)
def rush(recipes):
 # Analytic fresh-market burst estimate, NOT a simulated purchase history.
 counts={};comb=0
 for recipe in recipes:
  for rid,g in re.findall(r'([a-z]+)([1-5])',recipe):
   g=int(g);units=2**(g-1);base=60 if rid in ('golem','hive','volcano','meteor') else 40
   val=base
   for k in range(2,g+1):val=2*val+10*(k-1)
   comb+=val-units*base
   counts[rid]=counts.get(rid,0)+units
 total=comb+fees(recipes)
 for rid,n in counts.items():
  base=60 if rid in ('golem','hive','volcano','meteor') else 40
  total+=sum(math.floor(base*min(1.15**k,3)+.5) for k in range(n))
 return total

rows=[]
for c in manifest:
 d=load(c['key']);b=load(c['baseline']);C=cost(d);B=cost(b);S=stone(d);BS=stone(b)
 assert len(d['towers'])==len(b['towers'])
 assert [t['cell'] for t in d['towers']]==[t['cell'] for t in b['towers']]
 assert max(map(int,re.findall(r'[a-z]+([1-5])',' '.join(c['recipes']))))==max(map(int,re.findall(r'[a-z]+([1-5])',' '.join(c['baseline_recipes']))))
 assert 'spec' not in d['experiment']
 row={**c,'status':N[c['id']][0],'judgment':N[c['id']][1],'cost_mana':C,'stones':S,'baseline_cost_mana':B,'baseline_stones':BS,
 'kills':d['enemies']['killed'],'leaks':d['enemies']['leaked'],'alive_end':d['enemies']['alive_end'],'wave_reached':d['enemies']['wave_reached'],
 'baseline_kills':b['enemies']['killed'],'baseline_leaks':b['enemies']['leaked'],'baseline_wave_reached':b['enemies']['wave_reached'],
 'kills_delta':d['enemies']['killed']-b['enemies']['killed'],'leaks_prevented':b['enemies']['leaked']-d['enemies']['leaked'],
 'event_dps':d['damage']['dps'],'baseline_event_dps':b['damage']['dps'],'event_dps_pct':100*(d['damage']['dps']/b['damage']['dps']-1),
 'real_dps':None,'baseline_real_dps':None,'real_dps_pct':None,'real_dps_reason':'Sandbox dmg/tower counters include overkill; damage_real is not exported. No game code changed.',
 'graft_fees':fees(c['recipes']),'burst_shop_estimate_mana':rush(c['recipes']),
 'events':d['events'],'mini_summons':d['mini_summons'],'density':d['density'],
 'tooltip_files':[tip(r) for r in c['recipes']], 'output':c['key']+'.out.json','baseline_output':c['baseline']+'.out.json'}
 for prefix,den in [('per100mana',C/100),('perstone',S)]:
  row['kills_'+prefix]=row['kills']/den;row['leaks_prevented_'+prefix]=row['leaks_prevented']/den;row['event_dps_'+prefix]=row['event_dps']/den
 rows.append(row)
(R/'summary.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
fields=[k for k,v in rows[0].items() if not isinstance(v,(dict,list))]
with (R/'summary.csv').open('w') as file:
 w=csv.DictWriter(file,fields,extrasaction='ignore');w.writeheader();w.writerows(rows)

parts=[r'''# RuneCraft — oyuncu kombo defterim

50 farklı fikir denedim: 13 saf rün, sığ aşılar, üç kat derinlik, çağrı donörleri ve iki/üç kuleli takımlar. Kod ve mekanik değerlerini değiştirmedim. Bu defter, tek haritada kısa oyuncu denemeleridir; genel denge hükmü veya istatistiksel çalışma değildir.

**Okuma anahtarı ve ölçüm sınırı.** Ana 50 koşu ve taban çizgilerinin tamamı `classic`, seed 3, 150 sn, warmup 5 sn, speed 3, gerçek paketli dalgalar ve `break:3` kullanır. Ölçüm 145 sn; `mini_summons` bunun dışında başlangıçtan itibaren birikimli 150 sn sayımıdır. `spawned` ve son canlı da tüm koşunun durumudur; warmup sırasında olan öldürmeler delta sayaçlarına katılmaz. Kuleler yolun 8 / 11 / 14 noktasına en yakın yapılabilir hücrelerde: `[0,8]`, `[0,5]`, `[2,3]`; taban çizgisiyle hücreler aynıdır. Taban çizgisinde kule sayısı ve tariflerdeki en yüksek grade eşittir; mana bütçesi eşit değildir. Özellikle saf rün karşılaştırmaları farklı oyun tarzlarını karşılaştırır, aşı kazancı izole etmez.

**D\*** = sandbox `damage.dps`, zırh sonrası **overkill dahil** hasar / ölçülen süre. Gerçek can azaltma DPS'i **ölçülemedi**: mevcut sandbox, `combat.damage_real` değerini dışa aktarmıyor. Kaynak kontrolü `dmg.*` ve `tower.*` sayaçlarının hasarı canla sınırlamadan topladığını doğruladı ([combat.gd](repo/scripts/combat.gd), [sandbox.gd](repo/tools/sandbox.gd)). Bu yüzden aşağıdaki DPS yüzdeleri ve DPS/maliyet oranları **D\*** oranlarıdır; gerçek DPS farkı değildir. Her koşuda gerçek DPS için yalnız `0 ≤ gerçek DPS ≤ D*` diyebilirim. JSON'da eksik gerçek DPS alanlarını `null` bıraktım. Düzeltilmesi gereken raporlama: başlangıç/bitiş `damage_real` farkını ve kule başına gerçek hasarı kaydetmek; uygulamadım.

`Ö` öldürme, `K` kaçan; oklar **taban → kombo**. Aşama başlangıç→ulaşılan dalga, `T` tabanın ulaştığı dalga. Dalga bitişi öldürme/kaçışa bağlı olduğundan aynı sürede daha güçlü kurulum daha çok düşmanla karşılaşabilir. Öldürme farkı ve “önlenen kaçak” bu zaman penceresindeki farktır; birebir aynı düşmanların eşleştirilmiş sonucu değildir. Özellikle canlı sonu ve farklı dalgaya erişim dikkate alınmalı.

Maliyet = rapordaki toplam **nominal mana / kule taşı**; satın alma, birleştirme ve aşı ücretleri dahildir. Dinamik dükkân zamları bu statik rune değerine dahil değildir; gerçek alışveriş daha pahalı olabilir. Taş maliyeti sırasıyla 4, 5, 6; 1/2/3 kule toplamı 4/9/15. Yargılar bu nominal bedele ve denenen aşamaya göre oyuncu kanaatimdir. “Ucuz” güçlü bir aday anlamındadır; kesin bir nerf önerisi değildir.

Headless mod görsel çizmez: **hiçbir satırda animasyonu gördüğümü veya fiziksel oyun hissini doğruladığımı iddia etmiyorum.** His sütunu sonuçların ve tooltip'teki neden-sonucun bende oluşturduğu oyuncu beklentisidir. Olay sayısı benzersiz düşman sayısı değildir; `prop.*.run` başarılı isabet değildir; `shard` parça denemesi, `shard_miss` hedef bulamayanıdır. Bir sayacın yokluğu, özellikle brood/rupture için, mekaniğin oyunda eksik olduğunu tek başına kanıtlamaz.

## 1. Kısa özet: seçtiğim beşer kombo

**En eğlenceli adaylar**

- **#50, tasarruflu süper kovan üçlüsü:** 25'ten başlayan koşuda 34 öldürme / 0 kaçan; itme, zırh kırma, ışık ve kanama aynı orduda birleşti, bir düşman hâlâ canlı.
- **#44, kanatan su + buzlu lav:** 138 donma ve 677 nova uygulaması, alanı kontrol makinesine çevirdi; 27 kaçak yüzünden zafer değil.
- **#39, ateşe üç küçük elektrik:** 329 zincir isabeti ve 65 öldürme / 0 kaçan, kardeş donörlerle paket temizleme fikrini ödüllendirdi.
- **#31, buz yumruklu golem:** 4 donmuş öldürme sonunda 12 parça denemesini açtı; 10'u hedef bulamadı.
- **#37, yanma→zehir→ölüm yıldırımı→buz:** üç kat derinlikteki son halkaya ulaşıp bir kez dondurması, gerçekten domino kurduğum hissini verdi.

**En güçlü bulduklarım — kendi aşamaları ve tabanları içinde, çapraz dalga sıralaması değil**

- **#50:** geç oyun 25'te 150 sn'de 34/0, ek 180 sn kontrolünde 35/0 ve 26'ya geçiş; nominal 10.632 mana / 15 taş.
- **#49:** geç oyun 25'te 34/1; aynı sade taban 1/34, fakat 14.832 mana ile #50'den pahalı ve bu pencerede daha çok kaçırdı.
- **#47:** 15'te üç zehirli meteor 34/1; üç sade meteor 10/25, 6.420 mana / 15 taş.
- **#25:** 13'te tek zehirli meteor 43/5; sade meteor 0/32, 2.140 mana / 4 taş.
- **#39:** 8'de tek üç-elektrikli ateş 65/0; sade ateş 16/16, 1.580 mana / 4 taş.

**En hayal kırıklığı yaratanlar**

- **#17:** buz parçalarının altına iki kat zincir kurdum; donmuş ölüm sıfır olunca 446 ek mana sonuç üretmedi.
- **#15:** zehir eşiğindeki ateşe 220 mana verdim; öldürme ve kaçak sade zehirle aynı kaldı.
- **#34:** donmadan üç mini kovan çıktı ama 300 ek mana savunma sonucunu değiştirmedi.
- **#35:** meteor yağmurundaki mini volkan 2 kez doğdu; toplam 2.460 manaya 0 öldürme / 35 kaçan kaldı.
- **#45:** 5.786 manalık üç kuleli büyük plan 20'de yalnız 1 düşman öldürdü; buz parçası kolu yine hiç açılmadı.

## 2. Bütün kombo denemeleri

Tarifler kule sırasındadır. Her deney bağlantısı altında giriş, gerçek çıktı, taban çizgisi ve denemeden önce alınan tooltip bulunur. Eksik/“ne gerekir” sütununda tetik koşulunu yakalayamamak ile gerçek eksik mekaniği ayırdım.

| # | Fikir (oyuncu dilinde) | Tarif(ler) / kuleler | Aşama | Çalıştı mı? | Kanıt | Performans (taban → kombo) | Maliyet mana / taş (taban) | Güç/maliyet | Eksik mekanik / ne gerekir | Oyuncu hissi | Deney dosyası |
|---|---|---|---|---|---|---|---|---|---|---|---|
''']
for c in rows:
 n=c['id'];d=load(c['key']);b=load(c['baseline']);status,judge,missing,feel,keys=N[n]
 recipes='<br>'.join(f'{i+1}: `{r}`' for i,r in enumerate(c['recipes']))
 perf=f"Ö {c['baseline_kills']}→{c['kills']} ({c['kills_delta']:+d}); K {c['baseline_leaks']}→{c['leaks']} ({c['leaks']-c['baseline_leaks']:+d}); D* {c['baseline_event_dps']:.2f}→{c['event_dps']:.2f} ({c['event_dps_pct']:+.1f}%)"
 links=f"[giriş](runs/{c['key']}.json) · [çıktı](runs/{c['output']}) · [taban](runs/{c['baseline_output']}) · "+' / '.join(f'[tip{i+1}](runs/{t})' for i,t in enumerate(c['tooltip_files']))
 stage=f"{c['wave']}→{c['wave_reached']} (T→{c['baseline_wave_reached']}); son canlı {c['alive_end']}"
 parts.append(f"| {n:02d} | {c['idea']} | {recipes} | {stage} | {status} | {ev(d,keys)} | {perf} | {c['cost_mana']} / {c['stones']} ({c['baseline_cost_mana']} / {c['baseline_stones']}) | {judge} | {missing} | {feel} | {links} |\n")

parts.append('''
## 3. Oyuncu olarak anlamadığım / şaşırdığım şeyler

- **“DPS” gerçekten can eksiltme mi?** Değilmiş; bu rapordaki en önemli ölçüm sürprizi. #31'in D*'ı %19,1 düşerken öldürme 7→14 ve kaçak 28→23 oldu. #41'de D* %10,4 düştü, kaçak 31→27 oldu. Kontrol, hedef seçimi, overkill ve farklı maruz kalınan düşmanlar bu ayrışmayı açıklayabilir; paylarını bu çıktı ayırmıyor.
- **Su donmayı hızlandırıyor diye donma yuvasına su taktım (#16).** Tooltip aslında suyun “eşikte” geleceğini söylüyor. İlk donmayı hızlandıracak ıslatma henüz yok; uygulama donduktan sonra geliyor. 6 donma / 6 itme var, fakat Ö10/K18 sonucu değişmedi.
- **Donma, parçalanma demek değil (#17/#42/#45).** Tooltip “donmuşken öldürülürse” diyor. #17'de 14 donma ve 29 nova, ama sıfır donmuş ölüm; parça ve elektrik sıfır. Bu, alt ağacın bozuk olduğunu göstermez. #31'de aynı tür kapı gerçekten açıldı.
- **12 parça gördüğüm sayaç, 12 isabet değil (#31).** 12 deneme, 10 hedefsiz; #36'da 3 denemenin tamamı hedefsiz. Oyuncu ekranında “parça çıktı ama boşa uçtu” farkı anlaşılmalı.
- **Elektrik G1 bana sekme vermedi (#40).** Tooltip bunu açıkça kilitli gösteriyor; yalnız 58,32 elektrik hasarı geldi, zincir isabeti sıfır. Grade kilidi hata değil, alışveriş kararının parçası.
- **Ateşe su koymak tamamen söndürmedi (#22).** 45 yanma, 79 ıslaklık, 31 itme var; Ö16→19, K16→13. Islaklığın yanmayı kısaltmasıyla ek su/itmenin getirisi aynı anda var olabilir; süre ve sönme sayacı olmadığı için net antagonizma miktarını ölçemedim.
- **Elektrik aşırı yüküne buz koyunca hemen donmadı (#27).** 60 soğuk uygulaması var ama donma sıfır. Tooltip hâlâ aynı hedefte soğuk eşiğini istiyor; toplam uygulama sayısı aynı hedefte birikim değildir.
- **Sınırsız aşı, sınırsız olay demek değil.** #21'de taşıyıcı dışı itme 2 sn sınırında; mini çağrılar kısa ömürlü ve beklemeli. #33'te 10 mini golem, #34'te 3 mini kovan, #35'te 2 mini volkan geldi; donör normal ana kuleye eşit değil.
- **Kardeşlerin zayıflaması toplamı mutlaka zayıf yapmıyor (#39).** Tooltip elektrik hasarını 7,2→5,4→4,0 düşürüyor, yine de her kardeş sekme getiriyor. 329 zincir isabetiyle 65 öldürme / sıfır kaçak, bu denemelerde en iyi tek kule paket temizliğiydi; farklı grade veya tek büyük elektrik donörüyle eşit bütçe A/B yapmadım.
- **Daha üst grade otomatik daha iyi savunma değil (#49/#50).** Ucuz sürüm sadece hasarı azaltmıyor: G3 su dalgayı, G3 kan rupture'ı da kaybediyor, aşılama noktası `wave` yerine `push` oluyor. #50'nin 150 sn penceresindeki kaçak avantajı “G3 her zaman G5'ten iyi” demek değil; olay şekli ve dalga ilerleyişi değişti. 180 sn kontrolünde pahalı #49 daha fazla öldürdü; ucuz #50 ise hiç kaçırmadan 25'i bitirdi.
- **Mana rünü okumak ile gelirini ölçmek farklı (#13/#46).** `mana_mark` var; elde edilen mana, crystallize taşı ve geri ödeme süresi bu sandbox raporunda yok. Bu yüzden “gelir üretmedi” demiyorum ve bunu ucuz ilan etmiyorum.

## 4. Tekrar eden eksik mekanikler / eksik görünürlük

**Bu 50 koşudan kesin “oyunda uygulanmamış” diye damgalayabileceğim bir combat mekaniği çıkmadı.** Tekrarlayan sorunların çoğu koşulu yakalayamamak veya rapor görünürlüğü:

| Tekrarlayan engel | Kombolar | Gördüğüm | Ne gerekir? |
|---|---|---|---|
| Donmuş ölüm kapısı | #16, #17, #28, #42, #45 | Donma var, donmuş ölüm yok; ölüme bağlı dal boşa bekliyor. | Ölümün donma penceresine denk gelmesi; hedef önceliği veya ikinci bitiriciyle okunabilir eşleştirme. Böyle bir ayarı eklemedim. |
| Parçaya komşu kalmıyor | #31, #36 | 12/10 ve 3/3 parça/ıskalama. | Donmuş ölümü kalabalığın içinde üretmek; arayüzde hedefsiz parçayı anlaşılır göstermek. |
| Eşik/ölüm/çağrı düşük sıklıkta | #15, #26, #27, #34, #35, #37 | Az yanma, az mini, soğuk birikmeden dağılan hedefler. | Bekleme, aynı hedef yığını ve son tetik kaynağını görmek; her aşıyı her vuruşta çalışır sanmamak. |
| Taşıyıcı dışı sınır / derinlik zayıflaması | #21, #22, #24, #37, #38 | Etki var; sınırsız döngü yok, son halka seyrek. | Tooltip'te olan 2 sn kısıtını ve zincir yolunu savaşta okunur kılmak. |
| Gerçek DPS raporlanmıyor | #01–#50 ve bütün tabanlar | D* canı aşan hasarı içeriyor. | `damage_real` ölçüm farkını ve kule katkılarını dışa aktarmak. |
| Gelir ve özel yetenek atfı eksik | #11–#13, #26, #31, #32, #38, #43, #46, #48–#50 | Brood, rupture, slam, gerçek mana/kristal ve status süresi ayrı sayılmıyor. | Çağrı spawn/öldürme, eşik tetik, bulaşma, gerçek gelir, kontrol süresi ve düşman türüne göre sonuç sayaçları. |

Öneriler mekanik ekleme talebi veya kod değişikliği değildir; oyuncu olarak neyin çalıştığını anlayabilmek için ihtiyaç listemdir.

## 5. İlginç mekanik birikimleri

1. **Zincir taşıyıcısı + paket yükü (#18/#19/#39).** #18 suyu 136 kez uyguladı/itti; #19 201 zincir isabetine ulaştı. #39'da 329 zincir isabetiyle ateşin yanma yükü de yayıldı (`status.burn=356`). Sadece ek elektrik sayısını artırmak yerine taşıdığı yükün çoğalması önemli görünüyor; karşılaştırmada bu payları tek tek ayırmadım.
2. **İtme + yürüyüş kanaması (#20).** 108 itme, 102 kanama uygulaması ve 2.119,35 kan hasarı; Ö9/K18→Ö44/K1. Ters kurulum #21 77 itme üretse de Ö21/K14→Ö20/K12 kaldı. Aşının hangi olaya oturduğu, iki rünün adından daha belirleyici.
3. **Alan vuruşu + yığınlanan zehir (#25/#47).** #25'te 203 zehir uygulaması ve 5.646,37 zehir hasarı, meteorun 4.139,36 darbe hasarını aştı. #47'de üç kule 290 zehir uyguladı. Bulaşmanın özel payı ayrı sayaç olmadığı için kesinleştirilemez; paket çapında zehir uygulaması kesin.
4. **Çağrıların sık saldırısı + status yükü (#31/#32/#46/#48–#50).** Golem buzla ölüm kapısını açtı; kovan zehirle 307 uygulamaya ulaştı. En güçlü örnek #50: ışık/zırh kırma/sersemletme/itme uygulama sayaçlarının her biri 2.171, kanama 2.169; 776 deliş ve 776 parça yayılımı çalıştırması. Bunlar benzersiz hedef veya gerçek kontrol süresi değildir, fakat yükün birden fazla taşıyıcıda dolaştığını kanıtlar.
5. **Alan + itme + donma (#44).** 174 itme, 173 kanama uygulaması ve buzlu havuzun 138 donma / 677 nova uygulamasıyla 5 donmuş öldürmeye ulaşması, iki kulenin en ilginç zinciri. 15 parça denemesi kaydedildi. Yalnızca su+volkan tabanı sıfır öldürürken 7 öldürdü; buna rağmen 27 kaçak kaldı.
6. **Ölüm tetikli üç kat zincir (#37) ve eşik tetikli üç kat zincir (#38).** #37'nin buz halkası sadece 7,58 hasar ve 1 donma verdi. #38'de son zehir halkası 8 uygulama ve 129,33 hasara ulaştı; 2.350,01 kan hasarı çok daha baskın. Zincirin sonuna pahalı rün koymak, orta halkalara yatırım kadar verimli olmayabilir.
7. **Boşa düşen yığın (#17/#45) ve pahalı dekorasyon (#48).** Donmuş ölüm yoksa bütün parça alt ağacı yok. #48'de iki meteor toplam 72,35 D* verirken kovan 352,84 D* verdi: toplamın %82,99'u. Buradan sonraki iki oyuncu fikrimi kovana çevirdim; otomatik düzeltme döngüsü çalıştırmadım.

## 6. Oyun sonu güç fantezisi: dalga 15–25+

| Kurulum | Aşama / son durum | Taban → kombo Ö / K | D* | Nominal mana / taş | Bende bıraktığı beklenti |
|---|---|---|---|---|---|
''')
for n in [47,44,45,46,48,49,50]:
 c=rows[n-1]
 parts.append(f"| #{n} | {c['wave']}→{c['wave_reached']}; {c['alive_end']} canlı kaldı | {c['baseline_kills']}/{c['baseline_leaks']} → {c['kills']}/{c['leaks']} | {f(c['event_dps'])} | {c['cost_mana']} / {c['stones']} | {N[n][3]} |\n")
parts.append('''
**“Geç oyunda ezici hisseden kurulum kurulabilir mi?”** Evet: ana 150 sn koşuda #50, sade üç kovanın 34 kaçağını sıfıra indirdi ve 34 düşman öldürdü. Bir canlı kaldığı için boss konusunda durdum ve aynı tarifleri birer kez 180 sn'ye uzattım. **#50 bu kontrolde 35 öldürme / 0 kaçak ile dalga 25'i tamamen bitirip 26'ya geçti.** Dalga 25'in 34 normal/hızlı/iri düşmanı ve bir bossu olduğundan bu, boss dahil dalga temizliğidir; daha sonraki dalgalarda sürekli kaçaksızlık kanıtı değildir. #49 daha hızlı ilerleyip 52 öldürmeye ulaştı, ama 1 kaçak verdi. Headless ölçüm ekranın gerçekten ne kadar görkemli göründüğünü söylemiyor.

**Oyuncu olarak alacağım tarif:** #50'nin her kulesi `hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}`; üç kule 10.632 mana / 15 taş. Aynı çizgide G5 su/kanlı #49 4.200 mana daha pahalı. 150 sn'de daha ucuz sürümde daha çok itme uygulaması (2.171 vs 1.879) var; 180 sn'de pahalı sürüm daha çok öldürüyor. Sonucu yalnız donör grade'ine bağlamıyorum: dalga biçimi ve açık yetenekler de farklı.

**Daha gösterişli/tatmin edici olması için:** kovanın hangi böceğinin ışık/zırh kırma yükünü taşıdığını, itmeyle kanamanın tetiklendiği anı, donmuş ölümü ve parçaların hedefsiz kaldığını seçebilmeliyim. Ortak işaretin belirgin olması, kısa süreli bir eşik halkası ve bossun kalan canının okunması, sayaç yoğunluğunu bir oyuncu olayına çevirir. Görsel/ses üretmedim veya mevcut efektin eksik olduğunu görmüş gibi söylemiyorum; bunlar görsel test için beklentilerim.

### Kalan düşman kontrolü: 180 sn (ek koşular)

Ana 50 satırın sürelerini değiştirmedim. #49/#50 ve ortak sade üç kovan tabanını yalnızca 180 sn'ye uzattım; ölçüm 175 sn, diğer bütün ayarlar aynı. Bu ek koşular yeni kombo sayılmadı.

| Tarif | Ö / K (taban → kombo) | D* (taban → kombo) | Ö /100 mana | D* /100 mana | Önlenen K /100 mana | Ö /taş | D* /taş | Önlenen K /taş | Son durum / dosyalar |
|---|---|---|---|---|---|---|---|---|---|
FOLLOWUP_TABLE

Bu kontrolde pahalı #49 toplam öldürmede önde; ucuz #50'nin avantajı sıfır kaçakla 25'i bitirmesi ve daha düşük yatırım. İki kurulumdan birini her ölçütte üstün ilan etmiyorum. Her ikisinde de dalga 26'da yaşayanlar var.

### O noktada karşılayabilir miyim?

İstenen ekonomi probunu **bir kez** çalıştırdım: `godot --headless --fixed-fps 60 --path repo -- --econ none --seed 3 --waves 15`. Ham kayıt: [economy_none.log](runs/economy_none.log). Sabit Fire3/Ice3/Electric3 ve dördüncü boş kuleyle son tamamlanan dalga 7 oldu; dalga 7 sonunda kale 16 HP, sonraki dalgada probe kayıpsız 15'e ulaşamadı. Bu probe'un kule/rün kurulumu ücretsiz ve mana başlangıcı 0; normal başlangıç bütçesiyle bir satın alma oynanışı değildir.

| Tamamlanan dalga | O dalgada mana kazancı | Birikimli kazanç (probe 0 başlangıç) | Kale HP |
|---|---|---|---|
''')
econ=[]
for wave,gain,hp in re.findall(r'ECON none wave=(\d+) rune_mana=[\d.]+ total_mana_gain=([\d.]+) hp=(\d+)',(R/'economy_none.log').read_text()):
 econ.append((int(wave),float(gain),int(hp)))
acc=0
for wave,gain,hp in econ:
 acc+=gain;parts.append(f'| {wave} | {gain:.1f} | {acc:.1f} | {hp} |\n')
parts.append('''
Ölçülen toplam **1.370,7 mana**. Normal başlangıçtaki 80 mana varsayımsal olarak eklenirse **1.450,7** eder; gerçek birikmiş cüzdan değildir, çünkü aradaki savunma harcamaları düşülmedi. #39'un nominal 1.580 manası bile bu toplamdan fazla; #47 6.420, #50 10.632, #49 14.832 mana istiyor. 15/20/25. dalga için bu probe'dan ölçülmüş gelir değeri **yok**; o aşamada kesin alınabilir/alınamaz demek doğru olmaz.

Zamanla mana +3/sn olduğundan “hangi dalgada alınabilir?” tek başına bir bütçe tanımı değil: oyuncu dalga başlatmadan bekleyebiliyorsa aynı dalgada da biriktirebilir. Örneğin 1.450,7'lik varsayımsal toplamdan, başka gelir/harcama olmadan #47'ye **27,6 dk**, #50'ye **51,0 dk**, #49'a **74,3 dk** ek pasif bekleme gerekir. Bunlar yalnız nominal fark / 3 hesabı; oynanmış beklemeler veya dükkân zamları dahil bütçeler değildir. Hızlı tempoda doğal ilerleyişte bu kurulumları 15–25'te satın alabildiğim kanıtlanmadı; mana yatırımı, aşamalı alışveriş veya uzun bekleme gerektiren hedefler gibi duruyor.

Taşlar öldürmeden gelir: normal/hızlı 1, iri 3, boss 10; başlangıç 6. Üç kule toplam 15 taş ister, başlangıca göre en az 9 taşlık ek öldürme geliri gerekir. Satış, harcama ve mana rünü kristalleri hesaba katılmadan daha kesin cüzdan çıkarılamaz. Geç kurulumlarda asıl nominal engel mana; bu, taşların bedava olduğu anlamına gelmez.

## 7. Maliyet dengesi: güç / maliyet defteri

Her satırdaki ok yine **taban → kombo**. `ΔK` = taban kaçanı − kombo kaçanı; pozitif sayı bu pencerede daha az kaçak, negatif sayı daha çok kaçak. Tabanın kendisine göre ΔK değeri sıfırdır. **Ö/100m, ΔK/100m ve D*/100m toplam kombo manasına; /taş toplam kule taşına bölünür.** Bu yüzden ΔK/100m, yalnız aşı ücretine göre marjinal getiri değildir. Gerçek DPS/100m ve gerçek DPS/taş tüm satırlarda ölçülemedi; D* onları temsil etmiyor. Farklı dalgalar arasında bu oranları ham sıralamak doğru değil.

| # | Mana taban→kombo | Ö /100 mana taban→kombo | ΔK /100 mana | D* /100 mana taban→kombo | Ö /taş taban→kombo | ΔK /taş | D* /taş taban→kombo | Yargı |
|---|---|---|---|---|---|---|---|---|
''')
for c in rows:
 C=c['cost_mana'];B=c['baseline_cost_mana'];S=c['stones'];BS=c['baseline_stones']
 parts.append(f"| {c['id']:02d} | {B}→{C} | {f(100*c['baseline_kills']/B)}→{f(c['kills_per100mana'])} | 0→{f(c['leaks_prevented_per100mana'])} | {f(100*c['baseline_event_dps']/B)}→{f(c['event_dps_per100mana'])} | {f(c['baseline_kills']/BS)}→{f(c['kills_perstone'])} | 0→{f(c['leaks_prevented_perstone'])} | {f(c['baseline_event_dps']/BS)}→{f(c['event_dps_perstone'])} | {c['judgment']} |\n")
parts.append('''
**Satın alma kararlarım:** #39 tek kule slotunda, #20 itme-kanama fikrinde, #25/#30 paket zehrinde ve #50 geç oyunda güçlü değer adayları. #14 ucuz toplam fiyatla faydalı, fakat D*/100 mana sade ateşten düşük; buna rağmen 9 daha az kaçağa değer verebilirim. #15/#16/#17/#24/#28/#34 aynı ya da hemen hemen aynı savunma sonucu için ekstra para istiyor. #26'nın ölüm meteoru çok hoş ama +1.240 mana, yalnız +2 öldürme / 2 daha az kaçak getirdi. #38'in üç katlı tarifi çalışıyor; 3.680 mana ile 6 öldürme / 29 kaçak hâlâ pahalı. #48 yerine #49/#50'ye bakarım: gövde, taşıyıcı ve destek seçimi, olabilecek her aileyi eklemekten değerli.

### Statik tarif fiyatı ile dükkânda ödenecek para

`--describe COST` ve `tower.cost_mana` normal G5 için 900, çağrı G5 (meteor/volkan/golem/kovan) için 1.220 mana kullanıyor. Gerçek dükkânda aynı rünün yakın geçmiş alımları `1.15^k`, en çok ×3 fiyatlanıyor; tamamlanan dalga alım sayacını yarıya indirip aşağı yuvarlıyor. Bu yüzden COST bir **nominal taban değer**, kesin alışveriş fişi değil.

Aşağıdakiler tek seferde sıfırdan bütün G1 girdilerini aldığım, dükkânın başlangıçta soğuk olduğu ve arada dalga bitmediği varsayımıyla **formülden hesaplanan tahmini alışveriş**. Oyunda satın alma deneyi değildir; normal alışverişi parçalara yaymak bu zammı düşürebilir. Birleştirme/aşı ücretleri dahil, kule taşları hariçtir.

| # | Nominal mana | Tek sefer alışveriş tahmini | Aşı ücretleri toplamı | Fiyat yorumu |
|---|---|---|---|---|
''')
for n in [14,17,20,25,37,38,39,47,48,49,50]:
 c=rows[n-1]
 parts.append(f"| #{n} | {c['cost_mana']} | {c['burst_shop_estimate_mana']} | {c['graft_fees']} | {c['judgment']}; gerçek alışveriş zamanlamasına bağlı |\n")
parts.append('''
### `20 × 1.3^(nodes−2)` aşı eğrisi adil mi?

İlk eklemelerin ücretleri 20, 26, 33,8, 43,94 mana; düz kardeş eklemesinde 2/3/4/5 düğüm toplam aşı bedeli yaklaşık 20/46/80/124. **Bu düğüm sayısı eğrisi; yalnız derinliğin fiyatı değil.** Alt ağaçların önce kurulması ve eklenme sırası toplamı da etkiler: #48'de beş düğümlü meteorun ücreti 118, beş düğümlü kovanın 124 mana.

Denediğim boyutlarda asıl pahalı şey donörleri satın alıp birleştirmek. #37'nin 2.040 manasında yalnız 80, #38'in 3.680 manasında yalnız 80, #50'nin 10.632 manasında toplam 372 mana aşı ücretidir. #17'de çalışmayan iki halka için ek toplam 446 mana verdim ama bunun yalnız 46'sı aşı ücretiydi. Dolayısıyla bu boyutta **“derin tarifler yalnız aşı eğrisi yüzünden pahalı” diyemem**; tetik sıklığı ve derinlikteki ×0,72 zayıflama daha hissedilir.

Oyuncu kararım: ilk birkaç aşı için bu ücret kabul edilebilir; çalışan sığ bir kurulum (#39) çok iyi değer verirken, tetiklenmeyen pahalı donörü (#17) daha ucuz aşı ücreti kurtarmaz. Önce maliyet ekranında dükkân zammını, beklenen tetik koşulunu ve hangi halkaya ne kadar para verdiğimi görmek isterim. Eğer ayar yapılacaksa test adayları kardeş sekmelerin toplam taşıma getirisi ve çağrıların yüksek sıklıkta status yaymasıdır; bu kısa seans doğrudan nerf miktarı seçtirmez. Beş düğümden büyük tek ağaç denemedim; çok büyük ağaçlarda üstel ücretin adilliğini bu veriyle doğrulayamam.

## 8. Yeni paketli dalgalar hakkındaki izlenimim

Aynı türün yakın aralıklarla gelmesi, tek hedefe büyük sayı eklemekten çok **yükü komşuya taşıyan tarifleri** cazip kıldı. #39 zincir, #25/#47 alan zehri, #30 deliş zehri ve #49/#50 çağrıların deliş/parça/itme yükleri bu koşullarda iyi sonuç verdi. #39'un 329 zincir isabeti ile sıfır kaçağı ve #25'in 203 zehir uygulaması somut kanıtlar. Bunlar eski dalga düzenine karşı A/B kazancı değildir; eski sürümü çalıştırmadım.

''')
parts.append('| Kombo | Ortalama zincir menzili komşusu | Ortalama yol aralığı (karo) | Mekanizma izlenimi |\n|---|---|---|---|\n')
for n in [17,25,31,39,44,47,49,50]:
 c=rows[n-1];density=c['density']
 parts.append(f"| #{n} | {f(density['neighbours_within_chain_range_avg'])} | {f(density['gap_tiles_avg'])} | {N[n][3]} |\n")
parts.append('''
Bu yoğunluklar kurulumun öldürme/itme davranışından da etkilenir; bağımsız bir giriş yoğunluğu kontrolü değildir. Tek tür paket, aynı hızdaki komşuların bir süre birlikte kalmasını kolaylaştırıyor gibi görünüyor. Fakat hızlı paketin savunma bölgesinden çıkması, kaba/boss paketinin geç ölmesi ve paket arası boşluklar farklı ihtiyaçlar yaratıyor; hedef türüne göre sayaç olmadığı için bunu nicel ayrıştıramıyorum.

Paketler **donmuş ölüm şartını ortadan kaldırmadı** (#17/#42/#45). #31'de parçaların 10/12'si hedefsizken komşu erişiminin yalnız ortalama yoğunlukla açıklanamayacağını gördüm: ölüm anındaki yer ve zaman önemli. #24'te havuzlu itme paket karşısında bile bir öldürmede kaldı; #35'te mini volkanlı meteor hiçbirini öldüremedi. #41'in su+elektriği, iki elektriğe göre daha az D* ile dört daha az kaçak verdi: paketleri yavaşlatmak ve tekrar vurdurmak da değer taşıyor.

## Tekrar üretme ve kanıt dosyaları

- [manifest.json](runs/manifest.json): 50 fikir, tarifler, başlangıç dalgaları, taban çizgisi kimlikleri.
- [summary.json](runs/summary.json) ve [summary.csv](runs/summary.csv): tüm ham sonuç bağlantıları, mekanik sayaçları, maliyetler, farklar ve maliyete göre normalize edilmiş sayılar; gerçek DPS alanları bilerek `null`.
- [play.py](runs/play.py): oyun dosyalarına dokunmadan tooltip alıp sandbox çalıştıran deney sürücüsü. Örneğin `python3 runs/play.py 20 20`; var olan çıktıyı tekrar oynatmaz. Tek bir koşuyu doğrudan yeniden oynamak için `repo/tools/sandbox.sh runs/p20.json runs/p20.replay.out.json`.
- Her `pNN.json` için `pNN.out.json`, `pNN.log` ve tooltip dosyaları mevcut. Tabanlar `b_w...json` / `.out.json`; paylaşılmış tabanlar aynı ayar ve konum için tekrar kullanılmaktadır.
- Başlangıçtaki [pilot.json](runs/pilot.json) / [pilot.out.json](runs/pilot.out.json), #16 fikrinin 120 sn'lik denemesidir; ana 50 satırın 150 sn metriklerine katılmadı.
- [validation.json](runs/validation.json): çıktı bütünlüğü, eşit konum/kule sayısı/en yüksek grade, izin verilen ayarlar ve oyun dosyası hash denetimi.

Bu seansın oyuncu alışveriş listesi: erken/ortada #39; paket zehri için #25; 15 civarında pahalı ama sade bir hedef olarak #47; 25'te uzun vadeli güç fantezisi için #50. Derin aşıları sırf güzel hikâyesi var diye almam: ilk kapının gerçekten açıldığını sayaçta görmek isterim.
''')
follow=[]
b=load('b_w25_hive3_180')
followlines=[]
for n in [49,50]:
 c=rows[n-1];d=load('p%d_180'%n);C=c['cost_mana'];S=c['stones'];K=d['enemies']['killed'];L=d['enemies']['leaked'];D=d['damage']['dps'];prevent=b['enemies']['leaked']-L
 follow.append({'id':n,'output':'p%d_180.out.json'%n,'baseline_output':'b_w25_hive3_180.out.json','enemies':d['enemies'],'event_dps':D,'real_dps':None,'cost_mana':C,'stones':S,'kills_per100mana':100*K/C,'event_dps_per100mana':100*D/C,'leaks_prevented_per100mana':100*prevent/C,'kills_perstone':K/S,'event_dps_perstone':D/S,'leaks_prevented_perstone':prevent/S})
 followlines.append(f"| #{n} ({C} mana / {S} taş) | {b['enemies']['killed']}/{b['enemies']['leaked']} → {K}/{L} | {f(b['damage']['dps'])}→{f(D)} ({100*(D/b['damage']['dps']-1):+.1f}%) | {f(K*100/C)} | {f(D*100/C)} | {f(prevent*100/C)} | {f(K/S)} | {f(D/S)} | {f(prevent/S)} | dalga {d['enemies']['wave_reached']}, {d['enemies']['alive_end']} canlı; [giriş](runs/p{n}_180.json), [çıktı](runs/p{n}_180.out.json), [taban](runs/b_w25_hive3_180.out.json) |")
(R/'followup_180.summary.json').write_text(json.dumps(follow,ensure_ascii=False,indent=2))
parts=[p.replace('FOLLOWUP_TABLE','\n'.join(followlines)) for p in parts]
(ROOT/'PLAYER_REPORT.md').write_text(''.join(parts))
print('Wrote PLAYER_REPORT.md,',len(rows),'combos,',len(''.join(parts).split()),'words')
