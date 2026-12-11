"""RuneCraft 2D Factory command line."""
import argparse
import json
import math
import re
import sys
import time
from .core.errors import FACTORY, ROOT, Diagnostic, FactoryError, decode_json, read_json, response_errors
from .core.registry import DIRECTORIES
from .core.service import Service, elapsed

COMMANDS = {
    "capabilities": "List commands, asset kinds and rendering features",
    "catalog": "List registered assets, optionally by kind",
    "inspect": "Show raw or resolved specs, dependencies, or the layout tree",
    "schema": "Print a JSON Schema",
    "validate": "Validate an asset, all assets, or changed assets",
    "tokens": "Validate, build, or preview the design tokens",
    "render": "Render a selection to SVG and PNG",
    "publish": "Publish raw 1× and 2× game assets",
    "build": "Build selections and update the incremental manifest",
    "bench": "Measure cold and warm factory operations",
    "serve": "Read one JSON request per line and stream JSON replies",
    "motion": "Sample motion or export authored frames and GIF/MP4",
}
USAGE = {
    "inspect": "<id> [--dependencies|--layout-tree|--resolved] [--variant k=v] [--state s]",
    "validate": "[<id>|--changed|--all]", "tokens": "validate|build|render-sheet",
    "render": "<id> [--state s|--all-states] [--variant k=v] [--all-variants] [--size WxH] "
              "[--scale f] [--out DIR] [--format png|svg|both]",
    "build": "[<id>|--changed|--all] [--out DIR]", "schema": "<kind>", "catalog": "[kind]",
    "motion": "<id> [--time s] [--reduced-motion] [--format sample|frames|gif|mp4] [--fps N] [--out DIR]",
}


class UsageError(Exception):
    pass


class HelpRequested(Exception):
    def __init__(self, help):
        self.help = help


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise UsageError(message)

    def print_help(self, file=None):
        raise HelpRequested(self.format_help())


def parser():
    root = Parser(prog="factory2d", description="RuneCraft JSON asset factory", allow_abbrev=False)
    root.add_argument("--json", action="store_true", help="Print one JSON response")
    root.add_argument("--fixture-tokens", action="store_true", help="Use isolated development token fixtures")
    root.add_argument("--jobs", type=int, default=4, help="Maximum parallel resvg workers (1–32)")
    sub = root.add_subparsers(dest="cmd", required=True)
    parsers = {cmd: sub.add_parser(cmd, help=description, allow_abbrev=False)
               for cmd, description in COMMANDS.items()}
    parsers["catalog"].add_argument("kind", nargs="?", choices=DIRECTORIES)
    parsers["schema"].add_argument("kind", choices=[*DIRECTORIES, "token-file", "design_rules", "motion"])
    parsers["tokens"].add_argument("mode", choices=("validate", "build", "render-sheet"))
    inspect = parsers["inspect"]
    inspect.add_argument("id")
    mode = inspect.add_mutually_exclusive_group()
    for flag in ("dependencies", "layout-tree", "resolved"):
        mode.add_argument("--" + flag, dest="mode", action="store_const", const=flag)
    inspect.set_defaults(mode="raw")
    for cmd in ("validate", "build"):
        group = parsers[cmd].add_mutually_exclusive_group()
        group.add_argument("id", nargs="?")
        group.add_argument("--changed", action="store_true")
        group.add_argument("--all", action="store_true")
    render = parsers["render"]
    render.add_argument("id")
    for cmd in ("inspect", "render"):
        current = parsers[cmd]
        current.add_argument("--variant", action="append", metavar="AXIS=CHOICE")
        state = current.add_mutually_exclusive_group()
        state.add_argument("--state")
        if cmd == "render":
            state.add_argument("--all-states", action="store_true")
    for cmd in ("inspect", "render", "validate", "build"):
        parsers[cmd].add_argument("--param", action="append", metavar="NAME=JSON")
        parsers[cmd].add_argument("--data", metavar="FILE", help="JSON screen bindings")
    render.add_argument("--all-variants", action="store_true")
    render.add_argument("--size", metavar="WxH")
    render.add_argument("--scale", action="append", type=float, metavar="FACTOR")
    render.add_argument("--format", choices=("png", "svg", "both"), default="both")
    for cmd in ("render", "build"):
        parsers[cmd].add_argument("--out", metavar="DIR")
    motion = parsers["motion"]
    motion.add_argument("id")
    motion.add_argument("--time", type=float, default=0)
    motion.add_argument("--reduced-motion", action="store_true")
    motion.add_argument("--format", choices=("sample", "frames", "gif", "mp4"), default="sample")
    motion.add_argument("--fps", type=int, default=30)
    motion.add_argument("--out", default="tests/artifacts/factory2d-motion")
    motion.add_argument("--scene")
    return root


def _pairs(values, *, typed=False):
    pairs = {}
    for entry in values or ():
        key, sep, val = entry.partition("=")
        if not sep or not re.fullmatch(r"[a-z0-9_]+", key) or not val or key in pairs:
            raise UsageError(f"Expected unique NAME=VALUE arguments, got {entry!r}")
        if typed:
            try:
                val = decode_json(val)
            except ValueError as exc:
                raise UsageError(f"Parameter {key} needs a JSON value") from exc
        pairs[key] = val
    return pairs


def _size(text):
    if text is None:
        return None
    if not isinstance(text, str) or not re.fullmatch(r"(?:[0-9]+(?:\.[0-9]+)?)[xX](?:[0-9]+(?:\.[0-9]+)?)", text):
        raise UsageError("Size must be WxH, for example 320x180")
    values = tuple(float(part) for part in text.lower().split("x"))
    if not all(math.isfinite(v) for v in values):
        raise UsageError("Size must be finite")
    return values


def _scale(values):
    if values is None:
        return (1,)
    if (not isinstance(values, list) or not values or
            any(type(v) not in (int, float) or not 0 < v < math.inf for v in values)):
        raise UsageError("Scale must be a positive finite number")
    return tuple(dict.fromkeys(values))


def capabilities():
    from .core.compiler import LAYER_TYPES
    from .core.tokens import KINDS
    return {
        "commands": {cmd: {"usage": "factory2d " + cmd + (" " + USAGE[cmd] if cmd in USAGE else ""),
                           "description": description} for cmd, description in COMMANDS.items()},
        "global_options": ["--json", "--jobs N", "--fixture-tokens"],
        "kinds": list(DIRECTORIES), "layers": sorted(LAYER_TYPES), "token_types": sorted(KINDS),
        "formats": ["svg", "png", "slice.json", "tres", "frames", "gif", "mp4"],
    }


def execute(args, service):
    cmd = args.cmd
    if cmd == "capabilities":
        return capabilities()
    if cmd == "schema":
        return {"schema": read_json(FACTORY / "schemas/motion.json") if args.kind == "motion" else service.schema(args.kind)}
    if cmd == "catalog":
        return {"assets": service.catalog(args.kind)}
    if cmd == "tokens":
        return service.tokens(args.mode)
    if cmd == "publish":
        from .exporters.runtime import publish
        return publish(service)
    if cmd == "bench":
        from .bench import benchmark
        return benchmark(service.artifacts, service.jobs)
    if cmd == "motion":
        service.refresh()
        from .motion import sample_motion, export_motion
        if args.format == "sample":
            return sample_motion(service.registry, args.id, args.time, reduced_motion=args.reduced_motion)
        return export_motion(service.registry, args.id, args.out, fps=args.fps, format=args.format,
                             reduced_motion=args.reduced_motion, scene=args.scene, root=service.root)
    data = read_json(ROOT / args.data) if args.data else None
    params = _pairs(args.param, typed=True)
    if cmd in ("inspect", "render"):
        selections = {"variant": _pairs(args.variant), "state": args.state, "params": params, "data": data}
        if cmd == "inspect":
            return service.inspect(args.id, args.mode, **selections)
        return service.render(args.id, output=args.out, format=args.format, size=_size(args.size),
                              scales=_scale(args.scale), all_states=args.all_states,
                              all_variants=args.all_variants, **selections)
    if cmd == "validate":
        return service.validate(args.id, changed=args.changed, params=params, data=data)
    return service.build(args.id, changed=args.changed, output=args.out, params=params, data=data)


def run(action):
    start = time.perf_counter()
    try:
        result = {"ok": True, "warnings": [], **action()}
        status = 0
    except FactoryError as exc:
        result = {"ok": False, "warnings": [], "errors": response_errors(exc)}
        status = 1
    except UsageError as exc:
        result = {"ok": False, "warnings": [], "errors": [vars(Diagnostic("E_USAGE", str(exc)))]}
        status = 2
    except (OSError, RecursionError) as exc:
        code = "E_IO" if isinstance(exc, OSError) else "E_DEPTH"
        result = {"ok": False, "warnings": [], "errors": [vars(Diagnostic(code, str(exc)))]}
        status = 1
    result["timing_ms"] = {"total": elapsed(start)}
    return status, result


def persist(service):
    for line in sys.stdin:
        def request():
            try:
                message = decode_json(line)
            except ValueError as exc:
                raise UsageError(str(exc)) from exc
            if not isinstance(message, dict) or message.get("cmd") not in ("render", "validate", "catalog"):
                raise UsageError("Worker supports render, validate and catalog requests")
            for option in ("changed", "all_states", "all_variants"):
                if option in message and type(message[option]) is not bool:
                    raise UsageError(f"{option} must be boolean")
            cmd = message["cmd"]
            if cmd == "catalog":
                return {"assets": service.catalog(message.get("kind"))}
            if cmd == "validate":
                return service.validate(message.get("id"), changed=message.get("changed", False),
                                        params=message.get("params"), data=message.get("data"))
            size = message.get("size")
            scale = message.get("scale", 1)
            if isinstance(scale, (int, float)):
                scale = [scale]
            result = service.render(
                message.get("id"), output=message.get("out"), format=message.get("format", "both"),
                size=_size(size), scales=_scale(scale), variant=message.get("variant"),
                state=message.get("state"), params=message.get("params"), data=message.get("data"),
                all_states=message.get("all_states", False), all_variants=message.get("all_variants", False),
            )
            return {**result, "ms": round(sum(job["ms"] for job in result["jobs"]), 3)}

        _, response = run(request)
        print(json.dumps(response, sort_keys=True, allow_nan=False), flush=True)


def human(result):
    if not result["ok"]:
        for error in result["errors"]:
            where = " ".join(filter(None, (error["id"], error["file"], error["path"])))
            print(f'{error["code"]} {where} {error["message"]}'.strip(), file=sys.stderr)
            if error["hint"]:
                print(error["hint"], file=sys.stderr)
        return
    if "out" in result:
        print("\n".join(result["out"]))
        if "jobs" in result:
            print(f'{len(result["jobs"])} render jobs, {result["hits"]} hits, {result["misses"]} misses')
    elif "commands" in result:
        for command in result["commands"].values():
            print(command["usage"])
    elif "assets" in result:
        for asset in result["assets"]:
            print(f'{asset["id"]}  {asset["version"]}')
    elif "validated" in result:
        print(f'Validated {len(result["validated"])} assets and {result["selections"]} selections')
    elif "count" in result:
        print(f'{result["count"]} tokens, {len(result["unused"])} unused')
    elif "scenarios" in result:
        for name, scenario in result["scenarios"].items():
            print(f'{name}  {scenario["cold_ms"]:.2f} ms cold, {scenario["warm_ms"]:.2f} ms warm')
    else:
        key = next((key for key in ("schema", "spec", "layout_tree") if key in result), None)
        print(json.dumps(result[key] if key else result, indent=2, ensure_ascii=True))
    if result.get("unused"):
        print("Unused " + ", ".join(result["unused"]))
    for warning in result["warnings"]:
        if warning["code"] != "W_TOKEN_UNUSED":
            print(f'{warning["code"]} {warning["message"]}', file=sys.stderr)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    json_output = "--json" in argv
    # Global options are accepted on either side of a normal command.
    global_flags, command_flags = [], []
    index = 0
    while index < len(argv):
        item = argv[index]
        if item in ("--json", "--fixture-tokens") or item.startswith("--jobs="):
            global_flags.append(item)
        elif item == "--jobs":
            global_flags.extend(argv[index:index + 2])
            index += 1
        else:
            command_flags.append(item)
        index += 1
    try:
        args = parser().parse_args(global_flags + command_flags)
        if not 1 <= args.jobs <= 32:
            raise UsageError("--jobs must be between 1 and 32")
    except HelpRequested as exc:
        print(json.dumps({"ok": True, "help": exc.help}) if json_output else exc.help, end="\n" if json_output else "")
        return 0
    except UsageError as exc:
        def fail():
            raise exc
        status, result = run(fail)
    else:
        tokens = FACTORY / "tests/fixtures/tokens" if args.fixture_tokens else None
        service = Service(token_directory=tokens, jobs=args.jobs)
        if args.cmd == "serve":
            persist(service)
            return 0
        status, result = run(lambda: execute(args, service))
    if json_output:
        print(json.dumps(result, sort_keys=True, allow_nan=False))
    else:
        human(result)
    return status


if __name__ == "__main__":
    raise SystemExit(main())
