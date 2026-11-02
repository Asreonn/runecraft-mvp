import bench,json
p={}
for hit in [.4,.5]:
 d=bench.overrides(2,hit,1.5,.67,1.5)
 for rid,key in [('poison','max_stacks'),('blood','max_int')]:
  for grade,stats in bench.SPEC['runes'][rid]['grades'].items():
   if key not in stats:continue
   cap0=stats[key];cap1=d[f'runes.{rid}.grades.{grade}.{key}']
   k=.5 if rid=='poison' else .25
   factor=.67*(1+k*(cap0-1))/(1+k*(cap1-1))
   amount_key='dps' if rid=='poison' else 'per_tile'
   if amount_key in stats:d[f'runes.{rid}.grades.{grade}.{amount_key}']=stats[amount_key]*factor
 for grade,stats in bench.SPEC['runes']['fire']['grades'].items():
  for key in ['burn_dps','trail_dps']:
   if key in stats:d[f'runes.fire.grades.{grade}.{key}']=stats[key]*.67
 p['compensated'+str(round(hit*100))]=d
bench.run(p,stages=(8,20),workers=4)
