"""Rasterize independent SVGs with an explicitly bounded resvg process pool."""
import shutil
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass

from ..core.errors import FactoryError


@dataclass(frozen=True)
class Raster:
    png: bytes
    ms: float


class Resvg:
    def __init__(self, fonts, jobs=4):
        if type(jobs) is not int or not 1 <= jobs <= 32:
            raise FactoryError("E_JOBS", "Expected 1 to 32 jobs")
        self.bin = shutil.which("resvg")
        if self.bin is None:
            raise FactoryError("E_RESVG", "resvg was not found on PATH")
        self.jobs = jobs
        self.flags = ["--use-fonts-dir", str(fonts), "--skip-system-fonts"]
        self.version = self._run(["--version"]).decode().strip()

    def _run(self, flags, data=None):
        try:
            process = subprocess.run([self.bin, *flags], input=data, capture_output=True, timeout=30, check=True)
        except subprocess.CalledProcessError as exc:
            detail = exc.stderr.decode(errors="replace").strip()
            raise FactoryError("E_RESVG", detail or f"resvg exited {exc.returncode}") from exc
        except (subprocess.TimeoutExpired, OSError) as exc:
            raise FactoryError("E_RESVG", str(exc)) from exc
        return process.stdout

    def render(self, data):
        start = time.perf_counter()
        png = self._run([*self.flags, "-", "-c"], data)
        if not png.startswith(b"\x89PNG\r\n\x1a\n"):
            raise FactoryError("E_RESVG", "resvg did not return a PNG")
        return Raster(png, (time.perf_counter() - start) * 1000)

    def batch(self, documents):
        with ThreadPoolExecutor(max_workers=self.jobs) as pool:
            return list(pool.map(self.render, documents))
