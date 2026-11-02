extends "res://tools/stress_probe.gd"
## Telemetry-only extension; the stock load, clocks, sample duration and frame calculation are inherited.
var movers_peak := 0
var movers_total := 0.0
var enemies_total := 0.0
var sample_n := 0
var in_view_enemies_peak := 0
var in_view_movers_peak := 0

func _observe_stress() -> void:
	sample_n += 1
	movers_peak = maxi(movers_peak, game.vfx.movers.size())
	movers_total += game.vfx.movers.size()
	enemies_total += game.enemies.size()
	var enemies_in := 0
	var movers_in := 0
	for e in game.enemies:
		if game.cam.is_position_in_frustum(e.global_position):
			enemies_in += 1
	for m in game.vfx.movers:
		if game.cam.is_position_in_frustum(m.node.global_position):
			movers_in += 1
	in_view_enemies_peak = maxi(in_view_enemies_peak, enemies_in)
	in_view_movers_peak = maxi(in_view_movers_peak, movers_in)

func _sample(sec: float) -> Dictionary:
	process_frame.connect(_observe_stress)
	var s: Dictionary = await super._sample(sec)
	process_frame.disconnect(_observe_stress)
	s["projectiles_movers_peak"] = movers_peak
	s["projectiles_movers_avg"] = movers_total / maxf(1, sample_n)
	s["enemies_avg"] = enemies_total / maxf(1, sample_n)
	s["frustum_enemies_peak"] = in_view_enemies_peak
	s["frustum_movers_peak"] = in_view_movers_peak
	s["simulation_now"] = game.now
	s["wave_reached"] = game.wave
	s["wave_state"] = game.wave_state
	s["castle_hp"] = game.castle_hp
	s["renderer"] = RenderingServer.get_video_adapter_name()
	s["display"] = DisplayServer.get_name()
	return s
