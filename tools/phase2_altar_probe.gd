extends "res://tools/phase2_counter_probe.gd"
## Funded controlled blessing/curse ablation. Uses native bless/curse methods;
## locating a natural altar is separately measured by profile exploration logs.
class AltarGame extends CounterGame:
 var altar_evidence: Dictionary = {}
 func start_wave() -> void:
  if altar_evidence.is_empty():
   var target = towers[0]
   altar_evidence = {"recipe_before":rl.canonical(target.rune), "before":_price_state()}
   if str(case_cfg.get("layout","baseline")) != "baseline":
    var blessed: bool = rl.bless(target.rune)
    target.set_rune(target.rune)
    altar_evidence["blessed"] = blessed
   var curse: String = str(case_cfg.get("curse",""))
   if curse != "": structures.apply_curse(curse)
   altar_evidence["recipe_after"] = rl.canonical(target.rune)
   altar_evidence["after"] = _price_state()
  super.start_wave()
 func _price_state() -> Dictionary:
  return {"rune_g1_mana":rune_cost("electric"), "next_graft_fee":roundi(rl.graft_fee(5)*structures.modifier("graft")),
   "inventory_slots":inventory_limit(), "castle_max":castle_max, "castle_hp":castle_hp,
   "curse_ids":structure_run.curses.duplicate()}
func _create_counter_game():
 return AltarGame.new()
func _fight(c: Dictionary, mult: float) -> Dictionary:
 var row: Dictionary = await super._fight(c,mult)
 row["altar"] = game.altar_evidence.duplicate(true)
 return row
func _write(result: Dictionary) -> void:
 result.metadata["altar_probe_sha256"] = FileAccess.get_sha256("res://tools/phase2_altar_probe.gd")
 super._write(result)
