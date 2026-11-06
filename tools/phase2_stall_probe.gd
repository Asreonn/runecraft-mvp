extends "res://tools/profile_bot.gd"
## Observation-only replay of an existing policy. Never changes actor state.
var next_snapshot: float=0.0

func _tick() -> void:
	super._tick()
	if int(game.campaign.run.map_index)!=2 or game.wave!=30 or game.now<next_snapshot: return
	next_snapshot=game.now+60.0
	var actors: Array=[]
	for e in game.enemies:
		var defenders: Array=[]
		for t in game.towers:
			defenders.append({"tid":t.tid,"distance":e.tile_pos().distance_to(Vector2(t.cell.x,-t.cell.y)),"range":t.range_tiles()})
		actors.append({"eid":e.eid,"kind":e.kind,"hp":e.hp,"max_hp":e.max_hp,"s":e.s,"lane":e.lane,"lateral":e.lateral_offset,"alive":e.alive,"leaked":e.leaked,"cell":[e.cell().x,e.cell().y],"speed_factor":e.speed_factor(game.now),"frozen_until":e.frozen_until,"stun_until":e.stun_until,"statuses":e.st.duplicate(true),"defenders":defenders})
	var row: Dictionary={"now":game.now,"state":game.wave_state,"hp":game.castle_hp,"to_spawn":game.to_spawn.size(),"spawn_timer":game.spawn_timer,"spawn_s":game.camps.spawn_s(),"enemies":actors,"combat":game.combat.stats.duplicate(true)}
	print("PHASE2_STALL_SNAPSHOT ",JSON.stringify(row))
