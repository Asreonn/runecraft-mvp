"""Status records and effect-family handlers for the reference combat world."""
from __future__ import annotations

from dataclasses import replace
from typing import TYPE_CHECKING

from resolver import ALLY_PAYLOAD, SPEC
from sim_geometry import focus_prioritize
import crit  # ST3 critical hits (rules/python/crit.py)

if TYPE_CHECKING:
    from sim import Ctx, Enemy

INTER = {row["id"]: row for row in SPEC["interactions"]}
TIME_DOTS = ["burn", "poison", "imprint"]
DOTS = ["burn", "poison", "bleed", "imprint"]


class CombatStatuses:
    """CombatWorld mixin sharing the world's clock, attribution and event dispatcher."""

    HOST_CARRY_PAYLOAD = {"Damage", "ApplyStatus", "ManaSiphon", "ForceMove"}

    @staticmethod
    def wet_active(e: Enemy, remaining: float = 0.0) -> bool:
        return any((key[0] == "wet" if isinstance(key, tuple) else key.startswith("wet|"))
                   and record["left"] > remaining for key, record in e.st.items())

    def spread_wet_head(self, e: Enemy, amount: int) -> bool:
        if not 0 < e.wet_head < self.wet_head_cap or not self.wet_active(e):
            return False
        e.wet_head = min(self.wet_head_cap, e.wet_head + amount)
        return True

    def _watch_death(self, e: Enemy, o, ctx: Ctx):
        key = f"death_watch|t{ctx.tower}|{o.uid}"
        cur = e.st.get(key)
        dur = float(o.params.get("dur", 3.0))
        if cur:
            cur["left"] = max(float(cur["left"]), dur)
        else:
            e.st[key] = {"op": o, "left": dur, "tower": ctx.tower, "power": float(ctx.power)}
        self.stats["status.death_watch"] = self.stats.get("status.death_watch", 0) + 1

    def _attributed(self, key: str, v: dict, ctx) -> bool:
        if ctx.source_effect:
            return ctx.source_effect == key
        return v.get("tower") == ctx.tower and (
            not ctx.event_statuses or str(v["op"].uid) in ctx.event_statuses
        )

    def _spread_on_death(self, e, key: str, v: dict, ctx):
        status = key.split("|")[0]
        op = v["op"]
        for name, slot in (("contagion", "infect"), ("echo", "echo")):
            params = op.params
            n = int(params.get(f"{name}_n", 0))
            radius = float(params.get(f"{name}_range", 1.5))
            if not n:
                continue
            targets = focus_prioritize(
                [target for target in self.alive() if abs(target.x - e.x) <= radius], e.x,
            )
            if not targets:
                missing = f"{name}.no_target"
                self.stats[missing] = self.stats.get(missing, 0) + 1
            for target in targets[:n]:
                fresh = name == "echo" and params.get("echo_fresh", False)
                self._copy_death_status(target, key, v, fresh)
                stat = f"{name}.spread.{status}"
                self.stats[stat] = self.stats.get(stat, 0) + 1
                children = op.slots.get(slot, [])
                if children:
                    child = replace(self.child_ctx(ctx, ctx.gen + 1, 1.0), tower=v["tower"])
                    self.run_event(children, target, target.x, child, carrier="death")

    def _copy_death_status(self, target, key, source, fresh):
        op = source["op"]
        duration = float(op.params.get("dur", 3.0)) if fresh else float(source["left"])
        current = target.st.get(key)
        if not fresh and current:
            if "stack_left" in source:
                cap = self.dot_max_stacks(op.params)
                pairs = sorted(zip(current["stack_left"] + source["stack_left"], crit.stack_mults(current) + crit.stack_mults(source)), key=lambda x: -x[0])[:cap]
                current["stack_left"] = [x[0] for x in pairs]
                current["stack_mult"] = [x[1] for x in pairs]
                current["stacks"] = len(current["stack_left"])
                current["left"] = self._max_left(current)
            else:
                current["left"] = max(current["left"], duration)
            return

        if current is None and key.startswith("mana_mark|"):
            self.marks_live += 1
        record = {k: v for k, v in source.items() if not k.startswith("echo_") and k not in
                  ("hit_uids", "last_hit_uid", "spec_int_add")}
        record["left"] = duration
        if "stacks" in record and fresh:
            record["stacks"] = 1
        if "stack_left" in record:
            # A new target inherits the source's already admitted stacks and their clocks.
            timers = [duration] if fresh else list(source["stack_left"])
            record["stack_mult"] = [1.0] if fresh else list(crit.stack_mults(source))
            record.update(stack_left=timers, ticks=0, acc=0.0, wacc=0.0, rcount=0,
                          last_drop=target.x, last_drop_t=self.t, cadence_age=0.0)
            if fresh:
                record["int"] = 1
            record["next"] = self.dot_interval(record)
        target.st[key] = record

    def on_kill(self, e, o, payload, ctx):
        claims = getattr(e, "onkill_claims", None)
        if claims is None:
            claims = e.onkill_claims = set()
        source = (ctx.tower, o.uid)
        if source in claims:
            return
        claims.add(source)
        self.stats["onkill.trigger"] = self.stats.get("onkill.trigger", 0) + 1
        p = o.params
        if not p.get("child_event", False):
            self.spawn_helper(o, e.x, self.with_lineage(self.child_ctx(ctx, ctx.gen, ctx.power), o.uid))
            return
        self.stats["onkill.child_event"] = self.stats.get("onkill.child_event", 0) + 1
        target = self.nearest(e.x, within=float(p.get("range", 1.5)), prefer="focus")
        if target is not None:
            power = float(ctx.power) * float(p.get("frac", 0.8)) * float(p.get("scale", 1.0))
            child = self.with_lineage(self.child_ctx(ctx, ctx.gen + 1, power), o.uid)
            carry = [item for item in [*payload, *ctx.carried] if item.family in self.HOST_CARRY_PAYLOAD]
            self.run_event(carry + o.slots.get("birth", []), target, target.x, child, carrier="birth")

    def dot_max_stacks(self, p: dict) -> int:
        return max(1, int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)))

    def dot_element(self, p: dict) -> str:
        if p.get("element"):
            return str(p["element"])
        return {"burn": "fire", "poison": "poison", "bleed": "blood"}.get(str(p.get("status")), "arcane")

    def dot_interval(self, v: dict) -> float:
        p = v["op"].params
        accel = float(p.get("accel", 1.0))
        if accel <= 0.0:
            accel = 1.0
        interval = float(p.get("interval", 1.0)) / max(0.01, float(v.get("rate", 1.0)))
        interval *= accel ** max(0, int(v.get("stacks", 1)) - 1)
        if p.get("cadence_ramp"):
            interval /= self.dot_cadence(v)
        return interval

    def _max_left(self, v: dict) -> float:
        return max(v.get("stack_left", [0.0]), default=0.0)

    def _dot_threshold(self, e: Enemy, v: dict, ctx: Ctx):
        s = str(v["op"].params.get("status"))
        self.stats["threshold." + s] = self.stats.get("threshold." + s, 0) + 1
        ts = v["op"].slots.get("threshold", [])
        if ts:
            self.run_event(ts, e, e.x, self.child_ctx(ctx, ctx.gen, 1.0))

    def bleed_max_int(self, v: dict) -> int:
        p = v["op"].params
        mi = int(p.get("max_int", 1))
        bm = getattr(self, "mods", None)
        if str(p.get("status", "")) == "bleed" and bm is not None and bm.any("v3_bleed_intensity_add"):
            mi += int(bm.flat("v3_bleed_intensity_add", {"status": "bleed", "rune": str(getattr(v["op"], "rune", "blood"))}))
        return max(1, mi)

    def _dot_intensify(self, e: Enemy, v: dict, ctx: Ctx):
        p = v["op"].params
        mi = self.bleed_max_int(v)
        if mi > 1:
            was = int(v["int"])
            v["int"] = min(mi, int(v["int"]) + 1)
            if was < mi and self.effects.effective(e, int(v["int"])) >= mi:
                self.stats["threshold.intensity"] = self.stats.get("threshold.intensity", 0) + 1
                bs = v["op"].slots.get("threshold", []) if str(p.get("status")) == "bleed" else []
                if bs:
                    self.run_event(bs, e, e.x, self.child_ctx(ctx, ctx.gen, 1.0))
                if float(p.get("rupture", 0)) > 0:
                    self._rupture(e, v, ctx)
        elif float(p.get("rupture", 0)) > 0 and int(p.get("rupture_every", 0)) > 0:
            v["rcount"] = int(v.get("rcount", 0)) + 1
            req = int(p["rupture_every"])
            bm = getattr(self, "mods", None)
            if bm is not None and bm.any("v3_rupture_threshold_mult"):
                req = max(1, int(round(bm.value("v3_rupture_threshold_mult", float(req), {"rune": str(getattr(v["op"], "rune", "blood"))}))))
            if int(v["rcount"]) % req == 0:
                self._rupture(e, v, ctx)

    def _rupture(self, e: Enemy, v: dict, ctx: Ctx):
        p = v["op"].params
        v["int"] = 1
        self.stats["rupture"] = self.stats.get("rupture", 0) + 1
        self.deal(e, float(p.get("rupture", 0.0)) * self.pressure_hit(v["op"], ctx) * self.mods_damage(v["op"], ctx, True), str(v.get("element", "blood")), ctx)
        rs = v["op"].slots.get("rupture", [])
        if rs and e.alive:
            self.run_event(rs, e, e.x, self.child_ctx(ctx, ctx.gen, 1.0))

    def _apply_dot(self, e: Enemy, key: str, cur, o, canon, p: dict, ctx: Ctx, stacks: int) -> float:
        # A DoT tick's propagated carry must never self-refresh/resurrect its own origin or ping-pong refresh an existing copy of the same DoT.
        if ctx.source_effect == key and (getattr(ctx, "source_target_id", -1) == e.id or (cur is not None and bool(ctx.propagation_lineage))):
            return 0.0
        s = p.get("status")
        dur = float(p.get("dur", 3.0))
        if s == "burn" and self.spec_fx:
            fire = self.burn_fx(e, key, cur, p, ctx, dur)
            if fire < 0:
                return 0.0
            dur = fire
        if s == "burn" and e.has("wet"):
            dur *= float(INTER["wet_douses_burn"]["effect"]["duration_mult"])
            if e.wet_head > 0:
                self.stats["water.head_douse_reset"] = self.stats.get("water.head_douse_reset", 0) + 1
            e.wet_head = 0
            e.wet_head_acc = 0.0
            for k in list(e.st.keys()):
                k_str = k if isinstance(k, str) else "|".join(str(x) for x in k)
                if k_str.startswith("wet|"):
                    del e.st[k]
        max_st = self.dot_max_stacks(p)
        bm = getattr(self, "mods", None)
        if s == "burn" and bm is not None and bm.has_entry("v3_burn_single_stack", {"status": "burn"}):
            max_st = 1
        acid_shred = float(p.get("acid_shred", 0.0) or 0.0)
        add = max(1, stacks)
        sm = crit.stack_mult(self, o, ctx) if getattr(self, "crit_on", False) else 1.0      # ST3 this application's crit
        if cur is None:
            n = min(max_st, add)
            timers = [dur] * n
            cur = {
                "op": canon, "dps": float(p.get("dps", 0.0)), "per_tile": float(p.get("per_tile", 0.0)),
                "stack_left": timers, "stack_mult": [sm] * n, "stacks": n, "max_st": max_st, "left": dur, "int": 1, "rate": self.tick_rate(ctx.tower, o),
                "gen": ctx.gen, "tower": ctx.tower, "spread": False, "ticks": 0, "acc": 0.0, "wacc": 0.0,
                "non_decompressive": ctx.non_decompressive,
                "last_drop": e.x, "last_drop_t": self.t, "element": self.dot_element(p), "power": 1.0,
                "propagation_lineage": ctx.propagation_lineage,
                "acid_shred": acid_shred,
            }
            cur["next"] = self.dot_interval(cur)
            e.st[key] = cur
            if s == "burn" and float(p.get("trail_dps", 0)) > 0:
                self.burn_trail_piece(e, cur)        # user 2026-11-24: the trail starts at ignition, no walk needed
            if s == "poison" and not p.get("v3_trail_child", False) and "V3_POISON_TRAIL" in getattr(self, "artifacts", ()):
                self.drop_poison_trail(e, cur)
            if (max_st > 1 and self.effects.effective(e, n) >= max_st) or (max_st == 1 and p.get("threshold_modified", False)) or (self.effects.has("L04") and self.effects.effective(e, n) >= max_st and max_st > 1):
                self._dot_threshold(e, cur, ctx)
            if s == "poison" and "poison.threshold_mark" in self.spec_fx:
                self.poison_mark(e, cur, max_st)
            return dur
        if s == "poison" and not p.get("v3_trail_child", False) and cur["op"].params.get("v3_trail_child", False):
            cur["op"] = canon
            if "V3_POISON_TRAIL" in getattr(self, "artifacts", ()):
                self.drop_poison_trail(e, cur)
        cur["acid_shred"] = max(float(cur.get("acid_shred", 0.0)), acid_shred)
        if len(cur["stack_left"]) > max_st:
            cur["stack_left"] = cur["stack_left"][:max_st]
            cur["stack_mult"] = crit.stack_mults(cur)[:max_st]
        was = len(cur["stack_left"])
        mults = crit.stack_mults(cur)
        for _ in range(add):
            if len(cur["stack_left"]) < max_st:
                cur["stack_left"].append(dur)
                mults.append(sm)
            elif max_st == 1:
                if dur >= float(cur["stack_left"][0]):
                    mults[0] = sm
                cur["stack_left"][0] = max(float(cur["stack_left"][0]), dur)
            elif float(p.get("persist", 0.0)) > 0.0:
                oldest = min(range(len(cur["stack_left"])), key=lambda j: float(cur["stack_left"][j]))
                cur["stack_left"][oldest] = min(dur, float(cur["stack_left"][oldest]) + float(p["persist"]) * dur)
                mults[oldest] = max(float(mults[oldest]), sm)
                self.stats["dot.persist"] = self.stats.get("dot.persist", 0) + 1
                rs = canon.slots.get("refresh", [])
                if rs:
                    self.run_event(rs, e, e.x, self.child_ctx(ctx, ctx.gen, 1.0))
            elif s == "poison" and "poison.intensify" in self.spec_fx and int(cur.get("spec_int_add", 0)) < int(self.spec_fx["poison.intensify"].get("max_add", 2)):
                cur["spec_int_add"] = int(cur.get("spec_int_add", 0)) + 1     # F7 UP07: +1 intensity instead of a lost stack
                cur["int"] = int(cur.get("int", 1)) + 1
                self.stats["poison.intensify"] = self.stats.get("poison.intensify", 0) + 1
            else:
                self.stats["dot.capped"] = self.stats.get("dot.capped", 0) + 1
        cur["dps"] = max(float(cur["dps"]), float(p.get("dps", 0.0)))
        cur["per_tile"] = max(float(cur["per_tile"]), float(p.get("per_tile", 0.0)))
        cur["gen"] = min(int(cur["gen"]), ctx.gen)
        # An independent application can start its own shape, while a copied status cannot re-center its ancestor.
        cur["propagation_lineage"] = cur.get("propagation_lineage", frozenset()) & ctx.propagation_lineage
        cur["stacks"] = len(cur["stack_left"])
        cur["left"] = self._max_left(cur)
        if max_st > 1 and was < max_st and self.effects.effective(e, int(cur["stacks"])) >= max_st:
            self._dot_threshold(e, cur, ctx)
        elif max_st == 1 and p.get("threshold_modified", False):
            self._dot_threshold(e, cur, ctx)
        if s == "poison" and "poison.threshold_mark" in self.spec_fx:
            self.poison_mark(e, cur, max_st)
        return dur

    def status_duration(self, o, ctx: Ctx, status: str, dur: float) -> float:
        import v3_mods
        tags = v3_mods.op_ctx(o, ctx)
        tags["status"] = status
        return dur * self.mods.value("status_duration", 1.0, tags)

    def mods_status_params(self, o, p: dict, ctx: Ctx) -> dict:
        import v3_mods
        bm = getattr(self, "mods", None)
        s = str(p.get("status", ""))
        dock_wet = s == "wet" and v3_mods.has_art(self, "V3_DOCK_MASTER")
        if (bm is None or not bm.entries) and not dock_wet and not (getattr(self, "crit_on", False) and getattr(ctx, "crit", None) and ctx.crit.get("crit")):
            return p
        out = dict(p)
        c = v3_mods.op_ctx(o, ctx, s in DOTS)
        c["status"] = s
        if not c["element"]:
            c["element"] = self.dot_element(out) if s in DOTS else (
                "ice" if s in ("cold", "slow") else ("water" if s == "wet" else (
                "electric" if s in ("charge", "conductive") else ("light" if s in ("blind", "lit") else c["element"])))
            )
        if s in DOTS:
            if bm is not None and "dur" in out:
                out["dur"] *= bm.value("dot_duration", 1.0, c) * bm.value("status_duration", 1.0, c)
            if bm is not None and bm.any("dot_max_stacks"):
                out["extra_max_stacks"] = int(out.get("extra_max_stacks", 0)) + int(bm.flat("dot_max_stacks", c))
        else:
            if bm is not None and bm.any("status_duration") and "dur" in out:
                out["dur"] *= bm.value("status_duration", 1.0, c)
            if "dur" in out and getattr(self, "crit_on", False):
                out["dur"] *= crit.status_dur_mult(self, o, ctx, s)
            if dock_wet and "dur" in out:
                out["dur"] = float(out["dur"]) * v3_mods.v3_artifact_param("V3_DOCK_MASTER", "wet_mult", 2.0)
        if "pct" in out and bm is not None:
            pct = float(out["pct"])
            if bm.any("status_power"):
                pct = bm.value("status_power", pct, c)
            if s == "slow" and bm.any("v3_slow_potency"):
                pct = bm.value("v3_slow_potency", pct, c)
            elif s == "shred" and bm.any("v3_shred_potency"):
                pct = bm.value("v3_shred_potency", pct, c)
            out["pct"] = min(0.85 if s == "slow" else 1.0, max(0.0, pct))
        if s == "cold" and bm is not None:
            if bm.any("threshold_reduce") and "threshold" in out:
                out["threshold"] = max(1, int(out["threshold"]) - int(round(bm.flat("threshold_reduce", c))))
            if bm.any("v3_cold_stacks_per_hit"):
                out["per_hit"] = max(1, int(round(bm.value("v3_cold_stacks_per_hit", float(out.get("per_hit", 1)), c))))
        elif s == "charge" and bm is not None and bm.any("threshold_reduce") and "max" in out:
            out["max"] = max(1, int(out["max"]) - int(round(bm.flat("threshold_reduce", c))))
        return out

    def apply_status(self, e: Enemy, o, ctx: Ctx, stacks=1):
        if self.shield_delivery(e, ctx):
            self.stats["shield.blocked_status"] = self.stats.get("shield.blocked_status", 0) + 1
            self.stats["shield_blocked_statuses"] = self.stats.get("shield_blocked_statuses", 0) + 1
            return
        o = self.effects.status_op(o, ctx)
        p = self.mods_status_params(o, self.effects.status_params(o), ctx)
        s = p["status"]
        bm = getattr(self, "mods", None)
        if s == "blind" and bm is not None and bm.has_entry("v3_light_infinite_pierce", {"rune": "light"}):
            if bm.entry_params("v3_light_infinite_pierce", {"rune": "light"}).get("disable_blind", False):
                return
        for row in INTER.values():
            if row["on"] == "ApplyStatus:" + s and "pct_mult" in row.get("effect", {}) and self.interaction_target(e, row.get("if_target", "")):
                p = dict(p, pct=float(p.get("pct", 0.0)) * float(row["effect"]["pct_mult"]))
        per_tower = s in DOTS or s in ("mana_mark", "harvest", "focus", "prime", "conductive")
        key = f"{s}|t{ctx.tower}|{o.uid}" if per_tower else f"{s}|{o.uid}"
        cur = e.st.get(key)
        if s in ("cold", "charge"):
            ctx = self.contact_ctx(ctx, e.id)
            receipts = getattr(e, "counter_contacts", None)
            if receipts is None:
                receipts = e.counter_contacts = {}
            if cur is None:
                cur = {"op": o, "stacks": 0}
            cur["hit_uids"] = receipts.setdefault(key, cur.get("hit_uids", set()))
            if contact_seen(cur, ctx):
                return
            e.st[key] = cur
        self.stats["status." + s] = self.stats.get("status." + s, 0) + 1
        self.stats["statuses"][s] = self.stats["statuses"].get(s, 0) + 1
        if ctx.mini_attack:
            key_mini = "mini_payload.status." + s
            self.stats[key_mini] = self.stats.get(key_mini, 0) + 1

        artifact_before = cur.get("stacks", cur.get("int", 0)) if cur else 0
        echoed = (s in DOTS and hasattr(o, "echo_canon"))
        canon = getattr(o, "echo_canon", o) if echoed else o
        app_dur = float(p.get("dur", 0.0))

        if s in ("burn", "poison", "bleed", "imprint"):
            app_dur = self._apply_dot(e, key, cur, o, canon, p, ctx, stacks)
        elif s == "prime":
            e.st[key] = {
                "op": o, "left": app_dur, "prime_bonus": float(p.get("prime_bonus", 0.25)),
                "consume_on_hit": bool(p.get("consume_on_hit", True)),
                "element": str(p.get("element", "")), "tower": int(ctx.tower), "t": self.t,
            }
            if o.slots.get("apply"):
                self.run_event(o.slots["apply"], e, e.x, self.host_ctx(ctx, o))
        elif s in ("slow", "wet", "shred", "blind", "lit", "conductive"):
            rec = {
                "op": o, "pct": float(p.get("pct", 0.0)), "left": float(p.get("dur", 0.0)),
                "control_resist_down": float(p.get("control_resist_down", 0.0)),
                "slow_pct": float(p.get("slow_pct", 0.0)),
                "support_down": float(p.get("support_down", 0.0)), "tower": ctx.tower
            }
            if s == "wet" and rec["left"] > 0 and (not e.wet_head or not self.wet_active(e)):
                e.wet_head = 1
                e.wet_head_acc = 0.0
            e.st[key] = rec
            if s == "conductive" and p.get("link_graph", False):
                graph = self.link_graph.setdefault(ctx.tower, TargetLinkGraph())
                graph.mark(e, o.uid, self.t + app_dur, float(p.get("link_range", 2.5)))
            subs = o.slots.get("apply", []) + o.slots.get("lit", []) + o.slots.get("conduct", [])
            if subs:
                self.run_event(subs, e, e.x, self.host_ctx(ctx, o))
        elif s in ("focus", "harvest"):
            e.st[key] = {"op": o, "left": float(p.get("dur", 0.0)), "tower": ctx.tower, "power": float(ctx.power)}
            if s == "harvest":
                e.st[key]["applied_hit_uid"] = ctx.valid_hit_uid
            fs = o.slots.get("mark", [])
            if s == "focus" and fs:
                self.run_event(fs, e, e.x, self.host_ctx(ctx, o))
        elif s == "mana_mark":
            if not cur:
                self.marks_live += 1
                e.st[key] = {"op": o, "left": float(p.get("dur", 0.0)), "tower": ctx.tower}
            else:
                cur["left"] = max(float(cur["left"]), float(p.get("dur", 0.0)))
            ms = o.slots.get("mark", [])
            if ms:
                self.run_event(ms, e, e.x, self.host_ctx(ctx, o))
        elif s == "stun":
            sd = self.control_dur(e, float(p.get("dur", 0.0)) * e.control_factor())
            if sd > 0.0:
                e.stun_until = max(e.stun_until, self.t + sd)
                self.stats["stun"] = self.stats.get("stun", 0) + 1
                ss = o.slots.get("stun", [])
                if ss:
                    self.run_event(ss, e, e.x, self.host_ctx(ctx, o))
        elif s in ("cold", "charge"):
            cur["stacks"] += int(p.get("per_hit", 1)) if s == "cold" else 1
            cur["left"] = self.effects.duration(self.status_duration(o, ctx, s, 4.0) if s == "cold" else 4.0)
            if s == "cold":
                self.cold_threshold(e, o, p, ctx, cur)
            else:
                self.charge_threshold(e, o, p, ctx, cur)

        if echoed and key in e.st:
            self._echo_grant(e.st[key], app_dur, s == "burn" and float(p.get("trail_dps", 0)) > 0)

        self.effects.applied(e, o, ctx, artifact_before)

    def cold_threshold(self, e, o, p, ctx, cur):
        reduction = int(INTER["wet_freezes_faster"]["effect"]["threshold_minus"]) if e.has("wet") else 0
        threshold = max(1, int(p.get("threshold", 3)) - reduction)
        if float(p.get("freeze", 0.0)) <= 0 or self.effects.effective(e, int(cur["stacks"])) < threshold:
            return
        cur["stacks"] = 0
        if not self.freeze(e, o, float(p["freeze"]), ctx, nova=False):
            return
        radius = float(p.get("nova_r", 0.0))
        if radius > 0:
            for neighbor in self.alive():
                if neighbor is not e and abs(neighbor.x - e.x) <= radius:
                    admitted = self.freeze(neighbor, o, float(p["freeze"]) * 0.5, ctx, nova=True)
                    if admitted and o.slots.get("nova"):
                        self.run_event(o.slots["nova"], neighbor, neighbor.x, self.child_ctx(ctx, ctx.gen, 1.0))

    def charge_threshold(self, e, o, p, ctx, cur):
        if self.effects.effective(e, int(cur["stacks"])) < int(p.get("max", 3)):
            return
        cur["stacks"] = 0
        self.stats["threshold.charge"] = self.stats.get("threshold.charge", 0) + 1
        self.stats["discharges"] += 1
        self.deal(e, float(p.get("burst", 0.0)) * self.pressure_hit(o, ctx), str(p.get("element", "electric")), ctx)
        if e.alive:
            if p.get("stun", 0.0) > 0:
                e.stun_until = max(e.stun_until, self.t + self.stun_dur(e, float(p["stun"]), o, ctx))
            if o.slots.get("discharge"):
                self.run_event(o.slots["discharge"], e, e.x, self.host_ctx(ctx, o))

    def threshold_counter(self, e, o, ctx):
        key = (int(ctx.tower), str(o.uid), int(e.id))
        rec = self.threshold_counters.setdefault(key, {"count": 0})
        if contact_seen(rec, ctx, "last_uid"):
            return
        p = o.params
        rec["count"] += 1
        req = max(1, int(p.get("threshold", 3)))
        bm = getattr(self, "mods", None)
        if bm is not None and bm.any("threshold_reduce"):
            reduction = int(bm.flat("threshold_reduce", {"status": "counter", "rune": str(getattr(o, "rune", "")), "element": str(p.get("element", ""))}))
            if reduction > 0:
                req = min(req, max(req - reduction, 2))
        if str(p.get("counter_kind", "")) == "rupture" and bm is not None and bm.any("v3_rupture_threshold_mult"):
            import math
            req = max(2, math.floor(req * bm.value("v3_rupture_threshold_mult", 1.0, {"rune": str(getattr(o, "rune", "blood"))}) + 1e-6))
        if rec["count"] < req:
            return
        rec["count"] = 0
        self.stats["rupture"] = self.stats.get("rupture", 0) + 1
        self.stats["threshold.counter"] = self.stats.get("threshold.counter", 0) + 1
        is_bleed = p.get("counter_kind") == "rupture"
        damage_op = replace(o, params=dict(p, status="bleed")) if is_bleed else o
        amount = float(p.get("burst", 0.0)) * self.pressure_hit(o, ctx) * self.mods_damage(damage_op, ctx, is_bleed)
        self.deal(e, amount, str(p.get("element", "arcane")), ctx)
        if e.alive and o.slots.get("rupture"):
            self.run_event(o.slots["rupture"], e, e.x, self.host_ctx(ctx, o))

    def consume_prime(self, e, element, tower):
        active = [(key, v) for key, v in e.st.items()
                  if isinstance(key, str) and key.startswith("prime|") and v["left"] > 0
                  and v["tower"] == tower and v.get("t", -1e18) < self.t]   # user 2026-11-24: owner only; never in the applying instant
        if not active:
            return 1.0
        key, prime = max(active, key=lambda item: (item[1]["prime_bonus"], item[0]))
        if prime["consume_on_hit"]:
            del e.st[key]
        self.stats["prime.consume"] = self.stats.get("prime.consume", 0) + 1
        return 1.0 + prime["prime_bonus"]

    def harvest_next_damage(self, e, ctx):
        uid = ctx.valid_hit_uid
        receipts = getattr(e, "harvest_receipts", None)
        if receipts is not None and uid in receipts:
            return
        candidates = []
        for key, record in e.st.items():
            if not isinstance(key, str) or not key.startswith("harvest|") or record["left"] <= 0:
                continue
            if uid and record.get("applied_hit_uid") == uid:
                continue
            p = record["op"].params
            mana = float(p.get("mana", 0.0)) * float(p.get("pressure", {}).get("econ", 1.0))
            candidates.append((-mana, key))
        if not candidates:
            return
        neg_mana, key = min(candidates)
        record = e.st.pop(key)
        if uid:
            if receipts is None:
                receipts = e.harvest_receipts = set()
            receipts.add(uid)
        self.stats["harvest.mana"] = self.stats.get("harvest.mana", 0.0) - neg_mana
        self.stats["mana"] -= neg_mana
        children = record["op"].slots.get("harvest", [])
        if children and e.alive:
            self.run_event(children, e, e.x, self.ctx_new(record["tower"]))

    @staticmethod
    def cadence_bonus(ramp):
        steps = int((ramp["age"] + 1e-9) / ramp["step_s"])
        return min(ramp["cap"], ramp["ramp"] * steps)

    def dot_cadence(self, record):
        p = record["op"].params
        return 1.0 + self.cadence_bonus({
            "age": record.get("cadence_age", 0.0), "ramp": float(p.get("cadence_ramp", 0.0)),
            "step_s": max(0.01, float(p.get("cadence_step_s", 2.0))), "cap": float(p.get("cadence_cap", 0.6)),
        })

    def apply_cadence(self, o, ctx, pos, target):
        p = o.params
        key = (ctx.tower, o.uid)
        current = self.cadence_ramps.get(key, {})
        self.cadence_ramps[key] = {
            "age": current.get("age", 0.0), "ramp": float(p.get("ramp", 0.0)),
            "step_s": max(0.01, float(p.get("step_s", 2.0))), "cap": float(p.get("cap", 0.6)),
            "left": float(p.get("dur", 3.0)), "ops": o.slots.get("ramp", []),
            "ctx": self.with_lineage(ctx, o.uid), "pos": pos, "target": target,
        }
        self.stats["cadence.ramp"] = self.stats.get("cadence.ramp", 0) + 1

    def apply_ally_payload(self, o, pos, ctx, target=None):
        if o.family == "Guard":
            self._guard(o, pos, ctx)
        elif o.family == "Intercept":
            self.add_intercept(o, pos, ctx)
        elif o.family == "CadenceRamp":
            self.apply_cadence(o, ctx, pos, target)

    def owner_units(self, tower):
        units = [m for m in self.minis if m["tower"] == tower]
        for world_tower in self.towers:
            if world_tower.id == tower and world_tower.entity is not None:
                units.append(world_tower.entity)
                if world_tower.kind == "hive":
                    units.extend(world_tower.beetles)
        live = [unit for unit in units if unit.get("alive", True) and unit.get("left", 1.0) > 0.0]
        return live + [child for unit in live for child in unit.get("children", []) if child.get("alive", True)]

    def ally_anchor(self, tower, pos, radius):
        units = [m for m in self.owner_units(tower) if abs(m["x"] - pos) <= radius]
        if units:
            return min(units, key=lambda m: abs(m["x"] - pos))
        x = next((tw.x for tw in self.towers if tw.id == tower), pos)
        return {"x": x, "fallback": True}

    def anchor_live(self, tower, anchor):
        return anchor.get("fallback", False) or any(unit is anchor for unit in self.owner_units(tower))

    def refresh_ward(self, ward, pct, dur):
        until = float(ward.get("until", -1.0))
        old_pct = float(ward.get("pct", 0.0)) if self.t < until else 0.0
        return {"pct": max(old_pct, pct), "until": max(until, self.t + dur)}

    def add_intercept(self, o, pos, ctx):
        p = o.params
        anchor = self.ally_anchor(ctx.tower, pos, float(p.get("range", 3.0)))
        key = (ctx.tower, o.uid)
        ward = next((w for w in self.intercept_wards if w["key"] == key), None)
        if ward is None:
            ward = {"key": key, "members": set(), "anchor": anchor}
            self.intercept_wards.append(ward)
        else:
            previous = ward["anchor"]
            same_fallback = previous.get("fallback") and anchor.get("fallback") and previous["x"] == anchor["x"]
            if previous is not anchor and not same_fallback:
                ward["members"].clear()
        ward.update(anchor=anchor, left=float(p.get("dur", 2.5)), r=float(p.get("r", 0.8)),
                    hold_dur=float(p.get("hold_dur", 0.4)), ops=o.slots.get("intercept", []),
                    ctx=self.with_lineage(ctx, o.uid))
        self.stats["intercept.ward"] = self.stats.get("intercept.ward", 0) + 1

    def intercept_entry(self, e):
        for ward in self.intercept_wards[:]:
            if not e.alive or e.leaked:
                break
            if not self.anchor_live(ward["key"][0], ward["anchor"]):
                ward["members"].clear()
                continue
            if abs(e.x - ward["anchor"]["x"]) > ward["r"]:
                ward["members"].discard(e.id)
            elif e.id not in ward["members"]:
                ward["members"].add(e.id)
                duration = self.stun_dur(e, ward["hold_dur"])
                if duration > 0:
                    e.stun_until = max(e.stun_until, self.t + duration)
                    self.stats["intercept.hold"] = self.stats.get("intercept.hold", 0) + 1
                    if ward["ops"]:
                        ctx = ward["ctx"]
                        self.run_event(ward["ops"], e, e.x, self.child_ctx(ctx, ctx.gen + 1, ctx.power))

    def add_aura(self, o, pos, ctx):
        p = o.params
        ally = bool(p.get("ally_only", False))
        radius = float(p.get("r", 1.0))
        anchor = self.ally_anchor(ctx.tower, pos, radius) if ally else None
        center = anchor["x"] if anchor is not None else pos
        record = {"pos": center, "r": radius, "left": float(p.get("dur", 3.0)), "tower": ctx.tower,
                  "mult": float(p.get("mult", 1.0)), "uid": str(o.uid), "ally_only": ally, "anchor": anchor}
        if p.get("dedupe_by_uid", False):
            for aura in self.auras:
                if (aura["tower"], aura["uid"]) == (ctx.tower, str(o.uid)):
                    aura.update(record)
                    self.stats["aura.refresh"] = self.stats.get("aura.refresh", 0) + 1
                    return
        self.auras.append(record)
        self.stats["aura.start"] = self.stats.get("aura.start", 0) + 1

    def relay_event(self, o, carry, target, pos, ctx, natives, subs):
        if target is None or not target.alive or target.leaked:
            return
        p = o.params
        radius = float(p.get("range", 3.0))
        unit = self.unit_near(ctx.tower, pos, radius)
        child = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power))
        if unit is not None:
            self.stats["relay.unit"] = self.stats.get("relay.unit", 0) + 1
            pos = unit.get("unit", unit)["x"]
            self.relay_attack(unit, target, ctx)
        elif "network_ttl" in p:
            network = self.relay_targets.setdefault(ctx.tower, {})
            network[target.id] = (target, self.t + float(p["network_ttl"]))
            peers = [enemy for enemy in self.alive() if enemy is not target and abs(enemy.x - pos) <= radius
                     and (network.get(enemy.id, (None, -1.0))[1] > self.t
                          or any(mark.get("tower") == ctx.tower and mark["left"] > 0.0 for mark in enemy.get("focus")))]
            receiver = focus_prioritize(peers, pos)[0] if peers else target
            child.power *= float(p.get("frac", 0.75)) * float(p.get("scale", 1.0))
            self.stats["relay.network"] = self.stats.get("relay.network", 0) + 1
            self.run_event([*carry, *natives, *subs], receiver, receiver.x if peers else pos,
                           self.contact_ctx(child, receiver.id, "relay"), carrier="relay")
            return
        else:
            self.stats["relay.helper"] = self.stats.get("relay.helper", 0) + 1
            self._deliver_natives(natives, target, ctx)
        if subs and target.alive:
            self.run_event(subs, target, pos, child)

    @staticmethod
    def _tick_lifetime(record, dt):
        record["left"] -= dt
        return record["left"] > 1e-9

    def step_support_effects(self, dt):
        for tower, ward in list(self.tower_wards.items()):
            if ward["until"] <= self.t:
                del self.tower_wards[tower]
        for tower, graph in list(self.link_graph.items()):
            graph.prune(self.t)
            if not graph.entries:
                del self.link_graph[tower]
        for tower, targets in list(self.relay_targets.items()):
            self.relay_targets[tower] = {eid: entry for eid, entry in targets.items() if entry[1] > self.t}
            if not self.relay_targets[tower]:
                del self.relay_targets[tower]
        for key, ramp in list(self.cadence_ramps.items()):
            if not self._tick_lifetime(ramp, dt):
                del self.cadence_ramps[key]
                continue
            previous = self.cadence_bonus(ramp)
            ramp["age"] += dt
            gained = self.cadence_bonus(ramp) > previous
            if gained and ramp["ops"]:
                ctx, target = ramp["ctx"], ramp["target"]
                if target is not None and (not target.alive or target.leaked):
                    target = None
                self.run_event(ramp["ops"], target, target.x if target is not None else ramp["pos"],
                               self.child_ctx(ctx, ctx.gen + 1, ctx.power))
        self.intercept_wards[:] = [ward for ward in self.intercept_wards if self._tick_lifetime(ward, dt)]
        if self.intercept_wards:
            for enemy in self.alive():
                self.intercept_entry(enemy)

    def forget_target(self, e):
        if hasattr(e, "counter_contacts"):
            e.counter_contacts.clear()
            for record in e.st.values():
                record.pop("hit_uids", None)
        for key in list(self.threshold_counters):
            if key[2] == e.id:
                del self.threshold_counters[key]
        for key in self._target_every_keys.pop(e.id, ()):
            self.counters.pop(key, None)
            self._every_contacts.pop(key, None)
        for graph in self.link_graph.values():
            graph.entries.pop(e.id, None)
        for relay in self.relay_targets.values():
            relay.pop(e.id, None)
        for ward in self.intercept_wards:
            ward["members"].discard(e.id)


class TargetLinkGraph:
    """Tower-local conductive memberships, with edges evaluated at delivery time."""

    def __init__(self):
        self.entries = {}

    def mark(self, target, uid, expires, radius):
        self.entries.setdefault(target.id, (target, {}))[1][uid] = (expires, radius)

    def prune(self, now):
        for eid, (enemy, sources) in list(self.entries.items()):
            active = {source: entry for source, entry in sources.items() if entry[0] > now}
            if not enemy.alive or enemy.leaked or not active:
                del self.entries[eid]
            else:
                self.entries[eid] = (enemy, active)

    @staticmethod
    def radius(sources, now):
        return max((radius for end, radius in sources.values() if end > now), default=0.0)

    def peers(self, target, now, excluded):
        origin = self.entries.get(target.id)
        radius = self.radius(origin[1], now) if origin else 0.0
        if radius <= 0:
            return []
        return [enemy for eid, (enemy, sources) in self.entries.items()
                if eid not in excluded and enemy.alive and not enemy.leaked
                and 0 < self.radius(sources, now)
                and abs(enemy.x - target.x) <= min(radius, self.radius(sources, now))]


def contact_seen(record, ctx, last_key="last_hit_uid"):
    uid = ctx.valid_hit_uid
    if not uid:
        return False
    seen = record.setdefault("hit_uids", set())
    if uid == record.get(last_key) or uid in seen:
        return True
    seen.add(uid)
    record[last_key] = uid
    return False
