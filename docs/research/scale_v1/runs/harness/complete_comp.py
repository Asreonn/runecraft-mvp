import bench,json
p={}
for name in ['compensated40','comp40_ice4']:
 f=bench.RUNS/f'waves/{name}/s08_fire3_n1.input.json'
 p[name]=json.loads(f.read_text())['spec']
bench.run(p,stages=(3,13),workers=4)
