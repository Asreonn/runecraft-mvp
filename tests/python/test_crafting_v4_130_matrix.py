#!/usr/bin/env python3
"""Crafting QA v2 matrix. V4 runtime oracles activate when the spec declares V4."""
import argparse
import ast
import math
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path[:0] = [str(ROOT / "tools/crafting_v4"), str(ROOT / "rules/python")]
import build_130_fixtures as fixtures
import resolver
import sim


def expect(condition, message):
    if not condition:
        raise AssertionError(message)


def rune_values(node, rune_ids):
    """Literal rune IDs in a scalar or a flat collection of alternatives."""
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return {node.value} & rune_ids
    if isinstance(node, (ast.List, ast.Tuple, ast.Set)):
        return {value for entry in node.elts for value in rune_values(entry, rune_ids)}
    return set()


def pair_facts(facts):
    return any(left != right and len(values | other) > 1
               for left, values in facts.items() for right, other in facts.items())


def python_conditions(node, rune_ids):
    """Yield subject→runes constraints for each possible true branch."""
    if isinstance(node, ast.BoolOp):
        clauses = [list(python_conditions(value, rune_ids)) for value in node.values]
        if isinstance(node.op, ast.Or):
            yield from (entry for clause in clauses for entry in clause)
        else:
            # Keep OR alternatives separate so a single rune's ordinary cases pass.
            choices = [{}]
            for clause in clauses:
                merged = []
                for first in choices:
                    for second in clause:
                        merged.append({key: first.get(key, set()) | second.get(key, set())
                                       for key in first.keys() | second.keys()})
                choices = merged
            yield from choices
    elif isinstance(node, ast.Compare):
        constraints = {}
        operands = [node.left, *node.comparators]
        for left, right in zip(operands, operands[1:]):
            for expression, literal in ((left, right), (right, left)):
                if isinstance(expression, (ast.Tuple, ast.List)) and isinstance(literal, type(expression)):
                    pairs = zip(expression.elts, literal.elts)
                else:
                    pairs = [(expression, literal)]
                for subject, value in pairs:
                    ids = rune_values(value, rune_ids)
                    if ids and not rune_values(subject, rune_ids):
                        constraints.setdefault(ast.unparse(subject), set()).update(ids)
        yield constraints
    else:
        yield {}


def python_pair_lines(source, rune_ids):
    for node in ast.walk(ast.parse(source)):
        if isinstance(node, ast.BoolOp) and any(pair_facts(facts) for facts in python_conditions(node, rune_ids)):
            yield node.lineno
        if isinstance(node, ast.Compare):
            if any(pair_facts(facts) for facts in python_conditions(node, rune_ids)):
                yield node.lineno
        if isinstance(node, ast.MatchSequence):
            ids = {pattern.value.value for pattern in node.patterns
                   if isinstance(pattern, ast.MatchValue) and isinstance(pattern.value, ast.Constant)
                   and isinstance(pattern.value.value, str) and pattern.value.value in rune_ids}
            if len(ids) > 1:
                yield node.lineno


GD_TOKEN = re.compile(r"""("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|#[^\n]*|[^'"#]+""")
PAIR_SEPARATORS = r"\s*(?:\+|->|=>|[|:,/])\s*"


def gd_code(source):
    """Strip comments without changing line numbers or quoted text."""
    return "".join(match.group() for match in GD_TOKEN.finditer(source)
                   if not match.group().startswith("#"))


def gd_pair_lines(code, rune_ids):
    quoted_rune = r"""["'](""" + "|".join(sorted(map(re.escape, rune_ids))) + r""")["']"""
    subject = r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*|\[[^\]\n]+\])*"
    comparison = re.compile(
        rf"(?P<left>{subject})\s*(?:==|!=)\s*{quoted_rune}"
        rf"|{quoted_rune}\s*(?:==|!=)\s*(?P<right>{subject})"
        rf"|(?P<member>{subject})\s+in\s*\[(?P<choices>[^\]]+)\]"
    )
    conditions = []
    start = None
    for lineno, line in enumerate(code.splitlines(), 1):
        stripped = line.strip()
        if start is None and re.match(r"(?:if|elif|while|match)\b|\[\s*['\"]", stripped):
            start = lineno
        if start is None:
            continue
        conditions.append(stripped)
        if not re.search(r":\s*(?:[^:=].*)?$", stripped) or stripped.endswith("\\"):
            continue
        expression = " ".join(conditions)
        facts = {}
        # A condition joining different subjects with AND specializes a rune pair.
        if re.search(r"\band\b|&&", expression):
            for match in comparison.finditer(expression):
                left, value, reverse_value, right, member, choices = match.groups()
                ids = {value or reverse_value} if choices is None else set(re.findall(quoted_rune, choices))
                if ids:
                    facts.setdefault(left or right or member, set()).update(ids)
        pair_pattern = re.search(rf"\[\s*{quoted_rune}\s*,\s*{quoted_rune}\s*[,\]]", expression)
        if pair_facts(facts) or (pair_pattern and pair_pattern[1] != pair_pattern[2]
                                and (expression.startswith("[") or "==" in expression)):
            yield start
        start = None
        conditions.clear()


def pair_lines(path, source, rune_ids):
    if path.suffix == ".py":
        tree = ast.parse(source, filename=str(path))
        strings = ((node.lineno, node.value) for node in ast.walk(tree)
                   if isinstance(node, ast.Constant) and isinstance(node.value, str))
        found = set(python_pair_lines(source, rune_ids))
    else:
        code = gd_code(source)
        strings = ((code.count("\n", 0, match.start()) + 1, match[1][1:-1])
                   for match in GD_TOKEN.finditer(code) if match[1])
        found = set(gd_pair_lines(code, rune_ids))
    literal = re.compile(rf"([a-z_]+){PAIR_SEPARATORS}([a-z_]+)")
    for lineno, value in strings:
        match = literal.fullmatch(value)
        if match and set(match.groups()) <= rune_ids:
            found.add(lineno)
    return sorted(found)


def audit_no_pair_specific_code():
    rune_ids = set(resolver.SPEC["runes"])
    gd_files = [path for path in (ROOT / "scripts").rglob("*.gd")
                if path.relative_to(ROOT / "scripts").parts[0] not in {"dev", "locale"}]
    py_files = list((ROOT / "rules/python").rglob("*.py"))
    violations = [f"{path.relative_to(ROOT)}:{line}"
                  for path in sorted(gd_files + py_files)
                  for line in pair_lines(path, path.read_text(encoding="utf-8"), rune_ids)]
    expect(not violations, "Pair-specific runtime code at " + ", ".join(violations))
    return len(gd_files), len(py_files)


def read_matrix():
    subprocess.run([sys.executable, str(ROOT / "tools/crafting_v4/build_130_fixtures.py"), "--check"],
                   cwd=ROOT, check=True)
    rows = fixtures.read_json(fixtures.FIXTURE)
    expect([row["id"] for row in rows] == list(fixtures.SCENARIO_IDS), "Wrong or duplicate F001–F130 IDs")
    counts = Counter(row["donor_ability_id"] for row in rows)
    expect(len(counts) == 65 and set(counts.values()) == {2}, "Expected 65 donor abilities × two hosts")
    pairs = {(row["donor_ability_id"], row["host_rune"], row["host_ability_id"]) for row in rows}
    expect(len(pairs) == 130, "Duplicate directional pairs")
    compiled = {}
    for row in rows:
        scenario, recipe = row["id"], row["recipe"]
        node = resolver.parse(recipe)
        expect(resolver.canonical(node) == recipe, f"{scenario}: recipe roundtrip")
        program = resolver.compile_recipe(recipe)
        expect(program.canonical == recipe and program.ops and not program.rejected,
               f"{scenario}: failed to compile cleanly")
        compiled[scenario] = program
    return rows, compiled


def donor_ops(row, program):
    return [op for op in resolver._walk(program.ops)
            if op.depth > 0 and op.rune == row["donor_rune"] and row["donor_ability_id"] in op.abilities]


def family_of(op):
    return f"ApplyStatus:{op.params.get('status', '')}" if op.family == "ApplyStatus" else op.family


def elements(value):
    if isinstance(value, dict):
        if value.get("element"):
            yield value["element"]
        for nested in value.values():
            yield from elements(nested)
    elif isinstance(value, (list, tuple)):
        for entry in value:
            yield from elements(entry)


def inspect_v4(row, program):
    scenario = row["id"]
    expected = row["expected_v4_family"]
    ops = donor_ops(row, program)
    families = [family_of(op) for op in ops]
    matches = [op for op in ops if family_of(op) == expected]
    if expected == "CadenceRamp":
        matches.extend(op for op in ops if family_of(op) == "Transform:cadence_ramp")
    if expected.startswith("Transform:") or expected == "CadenceRamp":
        transform = "cadence_ramp" if expected == "CadenceRamp" else expected.split(":")[1]
        patches = [entry.get("patch", {}) for op in resolver._walk(program.ops)
                   for entry in op.transformed_by + op.patched_by
                   if entry["rune"] == row["donor_rune"] and entry["ability"] == row["donor_ability_id"]]
        signature = {"contagion": "contagion_n", "echo": "echo_fresh"}.get(transform, transform)
        expect(matches or any(signature in patch for patch in patches),
               f"{scenario}: missing {expected}, found {families} and {patches}")
        expect(set(elements(patches)) <= {row["expected_element"]}, f"{scenario}: transform changed element")
    else:
        expect(matches, f"{scenario}: expected {expected}, found {families}")
    for key, param in (("expected_shape", "shape"), ("directional", "directional"), ("angle_split", "angle_split"), ("link_graph", "link_graph"), ("child_event", "child_event")):
        if key in row:
            expect(bool(matches) and all(op.params.get(param) == row[key] for op in matches),
                   f"{scenario}: {expected} requires {param}={row[key]!r}")
    if row["craft_mode"] == "native_attack":
        for op in matches:
            grade = op.params.get("source_item_grade", op.params.get("grade", op.grade))
            expect(grade == row["source_item_grade"], f"{scenario}: native was compiled at G{grade}")
            native_elements = set(elements(op.params))
            expect(row["expected_element"] in native_elements, f"{scenario}: native element missing from {native_elements}")
    else:
        expect(not set(families) & set(fixtures.NATIVE_FAMILIES.values()),
               f"{scenario}: native donor attack leaked: {families}")
        for op in ops:
            expect(set(elements(op.params)) <= {row["expected_element"]},
                   f"{scenario}: donor payload's element diverges from {row['expected_element']}")


def stat(world, key):
    # The reference groups some of the combat counters that Godot stores flat.
    if key in world.stats:
        return world.stats[key]
    group, _, name = key.partition(".")
    if group in ("dmg", "status"):
        return world.stats[{"dmg": "by_element", "status": "statuses"}[group]].get(name, 0)
    return world.stats.get("frozen", 0) if key == "freeze" else 0


def finite(value):
    if isinstance(value, dict):
        return all(finite(entry) for entry in value.values())
    if isinstance(value, (list, tuple)):
        return all(finite(entry) for entry in value)
    return not isinstance(value, float) or math.isfinite(value)


def controlled_world(positions, hp=10000.0):
    world = sim.World([], hp=hp, count=len(positions), seconds=12.0)
    for enemy, x in zip(world.enemies, positions):
        enemy.x, enemy.armor, enemy.base_speed = x, 0.0, 0.0
    return world


def cast(world, program, target=None):
    target = world.enemies[0] if target is None else target
    world.run_event(program.ops, target, target.x, world.ctx_new(-100))


def exercise(row):
    world = sim.World([row["recipe"]], hp=100, count=24, tower_xs=[6.0], seconds=32.0)
    # Feed both kill-triggered and threshold/tick-triggered grafts in a single run.
    for index, enemy in enumerate(world.enemies):
        enemy.x = 4.0 + index * 0.18
        enemy.base_speed = 0.05
        if index % 3 == 0:
            enemy.hp = 12.0
    if row.get("seed_wet_head"):
        wet = next(o for o in resolver.compile_recipe("water2").ops if o.family == "ApplyStatus")
        for enemy in world.enemies:
            world.run_event([wet], enemy, enemy.x, world.ctx_new(-100))
            world.tick_statuses(enemy, 2.0)
    world.run()
    mechanic = {"HeadReader": "water.head_amp", "Decompression": "water.decompression"}.get(row["expected_v4_family"])
    if mechanic:
        expect(stat(world, mechanic) > 0, f"{row['id']}: Water donor did not trigger")
    expect(finite([world.t, world.stats, [(e.x, e.hp) for e in world.enemies]]),
           f"{row['id']}: non-finite simulation")
    expect(stat(world, "damage") > 0, f"{row['id']}: simulation never dealt damage")
    for key in row["forbidden_stats"]:
        value = stat(world, key)
        expect(value == 0, f"{row['id']}: forbidden {key} = {value}")


def graft_op(row, program):
    matches = [op for op in donor_ops(row, program) if family_of(op) == row["expected_v4_family"]]
    expect(len(matches) == 1, f"{row['id']}: expected one graft operator for the runtime probe")
    return matches[0]


def read_radius(op):
    radius = op.params.get("r", op.params.get("radius"))
    expect(isinstance(radius, (float, int)) and radius > 0, f"{op.family}: missing positive radius")
    return radius


def effect_time(world, program, timeout=8.0):
    cast(world, program)
    arrived = [None] * (len(world.enemies) - 1)
    for _ in range(round(timeout / world.dt)):
        world.step()
        for index, enemy in enumerate(world.enemies[1:]):
            if arrived[index] is None and (enemy.hp < enemy.max_hp or enemy.has("poison")):
                arrived[index] = world.t
    return arrived


def compare_geometry(rows, compiled):
    ring, disc, splash = ("F019", "F084", "F093")
    radii = {key: read_radius(graft_op(rows[key], compiled[key])) for key in (ring, disc, splash)}
    outer = min(radii[ring], radii[disc])
    expect(radii[splash] < outer, f"F019/F084/F093: splash must be local, radii were {radii}")
    positions = [6.0, 6.0 + radii[splash] * 0.60, 6.0 + (radii[splash] + outer) * 0.5]
    trace = {key: effect_time(controlled_world(positions), compiled[key]) for key in (ring, disc, splash)}
    near, far = trace[ring]
    expect(near is not None and far is not None and near < far, f"F019: ring arrivals {trace[ring]}")
    near, far = trace[disc]
    expect(near is not None and near == far, f"F084: instant disk arrivals {trace[disc]}")
    expect(trace[splash][0] is not None and trace[splash][1] is None,
           f"F093: splash should touch only the near target, got {trace[splash]}")


def compare_slam(rows, compiled):
    for key, expected in (("F083", [1, 2, 3, 4]), ("F105", [0, 1, 1, 2])):
        program = compiled[key]
        op = graft_op(rows[key], program)
        world = controlled_world([6.0, 6.0 + read_radius(op) * 0.5])
        center, neighbor = world.enemies
        payload = [o for o in program.ops if o.family == "Damage"]
        trace = []
        hits = 0
        for _ in expected:
            before = neighbor.hp
            ctx = world.ctx_new(-100)
            ctx.carried = payload
            world.run_event([op], center, center.x, ctx, carrier="retarget")
            hits += neighbor.hp < before
            trace.append(hits)
        expect(trace == expected, f"{key}: cumulative damaging impacts {trace}, expected {expected}")


def compare_death(compiled):
    for key, status in (("F037", "burn"), ("F127", "poison")):
        world = controlled_world([6.0, 6.25])
        source, receiving = world.enemies
        cast(world, compiled[key])
        original_statuses = source.get(status)
        expect(len(original_statuses) == 1, f"{key}: source did not receive one {status} status")
        original = original_statuses[0]
        full_duration = original["left"]
        # Seed the dying source with a partial clock and two existing stacks.
        original.update(left=full_duration / 2, stacks=2, stack_left=[full_duration / 2] * 2)
        world.kill(source, world.ctx_new(-100))
        transferred = receiving.get(status)
        expect(len(transferred) == 1, f"{key}: expected one death transfer, got {transferred}")
        entry = transferred[0]
        expected = (2, full_duration / 2) if key == "F037" else (1, full_duration)
        expect((entry["stacks"], entry["left"]) == expected,
               f"{key}: expected stacks/duration {expected}, got {(entry['stacks'], entry['left'])}")


def compare_rupture(compiled):
    world = controlled_world([6.0])
    cast(world, compiled["F077"])
    expect(stat(world, "rupture") == 0, "F077: rupture fired before a burn tick")
    world.advance(5.0, dt=0.05)
    expect(stat(world, "rupture") >= 1, "F077: burn ticks never produced rupture")

    world = controlled_world([6.0, 6.5])
    target, other = world.enemies
    trace = []
    for _ in range(4):
        cast(world, compiled["F078"], target)
        trace.append(stat(world, "rupture"))
    expect(trace in ([0, 0, 1, 1], [0, 0, 0, 1]), f"F078: expected one rupture at contact 3–4, got {trace}")
    cast(world, compiled["F078"], other)
    expect(stat(world, "rupture") == 1 and not any(e.has("bleed") for e in world.enemies),
           "F078: utility counter leaked between targets or applied bleed")


def compare_control(rows, compiled):
    world = controlled_world([6.0])
    enemy = world.enemies[0]
    enemy.base_speed = 1.0
    op = graft_op(rows["F059"], compiled["F059"])
    movement = []
    for _ in range(120):
        world.run_event([op], enemy, enemy.x, world.ctx_new(-100), carrier="dot_tick")
        world.advance(0.05, dt=0.05)
        movement.append(world.cur_speed(enemy) > 0)
    expect(not all(movement) and any(movement[40:]), "F059: fast contacts never controlled or caused permanent CC")

    world = controlled_world([6.0, 6.25])
    center, neighbor = world.enemies
    for _ in range(8):
        cast(world, compiled["F087"], center)
        if stat(world, "freeze") > 0:
            break
    expect(stat(world, "freeze") == 1 and neighbor.hp == neighbor.max_hp and not neighbor.has("cold"),
           "F087: threshold should freeze once without an immediate neighboring hit")
    for _ in range(50):
        world.advance(0.05, dt=0.05)
    expect((neighbor.hp < neighbor.max_hp or neighbor.st)
           and stat(world, "freeze") == 1 and neighbor.frozen_until < world.t,
           "F087: delayed ring failed to reach the neighbor or recursively froze")


def compare_field(compiled):
    world = controlled_world([6.0])
    enemy = world.enemies[0]
    for _ in range(8):
        cast(world, compiled["F098"])
        if world.fields:
            break
    expect(bool(world.fields), "F098: freeze threshold did not create a field")
    field = world.fields[0]
    interval = float(sim.REF["field_tick_s"])
    first_tick = field.next_tick
    expect(world.field_event_counts.get("field_enter", 0) > 0, "F098: missing field enter")
    expect(math.isclose(first_tick - world.t, interval, abs_tol=1e-8), "F098: first field tick not at interval")
    initial = (enemy.hp, stat(world, "status.cold"), stat(world, "freeze"))
    for _ in range(round(interval / world.dt) - 1):
        world.step()
    expect(initial == (enemy.hp, stat(world, "status.cold"), stat(world, "freeze")),
           "F098: field enter or early frame applied its tick")
    world.step()
    expect(field.next_tick > first_tick and stat(world, "freeze") == initial[2],
           "F098: first scheduled tick missing or re-counted as a freeze")


def run_v4(rows, compiled):
    by_id = {row["id"]: row for row in rows}
    errors = []

    def check(callback, *args):
        try:
            callback(*args)
        except (AssertionError, ValueError, KeyError, IndexError, TypeError) as exc:
            errors.append(str(exc))
            return 0
        return 1

    contracts = sum(check(inspect_v4, row, compiled[row["id"]]) for row in rows)
    runs = sum(check(exercise, row) for row in rows)
    comparisons = sum((
        check(compare_geometry, by_id, compiled),
        check(compare_slam, by_id, compiled),
        check(compare_death, compiled),
        check(compare_rupture, compiled),
        check(compare_control, by_id, compiled),
        check(compare_field, compiled),
    ))
    print(f"V4: {contracts}/130 compiler contracts, {runs}/130 simulations, {comparisons}/6 distinctiveness groups")
    for error in errors:
        print(f"FAIL: {error}", file=sys.stderr)
    return not errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--strict-v4", action="store_true", help="require the V4 oracles even without the spec marker")
    args = parser.parse_args()
    try:
        rows, compiled = read_matrix()
        gd_count, py_count = audit_no_pair_specific_code()
        print("Matrix: 130/130 canonical recipes compiled, 65/65 abilities × 2 hosts, 0 duplicate directional pairs")
        print(f"Pair branch audit: {gd_count} GDScript + {py_count} Python files, 0 violations")
        if "v4" in resolver.SPEC or args.strict_v4:
            return 0 if run_v4(rows, compiled) else 1
        else:
            print("V4 runtime oracles deferred: mechanics spec has no v4 section")
    except (AssertionError, OSError, subprocess.CalledProcessError, ValueError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
