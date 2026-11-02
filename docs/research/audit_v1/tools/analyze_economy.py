import json,glob,collections,statistics,os
from pathlib import Path
root=Path(__file__).resolve().parent
runs=root/'runs'
acc=Path('repo/docs/research/economy_v2/final/runs')
accepted={}
for p in glob.glob(str(acc/'accepted-s*-i*.json')):
 d=json.load(open(p)); accepted[(int(d['seed']),int(d['investments']))]=d

def avg(x): return statistics.mean(x) if x else 0
def fmt(x,d=1): return f'{x:.{d}f}'
def md_table(headers,rows):
 return '| '+' | '.join(headers)+' |\n| '+' | '.join(['---']*len(headers))+' |\n'+'\n'.join('| '+' | '.join(map(str,r))+' |' for r in rows)

out=[]
out += ['# Audit v1: satın alma botu ve buz tetikleme ölçümleri','', 'Tarih: 2026-11-02. Tüm rakamlar audit kopyasında, Godot headless, gerçek runtime üzerinden üretildi. Bu rapor karar ya da sayı değişikliği değildir; aday araştırmaları ayrı listeler.','', '## A — Satın alma botu','', '### Kabul edilmiş 12 koşu: dalga bazında durum','', 'Üç tohum (3/17/42) × dört gerçek Mana yatırım seviyesi (0–3); her koşu 25 dalgayı tamamladı. Aşağıdaki hücrelerde ortalama ve gözlenen aralık var. `HP` satır sonu dalga HP’sidir; sızıntılar 0 olduğu için sabit kaldı.','']
rows=[]
for w in range(1,26):
 rr=[d['waves'][w-1] for d in accepted.values()]
 kills=[x['kills'] for x in rr]; leaks=[x['leaks'] for x in rr]; hp=[x['hp'] for x in rr]; towers=[len(x['setup']) for x in rr]; dps=[x['real_dps'] for x in rr]
 rows.append([w, f'{avg(kills):.1f} ({min(kills):.0f}–{max(kills):.0f})', f'{avg(leaks):.1f} ({min(leaks):.0f}–{max(leaks):.0f})', f'{min(hp)}–{max(hp)}', f'{avg(towers):.1f}', f'{avg(dps):.1f}'])
out.append(md_table(['Dalga','Öldürme ort. (aralık)','Kaçak ort. (aralık)','Kale HP aralığı','Kule ort.','Gerçek DPS ort.'],rows))
out += ['', '### Gerçek satın alma defteri ve taşlar','', 'Kabul edilen bot `hybrid` modundadır. Kategori toplamları aynı yatırım seviyesindeki üç tohum için mana bazında toplanmıştır. `Mana yatırım maliyeti` ayrıca gösterilir ve defter kategorileriyle örtüşür: yatırımın gövde/graft alımı ve derece yükseltmeleri zaten kule/yükseltme/graft satırlarında sayılır. Taş masrafı ayrı para birimidir.','']
rows=[]
for i in range(4):
 ds=[d for (s,j),d in accepted.items() if j==i]
 sums=collections.Counter()
 for d in ds:
  for p in d['purchases']:
   k=p['kind']; category={'tower':'Kule rünü','upgrade':'Derece yükseltme','mana_graft':'Mana grafti','chain_graft':'Zincir grafti','passive_pack':'Pasif paket'}.get(k,k)
   sums[category]+=float(p['mana'])
 inv=[x for d in ds for x in d['mana_investments']]
 rows.append([i,fmt(sums['Kule rünü'],0),fmt(sums['Derece yükseltme'],0),fmt(sums['Mana grafti'],0),fmt(sums['Zincir grafti'],0),fmt(sums['Pasif paket'],0),fmt(sum(x.get('cost',0) for x in inv),0),f'{min(d["waves"][-1]["stones"] for d in ds)}–{max(d["waves"][-1]["stones"] for d in ds)}'])
out.append(md_table(['Mana yatırım adedi','Kule mana','Yükseltme mana','Mana graft mana','Zincir graft mana','Pasif mana','Mana yatırım maliyeti*','W25 taş stoku'],rows))
out += ['', '*Yatırım sütunu örtüşen toplamdır. Bot kök yatırımı kullanır; bu kabul koşularında graft bedeli 0, yalnız zincir graftleri normal graft kategorisindedir. Taş kuleleri, mana harcamasına dahil değildir.','', '### Mana getirisi ve savunmadan vazgeçme','', 'Kabul koşusu `mana_mode=hybrid`: ilk yatırım Mana gövdesi, sonraki ikisi Mana G5 graftidir. Yatırımın kendi kaynak defteri `earned`, gerçek satın alma maliyeti `cost` ve raporlanan geri ödeme dalgasını kullanır. Savunma fırsat maliyeti eşlenik tohumda `iN` ile `i(N−1)` dalga çıktılarının farkıdır; eksi değer yatırım senaryosunun daha az öldürdüğünü gösterir. DPS farkı, yatırımın dalgasından başlayıp W25’e kadar olan dalgaların ortalamasıdır.','']
rows=[]
for n in (1,2,3):
 invs=[]; dkill=[]; ddps=[]; leak_delta=[]
 for seed in (3,17,42):
  d=accepted[(seed,n)]; b=accepted[(seed,n-1)]
  if len(d['mana_investments']) < n: continue
  inv=d['mana_investments'][n-1]; invs.append(inv)
  start=max(1,int(inv.get('wave',1)))
  a=d['waves'][start-1:]; z=b['waves'][start-1:]
  dkill.append(sum(x['kills'] for x in a)-sum(x['kills'] for x in z))
  ddps.append(avg([x['real_dps']-y['real_dps'] for x,y in zip(a,z)]))
  leak_delta.append(sum(x['leaks'] for x in a)-sum(x['leaks'] for x in z))
 rows.append([f'#{n}',f'{avg([x.get("cost",0) for x in invs]):.0f}',f'{avg([x.get("earned",0) for x in invs]):.0f}',f'{avg([x.get("earned",0)-x.get("cost",0) for x in invs]):+.0f}',','.join(str(x.get('payback_wave')) for x in invs),f'{avg(dkill):+.1f}',f'{avg(ddps):+.2f}',f'{avg(leak_delta):+.1f}'])
out.append(md_table(['Artımlı yatırım','Maliyet ort.','W25 kaynak getirisi ort.','Getiri−maliyet','Tohum başına payback W','Sonraki dalgalar Δ öldürme','Δ gerçek DPS ort.','Δ kaçak'],rows))
out += ['', 'Yatırım #1 için payback W18/16/17; #2 için W16/18/13; #3 için W23/22/geri ödenmedi. JSON’daki kendi kaynak defterinden alındı (tablodaki dalga numaraları tohum sırasıyla 3,17,42). Üçüncü yatırımın `i3` ile `i2` farkı, yalnızca o yatırımın nedensel etkisini kusursuz izole etmez; bot alım sırası, aynı cüzdanla yapılabilen sonraki yükseltmeleri de değiştirir. Bu nedenle savunma farkı strateji paketi marjinalidir.','', '### Gerçekte erişilen kurulumlar','', 'Kabul edilmiş kurulum anlık görüntüleri; dağılım 3 tohumun ortalaması. Sınıf/rarity/element sayıları gerçek RNG tohumlarıdır. `i0` savunma-only rota, `i3` üç Mana gövdeli rota. Recipe cell-eko etkili graftleri canonical metin olarak korunmuştur.','']
for i in (0,3):
 for w in (5,10,15,20,25):
  ds=[accepted[(s,i)] for s in (3,17,42)]
  setups=[next(x for x in d['waves'] if x['wave']==w)['setup'] for d in ds]
  count=avg([len(x) for x in setups]); mana=avg([next(x for x in d['waves'] if x['wave']==w)['wallet'] for d in ds]);stones=avg([next(x for x in d['waves'] if x['wave']==w)['stones'] for d in ds])
  cl=collections.Counter(t['class'] for ss in setups for t in ss); rar=collections.Counter(t['rarity'] for ss in setups for t in ss); recipe=collections.Counter(t['recipe'].split('{')[0].rstrip('12345') for ss in setups for t in ss)
  top=', '.join(f'{k}:{v}' for k,v in sorted(recipe.items()))
  out.append(f'**i{i} · W{w}:** kule ort. {count:.1f}/12, cüzdan {mana:.0f} mana, stok {stones:.0f} taş; sınıf dağılımı volley {cl["volley"]}/{sum(cl.values())}, sharpshooter {cl["sharpshooter"]}/{sum(cl.values())}; rarity common/uncommon/rare/epic/legendary = {"/".join(str(rar[x]) for x in ["common","uncommon","rare","epic","legendary"])}; element kökleri {top}.')
  out.append('')
out += ['#### Rarity / class toplamı (kule snapshot gözlemleri)','', 'Tekil kule değil, snapshot başına kayıt sayılır; aynı kule birden çok dalgada tekrar görünür.','']
rows=[]
for i in (0,1,2,3):
 towers=[t for (s,j),d in accepted.items() if j==i for wave in d['snapshots'] for t in wave['setup']]
 c=collections.Counter(t['class'] for t in towers); r=collections.Counter(t['rarity'] for t in towers); roots=collections.Counter(t['recipe'].split('{')[0].rstrip('12345') for t in towers)
 rows.append([i,len(towers),c['volley'],c['sharpshooter'],*(r[x] for x in ['common','uncommon','rare','epic','legendary']),', '.join(f'{k} {v}' for k,v in roots.most_common())])
out.append(md_table(['Yatırım','Snapshot sayısı','Volley','Sharpshooter','Common','Uncommon','Rare','Epic','Legendary','Recipe kök sayımı'],rows))
out += ['', '### Bot stres testleri','', 'Varyantlar gerçek satın alma botunun kopyasında çalıştırıldı (`econ_bot_audit.gd`); eklenen CLI kontrolleri yalnız görev kopyasında: `--tower-cap`, `--upgrade-after`, `--no-grafts`, `--wrong-elements`, `--random-order`, `--no-volley`. 25 dalga sınırı nedeniyle devam ediyor gibi görünen koşuların W25 HP’si raporlanır.','']
rows=[]
for p in sorted(glob.glob(str(runs/'bot-*-s3.json'))):
 d=json.load(open(p)); w=d['waves'];loss=next((x['wave'] for x in w if x['lost']),None); losses=[]; old=20
 for x in w:
  lost=max(0,old-int(x['hp']));
  if lost: losses.append(f'W{x["wave"]}:{lost}')
  old=int(x['hp'])
 label=Path(p).stem.replace('bot-','').replace('-s3','')
 rows.append([label,len(w)-(1 if loss else 0),loss or 'yok',w[-1]['hp'],int(sum(x['leaks'] for x in w)),', '.join(losses) or 'yok'])
out.append(md_table(['Varyant · seed 3','Tamamlanan dalga','Düşüş dalgası','Son HP','Kaçak toplam','HP kaybı/dalga'],rows))
out += ['', 'Stres kanıtı: 3 kule + yükseltmesiz oyuncu W6’da ilk canı kaybetti (−1), W8’de yenildi (W7 −12, W8 −7; toplam 20 kaçak). 3 kule, olağan yükseltme sırası W20’de −11, W21’de −9 ile yenildi. Yanlış fire/stone sırası W21–24 arasında 20 can yedi ve W24’te yenildi. Volley kapatılınca 25 dalga içinde 18 kaçak, W25 sonunda 2 HP kaldı. 6 kule, W10’a ertelenmiş yükseltme, graftsiz, rastgele sıra seed 3 koşularında 25/25 ve HP20. Graftsiz koşu, `--investments 0` ve tüm graftleri kapatır; mevcut bot Mana yatırımı olmadan da zincir graft satın alabiliyorsa ilgili varyantta bu da kapalıdır.','', '#### Dalga-temelli Mana bütçesi ve taş temposu (i0 ve i3, ortalama)','']
rows=[]
for i in (0,3):
 for w in (5,10,15,20,25):
  ds=[accepted[(s,i)] for s in (3,17,42)]; rr=[next(x for x in d['waves'] if x['wave']==w) for d in ds]
  spend=avg([x['cumulative_spending'] for x in rr]); gross=avg([x['cumulative_gross'] for x in rr]); stone_g=avg([x['stones_gained'] for x in rr]);stone_sp=avg([sum(y['stone_spending'] for y in d['waves'] if int(y['wave'])<=w) for d in ds])
  rows.append([f'i{i}/W{w}',f'{avg([x["wallet"] for x in rr]):.0f}',f'{gross:.0f}',f'{spend:.0f}',f'{stone_g:.0f}',f'{stone_sp:.0f}',f'{avg([x["stones"] for x in rr]):.0f}'])
out.append(md_table(['Anlık görünüm','Mana cüzdanı','Brüt gelir','Kümülatif mana harcama','Kazanılan taş','Kümülatif harcanan taş','Taş cüzdanı'],rows))
out += ['', '### Sonuç: ideal rota mı, kolay düşman mı, güçlü kurulum mu?\n\nKabul botu başarılı bir arketiptir ama 12/12 sonucu tek başına “denge iyi” demez. Aynı gerçek alım yolunda Mana’sız rota da 25/25, kale 20/20 tamamladı; graftsiz, W10’a kadar yükseltmeyi erteleyen ve rastgele yapı sıralı koşular da seed 3’te tamamladı. Buna karşılık yalnız 3 kule ile normal yükseltme W21’de, yükseltmesiz 3 kule W8’de, Fire/Stone ağırlıklı yanlış sıra W24’te öldü; sharpshooter-only kurulum W25’te 18 can kaybetti. Bu aralık, bir yandan bazı makul stratejilerin aşırı güvenli olduğunu, diğer yandan düşmanların her kurulum için “kolay” olmadığını gösteriyor.\n\nKanıta en çok uyan yorum: botun kaynak toplama, 12 kuleye çıkma, volley/focus karması ve kademeli yükseltmeleri oyuncudan daha düzenli; güçlü kurulumlar dalga başına tüm düşmanları temizliyor. Volley kapatma ve 3 kule testleri savunma yapısının önemini gösteriyor. Mana yatırımları kendi kaynak defterinde kârlı görünse de #1 ortalama −2.95 DPS marjı taşıdı, #3’ün bir tohumu W25’e kadar maliyetini çıkaramadı; Mana’nın defansif fırsat maliyeti ayrıca dikkate alınmalı.\n\nBunlar “düşmanlar kesin kolay” veya “setup kesin aşırı güçlü” hükmü için yeterli değil: stres varyantları bot sürümü, tek tohumlu çoğu test ve tek klasik harita ile sınırlı. Sonraki test: aynı alışveriş/karar kuralları altında kör/naive insan rotaları, gerçek oyun karar süreleri, farklı harita/tohumlar; özellikle W15–25’te sınıf ve element karışımlarını eşlenik oynatmak. Sayı değişikliği adayı değil, araştırma hipotezi olarak `volley` ağırlığı, 12 kuleye erişim temposu, late-wave kill/DPS sıçraması ve Mana graftlerinin gecikmeli getirisi izlenmeli.\n\n', '## B — Buz kombo deneyleri', '', 'Durum: matris koşuları devam ediyor; bu bölüm tamamlanınca gerçek deney JSON’larından doldurulacak.','', '## Yöntem ve sınırlar','', '- Kabul koşuları: `repo/docs/research/economy_v2/final/runs/accepted-s{3,17,42}-i{0,1,2,3}.json`; gerçek alım botu, `classic`, baştan sona 25 dalga.','- Stres testleri: her koşu ayrı Godot süreci ve `timeout 180s`; bot değişkenleri yalnız `econ_bot_audit.gd` kopyasında.','- Eşlenik seed farkı, botun oynadığı farklı satın alma sıralarının marjinal strateji farkıdır; saf laboratuvar tek-değişken causal etkisi değildir. Kule RNG / rarity gerçek bot RNG’sidir.','- Sandbox: gerçek Godot combat/runtime, classic harita, dalga modu; her durum için from=3/8/13/20, 100 sim-saniye, speed=3. Ice için `sandbox_ice_audit.gd` kopyası `frozen_until` durumunu frame bazında ölçer.','- Headless dummy renderer kaynak boşaltım uyarıları loglarda var; ölçüm sürecinde parse/sim error olmayan, JSON üretmiş koşular kullanılır. GPU/rendering görseli test edilmedi.','']
(runs/'REPORT.md').write_text('\n'.join(out))
print(runs/'REPORT.md')
