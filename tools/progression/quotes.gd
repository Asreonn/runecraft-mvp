extends RefCounted
## Actual castle quotes and counters in both the flat and role-specific economy versions.

static func rune(game, family: String, grade: int) -> int:
	return game.castle_rune_price(family, grade) if game.has_method("castle_rune_price") else game.rune_grade_cost(family, grade)


static func body(game, id: String, grade: int) -> int:
	return game.castle_body_price(id, grade) if game.has_method("castle_body_price") else game.body_price(id, grade)


static func model(game) -> Dictionary:
	if game.economy.has_method("price_model"):
		return game.economy.price_model()
	var shop: Dictionary = game.economy._shop()
	return {"model": "exp", "counters": "shared", "base": shop.get("tower_cost_base", 4),
		"growth": shop.get("tower_cost_growth", 1.0), "max_mult": shop.get("tower_price_max_mult", 3.0)}


static func role_buys(game, role: String) -> int:
	return game.economy.buys_for(role) if game.economy.has_method("buys_for") else int(game.economy.tower_buys)


static func base_quote(game, role: String) -> int:
	if game.economy.has_method("buys_for"):
		return game.economy.tower_cost(-1, false, false, role)
	return game.economy.tower_cost(-1, false, false)


static func uncapped_multiplier(game, price_model: Dictionary, role: String, n: int) -> float:
	if game.economy.has_method("price_model"):
		var raw := price_model.merged({"max_mult": INF}, true)
		var multiplier: float = game.economy.get_script().price_mult(raw, n, role)
		if role == "supporter" and price_model.get("counters") == "split":
			multiplier /= maxf(0.0001, float(price_model.get("supporter_base_mult", 1.0)))
		return multiplier
	return pow(float(price_model.growth), float(n))
