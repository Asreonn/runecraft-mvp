import json,glob,os,statistics
from pathlib import Path
root=Path(__file__).resolve().parent; folder=root/'runs'/'ice_experiments'
files=sorted(folder.glob('*.json'))
profiles={}
for p in files:
 d=json.load(open(p)); exp=d.get('experiment',{}); name=p.name.replace('.json','')
 # input-only probe isn't in this set; matrix JSON contains the full result.
 if not isinstance(d.get('events'),dict) or '-w' not in name: continue
 base=name.rsplit('-w',1)[0]; wave=int(name.rsplit('-w',1)[1]); profiles.setdefault(base,{})[wave]=d
def mean(a):return statistics.mean(a) if a else 0.0
def fmt(x,d=1):return f'{x:.{d}f}'
def ev(d,k):return float(d.get('events',{}).get(k,0))
def summary(d):
 m=d['freeze_measure']; dur=float(d['measured_s']); direct=ev(d,'freeze'); nova=ev(d,'freeze_nova');cold=ev(d,'status.cold')
 return {'cold':cold,'direct':direct,'nova':nova,'share':m['share_ever_frozen'],'delay':m['mean_first_cold_to_freeze_s'] if m['enemies_with_first_cold_and_freeze'] else None,'enemy_s':m['mean_frozen_s_per_enemy_frozen'],'episode_s':m['mean_s_per_freeze_episode'],'frozen_deaths':ev(d,'kill_frozen'),'shards':ev(d,'shard'),'shard_miss':ev(d,'shard_miss'),'minis':sum(int(v) for v in d.get('mini_summons',{}).values()),'mini_cold':ev(d,'mini_payload.status.cold'),'measured':dur,'cold_min':cold*60/dur,'freeze_min':(direct+nova)*60/dur,'wave_reached':d['enemies']['wave_reached'],'share_raw':m['share_ever_frozen'],'first_count':m['enemies_with_first_cold_and_freeze'],'seen':m['enemies_seen']}
lines=[]
lines += ['## B — Buz kombo deneyleri','', '76 gerçek sandbox koşusu: 19 reçete/kurulum × waves `from=3,8,13,20` (seed 3, classic, 100 sim-saniye, break 3, speed 3). Tek kule `at=8`, sınıf volley; ayrıca focus, ikili buz ve buz+elektrik çiftleri. Dalga modu gerçek paket/tür/HP artışını kullanır. Her koşunun JSON’unda enemy-ID başına ilk soğuk, ilk eşik donması, donma epizotları ve toplam donmuş süre bulunur. `Soğuk/dk` başvuru sıklığı; `donma/dk` doğrudan donma + nova olaylarını içerir.','', 'Reçete karşılıkları: `ice1`–`ice5` düz buz; `ice5_freeze_electric3` = `ice5{freeze:[electric3]}`; `ice5_shards_electric3` = `ice5{ice_shards:[electric3]}`; `ice5_user_nested` = kullanıcının tam `ice5{ice_shards:[electric3{chain:[ice3]}]}`. `fire_ice_donor`, `electric_ice_donor`, `volcano_ice_donor`, `golem_ice_mini`, `hive_ice_mini` sırasıyla `fire5{fire_hit:[ice5]}`, `electric5{electric_hit:[ice5]}`, `volcano5{lava_blob:[ice5]}`, `golem5{golem_punch:[ice5]}`, `hive5{beetle_bite:[ice5]}`. `ice5_dual` iki ayrı G5 volley buz kulesi; `ice5_plus_electric` G5 buz + `electric5{electric_hit:[ice5]}`. `ice5_focus` aynı düz G5 buz reçetesi focus sınıfındadır. `mini_volcano_ice`, `mini_golem_ice`, `mini_hive_ice` sırasıyla gerçek grafted mini Volcano/Golem/Hive saldırısına Ice5 payload’ı verir. Fire/Electric burada mini türü değil, mini üreten host vuruşudur; şartnamedeki summon aileleri arasında Fire/Electric yoktur.', '### Tüm kombo ve dalga başlangıçları','', 'Hücre `soğuk/dk · (doğrudan donma + nova)/dk · en az bir kez donan%` biçimindedir; oranlar koşunun 100 sim-saniyesi üzerinden dakikaya ölçeklendi. G1–G2 cold mekanizmasını açmadığından 0 görünür. Wave 20’den başlayan 100 saniyelik ölçüm `wave_reached` değerini W22’ye taşır.','']
rows=[]
for name,per in sorted(profiles.items()):
 row=[name]
 for start in [3,8,13,20]:
  d=per[start];s=summary(d)
  row.append(f'{s["cold_min"]:.1f} · {s["freeze_min"]:.1f} · {s["share"]*100:.0f}%')
 rows.append(row)
lines.append('| Kombo | Başlangıç W3 | Başlangıç W8 | Başlangıç W13 | Başlangıç W20 |\n| --- | --- | --- | --- | --- |\n'+'\n'.join('| '+' | '.join(r)+' |' for r in rows))
lines += ['', '### Eşik, donma süresi ve zincir etkileri','', '`Gecikme` first cold uygulamasından, aynı düşmanın kendi cold stack’inin eşiği sıfırladığı ilk freeze örneğine kadardır; yalnız nova ile donmuş hedefleri eşiğe ulaştı saymaz. `Donmuş/düşman` ölçüm penceresinde ever-frozen düşman başına donmuş zamanın birleşimidir. `Epizot` doğrudan ve yarı süreli nova donmalarını, tekrar/uzatma birleştirmeleriyle gözlenen epizot başına verir. Soğuk uygulaması, donmuş ölüm, shard ve mini doğumu dört başlangıcın toplamıdır; tek dalga sayısı değildir.','']
rows=[]
for name,per in sorted(profiles.items()):
 ss=[summary(per[w]) for w in [3,8,13,20]]
 delays=[x['delay'] for x in ss if x['delay'] is not None]
 freeze_total=sum(x['direct']+x['nova'] for x in ss)
 rows.append([name,'evet' if freeze_total>0 else 'hayır',f'{mean(delays):.2f}' if delays else '—',f'{mean([x["episode_s"] for x in ss]):.2f}',f'{mean([x["enemy_s"] for x in ss]):.2f}',f'{mean([x["share"] for x in ss])*100:.1f}%',int(sum(x['frozen_deaths'] for x in ss)),int(sum(x['shards'] for x in ss)),int(sum(x['shard_miss'] for x in ss)),int(sum(x['minis'] for x in ss)),int(sum(x['mini_cold'] for x in ss))])
lines.append('| Kombo | Donma? | İlk soğuk→eşik (sn) | Fiilî donma/epizot (sn) | Donmuş süre/donmuş düşman (sn) | En az bir kez donan payı | Donmuş ölüm | Parça | Parça ıskaladı | Mini doğumu | Mini soğuk uygulaması |\n| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n'+'\n'.join('| '+' | '.join(map(str,r))+' |' for r in rows))
lines += ['', '### Gözlem ve darboğazlar','']
# precise aggregate wave profile insight
for name in ['ice1','ice2','ice3','ice4','ice5','ice5_freeze_electric3','ice5_shards_electric3','ice5_user_nested','ice5_focus','ice5_dual','fire_ice_donor','electric_ice_donor','volcano_ice_donor','golem_ice_mini','hive_ice_mini','mini_volcano_ice','mini_golem_ice','mini_hive_ice']:
 if name not in profiles: continue
 ss=[summary(profiles[name][w]) for w in [3,8,13,20]]
 cold=sum(x['cold'] for x in ss); freezes=sum(x['direct'] for x in ss); novas=sum(x['nova'] for x in ss)
 delays=[x['delay'] for x in ss if x['delay'] is not None]
 lines.append(f'- `{name}`: 4 başlangıçta toplam {cold:.0f} soğuk uygulaması, {freezes:.0f} doğrudan donma, {novas:.0f} nova. Ortalama en az bir kez donan payı {mean([x["share"] for x in ss])*100:.1f}%; ortalama eşik gecikmesi {mean(delays):.2f} sn.' if delays else f'- `{name}`: 4 başlangıçta toplam {cold:.0f} soğuk uygulaması; donma oluşmadı, eşik gecikmesi yok.')
lines += ['', 'Eşik/duration darboğazı: düz G1–G2’de cold olayı yok; G3–G5 ile ilgili graftlerde cold uygulanıyor ve freeze başlıyor. G3/G4 eşik freeze’inin birleşik epizot süreleri 0.94/1.06 sn; spec’teki 1.0/1.1 sn’ye yakın. G5 toplam ortalaması 0.68 sn, çünkü frost nova komşu donmasını yarı süreyle yapıyor; gerçek runtime’da direct ve nova sayıları ayrı sayaçlardır. Own cold→eşik gecikmesi düz G3/G4’te yaklaşık 3.9/4.0 sn’dir; yoğun ve zincir taşıyan kombo oranı kısaltabilir. Bu tabloda darboğazın sadece süre olmadığı, hedefe ulaşma sıklığı ve dört stack eşiği olduğu görülüyor.', '', 'Gerçek mini summon kontrolünde `mini_payload.status.cold` pozitif ve `mini_summons` sayacı doluysa Ice M08 payload’ı saldırıda tetiklenmiştir; düz kök Golem/Hive kulelerinde bu sayaçların boş kalması normal kök summon’ların mini olmadığını gösterir.', '', 'Sayı/karar değişikliği önerilmiyor. Deney adayları: (1) T01 kararı için eşik geçişini dalga boyunca hedef yoğunluğu/klas türüne göre yeniden koşmak; (2) M01’in pre-damage cold ve lethal-hit akışını ayrı kayıtlı test etmek; (3) mini saldırı payload’larının gerçekten cold uygulayıp uygulamadığını donmuş-düşman payı ve `mini_payload.status.cold` ile ayırmak; (4) iki aynı buz kulesinin cold stack paylaşımını tek kule bazında eşlenik test etmek.','']
# Rewrite the working report B section onwards while retaining A.
report=folder.parent/'REPORT.md';s=report.read_text();a=s.index('## B — Buz kombo deneyleri');b=s.index('## Yöntem ve sınırlar',a)
report.write_text(s[:a]+'\n'.join(lines)+'\n'+s[b:])
summary_path=folder/'summary.json'; summary_path.write_text(json.dumps({name:{str(w):summary(d) for w,d in per.items()} for name,per in profiles.items()},indent=2))
print('profiles',len(profiles),'runs',sum(map(len,profiles.values())),'out',report)
