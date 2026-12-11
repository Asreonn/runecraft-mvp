"""Spec discovery, IDs, compatibility and dependency discovery."""
import re
from dataclasses import dataclass
from pathlib import Path

from .design_rules import DesignRules
from .errors import FACTORY, FactoryError, pointer, read_json
from .graph import Graph
from .schema import Validator
from .tokens import REFERENCE, Tokens

DIRECTORIES = {
    "primitive": "primitives", "component": "components", "icon": "icons",
    "decoration": "decorations", "effect": "effects", "animation": "animations",
    "pattern": "patterns", "screen": "screens", "sheet": "previews",
}
PARAM = re.compile(r"\$param\.([a-z0-9_]+)")
DATA = re.compile(r"\$data\.([a-z0-9_]+(?:\.[a-z0-9_]+)*)")


def walk(value, path=""):
    yield path, value
    if isinstance(value, dict):
        for key in sorted(value):
            yield from walk(value[key], pointer(path, key))
    elif isinstance(value, list):
        for index, item in enumerate(value):
            yield from walk(item, pointer(path, index))


def version(value):
    match = re.fullmatch(
        r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)"
        r"(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?", value,
    )
    if match is None:
        raise ValueError(f"Invalid SemVer {value!r}")
    major, minor, patch, prerelease = match.groups()
    parts = []
    if prerelease:
        for part in prerelease.split("."):
            if part.isascii() and part.isdecimal():
                if len(part) > 1 and part[0] == "0":
                    raise ValueError(f"Leading zero in SemVer prerelease {value!r}")
                parts.append((0, int(part)))
            else:
                parts.append((1, part))
    return (int(major), int(minor), int(patch)), (not prerelease, tuple(parts))


def compatible(actual, requirement):
    floor = version(requirement.removeprefix("^"))
    if not requirement.startswith("^"):
        return actual == floor
    base, release = floor
    index = next((i for i, part in enumerate(base) if part), 2)
    ceiling = base[:index] + (base[index] + 1,) + (0,) * (2 - index)
    admits_prerelease = actual[1][0] or (not release[0] and actual[0] == base)
    return admits_prerelease and floor <= actual and actual[0] < ceiling


def load_schema(kind):
    if kind not in {*DIRECTORIES, "token-file", "design_rules"}:
        raise FactoryError("E_KIND", f"Unknown schema {kind!r}")
    directory = FACTORY / "schemas"
    schema = read_json(directory / f"{kind}.json")
    if kind in DIRECTORIES:
        # On disk the kind schema uses a relative reference for external tools.
        # Inline the shared envelope for this factory's document-local validator.
        asset = read_json(directory / "asset.json")
        return asset | {"properties": asset["properties"] | schema["properties"]}
    return schema


@dataclass(frozen=True)
class Source:
    file: Path
    payload: bytes
    spec: dict


class Registry:
    def __init__(self, directory=FACTORY, *, token_directory=None):
        self.directory = directory
        self.token_directory = token_directory or directory / "design_system/tokens"
        self.rules_file = directory / "design_system/rules/design_rules.json"
        self.schemas = {}
        self.sources = {}
        self.graph = Graph()
        self.tokens = Tokens(self.token_directory, self.schema("token-file"), allow_missing=True)
        self.rules = None
        self.design_rules = DesignRules({})
        versions = {}
        for kind, directory_name in DIRECTORIES.items():
            files = sorted((directory / directory_name).rglob("*.json"))
            if not files:
                continue
            validator = Validator(self.schema(kind))
            for file in files:
                raw = file.read_bytes()
                spec = read_json(file, payload=raw)
                id = spec.get("id", "") if isinstance(spec, dict) else ""
                errors = validator.validate(spec, id=id if isinstance(id, str) else "", file=file)
                if errors:
                    raise FactoryError.many(errors)
                if id in self.sources:
                    raise FactoryError("E_DUP_ID", f"Already defined in {self.sources[id].file}", "/id",
                                       id=id, file=file)
                self.sources[id] = Source(file, raw, spec)
                self.graph.nodes.add(id)
                try:
                    versions[id] = version(spec["version"])
                except ValueError as exc:
                    raise FactoryError("E_VERSION", str(exc), "/version", id=id, file=file) from exc
        for id, source in self.sources.items():
            kind, *parts = id.split(".")
            expected = directory / DIRECTORIES[source.spec["kind"]] / Path(*parts).with_suffix(".json")
            if kind != source.spec["kind"] or source.file != expected:
                raise FactoryError("E_ID_PATH", f"ID must match path {expected.relative_to(directory)}", "/id",
                                   id=id, file=source.file)
            self._dependencies(id, source, versions)
        for name, dependencies in self.tokens.dependencies.items():
            self.graph.nodes.add("@" + name)
            for target in sorted(dependencies):
                self.graph.add("@" + name, "@" + target, "alias")
        try:
            self.order = [id for id in self.graph.order() if id in self.sources]
        except FactoryError as exc:
            error = exc.errors[0]
            raise FactoryError(error.code, error.message, error.path, id=error.id,
                               file=self.sources[error.id].file) from exc
        if self.rules_file.exists():
            self.rules = self.rules_file.read_bytes()
            rules = read_json(self.rules_file, payload=self.rules)
            errors = Validator(self.schema("design_rules")).validate(rules, file=self.rules_file)
            if errors:
                raise FactoryError.many(errors)
            self.design_rules = DesignRules(rules, self.tokens.values)

    def schema(self, kind):
        if kind not in self.schemas:
            self.schemas[kind] = load_schema(kind)
        return self.schemas[kind]

    def require(self, id, source=None, path=""):
        if not isinstance(id, str) or id not in self.sources:
            raise FactoryError("E_ID_MISSING", f"Unknown asset {id!r}", path,
                               id=source.spec["id"] if source else str(id), file=source.file if source else "")
        return self.sources[id]

    def _dependencies(self, id, source, versions):
        spec = source.spec
        for target, requirement in sorted(spec.get("requires", {}).items()):
            path = pointer("/requires", target)
            try:
                valid = target in versions and compatible(versions[target], requirement)
            except ValueError as exc:
                raise FactoryError("E_VERSION", str(exc), path, id=id, file=source.file) from exc
            if not valid:
                raise FactoryError("E_VERSION", f"{target} does not meet {requirement}", path,
                                   id=id, file=source.file)
            self.graph.add(id, target, "requires", path)
        if "extends" in spec:
            target = spec["extends"]
            self.require(target, source, "/extends")
            self.graph.add(id, target, "extends", "/extends")
        for path, layer in walk(spec):
            if isinstance(layer, dict) and "ref" in layer and (
                path.startswith("/layers/") or re.search(r"/layers/[0-9]+", path)
            ):
                ref_path = pointer(path, "ref")
                self.require(layer["ref"], source, ref_path)
                self.graph.add(id, layer["ref"], "ref", ref_path)
            if isinstance(layer, str):
                token = REFERENCE.fullmatch(layer)
                param = PARAM.fullmatch(layer)
                if token:
                    self.graph.add(id, "@" + token[1], "token", path)
                elif param:
                    self.graph.add(id, f"$param.{id}.{param[1]}", "param", path)
