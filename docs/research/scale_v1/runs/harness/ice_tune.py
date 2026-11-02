import bench,json
p={}
for hit in [40,50]:
 source=bench.RUNS/f'waves/compensated{hit}/s08_fire3_n1.input.json'
 if not source.exists():
  # The second compensated profile has the same status overrides as the first.
  source=bench.RUNS/'waves/compensated40/s08_fire3_n1.input.json'
 d=json.loads(source.read_text())['spec'];d['scale.hit_damage']=hit/100
 for g,stats in bench.SPEC['runes']['ice']['grades'].items():
  if 'cold_threshold' in stats:d[f'runes.ice.grades.{g}.cold_threshold']=4
 p[f'comp{hit}_ice4']=d
bench.run(p,stages=(8,20),workers=2)
