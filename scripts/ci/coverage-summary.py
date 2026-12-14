#!/usr/bin/env python3
"""Coverage summary from an .xcresult bundle.

  coverage-summary.py TestResults.xcresult            # Markdown: per-target table
  coverage-summary.py TestResults.xcresult --files    # plus every app file, lowest first
  coverage-summary.py TestResults.xcresult --worst 10 # 10 largest app files with the lowest coverage

Uses `xcrun xccov view --report --json` (same data as `--only-targets`).
"""
import json
import subprocess
import sys

APP_TARGET = "Stamped!.app"


def load(path):
    out = subprocess.run(
        ["xcrun", "xccov", "view", "--report", "--json", path],
        check=True, capture_output=True, text=True,
    ).stdout
    return json.loads(out)


def test_counts(path):
    try:
        out = subprocess.run(
            ["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", path],
            check=True, capture_output=True, text=True,
        ).stdout
        s = json.loads(out)
        return (f"**Tests: {s['result']}**: {s['passedTests']} passed, "
                f"{s['failedTests']} failed, {s['skippedTests']} skipped")
    except Exception:
        return None


def pct(x):
    return f"{x * 100:.1f}%"


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    try:
        report = load(args[0])
    except subprocess.CalledProcessError:
        print("## Tests and code coverage\n\nNo coverage data: the build or tests stopped early. See the Run tests step.")
        return
    app = next((t for t in report["targets"] if t["name"] == APP_TARGET), None)
    lines = ["## Tests and code coverage", ""]
    counts = test_counts(args[0])
    if counts:
        lines += [counts, ""]
    if app:
        lines.append(f"**App coverage: {pct(app['lineCoverage'])}** "
                     f"({app['coveredLines']:,} of {app['executableLines']:,} lines in {APP_TARGET})")
    lines += ["", "| Target | Coverage | Lines covered |", "|---|---:|---:|"]
    targets = sorted(report["targets"], key=lambda t: -t["executableLines"])
    for t in targets:
        lines.append(f"| {t['name']} | {pct(t['lineCoverage'])} | "
                     f"{t['coveredLines']:,} / {t['executableLines']:,} |")

    files = app["files"] if app else []

    if "--worst" in args:
        n = int(args[args.index("--worst") + 1])
        # Among the largest files, lowest coverage first.
        big = sorted(files, key=lambda f: -f["executableLines"])[: max(n * 3, 30)]
        worst = sorted(big, key=lambda f: (f["lineCoverage"], -f["executableLines"]))[:n]
        lines += ["", f"### {n} large app files with the lowest coverage", "",
                  "| File | Coverage | Lines |", "|---|---:|---:|"]
        for f in worst:
            lines.append(f"| {f['name']} | {pct(f['lineCoverage'])} | {f['executableLines']:,} |")

    if "--files" in args:
        lines += ["", "### Every app file (lowest coverage first)", "",
                  "| File | Coverage | Lines covered |", "|---|---:|---:|"]
        for f in sorted(files, key=lambda f: (f["lineCoverage"], -f["executableLines"])):
            lines.append(f"| {f['name']} | {pct(f['lineCoverage'])} | "
                         f"{f['coveredLines']:,} / {f['executableLines']:,} |")

    print("\n".join(lines))


if __name__ == "__main__":
    main()
