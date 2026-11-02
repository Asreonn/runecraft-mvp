#!/usr/bin/env python3
"""Player experiment runner; does not modify the game or its mechanics."""
import concurrent.futures as cf
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parent.parent
RUNS = ROOT / 'runs'
REPO = ROOT / 'repo'
ENV = dict(os.environ, XDG_DATA_HOME=str(RUNS / 'runtime-data'))

# id, player idea, recipes, comparison recipes, first wave
CASES = [
 (1,'Tek ucuz ateşle başlasam?', ['fire1'], ['stone1'],3),
 (2,'Saf buz üç vuruşu bekleyebilir mi?', ['ice3'], ['fire3'],3),
 (3,'Paketleri sade yıldırımla zincirlesem?', ['electric3'], ['fire3'],3),
 (4,'Zehri üst üste koyup beklesem?', ['poison3'], ['fire3'],8),
 (5,'Suyla düşmanı geri yollasam?', ['water3'], ['fire3'],3),
 (6,'Taşı parçalatıp zırh kırsam?', ['stone3'], ['fire3'],8),
 (7,'Işıkla paketi delip herkesi aydınlatsam?', ['light5'], ['stone5'],8),
 (8,'Kanama, yürüdükçe öldürse?', ['blood5'], ['stone5'],8),
 (9,'Tek büyük meteor yeter mi?', ['meteor5'], ['stone5'],8),
 (10,'Yolu yanardağlara bıraksam?', ['volcano5'], ['golem5'],8),
 (11,'Golem yumruğu ve üçüncü vuruş şoku?', ['golem5'], ['stone5'],8),
 (12,'Böcek ordusu kendini çoğaltsa?', ['hive5'], ['golem5'],8),
 (13,'Mana kazanırken savunabilir miyim?', ['mana5'], ['stone5'],8),
 (14,'Yanan adama bir de zehir damlasa?', ['fire3{burn:[poison3]}'], ['fire3'],8),
 (15,'Zehir yığını her eşiğinde ateş saçsa?', ['poison5{toxic_stack:[fire3]}'], ['poison5'],8),
 (16,'Buzun donmasına su taksam?', ['ice5{freeze:[water3]}'], ['ice5'],8),
 (17,'Ölen buzdan yıldırım, yıldırımdan tekrar buz?', ['ice5{ice_shards:[electric3{chain:[ice3]}]}'], ['ice5'],13),
 (18,'Zincir yıldırım önce hedefleri ıslatsa?', ['electric5{chain:[water3]}'], ['electric5'],8),
 (19,'Islatma olayının içine yıldırım koysam?', ['water5{wet:[electric5]}'], ['water5'],8),
 (20,'Suyun ittiği düşman kanasa?', ['water5{push:[blood5]}'], ['water5'],8),
 (21,'Kanayanı kendi kanaması geri itse?', ['blood5{bleed:[water5]}'], ['blood5'],8),
 (22,'Yanmaya su takmak ateşi söndürür mü?', ['fire5{burn:[water3]}'], ['fire5'],8),
 (23,'Yanan hedefi suyla daha sert geri itsem?', ['water5{push:[fire5]}'], ['water5'],13),
 (24,'Lav havuzu düşmanı içeride geri itse?', ['volcano5{lava_pool:[water5]}'], ['volcano5'],13),
 (25,'Meteor bütün paketi zehirlese?', ['meteor5{meteor_area:[poison5]}'], ['meteor5'],13),
 (26,'Bulaşan zehir ölümde meteor yağdırsa?', ['poison5{contagion:[meteor5]}'], ['poison5'],13),
 (27,'Elektrik aşırı yüklenince paket donsa?', ['electric5{overload:[ice5]}'], ['electric5'],13),
 (28,'Donma halkası zehri etrafa yaysa?', ['ice5{frost_nova:[poison5]}'], ['ice5'],13),
 (29,'Taş parçaları yıldırım taşısa?', ['stone5{fragments:[electric5]}'], ['stone5'],13),
 (30,'Delen ışık herkese zehir sürse?', ['light5{pierce:[poison5]}'], ['light5'],13),
 (31,'Golem yumrukları düşmanı dondursa?', ['golem5{golem_punch:[ice5]}'], ['golem5'],13),
 (32,'Her böcek zehir enjekte etse?', ['hive5{beetle_bite:[poison5]}'], ['hive5'],13),
 (33,'Ateş mermisinden küçük golem çıksa?', ['fire5{fire_hit:[golem3]}'], ['fire5'],8),
 (34,'Dondurduğum yerden böcekler çıksa?', ['ice5{freeze:[hive3]}'], ['ice5'],8),
 (35,'Meteor yağmuruna minik yanardağlar eklesem?', ['meteor5{meteor_shower:[volcano5]}'], ['meteor5'],15),
 (36,'Donma suyu itsin, su kanatsın?', ['ice5{freeze:[water3{push:[blood3]}]}'], ['ice5'],13),
 (37,'Yanma zehri, ölüm yıldırımı, zincir buzu doğursa?', ['fire5{burn:[poison4{contagion:[electric4{chain:[ice3]}]}]}'], ['fire5'],15),
 (38,'Zincirden dalga, dalgadan kan, yırtılmadan zehir?', ['electric5{chain:[water5{wave:[blood5{rupture:[poison5]}]}]}'], ['electric5'],15),
 (39,'Aynı mermiye üç elektrik kardeş taksam?', ['fire5{fire_hit:[electric3,electric3,electric3]}'], ['fire5'],8),
 (40,'G1 elektrik donma eşiğinde iş görür mü?', ['ice3{freeze:[electric1]}'], ['ice3'],8),
 (41,'Önde su, arkada yıldırım birlikte çalışsa?', ['water5','electric5'], ['electric5','electric5'],13),
 (42,'Buz paketi tutsun meteor bitirsin?', ['ice5','meteor5'], ['meteor5','meteor5'],15),
 (43,'Işık ve taş böcek ordusunu desteklese?', ['light5','stone5','hive5'], ['stone5','stone5','stone5'],15),
 (44,'Kanatan su, donduran lav havuzuyla çalışsa?', ['water5{push:[blood5]}','volcano5{lava_pool:[ice5]}'], ['water5','volcano5'],20),
 (45,'Buz-yıldırım-su, zehirli meteor ve ışık birleşse?', ['ice5{ice_shards:[electric5{chain:[water5]}]}','meteor5{meteor_area:[poison5]}','light5'], ['ice5','meteor5','light5'],20),
 (46,'Islatan elektrikli böcekler, zehirli golem ve mana?', ['hive5{beetle_bite:[electric5{chain:[water5]}]}','golem5{ground_slam:[poison5]}','mana5'], ['hive5','golem5','mana5'],25),
 (47,'Üç zehirli meteorla boss dalgasını silebilir miyim?', ['meteor5{meteor_area:[poison5]}']*3, ['meteor5']*3,15),
 (48,'Para sınırı olmasa bütün mekanikleri üç kulede yığsam?', ['meteor5{meteor_area:[poison5],meteor_fragments:[electric5{chain:[water5]}],meteor_shower:[volcano5]}','meteor5{meteor_area:[poison5],meteor_fragments:[electric5{chain:[water5]}],meteor_shower:[volcano5]}','hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}'], ['meteor5','meteor5','hive5'],25),
 (49,'Asıl işi kovan yapıyorsa üç süper kovan kursam?', ['hive5{beetle_bite:[water5{wave:[blood5]},light5,stone5]}']*3, ['hive5']*3,25),
 (50,'Süper kovanda su ve kanı G3 alıp tasarruf etsem?', ['hive5{beetle_bite:[water3{push:[blood3]},light5,stone5]}']*3, ['hive5']*3,25),
]

def exp(recipes, wave):
 return {'world':'classic','seed':3,'duration':150,'warmup':5,'speed':3,
         'enemies':{'mode':'waves','from':wave,'break':3},
         'towers':[{'recipe':r,'at':8+3*i} for i,r in enumerate(recipes)]}

def baseline_id(recipes,wave):
 return 'b_w%d_%s'%(wave,hashlib.sha256('|'.join(recipes).encode()).hexdigest()[:10])

def describe(recipe):
 key=hashlib.sha256(recipe.encode()).hexdigest()[:16]
 path=RUNS/('tooltip_'+key+'.txt')
 if path.exists(): return path.name
 p=subprocess.run(['godot','--headless','--path',str(REPO),'--script','res://tools/sandbox.gd','--','--describe',recipe],env=ENV,capture_output=True,text=True,timeout=30)
 path.write_text(p.stdout+p.stderr)
 if p.returncode or 'COST ' not in p.stdout or 'SCRIPT ERROR' in p.stderr:
  raise RuntimeError('Tooltip failed '+recipe+' '+path.name)
 return path.name

def run(key, recipes, wave):
 tips=[describe(r) for r in recipes] # read tooltip before playing
 cfg=exp(recipes,wave)
 (RUNS/(key+'.json')).write_text(json.dumps(cfg,indent=2))
 out=RUNS/(key+'.out.json')
 if not out.exists():
  with (RUNS/(key+'.log')).open('w') as log:
   p=subprocess.run([str(REPO/'tools/sandbox.sh'),str(RUNS/(key+'.json')),str(out)],env=ENV,stdout=log,stderr=subprocess.STDOUT,timeout=120)
  logtext=(RUNS/(key+'.log')).read_text()
  if p.returncode or 'SCRIPT ERROR' in logtext or not out.exists():
   raise RuntimeError('Run failed '+key)
 d=json.loads(out.read_text())
 assert len(d['towers'])==len(recipes),key
 return key,tips,d

def main():
 jobs={}
 manifest=[]
 for num,idea,recipes,base,wave in CASES:
  key='p%02d'%num; bid=baseline_id(base,wave)
  jobs[key]=(recipes,wave);jobs[bid]=(base,wave)
  manifest.append(dict(id=num,key=key,idea=idea,recipes=recipes,baseline=bid,baseline_recipes=base,wave=wave))
 (RUNS/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
 start=int(sys.argv[1]) if len(sys.argv)>1 else 1
 stop=int(sys.argv[2]) if len(sys.argv)>2 else 50
 selected={}
 for c in manifest:
  if start<=c['id']<=stop:
   selected[c['key']]=jobs[c['key']];selected[c['baseline']]=jobs[c['baseline']]
 with cf.ThreadPoolExecutor(max_workers=4) as pool:
  futures={pool.submit(run,key,*args):key for key,args in selected.items()}
  for f in cf.as_completed(futures):
   key,tips,d=f.result()
   print(key,'kills',d['enemies']['killed'],'leaks',d['enemies']['leaked'],'DPS',d['damage']['dps'],'wave',d['enemies']['wave_reached'],flush=True)

if __name__=='__main__':main()
