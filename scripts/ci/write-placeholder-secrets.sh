#!/bin/bash
# Writes placeholder copies of the gitignored files the app needs to build,
# so tests can run from a fresh clone (CI) without any real API keys.
# Never overwrites a file that already exists.
set -euo pipefail
cd "$(dirname "$0")/../.."

EMPTY_PLIST='<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict/>
</plist>'

# Main app Info.plist (INFOPLIST_FILE). Xcode adds the rest from build settings
# (GENERATE_INFOPLIST_FILE = YES). API key entries stay absent, so the
# key-reading services return nil and make no network calls.
if [ ! -f "Stamped--A-City-Passport-Info.plist" ]; then
  printf '%s\n' "$EMPTY_PLIST" > "Stamped--A-City-Passport-Info.plist"
  echo "Wrote placeholder Stamped--A-City-Passport-Info.plist"
fi
# Secrets.plist files are optional: Secrets.swift returns nil when missing.

# The app target lists two gitignored model files as resources. They are
# empty (0 bytes) on the release Mac too and nothing loads them, so empty
# stand-ins are enough for the build.
mkdir -p Packages/output
for f in Packages/output/detroit.usdz Packages/output/detroit.obj; do
  [ -f "$f" ] || { : > "$f"; echo "Wrote empty $f"; }
done
