"""Run the local official JSON-Schema-Test-Suite read-only."""
import argparse
import json
import os
import re
from collections import Counter
from decimal import Decimal
from pathlib import Path

from ..core.errors import ARTIFACTS, ROOT, FactoryError, write_json
from ..core.schema import Validator

SUPPORTED_FILES = {
    "additionalProperties", "allOf", "anyOf", "boolean_schema", "const", "defs", "enum",
    "exclusiveMaximum", "exclusiveMinimum", "format", "infinite-loop-detection", "items",
    "maximum", "maxItems", "maxLength", "minimum", "minItems", "minLength", "not", "oneOf",
    "pattern", "patternProperties", "prefixItems", "properties", "ref", "required", "type",
}
OPTIONAL = {"bignum", "ecmascript-regex", "non-bmp-regex"}
UNSUPPORTED = {
    "$anchor", "$dynamicAnchor", "$dynamicRef", "$recursiveAnchor", "$recursiveRef", "$vocabulary",
    "additionalItems", "contains", "contentEncoding", "contentMediaType", "contentSchema",
    "dependencies", "dependentRequired", "dependentSchemas", "disallow", "divisibleBy", "extends",
    "maxContains", "maxProperties", "minContains", "minProperties", "multipleOf",
    "propertyNames", "unevaluatedItems", "unevaluatedProperties", "uniqueItems",
}


def discover():
    configured = os.environ.get("FACTORY2D_SCHEMA_SUITE")
    candidates = ([Path(configured)] if configured else
                  [parent / "research_2d/upstream/json-schema-org__JSON-Schema-Test-Suite" for parent in ROOT.parents])
    for directory in candidates:
        for path in (directory / "tests/draft2020-12", directory / "validation/tests", directory):
            if (path / "type.json").is_file():
                return path
    return None


def compatible(expression):
    # The consolidated suite encodes dialect ranges with ordered lower and upper bounds.
    accepted = True
    for part in expression.split(","):
        op, year = re.fullmatch(r"(<=|=)?([0-9]+)", part).groups()
        year = int(year)
        accepted = 2020 <= year if op == "<=" else 2020 == year if op == "=" else 2020 >= year
        if 2020 <= year:
            break
    return accepted


def unsupported(schema, *, root=True):
    if not isinstance(schema, dict):
        return set()
    reasons = schema.keys() & UNSUPPORTED
    if "$id" in schema and not root:
        reasons.add("nested $id resource")
    if "$ref" in schema:
        ref = schema["$ref"]
        if not (ref == "#" or ref.startswith("#/")):
            reasons.add("non-pointer reference")
    if "if" in schema and ("then" in schema or "else" in schema):
        reasons.add("if/then/else")
    for key in ("allOf", "anyOf", "oneOf", "prefixItems"):
        for child in schema.get(key, []):
            reasons.update(unsupported(child, root=False))
    for key in ("properties", "patternProperties", "$defs", "definitions"):
        for child in schema.get(key, {}).values():
            reasons.update(unsupported(child, root=False))
    for key in ("items", "additionalProperties", "not"):
        reasons.update(unsupported(schema.get(key), root=False))
    return reasons


def evaluate(directory):
    results = {}
    omitted = {}
    failures = []
    skips = []
    for path in sorted(directory.rglob("*.json")):
        relative = path.relative_to(directory)
        supported = (
            len(relative.parts) == 1 and (path.stem in SUPPORTED_FILES or path.stem.startswith("format-"))
            or relative.parent == Path("optional") and path.stem in OPTIONAL
        )
        if not supported:
            reason = "unsupported keyword or optional coverage outside subset"
            if path.stem in {"anchor", "id", "refRemote"}:
                reason = "anchors, URI scopes, or remote references"
            omitted[str(relative)] = reason
            continue
        document = json.loads(path.read_text(), parse_float=Decimal)
        groups = document["tests"] if isinstance(document, dict) else document
        counts = Counter(passed=0, failed=0, skipped=0, other_dialect=0)
        for group in groups:
            cases = group["tests"]
            if not compatible(group.get("compatibility", "3")):
                counts["other_dialect"] += len(cases)
                continue
            reasons = unsupported(group["schema"])
            if "format-assertion" in group.get("tags", []):
                reasons.add("format assertion")
            if group.get("externalSchemas"):
                reasons.add("external schemas")
            if reasons:
                counts["skipped"] += len(cases)
                skips.append({"file": str(relative), "group": group["description"],
                              "count": len(cases), "reasons": sorted(reasons)})
                continue
            try:
                validator = Validator(group["schema"])
            except FactoryError as exc:
                counts["failed"] += len(cases)
                failures.append(f"{relative}: {group['description']}: {exc}")
                continue
            for case in cases:
                valid = not validator.validate(case["data"])
                counts["passed" if valid == case["valid"] else "failed"] += 1
                if valid != case["valid"]:
                    failures.append(f"{relative}: {group['description']}: {case['description']}")
        results[str(relative)] = dict(counts)
    total = {key: sum(result[key] for result in results.values())
             for key in ("passed", "failed", "skipped", "other_dialect")}
    return {"directory": str(directory), "files": results, "skipped_files": omitted,
            "skipped_groups": skips, "failures": failures, "totals": total}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path)
    args = parser.parse_args()
    directory = args.directory or discover()
    if directory is None:
        parser.error("official suite not found; pass a suite directory")
    result = evaluate(directory)
    write_json(ARTIFACTS / "schema-suite.json", result)
    print(json.dumps(result["totals"], sort_keys=True))
    for failure in result["failures"]:
        print(failure)
    raise SystemExit(int(bool(result["failures"] or not result["totals"]["passed"])))
