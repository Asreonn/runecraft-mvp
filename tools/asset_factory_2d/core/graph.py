"""Directed edges point from a consumer to its inputs."""
from collections import defaultdict, deque
from dataclasses import dataclass

from .errors import FactoryError


@dataclass(frozen=True)
class Edge:
    source: str
    target: str
    kind: str
    path: str = ""


class Graph:
    def __init__(self):
        self.nodes = set()
        self.edges = defaultdict(list)
        self.reverse = defaultdict(set)

    def add(self, source, target, kind, path=""):
        self.nodes.update((source, target))
        self.edges[source].append(Edge(source, target, kind, path))
        self.reverse[target].add(source)

    def order(self):
        """Iterative DFS keeps diagnostics usable for long chains."""
        done = set()
        result = []
        for start in sorted(self.nodes):
            if start in done:
                continue
            stack = [start]
            active = {start}
            children = [iter(self.edges[start])]
            while stack:
                edge = next(children[-1], None)
                if edge is None:
                    node = stack.pop()
                    active.remove(node)
                    done.add(node)
                    result.append(node)
                    children.pop()
                elif edge.target in active:
                    cycle = [*stack[stack.index(edge.target):], edge.target]
                    raise FactoryError("E_CYCLE", " -> ".join(cycle), edge.path, id=edge.source)
                elif edge.target not in done:
                    stack.append(edge.target)
                    active.add(edge.target)
                    children.append(iter(self.edges[edge.target]))
        return result

    def closure(self, nodes):
        found = set(nodes)
        pending = deque(sorted(found))
        while pending:
            node = pending.popleft()
            neighbors = self.reverse.get(node, set()) - found
            found.update(neighbors)
            pending.extend(sorted(neighbors))
        return found
