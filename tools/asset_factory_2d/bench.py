"""Measure isolated cold and warm runs without editing the design system."""
import shutil
import statistics
import time
from pathlib import Path
from tempfile import TemporaryDirectory

from .core.errors import FACTORY, FactoryError, read_json, write_json
from .core.service import Service, elapsed

ICON = "icon.sample.diamond"
FRAME = "primitive.frame.sample"
BUTTON = "component.button.sample"
TARGETS = {
    "validation": 100, "icon": 200, "primitive_preview": 200, "component_compile": 500,
    "f_validate": 100, "f_icon": 200, "f_component_compile": 500, "f_component_preview": 1000,
}
SAMPLES = 7


def _measure(action):
    started = time.perf_counter()
    result = action()
    return elapsed(started), result


def benchmark(artifacts, jobs):
    artifacts.mkdir(parents=True, exist_ok=True)
    measurements = {}
    with TemporaryDirectory(prefix="bench-", dir=artifacts) as folder:
        folder = Path(folder)
        fixture = folder / "factory"
        for relative in ("primitives/frame/sample.json", "components/button/sample.json", "icons/sample/diamond.json"):
            destination = fixture / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(FACTORY / relative, destination)
        tokens = fixture / "tokens"
        shutil.copytree(FACTORY / "tests/fixtures/tokens", tokens)
        frame_path = fixture / "primitives/frame/sample.json"
        frame = read_json(frame_path)
        frame["layers"][0]["fill"] = "@surface.panel"
        write_json(frame_path, frame)
        token_path = tokens / "primitive.tokens.json"

        def create(store):
            return Service(directory=fixture, token_directory=tokens, artifacts=store, jobs=jobs)

        def record(name, temperature, value):
            measurements.setdefault(name, {"cold_samples_ms": [], "warm_samples_ms": []})[
                f"{temperature}_samples_ms"
            ].append(value)

        for run in range(SAMPLES):
            sample = folder / f"sample-{run}"
            scenarios = {
                "validation": lambda service: service.validate(),
                "icon": lambda service: service.render(ICON, bypass=True),
                "primitive_preview": lambda service: service.render(FRAME, size=(144, 60), bypass=True),
                "component_compile": lambda service: service.inspect(BUTTON, "resolved", state="hover"),
            }
            for name, run_scenario in scenarios.items():
                store = sample / name
                warm = create(store)
                cold_ms, _ = _measure(lambda: run_scenario(create(store)))
                run_scenario(warm)
                warm_ms, _ = _measure(lambda: run_scenario(warm))
                record(name, "cold", cold_ms)
                record(name, "warm", warm_ms)

            store = sample / "cached"
            warm = create(store)
            warm.build()
            for temperature, service in (("cold", create(store)), ("warm", warm)):
                ms, result = _measure(lambda: service.render(ICON))
                if result["hits"] != 1:
                    raise FactoryError("E_BENCH", "Expected a cache hit")
                record("cache_hit", temperature, ms)

            for temperature, service, color in (("cold", create(store), "#8899A5"), ("warm", warm, "#A8A7AA")):
                doc = read_json(token_path)
                doc["raw"]["color"]["paper"]["$value"] = color
                write_json(token_path, doc)
                ms, result = _measure(lambda: service.build(changed=True))
                if result["built"] != [FRAME, BUTTON] or result["misses"] != 5:
                    raise FactoryError("E_BENCH", "Token change did not rebuild only the five dependent jobs")
                record("token_change_rebuild", temperature, ms)
            doc["raw"]["color"]["paper"]["$value"] = "#D5D6DB"
            write_json(token_path, doc)

        if (FACTORY / "screens/preview/f_vignette.json").is_file():
            f_scenarios = {
                "f_validate": lambda service: service.validate("component.button.primary"),
                "f_icon": lambda service: service.render("component.slot.rune", state="filled",
                    variant={"element": "ice", "grade": "g3"}, bypass=True, format="png"),
                "f_component_compile": lambda service: service.inspect("component.panel.modal", "resolved"),
                "f_component_preview": lambda service: service.render("component.panel.main", size=(600, 480),
                                                                        bypass=True, format="png"),
                "f_vignette": lambda service: service.render("screen.preview.f_vignette", bypass=True, format="png"),
            }
            for name, action in f_scenarios.items():
                warm = Service(artifacts=folder / name, jobs=jobs)
                action(warm)
                for run in range(SAMPLES):
                    cold = Service(artifacts=folder / f"{name}-{run}", jobs=jobs)
                    for temperature, service in (("cold", cold), ("warm", warm)):
                        ms, _ = _measure(lambda: action(service))
                        record(name, temperature, ms)

    for name, data in measurements.items():
        for temperature in ("cold", "warm"):
            data[f"{temperature}_ms"] = statistics.median(data[f"{temperature}_samples_ms"])
        if name in TARGETS:
            data["target_ms"] = TARGETS[name]
            data["under_target"] = max(data["cold_ms"], data["warm_ms"]) < TARGETS[name]
    result = {"samples": SAMPLES, "statistic": "median",
              "method": "Cold creates a factory service; warm reuses it. Both exclude Python interpreter startup. "
                        "Icon and preview rasterize each sample. Cache-hit runs reuse an existing store. "
                        "Token edits rebuild two dependent assets and their five jobs. F cases use the live tokens "
                        "and measure five button states, the voxel socket, a modal compile, resized panel and vignette.",
              "scenarios": measurements}
    out = artifacts / "bench.json"
    # The gate-1 evidence reader consumes results; the CLI also exposes scenarios.
    write_json(out, result | {"results": measurements})
    return result | {"bench": str(out)}
