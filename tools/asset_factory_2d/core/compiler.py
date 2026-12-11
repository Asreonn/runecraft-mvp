"""Compile authored specs into the concrete renderer input."""
from copy import deepcopy
from functools import reduce
from itertools import accumulate, product
import math
import operator
import re

from .errors import FactoryError, pointer
from .orbit import graft_layout, polar
from .registry import DATA, PARAM
from .schema import TYPES
from .tokens import KINDS, REFERENCE, normalize, number

LAYER_TYPES = frozenset({
    "rect", "polygon", "regular_polygon", "circle", "ellipse", "arc", "line",
    "polyline", "path", "compound_path", "annulus", "arc_channel", "text", "image", "group", "repeat",
})
META = {"id", "kind", "version", "extends", "requires", "params", "variants", "states", "exceptions"}
EXPRESSION_KEYS = {"$calc", "$concat", "$at", "$eq", "$if", "$polar", "$angle_gap",
                   "$range", "$count", "$graft_layout", "$prefix_sums", "$text_width",
                   "$lt", "$number_runs", "$position_runs"}
ARITHMETIC = {"+": operator.add, "-": operator.sub, "*": operator.mul, "/": operator.truediv,
              "%": operator.mod}
NUMBER_RUN = re.compile(r"(\+?−?-?\d[\d ,.%×]*)")


def evaluate_expression(key, values):
    if not isinstance(values, list) or not values:
        raise ValueError(f"{key} requires a nonempty array")
    if key == "$concat":
        def string(value):
            if isinstance(value, str):
                return value
            if TYPES["number"](value):
                return format(number(value), ".15g")
            raise ValueError("$concat accepts strings and numbers")

        return "".join(map(string, values))
    if key == "$at":
        container, index, *default = values
        if len(default) > 1 or not isinstance(container, (dict, list)):
            raise ValueError("$at requires a container, index and optional fallback")
        if isinstance(container, dict):
            if TYPES["integer"](index):
                index = str(int(index))
            elif not isinstance(index, str):
                raise ValueError("Object keys must be strings or integer indices")
        elif not TYPES["integer"](index) or index < 0:
            raise ValueError("Array indices must be nonnegative integers")
        else:
            index = int(index)
        try:
            return container[index]
        except (KeyError, IndexError):
            if default:
                return default[0]
            raise ValueError(f"No entry at {index!r}") from None
    if key == "$eq":
        left, right = values
        return left == right
    if key == "$lt":
        left, right = map(number, values)
        return left < right
    if key == "$polar":
        angle, radius = map(number, values)
        return polar(angle, radius)
    if key == "$angle_gap":
        angle, targets = values
        angle = number(angle)
        if not isinstance(targets, list):
            raise ValueError("$angle_gap requires an angle and an array of target angles")
        return min((abs((angle - number(target) + 180) % 360 - 180) for target in targets), default=180)
    if key == "$range":
        size, = values
        if not TYPES["integer"](size) or not 0 <= size <= 1024:
            raise ValueError("$range count must be an integer in [0, 1024]")
        return list(range(int(size)))
    if key == "$count":
        items, *matches = values
        if not isinstance(items, list) or len(matches) > 1:
            raise ValueError("$count requires an array and at most one value to match")
        return items.count(matches[0]) if matches else len(items)
    if key == "$prefix_sums":
        items, = values
        if not isinstance(items, list):
            raise ValueError("$prefix_sums requires an array of numbers")
        return list(accumulate(map(number, items), initial=0))
    if key == "$graft_layout":
        tree, config = values
        return graft_layout(tree, config)
    operation, *args = values
    args = [number(value) for value in args]
    if operation in ("floor", "ceil") and len(args) == 1:
        return (math.floor if operation == "floor" else math.ceil)(args[0])
    if operation in ("min", "max") and args:
        return (min if operation == "min" else max)(args)
    if operation == "smoothstep" and len(args) == 1:
        t = min(1, max(0, args[0]))
        return t * t * (3 - 2 * t)
    if isinstance(operation, str) and operation in ARITHMETIC and len(args) >= 2:
        return number(reduce(ARITHMETIC[operation], args))
    raise ValueError(f"Invalid operator or arity for {operation!r}")


def merge(base, override, path=""):
    """Merge objects; replace arrays unless a layers list contains edits."""
    if isinstance(override, dict) and (
        override.keys() & EXPRESSION_KEYS or isinstance(base, dict) and base.keys() & EXPRESSION_KEYS
    ):
        return deepcopy(override)
    if isinstance(base, dict) and isinstance(override, dict):
        result = deepcopy(base)
        for key, value in override.items():
            result[key] = merge(result.get(key), value, pointer(path, key))
        return result
    if path.rsplit("/", 1)[-1] == "layers" and isinstance(override, list) and any(
        "$insert" in layer or "$replace" in layer for layer in override
    ):
        result = deepcopy(base) if isinstance(base, list) else []
        for index, layer in enumerate(override):
            edits = layer.keys() & {"$insert", "$replace"}
            if not edits:
                result.append(deepcopy(layer))
                continue
            if len(edits) != 1:
                raise FactoryError("E_LAYER_EDIT", "Choose one layer edit", pointer(path, index))
            edit = edits.pop()
            target = int(layer[edit])
            limit = len(result) if edit == "$insert" else len(result) - 1
            if not 0 <= target <= limit:
                raise FactoryError("E_LAYER_EDIT", f"{edit} index {target} is out of range", pointer(path, index))
            # A replacement replaces the entire layer, including nested content.
            result[target:target + (edit == "$replace")] = [
                deepcopy({key: value for key, value in layer.items() if key != edit})
            ]
        return result
    if isinstance(override, dict) and path.rsplit("/", 1)[-1] not in ("variants", "states"):
        # Walk nested objects even when a base object is absent.
        return {key: merge(None, value, pointer(path, key)) for key, value in override.items()}
    return deepcopy(override)


class Compiler:
    def __init__(self, registry, fonts=None):
        self.registry = registry
        self.inherited = {}
        self.fonts = fonts

    def text_width(self, text, typography):
        if self.fonts is None:
            from ..renderer.svg import FontBook
            self.fonts = FontBook()
        return self.fonts.measure(text, typography)

    def position_runs(self, runs, typography, center=False):
        """Place separately painted runs using each run's font metrics."""
        if not isinstance(runs, list) or type(center) is not bool:
            raise ValueError("Positioned runs require a run list and a boolean alignment")
        if any(not isinstance(run, dict) or not isinstance(run.get("text"), str) for run in runs):
            raise ValueError("Each positioned run requires a text string")
        typography = normalize("typography", typography)
        widths = [self.text_width(run["text"], typography | {
            "fontWeight": run.get("weight", typography["fontWeight"]),
        }) for run in runs]
        start = -sum(widths) / 2 if center else 0
        return [run | {"offset": offset} for run, offset in zip(runs, accumulate(widths, initial=start))]

    def number_runs(self, text, typography, width, max_lines, emphasis):
        """Wrap prose at word boundaries and resolve the numeric runs on each line."""
        if not isinstance(text, str) or len(text) > 4096:
            raise ValueError("Number runs require a text string of at most 4096 characters")
        width = number(width)
        if width <= 0 or not TYPES["integer"](max_lines) or not 1 <= max_lines <= 64:
            raise ValueError("Number runs require positive width and 1–64 lines")
        lines = []
        row = ""
        for word in text.split():
            trial = f"{row} {word}" if row else word
            if row and self.text_width(trial, typography) > width:
                lines.append(row)
                if len(lines) == max_lines:
                    break
                row = word
            else:
                row = trial
        else:
            if row:
                lines.append(row)
        positioned = []
        for row, line in enumerate(lines):
            runs = [({"text": part, **emphasis} if index % 2 else {"text": part})
                    for index, part in enumerate(NUMBER_RUN.split(line)) if part]
            positioned.extend(run | {"row": row} for run in self.position_runs(runs, typography, center=True))
        return positioned

    def envelope(self, id):
        if id not in self.inherited:
            source = self.registry.require(id)
            raw = source.spec
            base = self.envelope(raw["extends"]) if "extends" in raw else {}
            try:
                controls = {"variants", "states"}
                inherited = merge(
                    {key: value for key, value in base.items() if key not in controls},
                    {key: value for key, value in raw.items() if key not in controls | {"extends"}},
                )
                # Keep patches authored against the selected base layers until
                # application. Multiple ancestors' overrides run in order.
                for name in controls:
                    inherited[name] = deepcopy(base.get(name, {}))
                for axis, values in raw.get("variants", {}).items():
                    target = inherited["variants"].setdefault(axis, {})
                    for choice, patch in values.items():
                        target.setdefault(choice, []).append(patch)
                for state, patch in raw.get("states", {}).items():
                    inherited["states"].setdefault(state, []).append(patch)
            except FactoryError as exc:
                raise self._context(exc, source) from exc
            self.inherited[id] = inherited
        return self.inherited[id]

    def selections(self, id, variants=None, *, all_variants=False, state=None, all_states=False):
        envelope = self.envelope(id)
        axes = envelope.get("variants", {})
        variants = {} if variants is None else variants
        if not isinstance(variants, dict):
            raise FactoryError("E_VARIANT", "Expected a variant object", "/variants", id=id)
        for axis, choice in variants.items():
            if axis not in axes or not isinstance(choice, str) or choice not in axes[axis]:
                raise FactoryError("E_VARIANT", f"Unknown variant {axis}={choice}", pointer("/variants", axis), id=id)
        names = sorted(axes)
        choices = []
        for axis in names:
            values = sorted(axes[axis])
            if not values:
                raise FactoryError("E_VARIANT", "Variant axis is empty", pointer("/variants", axis), id=id)
            choices.append([variants[axis]] if axis in variants else values if all_variants else values[:1])
        states = envelope.get("states", {})
        if state is not None and (not isinstance(state, str) or state not in states):
            raise FactoryError("E_STATE", f"Unknown state {state!r}", "/states", id=id)
        default = "default" if "default" in states else None
        state_choices = ([default, *(s for s in sorted(states) if s != default)] if all_states
                         else [state if state is not None else default])
        for combination in product(*choices):
            for selected in state_choices:
                yield dict(zip(names, combination)), selected

    def compile(self, id, *, variants=None, state=None, params=None, data=None):
        source = self.registry.require(id)
        try:
            return self._compile(id, variants, state, params, {} if data is None else data)
        except FactoryError as exc:
            raise self._context(exc, source) from exc

    @staticmethod
    def _context(exc, source):
        error = exc.errors[0]
        return FactoryError(error.code, error.message, error.path, id=error.id or source.spec["id"],
                            file=error.file or source.file, hint=error.hint)

    def _compile(self, id, variants, state, params, data):
        variants, state = next(self.selections(id, variants, state=state))
        envelope = self.envelope(id)
        merged = {key: value for key, value in envelope.items() if key not in ("variants", "states")}
        for axis, choice in variants.items():
            for override in envelope["variants"][axis][choice]:
                merged = merge(merged, override)
        if state is not None:
            for override in envelope["states"][state]:
                merged = merge(merged, override)
        definitions = merged.get("params", {})
        params = {} if params is None else params
        if not isinstance(params, dict):
            raise FactoryError("E_PARAM", "Expected a parameter object", "/params")
        unknown = params.keys() - definitions.keys()
        if unknown:
            name = min(unknown)
            raise FactoryError("E_PARAM", f"Undeclared parameter {name}", pointer("/params", name))
        resolved_params = {}
        exceptions = merged.get("exceptions", [])

        def parameter(name, at, active):
            if name not in definitions:
                raise FactoryError("E_PARAM", f"Undeclared parameter {name}", at)
            if name in active:
                raise FactoryError("E_PARAM_CYCLE", " -> ".join([*active, name]), at)
            if name in resolved_params:
                return deepcopy(resolved_params[name])
            definition = definitions[name]
            path = pointer("/params", name)
            if name not in params and "default" not in definition:
                raise FactoryError("E_PARAM", f"Parameter {name} requires a value", path)
            value = (params[name] if name in params else
                     substitute(definition["default"], pointer(path, "default"), [*active, name]))
            kind = definition["type"]
            try:
                if kind in TYPES:
                    if not TYPES[kind](value):
                        raise ValueError(f"Expected {kind}")
                elif kind in KINDS:
                    value = normalize(kind, value)
                else:
                    raise ValueError(f"Unknown parameter type {kind}")
            except (TypeError, ValueError, KeyError, OverflowError) as exc:
                raise FactoryError("E_PARAM_TYPE", str(exc), path) from exc
            resolved_params[name] = value
            return deepcopy(value)

        def substitute(value, path, active, scope=None):
            if isinstance(value, str):
                if scope is not None and value in scope:
                    return deepcopy(scope[value])
                for expression, handler in (
                    (REFERENCE, lambda name: deepcopy(self.registry.tokens.get(name, exceptions=exceptions, path=path))),
                    (PARAM, lambda name: parameter(name, path, active)),
                    (DATA, lambda name: self._data(data, name, path)),
                ):
                    match = expression.fullmatch(value)
                    if match:
                        return handler(match[1])
                return value
            if isinstance(value, dict):
                if value.get("type") == "each":
                    items = substitute(value.get("items"), pointer(path, "items"), active, scope)
                    template = value.get("template")
                    if not isinstance(items, list) or len(items) > 1024 or not isinstance(template, dict):
                        raise FactoryError("E_LAYER", "each requires up to 1024 items and a layer template", path)
                    group = {k: substitute(v, pointer(path, k), active, scope)
                             for k, v in value.items() if k not in ("type", "items", "template")}
                    group.update(type="group", layers=[
                        substitute(template, pointer(pointer(path, "items"), i), active,
                                   {"$item": item, "$index": i})
                        for i, item in enumerate(items)
                    ])
                    return group
                expressions = value.keys() & EXPRESSION_KEYS
                if expressions:
                    if len(value) != 1:
                        raise FactoryError("E_EXPR", "An expression requires exactly one operator key", path)
                    key = next(iter(expressions))
                    expression_path = pointer(path, key)
                    if key == "$if":
                        args = value[key]
                        if not isinstance(args, list) or len(args) != 3:
                            raise FactoryError("E_EXPR", "$if requires condition, true and false branches", path)
                        condition = substitute(args[0], pointer(expression_path, 0), active, scope)
                        if type(condition) is not bool:
                            raise FactoryError("E_EXPR", "$if condition must be boolean", path)
                        branch = 1 if condition else 2
                        return substitute(args[branch], pointer(expression_path, branch), active, scope)
                    args = substitute(value[key], expression_path, active, scope)
                    try:
                        if key == "$text_width":
                            if not isinstance(args, list) or len(args) != 2:
                                raise ValueError("$text_width requires text and a typography token")
                            return self.text_width(*args)
                        if key == "$number_runs":
                            if not isinstance(args, list) or len(args) != 5 or not isinstance(args[-1], dict):
                                raise ValueError("$number_runs requires text, typography, width, line limit and emphasis")
                            return self.number_runs(*args)
                        if key == "$position_runs":
                            if not isinstance(args, list) or len(args) not in (2, 3) or not isinstance(args[1], dict):
                                raise ValueError("$position_runs requires runs, typography and optional centering")
                            return self.position_runs(*args)
                        return evaluate_expression(key, args)
                    except (ValueError, TypeError, ArithmeticError) as exc:
                        raise FactoryError("E_EXPR", str(exc), path) from exc
                return {key: substitute(item, pointer(path, key), active, scope) for key, item in value.items()}
            if isinstance(value, list):
                return [substitute(item, pointer(path, i), active, scope) for i, item in enumerate(value)]
            return value

        for name in sorted(definitions):
            parameter(name, pointer("/params", name), [])
        resolved = {key: substitute(value, pointer("", key), []) for key, value in merged.items()
                    if key not in META}
        self._size(resolved.get("size"))
        resolved["layers"] = self._layers(resolved.get("layers", []), "/layers", data)
        self.registry.design_rules.check(id, state, resolved["size"], resolved["layers"], exceptions)
        return {**{key: merged[key] for key in ("id", "kind", "version")}, **resolved}

    @staticmethod
    def _data(data, name, path):
        value = data
        for key in name.split("."):
            if not isinstance(value, dict) or key not in value:
                raise FactoryError("E_DATA", f"Missing screen binding {name}", path)
            value = value[key]
        return deepcopy(value)

    @staticmethod
    def _size(size):
        if not isinstance(size, dict):
            raise FactoryError("E_SIZE", "Resolved spec needs a size", "/size")
        for key in ("w", "h", "min", "max"):
            if key not in size and key in ("min", "max"):
                continue
            values = size.get(key)
            if key in ("min", "max"):
                if not isinstance(values, list) or len(values) != 2:
                    raise FactoryError("E_SIZE", "Expected two bounds", pointer("/size", key))
            else:
                values = [values]
            try:
                if not all(number(value) > 0 for value in values):
                    raise ValueError("Size values must be positive")
            except ValueError as exc:
                raise FactoryError("E_SIZE", str(exc), pointer("/size", key)) from exc
        for i, key in enumerate(("w", "h")):
            if not size.get("min", [0, 0])[i] <= size[key] <= size.get("max", [float("inf")] * 2)[i]:
                raise FactoryError("E_SIZE", "Authored size is outside its bounds", pointer("/size", key))

    def _layers(self, layers, path, data):
        if not isinstance(layers, list):
            raise FactoryError("E_LAYER", "Expected an array of layers", path)
        return [self._layer(layer, pointer(path, i), data) for i, layer in enumerate(layers)]

    def _layer(self, layer, at, data):
        if not isinstance(layer, dict) or layer.keys() & {"$insert", "$replace"}:
            raise FactoryError("E_LAYER", "Expected a resolved layer object", at)
        if "visible" in layer:
            if type(layer["visible"]) is not bool:
                raise FactoryError("E_LAYER", "visible must be boolean", pointer(at, "visible"))
            if not layer["visible"]:
                return {"type": "group", "layers": []}
        referenced = None
        if "ref" in layer:
            if "type" in layer or "layers" in layer:
                raise FactoryError("E_LAYER", "A ref supplies the layer type and layers", at)
            options = {"ref", "params", "variant", "state"}
            referenced = self.compile(layer["ref"], variants=layer.get("variant"), state=layer.get("state"),
                                      params=layer.get("params"), data=data)
            layer = {**{key: value for key, value in layer.items() if key not in options},
                     "type": "group", "layers": referenced["layers"], "source_ref": layer["ref"]}
        kind = layer.get("type")
        if not isinstance(kind, str) or kind not in LAYER_TYPES:
            raise FactoryError("E_LAYER", f"Unknown layer type {kind!r}", pointer(at, "type"))
        layer = dict(layer)
        if kind == "text":
            text = layer.get("text")
            if "runs" in layer:
                runs = layer["runs"]
                if not isinstance(runs, list) or not runs or any(
                    not isinstance(run, dict) or not isinstance(run.get("text"), str) or "\n" in run["text"]
                    for run in runs
                ):
                    raise FactoryError("E_TEXT", "Expected nonempty inline runs on one baseline", pointer(at, "runs"))
                text = "".join(run["text"] for run in runs)
                layer["text"] = text
            if not isinstance(text, str) or len(text) > 4096:
                raise FactoryError("E_TEXT", "Expected a text string of at most 4096 characters", pointer(at, "text"))
        if "layers" in layer and referenced is None:
            layer["layers"] = self._layers(layer["layers"], pointer(at, "layers"), data)
        if "layer" in layer:
            layer["layer"] = self._layer(layer["layer"], pointer(at, "layer"), data)
        for key in ("clip", "mask"):
            if key in layer:
                layer[key] = self._layer(layer[key], pointer(at, key), data)
        return layer
