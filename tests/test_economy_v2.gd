extends RefCounted

func run(game, t) -> void:
	t.context = "economy_v2"
	for remaining in [0.001, 0.25, 0.99, 1.0, 7.25, 15.0, 20.0]:
		game = await t.fresh_game()
		game.wave_state = "build"
		game.countdown = remaining
		var before: float = game.mana
		game.start_wave()
		t.check(absf(game.mana - before - remaining * game.mana_regen) < 1e-7, "early call pays every remaining fraction %.3f" % remaining)
	game = await t.fresh_game()
	game.wave_state = "build"
	game.countdown = 0.0
	game.paused = false
	var before: float = game.mana
	game._process(0.1)
	t.check(game.wave_state == "spawning" and game.mana == before, "no preparation income beyond countdown; auto call")
	game = await t.fresh_game()
	game.wave = 5
	game.wave_state = "fighting"
	game.enemies.clear()
	before = game.mana
	game._waves(0.05)
	var reward: float = game.wave_clear_reward(5)
	t.check(game.wave_state == "build" and absf(game.mana - before - reward) < 1e-7, "clear pays wave-scaled reward")
	game._waves(0.05)
	t.check(absf(game.mana - before - reward) < 1e-7, "clear reward cannot pay twice")
	t.check(game.wave_clear_reward(25) > reward and reward > game.wave_clear_reward(1), "clear reward grows with wave")
	var shop: Dictionary = game.spec.economy.shop
	var original_cap := float(shop.tower_cost_base) * float(shop.tower_price_max_mult)
	var discounted_cap := roundi(original_cap * float(shop.tower_body_price_mult))
	t.check(game.economy.tower_cost(1000) == discounted_cap, "tower price capped with the body discount without overflow")
	game.economy.rune_buys["fire"] = 1000.0
	t.check(game.rune_cost("fire") == int(round(40.0 * float(shop.rune_price_max_mult))), "shop capped at rune_price_max_mult x base")
	t.check(is_equal_approx(game.rl.graft_fee(2), 20.0) and is_equal_approx(game.rl.graft_fee(3), 26.0), "first graft fees remain 20 and 26")
	t.finish()
