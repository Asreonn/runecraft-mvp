#!/usr/bin/env python3
"""Build the Turkish handoff from complete measured artifacts; no guessed results."""
from pathlib import Path
import json
import hashlib
import re
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'tests/artifacts/army_balance'
def read(name):return json.loads((ART/name).read_text())
def f(x):
 if x is None:return '≥120 (sınır)'
 return f'{x:.2f}'.rstrip('0').rstrip('.') if isinstance(x,float) else str(x)
def leaves(x,p=''):
 if isinstance(x,dict):
  for k,v in x.items():yield from leaves(v,p+'.'+k if p else k)
 elif isinstance(x,list):
  for i,v in enumerate(x):yield from leaves(v,p+f'[{i}]')
 elif isinstance(x,(int,float)) and not isinstance(x,bool):yield p,x
def table(headers,rows):return ['| '+' | '.join(headers)+' |','|'+'---|'*len(headers)]+['| '+' | '.join(map(str,r))+' |'for r in rows]
def diagnosis(row):
 if row['meaningful'] or not row['has_graft']:return row['reason']
 a,b=row['alone']['stats'],row['combo']['stats']
 if row['unchanged'] and b.get('status.slow',0)>a.get('status.slow',0):
  return 'Ek yavaşlatma uygulandı; ana etkinin güçlü yavaşlatması altında kaldı (en güçlü etki kazanır).'
 extra=sum(b.get(k,0)-a.get(k,0) for k in b if k.startswith('prop.') and k.endswith('.hit'))
 if row['unchanged'] and extra>0:
  return f'Yayılımda +{int(extra)} hedef teslimi sayıldı, ek HP/kontrol/Mana/taş yok. Salt yayılım alt olayları için payload sınırı; sayı artışı tek başına yeterli değil.'
 return row['reason']
def group(k):
 if k.startswith('scale.enemy')or k.startswith('waves'):return 'Ordu / düşmanlar'
 if k.endswith('.hit_damage')or(k.startswith('runes.')and(k.endswith('.hit')or k.endswith('.lava')or k.endswith('.punch')or k.endswith('.bite'))):return 'Vuruşlar'
 if any(x in k for x in ['trail_','pool_']):return 'Alanlar / izler'
 if any(x in k for x in ['cold_threshold','freeze','slow','max_stacks','max_int','rupture']):return 'Eşikler / kontrol'
 if any(x in k for x in ['chain','charge_max','discharge','shock']):return 'Sekmeler / elektrik'
 if k.startswith('coefficients')or k.startswith('carriers'):return 'Aşılar / ekonomi'
 return 'Tikler / durum hasarı'
REASONS={
 'Ordu / düşmanlar':'%50 daha çok birlik; toplam dalga canı ±%10. İlk dalga vuruş kırılma noktası korunur. Dalga tablosu.',
 'Vuruşlar':'Kademe beş dalgalık can büyümesine yetişir; tek kule vuruş/TTK tablosunda gerçek teslimat.',
 'Alanlar / izler':'Bir safı birkaç tik boyunca kapsar; AF2 ve alan başına hedef ölçümü.',
 'Eşikler / kontrol':'Öldürücü vuruş dahil gerçek tetik; donmuş süre/tavan deneyleri. G2 yavaşlatma hâlâ soğuk vermez.',
 'Sekmeler / elektrik':'Her açık kademe daha fazla komşuya ulaşır; 12 kişilik saf ölçümü.',
 'Aşılar / ekonomi':'Tek seçilmiş yetenek için derin hasar rahatlatıldı; aynı aile kardeşleri ve ekonomi sınırlı. AP6 taraması.',
 'Tikler / durum hasarı':'Kalabalıkta görünen, kademeyle artan süreli hasar; mevcut saniyelik saat ve kanın mesafe saati korunur.'}

def main():
 before=read('before-waves.json');after=read('after-waves.json')
 hits0=read('before-hits.json');hits=read('final-hits.json');combos=read('combo-final.json');cb0=read('combo-before.json')
 assert len(before['rows'])==len(after['rows'])==24
 assert hits['complete'] and combos['metadata']['complete'] and cb0['metadata']['complete']
 old=json.loads((ROOT/'tests/fixtures/army_feel_before.json').read_text());new=json.loads((ROOT/'data/rune_mechanics_v1.json').read_text())
 ap6=read('ap6.json')
 spec_sha=hashlib.sha256((ROOT/'data/rune_mechanics_v1.json').read_bytes()).hexdigest()
 def verify_hashes(hashes):
  for path,digest in hashes.items():
   local=ROOT/path.removeprefix('res://')
   assert local.is_file() and hashlib.sha256(local.read_bytes()).hexdigest()==digest,('stale measurement source',path)
 assert old==json.loads((ROOT.parent/'repo_base/data/rune_mechanics_v1.json').read_text())
 assert hits['metadata']['source_hashes']['res://data/rune_mechanics_v1.json']==spec_sha
 verify_hashes(hits['metadata']['source_hashes'])
 verify_hashes(ap6['metadata']['source_hashes'])
 assert ap6['metadata']['source_unchanged_during_probe'] and ap6['metadata']['source_hashes']['data/rune_mechanics_v1.json']==spec_sha
 for name in ['after-waves.json','after-large-waves.json']:
  measured=read(name)
  assert measured['source_unchanged'] and measured['source_hashes']['res://data/rune_mechanics_v1.json']==spec_sha
  verify_hashes(measured['source_hashes'])
 for measured in [combos,cb0]:
  assert measured['metadata']['spec_source_unchanged'] and measured['metadata']['runtime_source_unchanged']
 assert combos['metadata']['spec_sha256']==spec_sha
 verify_hashes(combos['metadata']['runtime_sha256'])
 af2=next(r for r in combos['rows'] if any('AF2' in s for s in r['sources']))
 lines=['# RuneCraft — savaş hissi ayarı (AP1–AP6, AO4)', '',
 'Kullanıcı kapsamındaki sayı ayarı uygulandı; seçilen değerler geçici denge adayıdır. Sayılar ortak mekanik dosyasında; Godot ve Python aynı rün verisini kullanır. Kamera, sis, keşfedilmiş hücre hedefleme, kamp başına beş dalga ve seçilmiş tek donör yeteneği korunur. EN/TR sayısal açıklamalar ortak veriden türetilir.', '',
 'Ölçüm: seed 3; referans sandbox/bot haritası klasik harita ve ayrıca standart büyük harita. Sabit savaşlarda sekiz common Uzakgöz kulesi; tek hedef Işık, alan Meteor, iz Ateş, karma Işık/Meteor/Ateş/Elektrik. Kademe 1–5 / 6–10 / 11–15 / 16–20 / 21–25 dalga bantlarına uyar. Arketipler eşit fiyatlı değildir; her kurulum kendi eski hâliyle karşılaştırılır. Sabit kurulumlar bağışlı sandbox deneyidir; botlarda gerçek cüzdan/kale kullanılır. Ölçümde harita keşfedilir; oyunun sis kuralı değiştirilmez. Canlı sayısı bütün haritadadır, belirli kameranın ekran içi sayısı değildir; ekran/GPU kabulü ayrıdır.', '',
 'Bütün Godot çağrıları headless, ortak godot.lock, nice 10 ve zaman aşımı altında. Gerçek `_process(0.05)` ve gerçek mermi/VFX teslimi kullanılır. Önce/sonra sayı ölçümleri aynı saf koduyla yapılır; önce sütunu donmuş eski spec’i kullanır. AO4 öncesi trafik/yerleşim karşılaştırması ayrı çalışmadır. CPU ölçümü çizim/FPS/GPU kanıtı değildir. TTK: ilk gerçek HP kaldırmasından ölüme kadar; tek kule tablosunda ayrıca saldırı başlangıcından ölüm zamanı vardır. Kaçan ve 120 sn sınırında ölmeyen hedefler başarı sayılmaz.', '',
 '## Sonuç ve sınırlar', '',
 '- Ordu sayısı %50 arttı; normal canı üçte bir azaldı. Toplam dalga canı yaklaşık korunur; tek boss kaldığı için boss payı biraz düşer.',
 '- Destek rünlerinin geç oyundaki 100+ vuruş sorunu ayrıca giderildi. Yalnız hasar rününü düzeltmek yetmiyordu.',
 f"- AF2: tek rün {f(af2['alone']['damage_real'])} → kombo {f(af2['combo']['damage_real'])} gerçek HP hasarı (+%{f(af2['damage_delta_pct'])}); +{f(af2['control_delta_pp'])} yüzde puanı hareket engelleme. Üst kademe buzun öldürücü ilk vuruşunda da donma olayı oluşur; alan gruba ulaşır. G2 yalnız yavaşlatır, soğuk eklemez. Döngünün kökü ana kulenin saldırısıdır; bütün grubun kalıcı durması garanti edilmez.",
 '- Her geçerli tarif ölçüldü; koşulu oluşmayan savunma/iyileştirme yeteneklerine veya öldürme tavanına takılan aşıya sahte hasar katkısı yazılmadı. Aşağıdaki sıfır/eşik altı satırlar açık kalır.', '',
 f"**AP5 hedefi karşılanmadı:** aynı 229 aşılı kurulumda katkı eşiğini geçen sayı {cb0['summary']['meaningful']} → {combos['summary']['meaningful']}; tamamen sıfır kalan {cb0['summary']['unchanged_grafts']} → {combos['summary']['unchanged_grafts']}. Ana rünlerin geç kademe vuruşları HP eğrisine yetişince düşük kademe donörlerin göreli katkısı küçülür. Bu sayısal ödünleşim ve koşulsuz çalışmayan alt olaylar yüzünden bütün aşıların iyileştiği iddia edilmiyor. Aday, bütün hedefleri geçmiş nihai denge olarak sunulmuyor.", '',
 '## Eski → yeni: değişen her sayı', '',
 'Eski sütun çalışma başlamadan önceki repo_base spec’idir. Koddan veriye taşınan hp_base=14 / hp_growth=1.22 ve yeni açık area_secondary_damage=1 aynı davranışı korur. Mana ekonomi derinliği önce ortak 0.72 idi; artık ayrı 0.72, oran değişmedi. Tür hızları, zırhları, model/can barı geometrisi, fiyatlar ve saldırı aralıkları yerinde kaldı. “Isı” ayrı bir dövüş durumu değil, ateş açıklamasıdır; yeni bir ısı sistemi icat edilmedi.', '']
 olds=dict(leaves(old));news=dict(leaves(new)); changes=[]
 for k,v in news.items():
  prior=olds.get(k,'— (yeni veri)')
  if prior!=v:changes.append((group(k),k,prior,v))
 for section in REASONS:
  rr=[(f'`{k}`',f(o),f(n),REASONS[section])for g,k,o,n in changes if g==section]
  if rr:lines+=['### '+section,'']+table(['Sayı','Eski','Yeni','Neden / ölçüm'],rr)+['']
 lines += ['Alan yarıçapındaki iki sabit (`runes.fire.ops.burn.trail_r` ve seçilmiş `fire_trail` ihracının `r` alanı) 0,35 iken artık `$trail_r` okur: G3/G4/G5 için 0,60/0,70/0,80. Üstteki kademe satırları bu değişimin gerçek değerleridir. Yeni alan katsayısı 1,0 davranış değişikliği değildir. Fiyat/gelir bütçesi değişmedi; ekonomi derinliği önce ortak 0,72, şimdi ayrı 0,72.', '']
 lines+=['### Korunan saatler ve aktivasyon sınırları','',
 'Saldırı hız çarpanı 2: Işık 0,50 sn, Elektrik yaklaşık 0,54 sn, Ateş/Buz/Su 0,75 sn, Taş 1,10 sn, Mana 0,70 sn (common Uzakgöz). Yanma/zehir ve alan saatleri 1 sn; kanama hasarı yürünülen mesafeye göre, alt olay her 1 karo. Tik hasarı süreli hasarda saniyelik veridir; hız çarpanı hasarı gizlice ikiye katlamaz. Alan üst sınırı kule başına 8; kök olay bütçesi 16; sert nesil sınırı 8. Bu sınırlar büyük ağaçların CPU maliyetini sınırlar. Ölçülen 1/5/10/15/20/25 dalgalarında normal hızlı vuruşlar hedef bandındadır; yavaş Meteor G1 ilk vuruşu %49,5 ile bandın dışındadır ve ağır alan silahı istisnası olarak raporlanır.', '',
 '## Dalga başına önce / sonra (gerçek çatışma)', '',
 'Canlı medyanı bütün dalga boyunca örneklenir; tepe aynı anda gerçek canlı sayısıdır. Hızlı öldürme geç dalga medyanını azaltabilir. Hasar gerçek HP kaldırmasıdır, overkill dışarıda. K/Kaç = öldürülen / kaçan. CPU p95, 50 ms simülasyon adımının duvar süresidir; probe sayaçları ve başsız VFX güncellemesi dahildir.', '']
 for archetype in ['single','area','field','mixed']:
  b=[r for r in before['rows']if r['archetype']==archetype];a=[r for r in after['rows']if r['archetype']==archetype]
  lines+=['### '+archetype,'']+table(['Dalga','Düşman eski→yeni','Canlı medyan','Canlı tepe','K/Kaç eski→yeni','Gerçek DPS','CPU p95 ms','Alan hedef/tik'],[
   [x['wave'],f"{y['total']}→{x['total']}",f"{y['alive_median']}→{x['alive_median']}",f"{y['alive_peak']}→{x['alive_peak']}",f"{f(y['killed'])}/{f(y['leaked'])}→{f(x['killed'])}/{f(x['leaked'])}",f"{f(y['real_dps'])}→{f(x['real_dps'])}",f"{f(y['process_ms_p95'])}→{f(x['process_ms_p95'])}",f"{f(y['field_targets_per_tick'])}→{f(x['field_targets_per_tick'])}"]for y,x in zip(b,a)])+['']
 p0=max(r['process_ms_p95']for r in before['rows']);p1=max(r['process_ms_p95']for r in after['rows']);peak=max(r['process_ms_peak']for r in after['rows'])
 lines += [f'Klasik harita en kötü p95 {f(p0)}→{f(p1)} ms; yeni en kötü tek adım {f(peak)} ms. Önerilen CPU kapısı p95 ≤16,7 ms; tepe sıçramalar ayrıca raporlanır. Kalabalığın maliyeti gerçek; mevcut geç oyun GPU/FPS bütçesi ayrıca Claude tarafından ölçülmeli.', '']
 for name in ['before-large-waves.json','after-large-waves.json']:
  q=read(name);assert len(q['rows'])==24
 b=read('before-large-waves.json')['rows'];a=read('after-large-waves.json')['rows']
 large_p95=max(x['process_ms_p95'] for x in a);large_peak=max(x['process_ms_peak'] for x in a)
 lines += [f'**Büyük harita CPU sınırı açık:** en kötü p95 {f(large_p95)} ms, tek adım tepesi {f(large_peak)} ms. Önerilen 16,7 ms p95 sınırı '+('geçildi.' if large_p95<=16.7 else 'aşıldı; bu kapı geçmedi.')+' İlk dalgadaki varlık/yol oluşturma sıçramaları da tepeye dahildir. Sayısal doğruluk testleri yeşil olsa bile bu ölçüm performans kabulü değildir.', '']
 lines+=['### Standart büyük harita — aynı seed ve kurulum','']+table(['Arketip','Dalga','Canlı medyan eski→yeni','Tepe','K/Kaç','CPU p95 ms','Tepe ms'],[
  [x['archetype'],x['wave'],f"{y['alive_median']}→{x['alive_median']}",f"{y['alive_peak']}→{x['alive_peak']}",f"{f(y['killed'])}/{f(y['leaked'])}→{f(x['killed'])}/{f(x['leaked'])}",f"{f(y['process_ms_p95'])}→{f(x['process_ms_p95'])}",f(x['process_ms_peak'])]for y,x in zip(b,a)])+['']
 lines+=['## Tek kule: can payı ve düşman türüne göre TTK','',
 'Hareketsiz hedef gerçek mermi teslimini/zırhı ölçer. Su itişi hedefi menzilden çıkarabilir; bu durumda TTK sansürlüdür. Meteor aynı menzilde karo merkezine yakın yol noktasında sınanır; rastgele köşe konumunda hedefi ıskalaması deneme kusuru olurdu. Hızlı ve elit/boss daha farklı can/zırh kullanır. Hasar kalemi ilk HP kaldırması; zehir/kan ayrı durum deneyindedir.', '']
 lookup={(h['wave'],h['rune'],h['kind']):h for h in hits0['hits']}
 for rid in ['light','fire','ice','electric','water','stone','meteor','mana']:
  rows=[]
  for wave in [1,5,10,15,20,25]:
   q={h['kind']:h for h in hits['hits']if h['wave']==wave and h['rune']==rid};x=q['normal'];o=lookup[wave,rid,'normal']
   rows.append([wave,x['grade'],f"%{f(o['first_hit_hp_fraction']*100)}→%{f(x['first_hit_hp_fraction']*100)}",f"{o['attacks']}→{x['attacks']}",*[f"{f(lookup[wave,rid,k]['ttk_s'])}→{f(q[k]['ttk_s'])}"for k in ['normal','fast','brute','boss']]])
  lines+=['### '+rid,'']+table(['Dalga','Kademe','Normal can/vuruş','Saldırı sayısı','Normal TTK sn','Hızlı TTK sn','Elit TTK sn','Boss TTK sn'],rows)+['']
 lines+=['## Eşik / sekme / tik ölçümleri','',
 '12 gerçek düşman, dört üçlü saf, saflar arası 0,22 karo; 15 sn. Bu kontrollü komşu ve tekrar fırsatı deneyi, hareketli dalganın öldürme oranı değildir. Donmuş pay, bütün düşmanların kişi-zamanıdır; donma sayacı uzatmaları da sayar. Kan tavanı yırtılmada hemen harcandığı için tavan tetik sayacı da verilir. Zehir tavan payı zehirli kişi-zaman içindedir.', '']
 d0={x['recipe']:x for x in hits0['dense']}
 lines+=table(['Rün','Donma/dk eski→yeni','Donmuş pay','Elektrik ort. hedef/saldırı','Tavan tetik/15sn','Tavanda durum-zaman payı'],[
  [x['recipe'],f"{f(d0[x['recipe']]['freezes_per_minute_per_tower'])}→{f(x['freezes_per_minute_per_tower'])}",f"%{f(d0[x['recipe']]['frozen_time_share']*100)}→%{f(x['frozen_time_share']*100)}",f"{f(d0[x['recipe']]['average_chain_targets_per_attack'])}→{f(x['average_chain_targets_per_attack'])}",f"{f(d0[x['recipe']]['cap_threshold_events'])}→{f(x['cap_threshold_events'])}",f"%{f(d0[x['recipe']]['cap_time_share_of_status_time']*100)}→%{f(x['cap_time_share_of_status_time']*100)}"]for x in hits['dense']])+['',
 '## Satın alan referans botlar ve ekonomi','',
 'Gerçek başlangıç cüzdanı ve 20 canlık kale; bağış/ölümsüzlük yok. Bot aynı satın alma politikasını kullanır, daha fazla öldürme yeni satın alma yolları açabilir. Öldürme başına ödül aynı kaldığı için daha büyük ordudan daha çok Mana/taş gelir; daha kısa dalga pasif gelir süresini azaltabilir. Bu yüzden gelir yalnız aşı katsayılarının değil bütün koşunun sonucudur. Derin tarif maliyetleri AP6’da ayrıca ayrılır.', '']
 for bot in ['econ','persona']:
  b=read('before-'+bot+'.json');a=read('after-'+bot+'.json');m0={r['wave']:r for r in b['waves']};m={r['wave']:r for r in a['waves']}
  measured_sha=a.get('spec_sha256',a.get('runtime_script_sha256',{}).get('res://data/rune_mechanics_v1.json'))
  assert measured_sha==spec_sha,('stale bot',bot,measured_sha)
  verify_hashes(a['runtime_script_sha256'])
  rr=[]
  for wave in [1,5,10,15,20,25]:
   x=m.get(wave);y=m0.get(wave)
   if not x or not y:rr.append([wave,'ölçülmedi','ölçülmedi','ölçülmedi','ölçülmedi']);continue
   rr.append([wave,f"{f(y['kills'])}/{f(y['leaks'])}→{f(x['kills'])}/{f(x['leaks'])}",f"{y['hp']}→{x['hp']}",f"{f(y['cumulative_gross'])}→{f(x['cumulative_gross'])}",f"{f(y['cumulative_spending'])}→{f(x['cumulative_spending'])}"])
  lines+=['### '+bot,'']+table(['Dalga','K/Kaç','Kale canı','Toplam brüt Mana','Toplam harcama'],rr)+['',f"Kaybedilen dalga eski→yeni: {b.get('lost_wave')}→{a.get('lost_wave')}. Kaybedildiyse sonraki dalga ölçülmüş sayılmaz.",'']
 lines += ['## Aşı güçsüzleştirmesi gerekli mi?','',
 '**Genişlikte evet. Seçilen aday: hasar derinliği 0,80; aynı aile genişliği 0,75; ekonomi derinliği 0,72; kontrol 0,85.** Tek seçilmiş yetenek için hasar derinliği 0,72’den 0,80’e yükseltildi. Derinlik 1,0’ın bu sonlu taramada kontrolden çıktığı kanıtlanmadı; 0,80 ölçülmüş, temkinli bir seçimdir, matematiksel optimum veya zorunluluk iddiası değildir. Alanı/tiki her tetikleyişte tam bir yeni doğrudan vuruşa çevirmek bütçeyi büyütür; tik 0,45, durum 0,60, alan 0,30 seçildi. Doğrudan/seyrek eşik olayları 1 kalır. Süre/radyus/hedef sayısı zayıflatılmaz.', '',
 'Genişliği kaldırmak güvenli değil: aynı olayın düz hasar işlemleri tek uygulama bütçesini paylaşır; 16 işlem bütçesi 16 kardeşin hasarını tek başına sınırlamaz. 0,75 geometrik seri aynı aile katkısını en güçlü aşısının 4 katı altında tutar; kardeş eklemek skaler toplamı azaltmaz. Derinlik 1,0 pahalı ağaçlara daha çok güç verir ama ucuz tekrar/taşıma kollarını da büyütür. Ekonomi aynı hasarı iki kez çeviremez; derin ekonomi oranını ayrıca artırmak yine gelir tavanına daha erken eriştirir. Aşağıdaki tarama bunu ayrı ölçer.', '']
 lines += (ART/'ap6.md').read_text().splitlines()[2:]+['']
 chosen=next(m for m in ap6['models'] if m['depth']==new['coefficients']['depth_damage'] and m['width']==new['coefficients']['width_decay'] and m['carriers']=='current')
 lines += ['### Güç / maliyet ödünleşimi (seçilen aday)', '']+table(['Kurulum','Tarif Mana bedeli','DPS','1000 Mana başına DPS','Ana rün bedeli / DPS'],[
  [r['id'],r['cost']['total_mana'],f(r['dps']),f(r['dps_per_1000_mana']),f"{r['host_alone']['cost']['total_mana']} / {f(r['host_alone']['dps'])}"]
  for r in chosen['rows'] if r['id'] in ['single_hit','nested_4','siblings_damage_16','stress24_picked_rebuild']])+['',
 'Maliyet derin/büyük tarifte gücün çok önünde büyüyor; 24 düğüm 25.523 Mana, yalnız ana G5 900 Mana. Bu nedenle derinlik zayıflamasının vazgeçilmez olduğu sonucunu çıkarmıyoruz. Tek kule/taş kısıtı ve farklı kontrol/alan etkileri bu ham DPS/Mana tablosunda fiyatlanmış değildir. Ücretler bu görevde değiştirilmedi.', '',
 '## Bütün kombo tarifleri: ana rün tek başına → aşılı','',
 'Önerilen anlamlı fark eşiği: gerçek hasar veya öldürmede +%15; yahut toplam/menzil içi hareketi engelleme payında +5 yüzde puanı; ekonomi için en az +1 gerçek rün Mana veya kristalleşmeden +1 mana taşı. İki tarafta aynı kule hücresi, seed ve düşman canı zorunlu; başlangıç hücre haritası her deneyde geri yüklenir. İlk yerleşim-kayması deneyi INVALID-placement-drift klasöründedir ve bu raporda kullanılmaz. Akış 0,2 sn/asker, 24 sn, canlı ölçüm üst sınırı 96. Her hedef normaldir; koşulsuz savunma/heal kabulü yapılamaz.', '',
 f"Geçerli {len(combos['rows'])} tekilleştirilmiş kurulum; {combos['summary']['grafted']} aşılı, {combos['summary']['meaningful']} eşik üstü, {combos['summary']['unchanged_grafts']} tamamen aynı kalan aşı. Önceki eşik üstü sayı {cb0['summary']['meaningful']}. Beş geçersiz girdi (bozuk JSON ve kasıtlı kilit/bilinmeyen yetenek ret senaryoları) JSON'da kaynak/sebepleriyle tutuldu; başarıdan çıkarıldı. Kaynaklar: tests/fixtures, 24 v4, 171 picked parity girdisi ve kullanıcı kaydı.", '']
 bmap={r['id']:r for r in cb0['rows']}
 lines+=table(['Tarif / kaynak','Eski katkı %','Yeni tek→kombo HP','Yeni K/Kaç tek→kombo','Yeni katkı %','Kontrol farkı pp','Mana farkı','Kristal taşı farkı','Durum / neden'],[
  ['`'+'; '.join(x['recipes'])+'`',f(bmap[x['id']]['damage_delta_pct']),f"{f(x['alone']['damage_real'])}→{f(x['combo']['damage_real'])}",f"{x['alone']['killed']}/{x['alone']['leaked']}→{x['combo']['killed']}/{x['combo']['leaked']}",f(x['damage_delta_pct']),f(x['control_delta_pp']),f(x['rune_mana_delta']),x['rune_stones_delta'],'GEÇTİ'if x['meaningful']else diagnosis(x)]for x in combos['rows']])+['']
 zero=[x for x in combos['rows']if x['has_graft']and x['unchanged']]
 lines+=['### Sıfır katkılı ve eşik altı tarifler','']
 for x in zero:lines.append('- `'+ '; '.join(x['recipes'])+'`: '+diagnosis(x))
 if not zero:lines.append('Tamamen sıfır katkılı aşı yok. Eşik altı katkılar yukarıdaki tabloda ayrı gösterilir.')
 lines+=['','Kod/sayaç yorumu: örneğin Su dalgası → Taş parçaları dalında parça teslim sayacı artar, nominal hasar bile artmaz. `combat.gd::_sub` ana payloadı yeni alt olaya miras vermez; yalnız yayıcıdan oluşan boş bir alt olayın katsayısını büyütmek hasar üretmez. Bu davranışı değiştirmek ayrı genel mekanik revizyonu olur; bu sayı ayarında değiştirilmedi. Ana rünün daha güçlü yavaşlatmasına daha zayıf aynı durum eklemek de mevcut en güçlü etki kuralıyla sıfırdır.','',
 'Sonlu sürede HP kaldırması hedef değiştirme, öldürme tavanı ve trafik yüzünden azalabilir. Bu, daha düşük derlenmiş hasar gücüyle aynı iddia değildir. Monotonluk ayrı no-kill referans deneyiyle sınanır; bütün durumlarda mutlak öldürme monotonluğu iddia edilmez. Mevcut 403 ekleme kapısı >%2 düşüşe izin vermez; tolerans ve örnek kümesi açıkça sınırlıdır.','',
 '## AO4 — düzenli saflar','',
 'c1’in üçlü saf, sabit şerit ve yumuşak köşe çalışması korundu. Kontrol/hasar/kayıp yalnız etkilenen saftaki bağları çözer; komşuyu sahte bir engelle kilitlemez. Testlerde şerit değişimi ve gövde aralığı ihlali sıfır; saf yayılımı yaklaşık 0,024 karo altında. %50 büyük orduda doğal kabul kuyruğu en çok yaklaşık 0,92 sn ve dört kısa alt grup oluşturabiliyor; eski 0,75 sn/üç alt grup eşiğini sessizce geçmiş saymadık. Yeni sınır 1 sn/dört grup; yapay paket beklemesi eklenmedi.','',
 '| Saf sayısı / geometri | Eski | Yeni |\n|---|---|---|\n| Birliklerin çıkışı | Tek tek, şerit dönüşümlü | Aynı türden en çok 3 birlikte; 2 kişi dış şeritlerde, 1 kişi merkezde |\n| Normal/hızlı dış şerit | ±0,16 karo | ±0,17 karo |\n| Brute dış şerit | ±0,16 karo | ±0,206 karo |\n| Ritim | Asker başına en çok 0,24 sn | Saf içi eşzamanlı; saf beklemesi iç ritimlerin toplamı, en çok 0,60 sn |\n| Model / minimum merkez aralığı | ×0,28 / 0,16 karo | Aynı |', '',
 '## Kabul / kayıt / açık işler','']
 for name,label in [('godot-full.log','Godot tam suite'),('python-full.log','Python tam suite')]:
  text=(ART/name).read_text();summary=[x for x in text.splitlines()if re.search(r'checks passed|recipes passed|additions,|passed$|Ran \d+ tests',x)]
  assert not re.search(r'^FAIL|SCRIPT ERROR:|Parse Error:|HARNESS_ERROR',text,re.M),name
  if name=='godot-full.log':
   totals=re.search(r'(\d+)/(\d+) checks passed',text);assert totals and totals[1]==totals[2]
  else:
   parities=re.findall(r'compiler parity(?: \([^)]*\))?: (\d+)/(\d+) recipes passed',text)
   assert 'FAILED' not in text and len(parities)==3 and all(a==b for a,b in parities)
  lines += ['- '+label+': '+'; '.join(summary)]
 smoke=json.loads((ROOT/'tests/artifacts/sandbox-smoke.json').read_text())
 assert isinstance(smoke,dict) and smoke['measured_s']>0 and smoke['damage']['real_total']>0 and smoke['enemies']['killed']>0
 assert smoke['experiment']==json.loads((ROOT/'docs/sandbox/user_combo.json').read_text())
 lines+=[f"- Gerçek tools/sandbox.sh sonucu: {f(smoke['measured_s'])} sn ölçümde {smoke['enemies']['killed']} öldürme / {smoke['enemies']['leaked']} kaçak; {f(smoke['damage']['real_total'])} gerçek HP hasarı ({f(smoke['damage']['real_dps'])} DPS). 8 sn ısınma ölçüm dışıdır. Çıktı `repo/tests/artifacts/sandbox-smoke.json`; config ve gerçek olaylar doğrulandı.",
 '- Kayıt şeması v7, envanter/para taşıması gerekmedi. Hiçbir oyuncu kaydı değiştirilmedi. Eski rünlerin sayıları yeni ortak veriyle hesaplanır.',
 '- GPU, oyun penceresi ve rendered suite çalıştırılmadı; COMMON gereği Claude’a ait. Can barının gerçek ekrandaki okunurluğu ve büyük ordunun çizim maliyeti açık görsel kabul kapısıdır.',
 '- Savunma/iyileştirme gibi henüz düşman davranışı olmayan yeteneklerin anlamlı katkısı bu akışla kabul edilemez; sıfır satırları açık iş olarak durur. Fiyat/gelir dalga tablosuna göre sonraki oyuncu testinde yeniden gözlenmeli.',
 '- Yeni UI sanatı gerekmiyor.', '']
 for name in ['godot-full.log','sandbox-smoke.log']:
  log=(ART/name).read_text().splitlines();errors=sum(s.startswith('ERROR:') for s in log);warnings=sum(s.startswith('WARNING:') for s in log)
  lines += [f'- `{name}`: {errors} ERROR / {warnings} WARNING; script/parse hatası 0. ERROR satırları runner’ın önceden tanımlı Dummy PagedAllocator ve RID çıkış tanılamalarıdır. Tam günlükler tutuldu; kapanış sızıntıları sıfır diye sunulmadı.']
 imp=(ART/'import-check.log').read_text()
 assert 'SCRIPT ERROR:' not in imp and 'Parse Error:' not in imp
 lines += ['- `tools/import_check.sh` başarılı sayılmadı: kısıtlı ortam `_inet_open` / `TCP_Server.listen` için `_sock == -1` ve `ERR_CANT_CREATE` üretti (4 ERROR). Editör TCP soketi için host kontrol kapısı; kaynak parse hatası gözlenmedi.',
 '- `tools/verify_layout.py` geçti: tek ortak mekanik spec, 3 onaylı varlık hash’i ve proje düzeni doğrulandı.', '',
 '## Birleştirme sınırı ve kanıtların sürümü', '',
 f'Son mekanik spec SHA-256: `{spec_sha}`. Son dalga, vuruş, kombo, bot ve AP6 çıktılarının kaynak hashleri bu adayla eşleştirildi. Önceki dalga/bot tabanı c2 koşusundan korundu; `army_feel_before.json` içeriği repo_base spec’iyle birebir eşit. Eski sayıları yeniden tahmin etmedik.', '',
 'Keşif mana bedeli, kamp bossları, kampanya rampası, ücretli tüccar katılımı ve ilave mana geliri bu kopyada yoktur. Claude bu ayrı işi birleştirince çarpanlar taban HP üzerine bineceği için aynı testler ve ölçümler birleşik ağaçta tekrarlanmalıdır. Buradaki başarı birleşik kampanya zorluk kabulü değildir.', '',
 'Açık sorular: bütün aşıların her koşulda +%15 katkı vermesi hedefi karşılanmıyor; tablodaki sıfır/eşik-altı tarifler bunun sınırıdır. Savunma/iyileştirme koşullarını hasar artırarak taklit etmek yeni mekanik gerektirir. Tekrar eden G4 donması çok güçlü kontrol sağlar; sayısal adayın gerçek oyuncu hissi ve FPS kabulü Claude/kullanıcıda kalır.', '',
 '## Tekrar çalıştırma','',
 'Ortak kilidi alan araçlar: `bash tools/army_feel_probe.sh after`, `RUNE_AP_WORLD=large bash tools/army_feel_probe.sh after-large`, `RUNE_COMBO_SECONDS=24 bash tools/army_combo_probe.sh final`. Eski eşleri `RUNE_AP_SPEC=res://tests/fixtures/army_feel_before.json` ile çalışır. Vuruş aracı ve tests/run.sh / tests/python/run.sh / tools/sandbox.sh COMMON’daki flock + timeout + nice sarmalayıcısıyla çalıştırılır. `python3 tools/army_feel_gate.py` ölçülmüş kapıları ve sıfır/eşik altı kombo sayısını ayrı yazar. AP6: `timeout 180 nice -n 10 python3 tools/army_ap6_probe.py --out tests/artifacts/army_balance/ap6.json`.', '']
 (ROOT.parent/'REPORT.md').write_text('\n'.join(lines)+'\n')
 hashes={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in [ROOT/'data/rune_mechanics_v1.json',ROOT/'scripts/game.gd',ROOT/'scripts/rune_lib.gd',ROOT/'rules/python/resolver.py',ROOT/'scripts/enemy_lanes.gd']}
 (ART/'handoff-hashes.json').write_text(json.dumps(hashes,indent=2)+'\n')
 print('REPORT_OK',len(changes),'numeric leaves',len(combos['rows']),'combos')
if __name__=='__main__':main()
