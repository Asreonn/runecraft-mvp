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
var _bucket: Dictionary = {}            # source key -> {t, amt} income within the current second
var _income_log: Array = []             # [time, amount] of rune mana income (for the displayed rate)
var tower_income: Dictionary = {}       # tower id -> Array[[time, amount]] (last 10 s, for display)
var _global_bucket := {"t": -1.0, "amt": 0.0}
var source_income: Dictionary = {}        # exact lifetime income by producing tower + Mana recipe node
var total_rune_income := 0.0            # cumulative mana from siphon / marks (reports, tests)


func _init(g) -> void:
	game = g


func _shop() -> Dictionary:
	return game.spec.economy.get("shop", {})


func rune_cost(rid: String) -> int:
	var s := _shop()
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	var k := float(rune_buys.get(rid, 0.0))
	var mult := minf(pow(float(s.get("rune_price_growth", 1.0)), k), float(s.get("rune_price_max_mult", 1.0)))
	return game.artifacts.merchant_price(base * mult * (game.structures.modifier("merchant") if game.structures != null else 1.0))


func on_rune_bought(rid: String) -> void:
	rune_buys[rid] = float(rune_buys.get(rid, 0.0)) + 1.0


func on_wave_cleared() -> void:
	var keep := float(_shop().get("rune_price_decay_keep", 1.0))
	for rid in rune_buys.keys():
		var k: float = floorf(float(rune_buys[rid]) * keep)
		if k <= 0.0:
			rune_buys.erase(rid)
		else:
			rune_buys[rid] = k


func tower_cost(bought: int = -1, with_curses := true) -> int:
	var s := _shop()
	var n: int = bought if bought >= 0 else tower_buys
	var price: float = float(s.get("tower_cost_base", 4)) * minf(pow(float(s.get("tower_cost_growth", 1.0)), n), float(s.get("tower_price_max_mult", 3.0))) * (game.structures.modifier("merchant") if with_curses and game.structures != null else 1.0)
	return game.artifacts.merchant_price(price) if with_curses else roundi(price)


## Refund = share of min(price paid, price to rebuild after the sale), so a sell -> rebuy cycle always costs stones.
func tower_refund(t) -> int:
	var rebuild := tower_cost()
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


func _mana_caps(node: Dictionary, caps: Array) -> void:
	if node.rune == "mana":
		caps.append(_cap(int(node.grade)))
	for kids in node.grafts.values():
		for kid in kids:
			_mana_caps(kid, caps)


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
	return game.effective_mana_regen() + _rate(_income_log)


func tower_mana_rate(t) -> float:
	return _rate(tower_income.get(t.tid, []))


func serialize() -> Dictionary:
	return {"rune_buys": rune_buys.duplicate(), "tower_buys": tower_buys}


func restore(d: Dictionary) -> void:
	tower_buys = int(d.get("tower_buys", -1))      # -1: older save, set from its tower count after the towers load
	rune_buys = {}
	for k in d.get("rune_buys", {}):
		rune_buys[k] = float(d.rune_buys[k])
