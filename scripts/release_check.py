#!/usr/bin/env python3
"""Release check (section 8 standard 13, 2026-12-21). Read-only: GET calls to App Store Connect only.

Fails when:
- the app and widget versions in the project differ, or the version isn't above what's live
- a version being prepared has an empty or placeholder ("TODO") What's New in any language
- the standards script finds a problem (copy, large text, privacy page)

Run with a Python that has PyJWT, e.g.:  ~/squishy-build/.venv/bin/python3 scripts/release_check.py
Manual steps it can't do are printed at the end (VoiceOver on a device, slow connection, screenshots).
"""
import json, os, re, subprocess, sys, time, urllib.request

APP_ID = "6759680336"
KEY_ID = "K9QM6C88P5"
ISSUER = "d2514eb9-1b53-40fa-8a28-c685ad3bed94"
KEY_PATH = os.path.expanduser(f"~/.appstoreconnect/private_keys/AuthKey_{KEY_ID}.p8")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PBX = os.path.join(ROOT, "Stamped! A City Passport.xcodeproj", "project.pbxproj")


def vtuple(v):
    return tuple(int(x) for x in v.split("."))


def main():
    problems = []
    pbx = open(PBX, encoding="utf-8").read()
    versions = set(re.findall(r"MARKETING_VERSION = ([0-9.]+);", pbx)) - {"1.0"}  # 1.0 = DetroitDownloader/AVP tools
    builds = set(re.findall(r"CURRENT_PROJECT_VERSION = ([0-9]+);", pbx)) - {"1"}
    if len(versions) != 1 or len(builds) != 1:
        problems.append(f"project versions differ between targets: {sorted(versions)} build {sorted(builds)}")
    version = max(versions, key=vtuple)
    print(f"project: {version} ({max(builds, key=int)})")

    try:
        import jwt
    except ImportError:
        print("PyJWT missing: App Store Connect not checked")
        jwt = None
    if jwt and os.path.exists(KEY_PATH):
        token = jwt.encode({"iss": ISSUER, "exp": int(time.time()) + 600, "aud": "appstoreconnect-v1"},
                           open(KEY_PATH).read(), algorithm="ES256", headers={"kid": KEY_ID})

        def get(path):
            req = urllib.request.Request("https://api.appstoreconnect.apple.com" + path,
                                         headers={"Authorization": "Bearer " + token})
            return json.load(urllib.request.urlopen(req))

        for platform in ("IOS", "MAC_OS", "VISION_OS"):
            data = get(f"/v1/apps/{APP_ID}/appStoreVersions?filter[platform]={platform}&limit=5"
                       "&fields[appStoreVersions]=versionString,appStoreState")["data"]
            live = [v for v in data if v["attributes"]["appStoreState"] == "READY_FOR_SALE"]
            if live:
                lv = live[0]["attributes"]["versionString"]
                print(f"{platform}: live {lv}")
                if vtuple(version) <= vtuple(lv):
                    problems.append(f"{platform}: project version {version} is not above live {lv}; bump it before the next build")
            for v in data:
                state = v["attributes"]["appStoreState"]
                if state in ("READY_FOR_SALE", "REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE"):
                    continue
                locs = get(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations"
                           "?fields[appStoreVersionLocalizations]=locale,whatsNew&limit=50")["data"]
                for loc in locs:
                    text = (loc["attributes"].get("whatsNew") or "").strip()
                    if not text or "TODO" in text:
                        problems.append(f"{platform} {v['attributes']['versionString']} ({state}) {loc['attributes']['locale']}: "
                                        f"What's New is {'empty' if not text else 'a placeholder'}")

    std = subprocess.run([sys.executable, os.path.join(ROOT, "scripts", "check_standards.py")], capture_output=True, text=True)
    if std.returncode:
        problems.append("check_standards.py failed:\n" + std.stdout)

    for p in problems:
        print("FAIL", p)
    print("\nManual before release (record date + result in CHANGELOG.md):\n"
          "- VoiceOver on a real iPhone: open a city, stamp a landmark, open the passport, take the quiz\n"
          "- One run on a slow connection (Settings > Developer > Network Link Conditioner, 3G)\n"
          "- Store screenshots and the website's version labels match this build")
    print(f"\n{len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
