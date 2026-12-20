#!/usr/bin/env python3
"""Fails if hard-coded design values appear in the app: padding, stack spacing, corner radii,
symbol font sizes, frame sizes, raw colors, opacities, animation curves or raw UIKit haptics must come from DS (Models/Design.swift).
Same rules and allowlist as StampedTests/DesignTokenGuardTests.swift (which skips when the
simulator can't read the Mac's Documents folder). Run from anywhere: python3 scripts/check_design_tokens.py"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ["Stamped! A City Passport", "Tally-AVP"]
ALL = {"padding", "spacing", "radius", "font", "color", "haptic", "opacity", "motion", "frame"}
ALLOW = [  # path fragment, rules, why
    ("Models/Design.swift", ALL, "the design system itself"),
    ("Managers/HapticManager.swift", {"haptic"}, "the haptics engine behind DS.Haptics"),
    ("ShareCard/", {"font"}, "fixed-size rendered image; text must not scale"),
    ("History/HistoricMap.swift", {"color", "opacity", "frame"}, "drawn old-map palette"),
    ("CityExplore/CityExploreView.swift", {"color"}, "3D lighting and sky"),
    ("Models/CampusExtras.swift", {"color"}, "school colors from data"),
    ("Tally-AVP/PastImmersiveView.swift", {"color"}, "RealityKit material"),
]
LINE_ALLOW = [  # line fragment, rule, why
    (".easeInOut(duration: duration)", "motion", "map camera flights: the length comes from the distance flown"),
    (".linear(duration: step)", "motion", "map camera flights: the length comes from the distance flown"),
]
ARGS = {
    "padding": re.compile(r"\.padding\(([^()]*)\)"),
    "opacity": re.compile(r"\.opacity\(([^()]*)\)"),
    "frame": re.compile(r"\.frame\(([^()]*(?:\([^()]*\)[^()]*)*)\)"),
    "spacing": re.compile(r"\bspacing:\s*([^,){]+)"),
    "radius": re.compile(r"(?:cornerRadius:\s*([^,)]+)|\.cornerRadius\(([^()]*)\))"),
}
WHOLE = {
    "font": re.compile(r"\.font\(\.system\(size:\s*\d"),
    "color": re.compile(r"\b(?:UI|CG)?Color\((?:red|white):"),
    "haptic": re.compile(r"UI(?:Impact|Notification|Selection)FeedbackGenerator"),
    "motion": re.compile(r"withAnimation\s*\{|(?<!timingFunction: )(?<![\w.])\.(?:spring|easeIn|easeOut|easeInOut|linear|snappy|bouncy|smooth|interpolatingSpring|interactiveSpring)\b"),
}
NUM = re.compile(r"(?<![\w.])-?\d+(?:\.\d+)?(?![\w.])")
# Opacity: only see-through levels count; 0 and 1 (hidden, shown) stay plain numbers.
FRACTION = re.compile(r"(?<![\w.])0?\.\d*[1-9]\d*(?![\w.])")

problems = []
for folder in FOLDERS:
    for dp, _, files in os.walk(os.path.join(ROOT, folder)):
        for f in files:
            if not f.endswith(".swift"):
                continue
            path = os.path.relpath(os.path.join(dp, f), ROOT)
            allowed = set().union(*[r for frag, r, _ in ALLOW if frag in path] or [set()])
            for i, line in enumerate(open(os.path.join(dp, f), encoding="utf-8"), 1):
                if line.strip().startswith("//"):
                    continue
                for rule, rx in WHOLE.items():
                    if rule in allowed or any(frag in line and r == rule for frag, r, _ in LINE_ALLOW):
                        continue
                    if rx.search(line):
                        problems.append(f"{path}:{i} {rule}: {line.strip()}")
                for rule, rx in ARGS.items():
                    if rule in allowed:
                        continue
                    for m in rx.finditer(line):
                        for args in filter(None, m.groups()):
                            for n in (FRACTION if rule == "opacity" else NUM).finditer(args):
                                if args[:n.start()].rstrip().endswith(("*", "/")) or (rule == "frame" and float(n.group()) == 0):
                                    continue
                                problems.append(f"{path}:{i} {rule}: {line.strip()}")
if problems:
    print("Use DS tokens (Models/Design.swift) instead of hard-coded values:")
    print("\n".join(problems))
    sys.exit(1)
print("No hard-coded design values.")
