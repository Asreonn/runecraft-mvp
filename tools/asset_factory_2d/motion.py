"""Sample authored motion and export review frames. Public time is in seconds.

Timing and keyframe coordinates in a spec resolve to milliseconds. Property
tracks address named scene layers. Applications can bind semantic effects to
the same sampler by supplying handlers and an authored scene.
"""

from copy import deepcopy
import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from .core.compiler import Compiler
from .core.errors import FACTORY, ROOT, FactoryError, atomic_write, read_json
from .core.schema import Validator
from .core.tokens import REFERENCE, normalize, number

LINEAR = [0, 0, 1, 1]


def clamp(value):
    return max(0.0, min(1.0, value))


def ease(value, curve):
    """Solve the time axis of a cubic Bézier before evaluating its output."""
    value = clamp(value)
    if value in (0, 1):
        return value

    def cubic(t, a, b):
        return 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t**2 * b + t**3

    low, high = 0.0, 1.0
    for _ in range(40):
        middle = (low + high) / 2
        if cubic(middle, curve[0], curve[2]) < value:
            low = middle
        else:
            high = middle
    return cubic((low + high) / 2, curve[1], curve[3])


def mix(a, b, progress):
    if isinstance(a, list) or isinstance(b, list):
        if not isinstance(a, list) or not isinstance(b, list) or not a or len(a) != len(b):
            raise ValueError("Keyframe vectors must have the same nonempty shape")
        return [mix(x, y, progress) for x, y in zip(a, b)]
    start, end = number(a), number(b)
    return number(start * (1 - progress) + end * progress)


def resolve(value, tokens):
    if isinstance(value, str) and value.startswith("@"):
        if value[1:] not in tokens:
            raise FactoryError("E_TOKEN_MISSING", f"Unknown motion token {value}")
        return deepcopy(tokens[value[1:]])
    if isinstance(value, dict):
        return {key: resolve(item, tokens) for key, item in value.items()}
    if isinstance(value, list):
        return [resolve(item, tokens) for item in value]
    return value


def motion_sources(registry):
    paths = sorted((registry.directory / "motion").rglob("*.json"))
    sources = {}
    for path in paths:
        spec = read_json(path)
        id = spec.get("id") if isinstance(spec, dict) else None
        if not isinstance(id, str):
            raise FactoryError("E_MOTION", "Motion needs an ID", "/id", file=path)
        if id in sources:
            raise FactoryError("E_DUP_ID", f"Motion already defined in {sources[id][0]}", "/id", id=id, file=path)
        sources[id] = path, spec
    return sources


def _load(registry, path, spec):
    id = spec.get("id", "") if isinstance(spec, dict) else ""
    errors = Validator(read_json(FACTORY / "schemas/motion.json")).validate(spec, id=id, file=path)
    if errors:
        raise FactoryError.many(errors)
    if path.resolve().is_relative_to((registry.directory / "motion").resolve()):
        _check_timing_tokens(spec, registry.tokens)
    result = resolve(spec, registry.tokens.values)
    validate_motion(result)
    if isinstance(result.get("scene"), str):
        registry.require(result["scene"], path="/scene")
    return result


def _check_timing_tokens(spec, tokens):
    def require(ref, kind, path):
        match = REFERENCE.fullmatch(ref) if isinstance(ref, str) else None
        entry = tokens.entries.get(match[1]) if match else None
        if entry is None or entry.kind != kind:
            raise FactoryError("R_MOTION_TOKENS", f"Expected a {kind} token", path, id=spec["id"])

    for timeline, path in ((spec, ""), (spec["reduced_motion"], "/reduced_motion")):
        require(timeline["duration"], "duration", path + "/duration")
        for index, track in enumerate(timeline.get("tracks", ())):
            at = f"{path}/tracks/{index}"
            for key in ("start", "duration", "until", "stagger"):
                if key in track:
                    require(track[key], "duration", f"{at}/{key}")
            if "easing" in track:
                require(track["easing"], "cubicBezier", f"{at}/easing")
            for frame_index, frame in enumerate(track.get("keyframes", ())):
                if "easing" in frame:
                    require(frame["easing"], "cubicBezier", f"{at}/keyframes/{frame_index}/easing")


def load_motion(registry, id):
    if id.endswith(".json"):
        candidate = (ROOT / id).resolve()
        if not candidate.is_relative_to(ROOT) or not candidate.is_file():
            raise FactoryError("E_ID_MISSING", f"Unknown project motion file {id}", "/id")
        return _load(registry, candidate, read_json(candidate))
    source = motion_sources(registry).get(id)
    if source is None:
        raise FactoryError("E_ID_MISSING", f"Unknown motion {id}", "/id")
    return _load(registry, *source)


def validate_all(registry):
    sources = motion_sources(registry)
    for path, spec in sources.values():
        _load(registry, path, spec)
    return list(sources)


def _timing(track, total):
    start = number(track.get("start", 0))
    if "duration" in track:
        duration = number(track["duration"])
    else:
        duration = number(track.get("until", total)) - start
    return start, duration


def validate_motion(spec):
    for timeline_name in ("", "reduced_motion"):
        timeline = spec[timeline_name] if timeline_name else spec
        at = "/" + timeline_name if timeline_name else ""
        try:
            total = number(timeline["duration"])
            if total < 0:
                raise ValueError("Duration must be nonnegative milliseconds")
        except (ValueError, TypeError) as exc:
            raise FactoryError("E_MOTION", str(exc), at + "/duration", id=spec.get("id", "")) from exc
        for index, track in enumerate(timeline.get("tracks", [])):
            try:
                start, duration = _timing(track, total)
                if min(start, duration, number(track.get("stagger", 0))) < 0:
                    raise ValueError("Track timing must be nonnegative")
                normalize("cubicBezier", track.get("easing", LINEAR))
                if "effect" in track:
                    continue
                if "keyframes" in track:
                    frames = track["keyframes"]
                    times = [number(frame["time"]) for frame in frames]
                    if len(times) < 2 or times[0] < 0 or times[-1] > duration:
                        raise ValueError("Keyframes must fit the track duration")
                    if any(a >= b for a, b in zip(times, times[1:])):
                        raise ValueError("Keyframe times must increase strictly")
                    for a, b in zip(frames, frames[1:]):
                        mix(a["value"], b["value"], 0.5)
                        normalize("cubicBezier", b.get("easing", LINEAR))
                elif "property" in track:
                    mix(track["from"], track["to"], 0.5)
            except (ValueError, TypeError) as exc:
                raise FactoryError("E_MOTION", str(exc), f"{at}/tracks/{index}", id=spec.get("id", "")) from exc
    return spec


def sample_track(track, time, total=0):
    start, duration = _timing(track, total)
    local = time * 1000 - start
    progress = clamp(local / duration) if duration else float(local >= 0)
    curve = track.get("easing", LINEAR)
    if "effect" in track:
        return {
            "effect": track["effect"], "active": 0 <= local <= duration,
            "start_ms": start, "duration_ms": duration, "stagger_ms": track.get("stagger", 0),
            "progress": ease(progress, curve), "params": deepcopy(track.get("params", {})),
        }
    if "keyframes" not in track:
        return mix(track["from"], track["to"], ease(progress, curve))
    frames = track["keyframes"]
    if local <= frames[0]["time"]:
        return deepcopy(frames[0]["value"])
    for left, right in zip(frames, frames[1:]):
        if local <= right["time"]:
            position = (local - left["time"]) / (right["time"] - left["time"])
            return mix(left["value"], right["value"], ease(position, right.get("easing", curve)))
    return deepcopy(frames[-1]["value"])


def sample_spec(spec, time, *, reduced_motion=False):
    try:
        time = number(time)
        if time < 0:
            raise ValueError("Time must be nonnegative")
    except (ValueError, TypeError) as exc:
        raise FactoryError("E_MOTION", str(exc), "/time") from exc
    timeline = spec["reduced_motion"] if reduced_motion else spec
    return {
        "tracks": [
            {
                "target": track["target"], "property": track.get("property"),
                "value": sample_track(track, time, timeline["duration"]),
            }
            for track in timeline.get("tracks", ())
        ],
        "actions": deepcopy(timeline.get("actions", [])),
    }


def sample_motion(registry, id, time, *, reduced_motion=False):
    return sample_spec(load_motion(registry, id), time, reduced_motion=reduced_motion)


def _layers(layers):
    for layer in layers:
        yield layer
        yield from _layers(layer.get("layers", ()))


def _scene(registry, motion, scene):
    source = scene if scene is not None else motion.get("scene")
    if source is None:
        raise FactoryError("E_MOTION_BINDING", "Motion needs an authored scene and target bindings", "/scene")
    return deepcopy(source) if isinstance(source, dict) else Compiler(registry).compile(source)


def render_spec(registry, motion, time, *, scene=None, reduced_motion=False, effects=None):
    """Return a concrete frame. Effect handlers receive (frame, event, time).

    Events have an authored target and timing/parameter envelope. The engine
    keeps them independent of scene layout, runtime behavior and visual policy.
    """
    frame = _scene(registry, motion, scene)
    frame.setdefault("id", motion["id"])
    sampled = sample_spec(motion, time, reduced_motion=reduced_motion)
    handlers = effects or {}
    nodes = {}
    for layer in _layers(frame["layers"]):
        if "id" in layer:
            nodes.setdefault(layer["id"], []).append(layer)

    def apply(event):
        handler = handlers.get(event["effect"])
        if handler is None:
            raise FactoryError("E_MOTION_BINDING", f"No handler for effect {event['effect']}", "/tracks")
        handler(frame, event, time)

    for track in sampled["tracks"]:
        value, property = track["value"], track["property"]
        if property is None:
            apply({"target": track["target"], **value})
            continue
        matching = nodes.get(track["target"], ())
        if len(matching) != 1:
            raise FactoryError("E_MOTION_BINDING", f"Target {track['target']} must identify one scene layer", "/tracks")
        node, *parts = matching[0], *property.split(".")
        for part in parts[:-1]:
            node = node.setdefault(part, {})
            if not isinstance(node, dict):
                raise FactoryError("E_MOTION_BINDING", f"Cannot bind {property} on {track['target']}", "/tracks")
        node[parts[-1]] = value
    for action in sampled["actions"]:
        apply(action)
    return frame


def export_motion(registry, id, output, *, fps=30, format="frames", reduced_motion=False,
                  scene=None, effects=None, root=ROOT):
    from .renderer.resvg import Resvg
    from .renderer.svg import SVG, FontBook

    if type(fps) is not int or not 1 <= fps <= 120:
        raise FactoryError("E_MOTION", "FPS must be an integer between 1 and 120", "/fps")
    if format not in ("frames", "gif", "mp4"):
        raise FactoryError("E_FORMAT", f"Unsupported motion format {format}", "/format")
    directory = (root / output).resolve()
    if not directory.is_relative_to(root.resolve()):
        raise FactoryError("E_OUTPUT", "Motion outputs must remain inside the project", "/out")
    motion = load_motion(registry, id)
    timeline = motion["reduced_motion"] if reduced_motion else motion
    count = max(1, math.ceil(timeline["duration"] / 1000 * fps))
    source = _scene(registry, motion, scene)

    def render(index):
        return render_spec(registry, motion, index / fps, scene=source, effects=effects,
                           reduced_motion=reduced_motion)

    first = render(0)
    directory.mkdir(parents=True, exist_ok=True)
    fonts = FontBook(root)
    fonts.refresh()
    raster = Resvg(root / "fonts", jobs=1)
    with TemporaryDirectory(prefix=".motion-", dir=directory) as staging:
        stage = Path(staging)
        for index in range(count):
            frame = first if index == 0 else render(index)
            svg = SVG(fonts, root).compile(frame)
            (stage / f"frame-{index:05d}.png").write_bytes(raster.render(svg).png)
        if format != "frames":
            _encode(stage, format, fps, count)
        outputs = sorted(stage.iterdir())
        for path in outputs:
            atomic_write(directory / path.name, path.read_bytes())
    return {"out": [str(directory / path.name) for path in outputs], "frames": count, "fps": fps}


def _encode(directory, format, fps, count):
    target = directory / f"motion.{format}"
    command = ["ffmpeg", "-nostdin", "-v", "error", "-y", "-framerate", str(fps),
               "-i", str(directory / "frame-%05d.png"), "-frames:v", str(count)]
    if format == "mp4":
        command += ["-vf", "pad=ceil(iw/2)*2:ceil(ih/2)*2", "-c:v", "libx264", "-pix_fmt", "yuv420p"]
    else:
        command += ["-filter_complex_threads", "1", "-vf",
                    "split[a][b];[a]palettegen[p];[b][p]paletteuse", "-loop", "0"]
    try:
        subprocess.run(command + [str(target)], check=True, timeout=60, capture_output=True)
    except subprocess.CalledProcessError as exc:
        raise FactoryError("E_ENCODER", exc.stderr.decode(errors="replace").strip(), file=target) from exc
    except (subprocess.TimeoutExpired, OSError) as exc:
        raise FactoryError("E_ENCODER", str(exc), file=target) from exc
