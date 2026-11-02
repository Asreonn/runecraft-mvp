import bench
p={'baseline':bench.overrides(),'attack_only':bench.overrides(2,1,1,1,1),'half_hit':bench.overrides(2,.5,1,1,1),'half_hit_c50':bench.overrides(2,.5,1,1,1,.5)}
bench.run(p,recipes=['fire3','hit_graft','dot_graft','freeze_graft','poison3'],stages=(20,),counts=(1,),mode='stream',workers=2)
