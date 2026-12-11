import shutil
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from ..core.compiler import Compiler
from ..core.errors import ARTIFACTS, FACTORY, FactoryError, read_json, write_json
from ..core.registry import Registry, compatible, version
from ..core.schema import Validator
from ..core.service import Service
from .schema_suite import discover, evaluate


class Fixture(unittest.TestCase):
    def setUp(self):
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        tmp = TemporaryDirectory(prefix="test-", dir=ARTIFACTS)
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        self.factory = self.folder / "factory"
        self.tokens = self.factory / "tokens"
        shutil.copytree(FACTORY / "tests/fixtures/tokens", self.tokens)

    def put(self, id, *, data=None, **changes):
        kind, *names = id.split(".")
        from ..core.registry import DIRECTORIES
        file = self.factory / DIRECTORIES[kind] / Path(*names).with_suffix(".json")
        spec = {"id": id, "kind": kind, "version": "1.0.0", "size": {"w": 32, "h": 24},
                "layers": [{"type": "rect", "w": 32, "h": 24, "fill": "#707780"}]}
        write_json(file, {**spec, **changes} if data is None else data)
        return file

    def registry(self):
        return Registry(self.factory, token_directory=self.tokens)

    def service(self):
        return Service(directory=self.factory, token_directory=self.tokens, artifacts=self.folder / "generated")

    def error(self, code, action):
        with self.assertRaises(FactoryError) as caught:
            action()
        entry = caught.exception.errors[0]
        self.assertEqual(entry.code, code, entry)
        return entry


class SchemaTests(unittest.TestCase):
    def test_invalid_schema(self):
        for schema in ({"items": []}, {"minimum": True}, {"type": "int"},
                       {"$ref": "#/$defs/absent"}, {"pattern": "["}):
            with self.subTest(schema=schema), self.assertRaises(FactoryError):
                Validator(schema)

    def test_pointer_and_keyword_types(self):
        validator = Validator({
            "type": "object",
            "$defs": {"even/odd~": {"enum": [1, None]}},
            "properties": {"a/b~c": {"$ref": "#/$defs/even~1odd~0"}},
            "additionalProperties": False,
        })
        self.assertFalse(validator.validate({"a/b~c": 1.0}))
        self.assertEqual(validator.validate({"a/b~c": True})[0].path, "/a~1b~0c")
        self.assertEqual(validator.validate({"extra": None})[0].path, "/extra")
        self.assertFalse(Validator({"type": "string", "format": "email"}).validate("not-an-email"))

    def test_official_suite(self):
        directory = discover()
        if directory is None:
            self.skipTest("Local JSON-Schema-Test-Suite clone is absent")
        result = evaluate(directory)
        self.assertFalse(result["failures"])
        self.assertGreater(result["totals"]["passed"], 0)


class TokenTests(Fixture):
    def test_normalization_aliases_and_unused(self):
        tokens = self.registry().tokens
        self.assertEqual(tokens.typed()["raw.spacing.small"], {"type": "dimension", "value": 4.0})
        self.assertEqual(tokens.values["raw.motion.fast"], 120.0)
        self.assertEqual(tokens.values["surface.panel"], [213 / 255, 214 / 255, 219 / 255, 1])
        self.assertEqual(tokens.values["fx.shadow"]["offsetY"], 4)
        self.assertEqual(tokens.values["fx.wash"][1]["color"], tokens.values["surface.text"])
        self.assertNotIn("raw.color.paper", tokens.unused({"button.surface"}))
        self.assertIn("raw.color.unused", tokens.unused({"button.surface"}))

    def test_additional_types(self):
        write_json(self.tokens / "component.tokens.json", {
            "sample": {
                "bezier": {"$type": "cubicBezier", "$value": [0.2, -0.3, 0.8, 1.3]},
                "duration": {"$type": "duration", "$value": {"unit": "s", "value": 1.2}},
                "border": {"$type": "border", "$value": {"width": "2px", "color": "{surface.panel}",
                         "style": {"dashArray": ["4px", "2px"], "lineCap": "round"}}},
                "text": {"$type": "typography", "$value": {"fontFamily": "{type.body}", "fontSize": "12px",
                         "fontWeight": "bold", "letterSpacing": 0, "lineHeight": 1.25}},
            },
        })
        tokens = self.registry().tokens
        self.assertEqual(tokens.values["sample.duration"], 1200)
        self.assertEqual(tokens.values["sample.bezier"], [0.2, -0.3, 0.8, 1.3])
        self.assertEqual(tokens.values["sample.border"]["style"]["dashArray"], [4, 2])
        self.assertEqual(tokens.values["sample.text"]["fontWeight"], 700)

    def test_alias_cycle_full_chain(self):
        write_json(self.tokens / "component.tokens.json", {"$type": "number", "a": {"$value": "{b}"},
                                                          "b": {"$value": "{c}"}, "c": {"$value": "{b}"}})
        error = self.error("E_TOKEN_CYCLE", self.registry)
        self.assertEqual(error.message, "a -> b -> c -> b")
        self.assertEqual(error.path, "/b/$value")

    def test_unknown_type_and_missing_alias(self):
        target = self.tokens / "component.tokens.json"
        write_json(target, {"bad": {"$type": "custom", "$value": 3}})
        self.error("E_TOKEN_TYPE", self.registry)
        write_json(target, {"bad": {"$type": "number", "$value": "{absent}"}})
        self.error("E_TOKEN_MISSING", self.registry)

    def test_layer_rule_and_scoped_exception(self):
        id = "icon.test.sample"
        layers = [{"type": "rect", "w": 4, "h": 4, "fill": "@raw.color.paper"}]
        self.put(id, layers=layers)
        error = self.error("R_LAYER", lambda: Compiler(self.registry()).compile(id))
        self.assertEqual(error.path, "/layers/0/fill")
        self.put(id, layers=layers,
                 exceptions=[{"rule": "R_LAYER", "path": "layers/0/fill", "reason": "Test of raw palette"}])
        self.assertEqual(Compiler(self.registry()).compile(id)["layers"][0]["fill"][0], 213 / 255)

    def test_layer_rule_prevents_upstream_alias(self):
        path = self.tokens / "semantic.tokens.json"
        spec = read_json(path)
        spec["surface"]["panel"]["$value"] = "{button.label}"
        write_json(path, spec)
        self.error("R_LAYER", self.registry)

    def test_build_exports_json_and_unused(self):
        self.put("icon.test.use", layers=[{"type": "circle", "r": 2, "fill": "@button.surface"}])
        results = self.service().tokens("build")
        self.assertNotIn("raw.color.paper", results["unused"])
        typed, plain, receipt, runtime = map(Path, results["out"])
        self.assertEqual(read_json(typed)["button.surface"]["value"], read_json(plain)["button.surface"])
        self.assertEqual(len(read_json(receipt)["inputs"]), 3)
        self.assertEqual(runtime.parent, typed.parent / "godot")
        self.assertEqual(read_json(runtime)["surface.panel"], "#D5D6DBFF")


class RegistryTests(Fixture):
    def test_duplicate_before_path_mismatch(self):
        file = self.put("icon.test.sample")
        duplicate = file.with_name("z.json")
        shutil.copy(file, duplicate)
        self.error("E_DUP_ID", self.registry)
        file.unlink()
        self.error("E_ID_PATH", self.registry)

    def test_cycle_across_refs_and_extends(self):
        self.put("icon.test.a", extends="icon.test.b")
        self.put("icon.test.b", layers=[{"ref": "icon.test.a"}])
        error = self.error("E_CYCLE", self.registry)
        self.assertIn("icon.test.a -> icon.test.b -> icon.test.a", error.message)
        self.assertTrue(error.file.endswith("b.json"))

    def test_semver_ranges(self):
        self.assertTrue(compatible(version("1.3.0+build"), "^1.2.0"))
        self.assertFalse(compatible(version("2.0.0-rc.1"), "^1.2.0"))
        self.assertTrue(compatible(version("1.2.0-beta.2"), "^1.2.0-beta.1"))
        self.assertFalse(compatible(version("0.3.0"), "^0.2.1"))
        self.assertFalse(compatible(version("0.0.4"), "^0.0.3"))
        self.put("icon.test.a", version="1.2.0")
        self.put("icon.test.b", requires={"icon.test.a": "^2.0.0"})
        self.error("E_VERSION", self.registry)

    def test_orders_reverse_closure_through_nested_aliases(self):
        self.put("icon.test.a", layers=[{"type": "rect", "fill": "@button.surface"}])
        self.put("icon.test.b", extends="icon.test.a")
        self.put("icon.test.c")
        registry = self.registry()
        self.assertLess(registry.order.index("icon.test.a"), registry.order.index("icon.test.b"))
        affected = registry.graph.closure({"@raw.color.paper"})
        self.assertTrue({"@surface.panel", "@button.surface", "icon.test.a", "icon.test.b"} <= affected)
        self.assertNotIn("icon.test.c", affected)


class CompilerTests(Fixture):
    def test_edits_inherited_variants_params_and_state_precedence(self):
        a = "primitive.test.a"
        b = "component.test.b"
        rect = {"type": "rect", "w": 12, "h": 8, "fill": "$param.color"}
        self.put(a, layers=[rect], params={"color": {"type": "color", "default": "@surface.panel"}},
                 variants={"size": {"large": {"size": {"w": 64}}, "small": {}},
                           "rarity": {"gold": {"size": {"h": 28}}, "stone": {}}},
                 states={"hover": {"layers": [{"$insert": 1, "type": "circle", "r": 3}]}})
        self.put(b, extends=a, layers=[{"$insert": 0, "type": "circle", "r": 2}],
                 states={"hover": {"layers": [{"$replace": 1, "type": "ellipse", "rx": 3, "ry": 2}]}})
        compiler = Compiler(self.registry())
        combinations = list(compiler.selections(b, all_variants=True, all_states=True))
        self.assertEqual(len(combinations), 8)
        self.assertEqual(combinations[0], ({"rarity": "gold", "size": "large"}, None))
        self.assertEqual(combinations[-1], ({"rarity": "stone", "size": "small"}, "hover"))
        spec = compiler.compile(b, variants={"size": "large"}, state="hover")
        self.assertEqual(spec["size"], {"w": 64, "h": 28})
        self.assertEqual([layer["type"] for layer in spec["layers"]], ["circle", "ellipse", "rect"])
        self.assertEqual(spec["layers"][-1]["fill"], [213 / 255, 214 / 255, 219 / 255, 1])
        self.error("E_VARIANT", lambda: compiler.compile(b, variants={"size": "missing"}))
        self.error("E_PARAM_TYPE", lambda: compiler.compile(b, params={"color": 0}))

    def test_bad_layer_edit(self):
        self.put("icon.test.bad", layers=[{"$replace": 5, "type": "circle"}])
        self.error("E_LAYER_EDIT", lambda: Compiler(self.registry()).compile("icon.test.bad"))

    def test_missing_token_and_param_cycle(self):
        id = "icon.test.sample"
        self.put(id, layers=[{"type": "rect", "w": 3, "h": 3, "fill": "@undeclared"}])
        error = self.error("E_TOKEN_MISSING", lambda: Compiler(self.registry()).compile(id))
        self.assertEqual(error.path, "/layers/0/fill")
        self.put(id, params={"x": {"type": "number", "default": "$param.y"},
                             "y": {"type": "number", "default": "$param.x"}})
        self.error("E_PARAM_CYCLE", lambda: Compiler(self.registry()).compile(id))

    def test_screen_binding_and_reference(self):
        self.put("component.test.button", params={"label": {"type": "string", "default": "Button"}},
                 layers=[{"type": "text", "text": "$param.label"}])
        self.put("screen.test.board", layers=[{"ref": "component.test.button",
                 "params": {"label": "$data.player.name"}, "transform": {"translate": [2, 4]}}])
        compiler = Compiler(self.registry())
        spec = compiler.compile("screen.test.board", data={"player": {"name": "Ada"}})
        layer = spec["layers"][0]
        self.assertEqual(layer["type"], "group")
        self.assertEqual(layer["layers"][0]["text"], "Ada")
        self.assertEqual(layer["transform"]["translate"], [2, 4])

    def test_bad_sizes_unknown_layer_and_huge_text(self):
        id = "icon.test.bad"
        for invalid in (0, -1):
            self.put(id, size={"w": invalid, "h": 1})
            self.error("E_SCHEMA", self.registry)
        self.put(id, size={"w": "$param.x", "h": 1}, params={"x": {"type": "number", "default": 0}})
        self.error("E_SIZE", lambda: Compiler(self.registry()).compile(id))
        self.put(id, layers=[{"type": "no_such_shape"}])
        self.error("E_LAYER", lambda: Compiler(self.registry()).compile(id))
        self.put(id, layers=[{"type": "text", "text": "x" * 4097}])
        self.error("E_SCHEMA", self.registry)
        self.put(id, layers=[{"type": "text", "text": "$param.label"}],
                 params={"label": {"type": "string", "default": "ok"}})
        self.error("E_TEXT", lambda: Compiler(self.registry()).compile(id, params={"label": "x" * 4097}))

    def test_invalid_json_is_structured(self):
        file = self.put("icon.test.bad")
        file.write_text('{"kind":"icon","kind":"component"}')
        self.error("E_JSON", self.registry)
