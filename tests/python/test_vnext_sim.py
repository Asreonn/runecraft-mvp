"""Rune Kit vNext reference simulation acceptance tests (T01-T15).

Plain asserts, prints PASS lines, exits nonzero on failure.
"""
from __future__ import annotations

import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))
import resolver
import sim
import legacy_water


def test_t01():
    w = sim.World([])
    w.enemies = [sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)]
    w.hit("fire2{burn:[poison1:poison_tick]}", w.enemies[0])
    before = w.stats.get("status.poison", 0)
    w.advance(4.0)
    assert w.stats.get("tick.burn", 0) == 4, f"expected 4 burn ticks, got {w.stats.get('tick.burn', 0)}"
    poison_applied = w.stats.get("status.poison", 0) - before
    assert poison_applied == 4, f"expected 4 poison applications, got {poison_applied}"
    assert w.stats.get("native_attack.invoke", 0) == 4
    print("PASS: T01 fire2{burn:[poison1:poison_tick]}: 4 burn ticks -> 4 poison applications")


def test_t02():
    w = sim.World([])
    e = sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)
    w.enemies = [e]
    for _ in range(3):
        w.hit("fire2{burn:[poison2:toxic_stack]}", e)
    b = next((v for k, v in e.st.items() if str(k).startswith("burn|")), None)
    assert b is not None, "burn status not found"
    assert b["stacks"] == 3, f"expected 3 stacks, got {b['stacks']}"
    iv = w.dot_interval(b)
    assert abs(iv - 0.7225) < 1e-4, f"expected interval 0.7225, got {iv}"
    assert not any(str(k).startswith("poison|") for k in e.st), "poison status should not be added"
    print("PASS: T02 fire2{burn:[poison2:toxic_stack]} applied 3x -> burn stacks 3, interval 0.7225, no poison status")


def test_t03():
    w = sim.World([])
    w.enemies = [sim.Enemy(i, 6.0 + 0.35 * i, 1e9, 1e9, base_speed=0.0) for i in range(5)]
    target = w.enemies[0]
    w.hit("fire2{burn:[poison4:contagion]}", target)
    target.hp = 0.5
    w.advance(1.0)
    assert not target.alive, "target should have died to its burn"
    burning = sum(1 for e in w.enemies[1:] if any(str(k).startswith("burn|") for k in e.st))
    poisoned = sum(1 for e in w.enemies[1:] if any(str(k).startswith("poison|") for k in e.st))
    assert burning == 2, f"expected burn on exactly 2 neighbours, got {burning}"
    assert poisoned == 0, f"expected 0 poisoned neighbours, got {poisoned}"
    print("PASS: T03 burn kill + poison4:contagion -> burn on exactly 2 neighbours, no poison")


def test_t04():
    w = sim.World([])
    w.enemies = [sim.Enemy(i, 6.0 + 0.22 * i, 1e9, 1e9, base_speed=0.0) for i in range(24)]
    w.hit("electric4{chain:[meteor3:meteor_fragments]}", w.enemies[0])
    hops = w.stats.get("prop.ChainTransfer.hit", 0)
    frags = w.stats.get("fragment", 0)
    assert hops == 4, f"expected 4 hops, got {hops}"
    assert frags == 12, f"expected 12 fragments, got {frags}"
    print("PASS: T04 electric4{chain:[meteor3:meteor_fragments]} on a dense crowd -> 4 hops, 12 fragment attempts")


def test_t05():
    w = sim.World([])
    e = sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)
    w.enemies = [e]
    compiled = w.hit("fire2{burn:[meteor5:meteor_shower]}", e)
    scatter = next(op for op in resolver._walk(compiled.ops) if op.family == "ScatteredImpacts")
    expected = 4 * int(scatter.params["n"])
    w.advance(4.0, dt=0.05)
    scheduled = w.stats.get("prop.ScatteredImpacts.scheduled", 0)
    assert scheduled == expected, f"expected {expected} scattered impacts, got {scheduled}"
    w.advance(1.0, dt=0.05)
    assert w.stats.get("prop.ScatteredImpacts.impact", 0) == expected
    assert w.stats.get("meteor.graft.scheduled", 0) == 0
    print(f"PASS: T05 fire2{{burn:[meteor5:meteor_shower]}} 4 ticks -> {expected} scattered impacts")


def test_t07():
    w = sim.World([])
    w.enemies = [sim.Enemy(i, 6.0 + 0.5 * i, 1e9, 1e9, base_speed=0.0) for i in range(3)]
    for _ in range(24):
        w.hit("fire1{fire_hit:[volcano1:lava_blob]}", w.enemies[0])
    vols = [m for m in w.minis if m["kind"] == "volcano"]
    spawns = w.stats.get("unit.spawn.volcano", 0)
    assert spawns == 24, f"expected 24 volcano spawns, got {spawns}"
    assert len(vols) == 24, f"expected 24 live volcano units, got {len(vols)}"
    assert all(abs(m["left"] - 6.0) < 1e-4 for m in vols), "expected all volcanoes to have full G1 life (6.0s)"
    w.advance(3.0, dt=0.1, minis=True)
    blobs = w.stats.get("unit.volcano.blob", 0)
    assert blobs >= 24, f"expected at least 24 volcano blobs, got {blobs}"
    print("PASS: T07 24 events of fire1{fire_hit:[volcano1:lava_blob]} -> 24 live volcano units")


def test_t08():
    w = sim.World([])
    e = sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)
    w.enemies = [e]
    w.hit("fire2{burn:[blood2:intensity]}", e)
    w.advance(3.0)
    b = next((v for k, v in e.st.items() if str(k).startswith("burn|")), None)
    assert b is not None, "burn status not found"
    assert b["stacks"] == 1, f"expected 1 stack, got {b['stacks']}"
    assert b["int"] == 3, f"expected intensity 3, got {b['int']}"
    assert abs(w.dot_interval(b) - 1.0) < 1e-4, f"expected interval 1.0, got {w.dot_interval(b)}"
    print("PASS: T08 fire2{burn:[blood2:intensity]} 3 ticks -> stacks 1, int 3, interval 1.0")


def test_t09():
    w = sim.World([])
    e = sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)
    w.enemies = [e]
    w.hit("fire2{burn:[blood4:rupture]}", e)
    w.advance(4.0)
    ruptures = w.stats.get("rupture", 0)
    assert ruptures == 1, f"expected 1 rupture, got {ruptures}"
    print("PASS: T09 fire2{burn:[blood4:rupture]} 4 ticks -> 1 rupture")


def test_t15():
    w = sim.World([])
    e = sim.Enemy(0, 6.0, 1e9, 1e9, base_speed=0.0)
    w.enemies = [e]
    w.run_event(legacy_water.compile_recipe("water4").ops, e, e.x, w.ctx_new(-100))
    assert w.stats.get("replay.scheduled", 0) == 1, f"expected 1 replay scheduled, got {w.stats.get('replay.scheduled', 0)}"
    w.advance(1.0)
    assert w.stats.get("replay.fire", 0) == 1, f"expected 1 replay fire, got {w.stats.get('replay.fire', 0)}"
    assert w.stats.get("lineage.blocked", 0) >= 1, f"expected lineage blocked >= 1, got {w.stats.get('lineage.blocked', 0)}"
    assert w.stats.get("replay.scheduled", 0) == 1, f"replay should not re-schedule itself"
    w.run_event(legacy_water.compile_recipe("water4").ops, e, e.x, w.ctx_new(-100))
    assert w.stats.get("replay.scheduled", 0) == 2, f"next natural event should replay again (expected 2, got {w.stats.get('replay.scheduled', 0)})"
    print("PASS: T15 water4 backflow replays once and is blocked by lineage inside the replay")


def main():
    test_t01()
    test_t02()
    test_t03()
    test_t04()
    test_t05()
    test_t07()
    test_t08()
    test_t09()
    test_t15()
    print("ALL VNEXT SIM TESTS PASSED")


if __name__ == "__main__":
    main()
