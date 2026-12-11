extends RefCounted
## Generic ally-only support pulses. Radius is tiles; runtime positions are world units.
## Caller ages statuses normally; this helper never permanently changes base traits.

static func step(source, allies: Array, now: float, _dt: float = 0.0, stats: Dictionary = {}) -> int:
	if not source.alive or source.leaked or source.support.is_empty():
		return 0
	var period := float(source.support.get("period", 0.0))
	if period <= 0.0:
		return 0
	if source.support_next_at < 0.0:
		source.support_next_at = now + period
		return 0
	if now < source.frozen_until or now < source.stun_until:
		# Keep an ordinary ready cast pending; drop backlog when control ends.
		return 0
	if now + 1e-9 < source.support_next_at:
		return 0
	# Preserve ordinary overshoot, discard a multi-period backlog: never burst-cast.
	source.support_next_at += period
	if source.support_next_at <= now:
		source.support_next_at = now + period
	return pulse(source, allies, now, stats)

static func pulse(source, allies: Array, now: float, stats: Dictionary = {}) -> int:
	if not source.alive or source.leaked or now < source.frozen_until or now < source.stun_until:
		return 0
	stats["support.casts"] = float(stats.get("support.casts", 0.0)) + 1.0
	var cfg: Dictionary = source.support
	var radius := maxf(0.0, float(cfg.get("radius", 0.0))) * 2.0
	var affected := 0
	for ally in allies:
		if ally == source or not ally.alive or ally.leaked:
			continue
		if source.world_pos().distance_squared_to(ally.world_pos()) > radius * radius + 1e-9:
			continue
		affected += 1
		# Heal before shortening, so this pulse cannot evade active poison suppression.
		var heal: float = maxf(0.0, float(cfg.get("heal_flat", 0.0))) + ally.max_hp * maxf(0.0, float(cfg.get("heal_fraction", 0.0)))
		var missing := maxf(0.0, ally.max_hp - ally.hp)
		var actual := minf(missing, heal * (1.0 - heal_suppression(ally, now)))
		ally.hp += actual
		stats["support.healed"] = float(stats.get("support.healed", 0.0)) + actual
		stats["support.heal_suppressed"] = float(stats.get("support.heal_suppressed", 0.0)) + minf(missing, heal) - actual
		var shorten := clampf(float(cfg.get("status_shorten", 0.0)), 0.0, 1.0)
		if shorten > 0.0:
			for key in ally.st.keys():
				if str(key).begins_with("support_buff|"):
					continue
				var status: Dictionary = ally.st[key]
				if status.has("left"):
					# Keep a zero-duration entry until the canonical status cleanup handles bookkeeping.
					status.left = maxf(0.0, float(status.left)) * (1.0 - shorten)
				# VN3 research E1: a stacking DoT expires by its per-stack timers, so shorten those too
				if status.has("stack_left"):
					for j in status.stack_left.size():
						status.stack_left[j] = maxf(0.0, float(status.stack_left[j])) * (1.0 - shorten)
			ally.frozen_until = now + maxf(0.0, ally.frozen_until - now) * (1.0 - shorten)
			ally.stun_until = now + maxf(0.0, ally.stun_until - now) * (1.0 - shorten)
		var duration := maxf(0.0, float(cfg.get("buff_duration", 0.0)))
		if duration > 0.0:
			ally.st["support_buff|" + str(source.eid)] = {"left": duration,
				"armor_up": maxf(0.0, float(cfg.get("armor_up", 0.0))),
				"control_resist_up": maxf(0.0, float(cfg.get("control_resist_up", 0.0)))}
	stats["support.affected"] = float(stats.get("support.affected", 0.0)) + affected
	return affected

static func heal_suppression(ally, now := -1.0) -> float:
	var suppression := 0.0
	for key in ally.st:
		if not str(key).get_slice("|", 0) in ["poison", "burn", "bleed", "imprint"]:
			continue
		var status: Dictionary = ally.st[key]
		if float(status.get("left", 0.0)) <= 0.0:
			continue
		var params: Dictionary = status.get("op", {}).get("params", {})
		suppression = maxf(suppression, float(status.get("support_params", {}).get("heal_supp", params.get("heal_supp", 0.0))))
	if now >= 0.0 and ally.has_meta("body_heal_cut"):          # VN3 Disruptor body (strongest wins, no stacking)
		suppression = maxf(suppression, preload("res://scripts/bodies.gd").heal_cut(ally, now))
	if "sup_heal" in ally:
		suppression = maxf(suppression, float(ally.sup_heal))      # enemy-mode supporter heal cut (strongest wins)
	return clampf(suppression, 0.0, 1.0)
