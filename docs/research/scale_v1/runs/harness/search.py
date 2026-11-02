import bench
mix={'ice':1.5,'electric':1.5,'poison':1,'blood':1}
p={
'A35_t1.5':bench.overrides(2,.35,1.5,.67,1.5),
'A40_t1.5':bench.overrides(2,.4,1.5,.67,1.5),
'A45_t1.5':bench.overrides(2,.45,1.5,.67,1.5),
'A50_mixed':bench.overrides(2,.5,1.5,.67,mix),
'A40_mixed':bench.overrides(2,.4,1.5,.67,mix),
'A_hp80_t1.5':bench.overrides(2,.5,1.5,.8,1.5),
'A_hp90_t1.5':bench.overrides(2,.5,1.5,.9,1.5),
'A_t1.5_c50':bench.overrides(2,.5,1.5,.67,1.5,.5),
'A_t1.5_c75':bench.overrides(2,.5,1.5,.67,1.5,.75),
'B_t1.5_c50':bench.overrides(2,.5,2,.5,1.5,.5),
'pace_only':bench.overrides(2,.5,1,1,1.5),
}
bench.run(p,stages=(8,20),workers=6)
