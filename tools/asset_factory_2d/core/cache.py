"""Content-addressed artifacts and incremental build state."""
import fcntl
import hashlib
from contextlib import contextmanager

from .errors import atomic_write, canonical, read_json, write_json


def digest(data):
    return hashlib.sha256(data).hexdigest()


class Cache:
    def __init__(self, directory):
        self.directory = directory
        self.store = directory / "cache"
        self.index = self.store / "index.json"
        self.manifest = directory / "build_manifest.json"

    @contextmanager
    def lock(self, name):
        self.directory.mkdir(parents=True, exist_ok=True)
        with (self.directory / f".{name}.lock").open("a") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX)
            yield

    @staticmethod
    def key(spec, *, format, size, scale, renderer, resvg, fonts, images):
        return digest(canonical({
            "spec": spec, "format": format, "size": [float(dim) for dim in size], "scale": float(scale),
            "renderer": renderer, "resvg": resvg, "fonts": fonts, "images": images,
        }))

    def path(self, key, extension):
        return self.store / key[:2] / f"{key}.{extension}"

    def get(self, key, extension, record):
        if not record or record.get("format") != extension:
            return None
        try:
            blob = self.path(key, extension).read_bytes()
        except FileNotFoundError:
            return None
        return blob if digest(blob) == record["sha256"] else None

    def put(self, key, extension, data):
        atomic_write(self.path(key, extension), data)

    def record(self, entries):
        if not entries:
            return
        with self.lock("index"):
            index = self.read_index()
            index.update(entries)
            write_json(self.index, index)

    def read_index(self):
        return read_json(self.index) if self.index.exists() else {}

    def read_manifest(self):
        return read_json(self.manifest) if self.manifest.exists() else {}

    @staticmethod
    def snapshot(registry, previous, root):
        nodes = {id: digest(source.payload) for id, source in registry.sources.items()}
        for name, entry in registry.tokens.entries.items():
            nodes["@" + name] = digest(canonical([entry.kind, entry.raw, entry.layer]))
        reverse = {target: set(sources) for target, sources in registry.graph.reverse.items()}
        if registry.rules is not None:
            nodes["design_rules"] = digest(registry.rules)
            reverse["design_rules"] = set(registry.sources)
        for id, record in previous.get("assets", {}).items():
            if id not in registry.sources:
                continue
            for name in record["files"]:
                try:
                    path = (root / name).resolve()
                    data = path.read_bytes() if path.is_relative_to(root) else b""
                    nodes["file:" + name] = digest(data)
                except FileNotFoundError:
                    pass
                reverse.setdefault("file:" + name, set()).add(id)
        return nodes, reverse

    @staticmethod
    def affected(registry, previous, nodes, reverse):
        before = previous.get("inputs", {})
        frontier = {node for node in nodes.keys() | before.keys() if nodes.get(node) != before.get(node)}
        changed = set(frontier)
        old_reverse = previous.get("reverse", {})
        while frontier:
            target = frontier.pop()
            new = (reverse.get(target, set()) | set(old_reverse.get(target, []))) - changed
            changed.update(new)
            frontier.update(new)
        return (changed | set(previous.get("pending", []))) & registry.sources.keys()
