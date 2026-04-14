import json
import os
import sys

def load(path):
    if not os.path.exists(path):
        raise RuntimeError(f"Missing coverage export: {path}")
    if os.path.getsize(path) == 0:
        raise RuntimeError(f"Coverage export is empty: {path}")

    try:
        with open(path, "r", encoding="utf-8") as handle:
            data = json.load(handle)
    except json.JSONDecodeError as err:
        raise RuntimeError(f"Invalid JSON in {path}: {err}") from err

    try:
        files = data["data"][0]["files"]
    except (KeyError, IndexError, TypeError) as err:
        raise RuntimeError(f"Unexpected llvm-cov export shape in {path}") from err

    result = []

    for f in files:
        summary = f["summary"]["lines"]
        percent = summary["percent"]
        covered = summary["covered"]
        total = summary["count"]

        result.append({
            "file": f["filename"],
            "percent": percent,
            "missing": total - covered
        })

    return result

try:
    macros = load("data/macros.json")
    borrow = load("data/borrow.json")
except RuntimeError as err:
    print(f"Error: {err}")
    print("Hint: run ./run_coverage.sh, ./merge_profiles.sh, and ./export_coverage.sh first")
    sys.exit(1)

# Combine both
combined = {}

for f in macros + borrow:
    name = f["file"]
    combined.setdefault(name, []).append(f)

ranked = []

for file, entries in combined.items():
    avg_cov = sum(e["percent"] for e in entries) / len(entries)
    total_missing = sum(e["missing"] for e in entries)

    score = (100 - avg_cov) * 0.7 + total_missing * 0.3

    ranked.append((score, file, avg_cov, total_missing))

ranked.sort(reverse=True)

print("\n=== Priority Targets for New Tests ===\n")

for score, file, cov, missing in ranked[:10]:
    print(f"{file}")
    print(f"  coverage: {cov:.2f}%")
    print(f"  missing lines: {missing}")
    print(f"  suggestion: write tests exercising this module\n")