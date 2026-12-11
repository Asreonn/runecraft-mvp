extends RefCounted
## Shop pricing and mana income.
## Shop (spec economy.shop — user-approved growth and caps, 2026-11-02):
##  - rune price = base × growth^k, k = recent purchases of that rune, capped at max_mult; every cleared wave
##    halves k (the market cools down), so prices recover and late waves stay affordable.
##  - tower price = base × min(growth^n, max_mult), n = towers BOUGHT this run (user, 2026-11-02: selling must not make
##    the next tower cheaper); selling refunds a share of min(price paid, next price), so buy/sell loops lose stones.
## Mana income (spec runes.mana.grades[g].income_cap): mana from siphon / mana marks is attributed to the Mana
## rune node that produced it, with a bounded diminishing budget and sublinear shared capacity.
## Overkill damage never becomes mana. The HUD shows the real income rate (regen + recent rune income).

var game
var rune_buys: Dictionary = {}          # rune id -> float purchase count (decays per cleared wave)
var tower_buys := 0                     # towers bought this run; never decreases on a sale
var supporter_buys := 0                 # of tower_buys, supporter bodies (split-counter price model); -1 = older save
var _bucket: Dictionary = {}            # source key -> {t, amt} income within the current second
var _income_log: Array = []             # [time, amount] of rune mana income (for the displayed rate)
var tower_income: Dictionary = {}       # tower id -> Array[[time, amount]] (last 10 s, for display)
var _global_bucket := {"t": -1.0, "amt": 0.0}
var source_income: Dictionary = {}        # exact lifetime income by producing tower + Mana recipe node
var total_rune_income := 0.0            # cumulative mana from siphon / marks (reports, tests)


func _init(g) -> void:
	game = g


func _shop() -> Dictionary:
	var base: Dictionary = game.spec.economy.get("shop", {})
	if game != null and game.camps != null and game.camps.roads_v1:
		var v2: Dictionary = game.camps.data.get("economy", {})
		if not v2.is_empty():
			var merged := base.duplicate()
			for k in ["tower_cost_base", "tower_cost_growth", "tower_price_max_mult", "tower_body_price_mult", "rune_price_growth", "rune_price_max_mult", "rune_price_decay_keep", "tower_price"]:
				if v2.has(k):
					merged[k] = v2[k]
			return merged
	return base


## A converted V2 quote is available only after a measured rate is present in data.
func merchant_stones(mana_equivalent: float) -> int:
	var rate := float(game.spec.economy.get("mana_per_stone", 0.0))
	if rate <= 0.0:
		return 0
	return ceili(mana_equivalent / rate * float(game.spec.economy.merchant_premium))


## `castle` = the castle merchant (false: a travelling / resident merchant, `extra` carries its premium). Run v3
## (MERCHANTS_V4 §5): prices follow the map's income (`income_scale`) and the purchase counter never decays in a map.
func rune_cost(rid: String, castle := true, extra := 1.0) -> int:
	var s := _shop()
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	var k := float(rune_buys.get(rid, 0.0))
	var mult := minf(pow(float(s.get("rune_price_growth", 1.0)), k), float(s.get("rune_price_max_mult", 1.0)))
	var scale := 1.0
	if preload("res://scripts/run_v3.gd").active(game) and game.get("campaign") != null:
		scale = preload("res://scripts/bazaar_v3.gd").income_scale(int(game.campaign.run.get("map_index", 1)))
		scale *= game.merchants._bazaar_v3()._shop_price_mult()
	return game.artifacts.merchant_price(base * mult * extra * scale * (game.structures.modifier("merchant") if game.structures != null else 1.0), castle)


func on_rune_bought(rid: String, count := 1) -> void:
	rune_buys[rid] = float(rune_buys.get(rid, 0.0)) + float(count)


## Gameplay V2 D21: a castle-shop rune of grade g costs exactly what assembling it by hand costs right now — the next
## 2^(g-1) G1 prices from the current purchase counter (same growth, cap, curse and relic rules as rune_cost) plus every
## combine fee on the way (fee = combine_fee(input grade): G2 +10, G3 +40, G4 +110, G5 +260). Buying advances the
## counter by 2^(g-1), so the direct path is never cheaper than the manual one, only shorter.
func rune_grade_cost(rid: String, grade: int) -> int:
	var copies := 1 << maxi(0, grade - 1)
	var saved = rune_buys.get(rid)
	var total := 0
	for i in copies:
		total += rune_cost(rid)
		on_rune_bought(rid)
	if saved == null:
		rune_buys.erase(rid)
	else:
		rune_buys[rid] = saved
	return total + combine_fees(grade)


## Sum of the combine fees that turn 2^(g-1) G1 runes into one grade-g rune.
func combine_fees(grade: int) -> int:
	var fees := 0
	for g in range(2, grade + 1):
		fees = 2 * fees + game.combine_fee(g - 1)
	return fees


func on_wave_cleared() -> void:
	if preload("res://scripts/run_v3.gd").active(game):
		return                          # MERCHANTS_V4 §5: no decay inside a map (counters reset at map start)
	var keep := float(_shop().get("rune_price_decay_keep", 1.0))
	for rid in rune_buys.keys():
		var k: float = floorf(float(rune_buys[rid]) * keep)
		if k <= 0.0:
			rune_buys.erase(rid)
		else:
			rune_buys[rid] = k


func tower_body_price_mult() -> float:
	return float(_shop().get("tower_body_price_mult", 1.0))


## Tower-body price model (Gameplay V2 progression pass, 2026-12-02; data camps_v2.economy.tower_price, optional):
##   model "exp"       mult = growth^n
##         "piecewise" mult = growth^min(n, knee) * growth_after^max(0, n - knee)
##         "linear"    mult = 1 + step * n
##   always capped at max_mult. counters "shared" (default): n = every body bought this run; "split": attacker and
##   supporter bodies count separately and supporters use supporter_growth / supporter_base_mult when given.
##   Combining owned bodies never advances a counter (only buy_body / try_build do).
## Without the block the legacy flat keys apply (tower_cost_base, tower_cost_growth, tower_price_max_mult).
func price_model() -> Dictionary:
	var s := _shop()
	var m: Dictionary = {"model": "exp", "base": float(s.get("tower_cost_base", 4)), "growth": float(s.get("tower_cost_growth", 1.0)),
		"max_mult": float(s.get("tower_price_max_mult", 3.0)), "counters": "shared"}
	var tp = s.get("tower_price")
	if tp is Dictionary:
		for k in tp:
			m[k] = tp[k]
	return m


static func price_mult(m: Dictionary, n: int, role := "attacker") -> float:
	var g := float(m.get("growth", 1.0))
	if role == "supporter" and str(m.get("counters", "shared")) == "split" and m.has("supporter_growth"):
		g = float(m.supporter_growth)
	var mult := 1.0
	match str(m.get("model", "exp")):
		"piecewise":
			var knee := int(m.get("knee", 0))
			mult = pow(g, mini(n, knee)) * pow(float(m.get("growth_after", g)), maxi(0, n - knee))
		"linear":
			mult = 1.0 + float(m.get("step", 0.0)) * float(n)
		_:
			mult = pow(g, n)
	var base_mult := float(m.get("supporter_base_mult", 1.0)) if role == "supporter" and str(m.get("counters", "shared")) == "split" else 1.0
	return minf(mult, float(m.get("max_mult", 3.0))) * base_mult


## Purchases that set the price of the next body of `role`.
func buys_for(role: String) -> int:
	if str(price_model().get("counters", "shared")) != "split":
		return tower_buys
	var sup := maxi(0, supporter_buys)
	return sup if role == "supporter" else maxi(0, tower_buys - sup)


func note_body_bought(role: String) -> void:
	tower_buys += 1
	if role == "supporter":
		supporter_buys = maxi(0, supporter_buys) + 1


func tower_cost(bought: int = -1, with_curses := true, body_discount := true, role := "attacker") -> int:
	if role == "supporter" and preload("res://scripts/v3_artifacts.gd").has(game, "V3S_SUPPORT_RING"):
		return 0
	var m := price_model()
	var n: int = bought if bought >= 0 else buys_for(role)
	var price: float = float(m.base) * price_mult(m, n, role) * (game.structures.modifier("merchant") if with_curses and game.structures != null else 1.0)
	# The no-curses quote is also used to settle pre-v12 escrow at its historical rate.
	if with_curses and body_discount:
		price = roundf(price * tower_body_price_mult())
	return game.artifacts.merchant_price(price, true) if with_curses else roundi(price)


## Refund = share of min(price paid, price to rebuild after the sale), so a sell -> rebuy cycle always costs stones.
func tower_refund(t) -> int:
	var rebuild := tower_cost(-1, true, true, str(t.role()) if t.has_method("role") else "attacker")
	var paid := int(t.get_meta("paid", rebuild))
	return int(floor(mini(paid, rebuild) * game.artifacts.refund_rate(float(_shop().get("tower_sell_refund", 0.5)))))


# ------------------------------------------------------------------ mana income

func _cap(grade: int) -> float:
	var g: Dictionary = game.spec.runes.mana.grades.get(str(clampi(grade, 1, 5)), {})
	return float(g.get("income_cap", 1e9))


## Rune mana income (siphon / mark). `src` identifies the producing Mana node (tower + op uid), `grade` its grade.
## Normalized current-second raw use; read-only arbitration among equally strong converters.
func converter_load(src: String, grade: int) -> float:
	var b: Dictionary = _bucket.get(src, {})
	if b.is_empty() or float(b.t) != floorf(game.now):
		return 0.0
	return float(b.amt) / _cap(grade)


## Returns the mana actually gained after the node and shared budgets.
func rune_income(amount: float, src: String, grade: int, tower_id: int, at: Vector3, why: String) -> float:
	if amount <= 0.0:
		return 0.0
	var bm = game.get("mods")
	if bm != null and bm.any("mana_income"):          # ST3 Mana Flow / Spring / Economy (before the per-second budget)
		amount *= bm.value("mana_income", 1.0)
	var now: float = game.now
	var b: Dictionary = _bucket.get(src, {"t": floorf(now), "amt": 0.0})
	if b.t != floorf(now):
		b = {"t": floorf(now), "amt": 0.0}
	var cap := _cap(grade)
	# Integral budget: one large hit and the same HP split into hits earn equally.
	var gained := cap * (exp(-float(b.amt) / cap) - exp(-(float(b.amt) + amount) / cap))
	b.amt = float(b.amt) + amount
	_bucket[src] = b
	var caps: Array = []
	for tower in game.towers:
		if tower.rune != null:
			_mana_caps(tower.rune, caps)
	var strongest := cap
	var total := 0.0
	for c in caps:
		strongest = maxf(strongest, float(c))
		total += float(c)
	# Isolated contexts also have the current producing node's capacity.
	total = maxf(total, strongest)
	var shared := strongest * pow(total / strongest, float(game.spec.economy.mana_income.global_cap_exponent))
	if _global_bucket.t != floorf(now):
		_global_bucket = {"t": floorf(now), "amt": 0.0}
	gained = minf(gained, maxf(0.0, shared - float(_global_bucket.amt)))
	_global_bucket.amt = float(_global_bucket.amt) + gained
	source_income[src] = float(source_income.get(src, 0.0)) + gained
	_income_log.append([now, gained])
	total_rune_income += gained
	if not tower_income.has(tower_id):
		tower_income[tower_id] = []
	tower_income[tower_id].append([now, gained])
	game.add_mana(gained, at, why)
	return gained


func _mana_caps(node: Dictionary, caps: Array, seen: Array = []) -> void:
	var chain: Array = []
	var visited: Array = seen.duplicate()
	var current: Dictionary = node
	while not current.is_empty():
		for previous in visited:
			if is_same(previous, current):
				return
		visited.append(current)
		chain.append(current)
		var replacement = current.get("root_replacement")
		if not replacement is Dictionary or replacement.is_empty():
			break
		current = replacement
	# Only the effective root produces native mana; grafts from every prepared layer remain active.
	if current.get("rune", "") == "mana":
		caps.append(_cap(int(current.grade)))
	for layer: Dictionary in chain:
		for kids in layer.get("grafts", {}).values():
			for kid in kids:
				_mana_caps(kid, caps, visited)


func _rate(lst: Array, window := 10.0) -> float:
	var now: float = game.now
	while not lst.is_empty() and lst[0][0] < now - window:
		lst.pop_front()
	var s := 0.0
	for x in lst:
		s += x[1]
	return s / window


## Mana per second shown to the player: idle regen + rune income over the last 10 s.
func mana_rate() -> float:
	return (game.effective_mana_regen() if game.passive_mana() else 0.0) + _rate(_income_log)


func tower_mana_rate(t) -> float:
	return _rate(tower_income.get(t.tid, []))


func serialize() -> Dictionary:
	return {"rune_buys": rune_buys.duplicate(), "tower_buys": tower_buys, "supporter_buys": maxi(0, supporter_buys)}


func restore(d: Dictionary) -> void:
	tower_buys = int(d.get("tower_buys", -1))      # -1: older save, set from its tower count after the towers load
	supporter_buys = int(d.get("supporter_buys", 0))   # older saves: every purchase counted as an attacker body
	rune_buys = {}
	for k in d.get("rune_buys", {}):
		rune_buys[k] = float(d.rune_buys[k])
