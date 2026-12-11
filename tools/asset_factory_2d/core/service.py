"""Shared command implementation for the CLI and the persistent worker."""
import shutil
import time
from dataclasses import dataclass
from pathlib import Path

from PIL import __version__ as pillow_version

from .cache import Cache, digest
from .compiler import Compiler
from .errors import ARTIFACTS, FACTORY, ROOT, Diagnostic, FactoryError, atomic_write, canonical, write_json
from .registry import DIRECTORIES, Registry, load_schema
from ..exporters import godot_tokens, nine_slice
from ..renderer.resvg import Resvg
from ..renderer.svg import VERSION, SVG, FontBook, pixel_size


def elapsed(start):
    return round((time.perf_counter() - start) * 1000, 3)


@dataclass
class RenderPlan:
    spec: dict
    variant: dict
    state: str | None
    size: tuple
    scale: float
    svg: bytes
    fonts: dict
    images: dict
    slice: dict | None
    texture_spec: dict | None = None
    texture_svg: bytes | None = None


class Service:
    def __init__(self, *, directory=FACTORY, token_directory=None, root=ROOT, artifacts=ARTIFACTS, jobs=4):
        self.root = root
        self.directory = directory
        self.token_directory = token_directory or directory / "design_system/tokens"
        self.cache = Cache(artifacts)
        self.artifacts = artifacts
        self.fonts = FontBook(root)
        self.jobs = jobs
        self.engine = None
        self.registry = None
        self.compiler = None
        self.stamps = None

    def refresh(self):
        paths = {*(self.directory / "design_system/rules").glob("design_rules.json"),
                 *self.token_directory.glob("*.tokens.json"), *(FACTORY / "schemas").glob("*.json")}
        for name in DIRECTORIES.values():
            paths.update((self.directory / name).rglob("*.json"))
        stamps = {}
        for path in paths:
            stat = path.stat()
            stamps[path] = (stat.st_mtime_ns, stat.st_ctime_ns, stat.st_size)
        if self.stamps != stamps:
            registry = Registry(self.directory, token_directory=self.token_directory)
            self.registry = registry
            self.compiler = Compiler(registry, self.fonts)
            self.stamps = stamps

    def out(self, output, default="out"):
        if output is not None and (not isinstance(output, str) or not output):
            raise FactoryError("E_OUTPUT", "Expected a nonempty output directory")
        path = (self.root / output).resolve() if output else (self.artifacts / default).resolve()
        if not path.is_relative_to(self.artifacts.resolve()):
            raise FactoryError("E_OUTPUT", f"Outputs must stay under {self.artifacts}", file=path)
        if any(char in str(path) for char in ('"', "\\", "\n", "\r")):
            raise FactoryError("E_OUTPUT", "Output path is incompatible with Godot resource strings", file=path)
        return path

    def _plan(self, id, variant, state, size, scale, params, data):
        source = self.registry.require(id)
        spec = self.compiler.compile(id, variants=variant, state=state, params=params, data=data)
        authored = (spec["size"]["w"], spec["size"]["h"])
        size = authored if size is None else tuple(size)
        texture_spec = texture_svg = None
        try:
            pixel_size(size, scale)
            for i, dim in enumerate(size):
                if not spec["size"].get("min", [0, 0])[i] <= dim <= spec["size"].get("max", [float("inf")] * 2)[i]:
                    raise FactoryError("E_SIZE", "Requested size is outside spec bounds", "/size")
            layout_stretch = spec.get("stretch", {}).get("mode") == "layout"
            sliced = nine_slice.metadata(spec, scale) if "stretch" in spec and not layout_stretch else None
            if sliced:
                target = pixel_size(size, scale)
                if any(a < b for a, b in zip(target, sliced["min_size"])):
                    raise FactoryError("E_SLICE", f"Target {target} is smaller than {sliced['min_size']}", "/size")
            reflow = (sliced or layout_stretch) and spec.get("layout", {}).get("resize") == "reflow"
            if reflow:
                if sliced:
                    texture_spec = nine_slice.chrome(spec)
                    sliced["content"] = "reflow"
                if size != authored:
                    dimensions = dict(zip(("w", "h"), size))
                    spec = self.compiler.compile(id, variants=variant, state=state,
                                                 params=(params or {}) | dimensions, data=data)
                    if tuple(spec["size"][axis] for axis in ("w", "h")) != size:
                        raise FactoryError("E_SIZE", "Reflow params w and h must define the canvas size", "/size")
            svg = SVG(self.fonts, self.root)
            payload = svg.compile(spec, size if reflow or not sliced else authored, scale)
            fonts, images = dict(svg.used_fonts), dict(svg.used_images)
            if texture_spec is not None:
                texture_svg = svg.compile(texture_spec, authored, scale, include_bleed=False)
                fonts.update(svg.used_fonts)
                images.update(svg.used_images)
        except FactoryError as exc:
            raise self.compiler._context(exc, source) from exc
        return RenderPlan(spec, variant, state, size, scale, payload, fonts, images, sliced,
                          texture_spec, texture_svg)

    def _expand(self, ids, *, variant=None, state=None, all_variants=False, all_states=False,
                size=None, scales=(1,), params=None, data=None, auto_slice=False):
        self.fonts.refresh()
        for id in ids:
            # A selection can fail before compilation (for example an empty axis).
            source = self.registry.require(id)
            try:
                selections = list(self.compiler.selections(id, variant, all_variants=all_variants,
                                                           state=state, all_states=all_states))
            except FactoryError as exc:
                raise self.compiler._context(exc, source) from exc
            for selected, tag in selections:
                plan = self._plan(id, selected, tag, size, scales[0], params, data)
                yield plan
                extra = scales[1:]
                if auto_slice and plan.slice and scales == (1,):
                    extra = (2,)
                for scale in extra:
                    yield self._plan(id, selected, tag, size, scale, params, data)

    def catalog(self, kind):
        self.refresh()
        if kind and kind not in DIRECTORIES:
            raise FactoryError("E_KIND", f"Unknown asset kind {kind!r}")
        return [{"id": id, "kind": source.spec["kind"], "version": source.spec["version"],
                 "file": source.file.relative_to(self.root).as_posix()}
                for id, source in sorted(self.registry.sources.items()) if not kind or source.spec["kind"] == kind]

    def schema(self, kind):
        # Schema discovery remains available when draft asset specs are invalid.
        return load_schema(kind)

    def inspect(self, id, mode, *, variant=None, state=None, params=None, data=None):
        self.refresh()
        source = self.registry.require(id)
        if mode == "dependencies":
            graph = self.registry.graph
            pending = [id]
            nodes = set()
            edges = []
            while pending:
                node = pending.pop()
                if node in nodes:
                    continue
                nodes.add(node)
                for edge in graph.edges[node]:
                    edges.append(vars(edge))
                    pending.append(edge.target)
            return {"dependencies": edges, "dependents": sorted(graph.closure({id}) - {id})}
        if mode == "raw":
            return {"spec": source.spec}
        spec = self.compiler.compile(id, variants=variant, state=state, params=params, data=data)
        if mode == "layout-tree":
            def describe(layer):
                data = {key: layer[key] for key in ("id", "type", "x", "y", "w", "h", "transform", "count")
                        if key in layer}
                nested = layer.get("layers", [layer["layer"]] if "layer" in layer else [])
                if nested:
                    data["children"] = [describe(child) for child in nested]
                return data

            return {"layout_tree": {"id": id, "size": spec["size"], "layout": spec.get("layout", {}),
                                    "children": [describe(layer) for layer in spec["layers"]]}}
        return {"spec": spec}

    def _selection(self, id, changed, manifest):
        if id:
            self.registry.require(id)
            return [id]
        if changed:
            nodes, reverse = self.cache.snapshot(self.registry, manifest, self.root)
            affected = self.cache.affected(self.registry, manifest, nodes, reverse)
            return [name for name in self.registry.order if name in affected]
        return self.registry.order

    def validate(self, id=None, *, changed=False, params=None, data=None):
        self.refresh()
        if id and id.startswith("motion."):
            from ..motion import load_motion

            load_motion(self.registry, id)
            return {"validated": [], "selections": 0, "motions": [id]}
        ids = self._selection(id, changed, self.cache.read_manifest() if changed else {})
        plans = sum(1 for _ in self._expand(ids, all_variants=True, all_states=True, params=params, data=data))
        result = {"validated": ids, "selections": plans}
        if id is None and not changed and (self.directory / "motion").is_dir():
            from ..motion import validate_all

            result["motions"] = validate_all(self.registry)
        return result

    def tokens(self, mode):
        self.refresh()
        if not self.registry.tokens.files:
            raise FactoryError("E_TOKEN_FILE", "No token files found", file=self.token_directory,
                               hint="Use --fixture-tokens for the development fixtures")
        tokens = self.registry.tokens
        roots = {
            edge.target[1:] for id in self.registry.sources for edge in self.registry.graph.edges[id]
            if edge.kind == "token"
        }
        unused = tokens.unused(roots)
        warnings = [{"code": "W_TOKEN_UNUSED", "id": name, "message": f"Unused token {name}"} for name in unused]
        result = {"count": len(tokens.values), "unused": unused, "warnings": warnings}
        if mode == "build":
            directory = self.out(None, "tokens")
            typed, values = directory / "resolved.json", directory / "ui_tokens.json"
            live_tokens = self.directory / "design_system/tokens"
            godot_directory = (self.root / "data/ui" if self.token_directory.resolve() == live_tokens.resolve()
                               else directory / "godot")
            runtime = godot_tokens.export(tokens, self.root, godot_directory)
            write_json(typed, tokens.typed())
            write_json(values, tokens.values)
            receipt = directory / "tokens.receipt.json"
            self._receipt(receipt, "tokens build", {p: digest(blob) for p, blob in tokens.files.items()},
                          [typed, values, runtime], "token-normalizer/1")
            result["out"] = [str(typed), str(values), str(receipt), str(runtime)]
        if mode == "render-sheet":
            sheet = self._token_sheet(tokens)
            result.update(sheet)
            result["warnings"] = warnings + sheet["warnings"]
        return result

    def _token_sheet(self, tokens):
        names = sorted(tokens.entries)
        self.fonts.refresh()
        columns = max(1, (len(names) + 39) // 40)
        height = 40 + min(40, len(names)) * 28
        layers = [{"type": "rect", "w": 480 * columns, "h": height, "fill": "#282C34"}]
        for i, name in enumerate(names):
            x, y = 16 + (i // 40) * 480, 18 + (i % 40) * 28
            entry = tokens.entries[name]
            value = tokens.values[name]
            if entry.kind in ("color", "gradient"):
                layers.append({"type": "rect", "x": x, "y": y, "w": 34, "h": 18, "fill": value})
                label = name
            else:
                label = f"{name} = {value}"[:72]
            layers.append({"type": "text", "x": x + 44, "y": y + 14, "text": label,
                           "fontFamily": "fonts/NotoSans-Regular.ttf", "size": 12, "fill": "#FFFFFF"})
        spec = {"id": "sheet.tokens.preview", "kind": "sheet", "version": "1.0.0",
                "size": {"w": 480 * columns, "h": height}, "layers": layers}
        svg = SVG(self.fonts, self.root)
        plan = RenderPlan(spec, {}, None, (480 * columns, height), 1, svg.compile(spec), svg.used_fonts, {}, None)
        return self._publish([plan], self.out(None, "tokens"), "both", "tokens render-sheet")

    def render(self, id, *, output=None, format="both", bypass=False, **options):
        self.refresh()
        plans = list(self._expand([id], **options))
        return self._publish(plans, self.out(output), format, "render", bypass=bypass)

    def build(self, id=None, *, changed=False, output=None, format="both", **options):
        with self.cache.lock("build"):
            self.refresh()
            manifest = self.cache.read_manifest()
            nodes, reverse = self.cache.snapshot(self.registry, manifest, self.root)
            affected = self.cache.affected(self.registry, manifest, nodes, reverse)
            ids = ([name for name in self.registry.order if name in affected] if changed
                   else self._selection(id, False, manifest))
            plans = list(self._expand(ids, all_variants=True, all_states=True, auto_slice=True, **options))
            observed = {}
            for plan in plans:
                for name, sha256 in (plan.fonts | plan.images).items():
                    if observed.setdefault(name, sha256) != sha256:
                        raise FactoryError("E_INPUT_CHANGED", f"{name} changed during build", file=name)
            result = self._publish(plans, self.out(output), format, "build")
            assets = {name: record for name, record in manifest.get("assets", {}).items()
                      if name in self.registry.sources and name not in ids}
            for plan, job in zip(plans, result["jobs"]):
                name = plan.spec["id"]
                record = assets.setdefault(name, {"files": [], "outputs": []})
                record["files"] = sorted(set(record["files"]) | plan.fonts.keys() | plan.images.keys())
                record["outputs"].extend(job["out"])
            nodes = {key: value for key, value in nodes.items() if not key.startswith("file:")}
            nodes.update({"file:" + name: sha256 for name, sha256 in observed.items()})
            reverse = {key: values for key, values in reverse.items() if not key.startswith("file:")}
            for name, record in assets.items():
                for file in record["files"]:
                    key = "file:" + file
                    reverse.setdefault(key, set()).add(name)
                    if key in manifest.get("inputs", {}) and file not in observed:
                        nodes[key] = manifest["inputs"][key]
            write_json(self.cache.manifest, {
                "inputs": nodes, "reverse": {key: sorted(value) for key, value in reverse.items()},
                "assets": assets, "pending": sorted(affected - set(ids)),
            })
            return {**result, "built": ids, "manifest": str(self.cache.manifest)}

    def _runner(self):
        if self.engine is None:
            self.engine = Resvg(self.fonts.directory, self.jobs)
        return self.engine

    def _input_hashes(self, id):
        if id not in self.registry.sources:
            return {path: digest(raw) for path, raw in self.registry.tokens.files.items()}
        result = {self.registry.rules_file: digest(self.registry.rules)} if self.registry.rules is not None else {}
        pending = [id]
        seen = set()
        while pending:
            node = pending.pop()
            if node in seen:
                continue
            seen.add(node)
            if node in self.registry.sources:
                source = self.registry.sources[node]
                result[source.file] = digest(source.payload)
            elif node.startswith("@") and node[1:] in self.registry.tokens.entries:
                entry = self.registry.tokens.entries[node[1:]]
                path = Path(entry.file)
                result[path] = digest(self.registry.tokens.files[path])
            pending.extend(edge.target for edge in self.registry.graph.edges[node])
        return result

    def _receipt(self, path, command, inputs, outputs, renderer, **options):
        write_json(path, {"command": command, "renderer": renderer, "inputs": {
            p.relative_to(self.root).as_posix(): sha256 for p, sha256 in inputs.items()
        }, "outputs": {p.name: digest(p.read_bytes()) for p in outputs}, **options})

    def _publish(self, plans, output, format, command, *, bypass=False):
        with self.cache.lock("publish"):
            return self._publish_locked(plans, output, format, command, bypass=bypass)

    def _publish_locked(self, plans, output, format, command, *, bypass):
        if format not in ("png", "svg", "both"):
            raise FactoryError("E_FORMAT", f"Unknown output format {format!r}")
        wants_png, wants_svg = format != "svg", format != "png"
        runner = self._runner() if plans and (wants_png or shutil.which("resvg")) else None
        engine = runner.version if runner else ""
        requests = {}
        pending = {}
        stats = {}
        contents = {}
        records = {}
        index = self.cache.read_index() if plans else {}

        def key(plan, ext, size, converter="", spec=None):
            return self.cache.key(plan.spec if spec is None else spec, format=ext, size=size, scale=plan.scale,
                                  renderer=VERSION + converter, resvg=engine,
                                  fonts=plan.fonts, images=plan.images)

        def fetch(k, ext):
            if k not in contents:
                blob = None if bypass else self.cache.get(k, ext, index.get(k))
                if blob is not None:
                    contents[k] = blob
            return k in contents

        def store(k, ext, blob):
            contents[k] = blob
            self.cache.put(k, ext, blob)
            records[k] = {"format": ext, "sha256": digest(blob), "bytes": len(blob)}

        prepared = []
        for plan in plans:
            authored = (plan.spec["size"]["w"], plan.spec["size"]["h"])
            sliced = plan.slice and plan.texture_spec is None
            source = authored if sliced else plan.size
            reshaped = bool(sliced and pixel_size(plan.size, plan.scale) != tuple(plan.slice["source_size"]))
            svg_key = key(plan, "svg", source) if wants_svg else None
            png_key = key(plan, "png", source) if wants_png else None
            final = key(plan, "png", plan.size, f"/nine-slice-pillow-{pillow_version}") if reshaped and wants_png else None
            texture_key = None
            texture_hit = True
            if wants_png and plan.texture_spec is not None:
                dimensions = tuple(plan.texture_spec["size"][axis] for axis in ("w", "h"))
                texture_key = key(plan, "png", dimensions, "/chrome", spec=plan.texture_spec)
                texture_hit = fetch(texture_key, "png")
                if not texture_hit:
                    pending[texture_key] = plan.texture_svg
            svg_hit = svg_key is None or fetch(svg_key, "svg")
            png_hit = png_key is None or fetch(png_key, "png")
            final_hit = final is None or fetch(final, "png")
            if not svg_hit:
                store(svg_key, "svg", plan.svg)
            if not png_hit:
                pending[png_key] = plan.svg
            if not final_hit:
                requests[final] = (png_key, pixel_size(plan.size, plan.scale), plan.slice)
            prepared.append((plan, svg_key, png_key, final, texture_key,
                             svg_hit and png_hit and final_hit and texture_hit, reshaped))

        if pending:
            rendered = runner.batch(pending.values())
            for k, raster in zip(pending, rendered):
                store(k, "png", raster.png)
                stats[k] = raster.ms
        for k, (original, target, meta) in requests.items():
            start = time.perf_counter()
            store(k, "png", nine_slice.resize_png(contents[original], target, meta))
            stats[k] = elapsed(start)
        self.cache.record(records)

        jobs = []
        warnings = []
        for plan, svg_key, png_key, final, texture_key, hit, reshaped in prepared:
            id = plan.spec["id"]
            variant = "".join(f"--{axis}={value}" for axis, value in sorted(plan.variant.items()))
            state = f"--state={plan.state}" if plan.state else ""
            suffix = "" if plan.scale == 1 else f"@{plan.scale:g}x"
            base = output / f"{id}{variant}{state}{suffix}"
            files = []

            def publish(extra, k):
                path = Path(str(base) + extra)
                atomic_write(path, contents[k])
                files.append(path)
                return path

            if svg_key:
                publish(".source.svg" if reshaped else ".svg", svg_key)
            if png_key:
                png = publish(".source.png" if final else ".png", png_key)
                if final:
                    publish(".png", final)
                if plan.slice:
                    if texture_key:
                        png = publish(".texture.png", texture_key)
                    meta_path, tres_path = (Path(str(base) + ending) for ending in (".slice.json", ".tres"))
                    texture = png.relative_to(self.root).as_posix()
                    write_json(meta_path, plan.slice | {"texture": texture})
                    atomic_write(tres_path, nine_slice.stylebox(plan.slice, texture))
                    files.extend((meta_path, tres_path))
                    if plan.slice["center"] != plan.slice["edges"]:
                        warnings.append(vars(Diagnostic(
                            "W_SLICE_NATIVE_MODE", "Godot StyleBoxTexture shares the chosen edge mode with the center",
                            "/stretch", id, str(tres_path),
                            "The PNG preview and slice JSON preserve the requested independent modes.",
                        )))
            receipt = Path(str(base) + ".receipt.json")
            inputs = self._input_hashes(id) | {
                self.root / name: sha256 for name, sha256 in (plan.fonts | plan.images).items()
            }
            self._receipt(receipt, command, inputs, files, VERSION, resvg=engine,
                          resolved_sha256=digest(canonical(plan.spec)), format=format, size=plan.size,
                          scale=plan.scale, state=plan.state, variant=plan.variant)
            jobs.append({"id": id, "variant": plan.variant, "state": plan.state, "scale": plan.scale, "hit": hit,
                         "ms": round(sum(stats.get(k, 0) for k in (png_key, final, texture_key)), 3) if not hit else 0,
                         "out": [str(file) for file in [*files, receipt]]})
        return {"jobs": jobs, "out": [file for job in jobs for file in job["out"]], "warnings": warnings,
                "hits": sum(job["hit"] for job in jobs), "misses": sum(not job["hit"] for job in jobs)}
