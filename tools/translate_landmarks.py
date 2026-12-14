#!/usr/bin/env python3
"""
translate_landmarks.py — translate landmark descriptions and styles with Claude

Reads   Stamped! A City Passport/Resources/BuildingRegistry.json (English)
Writes  Stamped! A City Passport/{lang}.lproj/LandmarkText.json

    { "chi-11": { "description": "…", "buildingStyle": "…", "source": "3f9a…" }, … }

"source" is a short hash of the English text the entry was translated from. A run only
translates landmarks that are new or whose English changed since, so adding a few
landmarks in a release costs a few cents, not the whole registry.

The English stays the app's source of truth: Listen (recorded English audio, matched to the
exact English text) and Ask the building keep using it. Only the screens that show the text
read these files, and fall back to English for anything missing.

Small runs (up to SYNC_LIMIT landmarks) are sent right away. Bigger runs go to the Message
Batches API at half price; most finish within an hour. The batch id is kept in
tools/.landmark-batch-{lang}.json, so if the script is stopped, running it again picks the
same batch back up instead of paying twice.

Setup (once):
    python3 -m venv ~/.venvs/stamped-translate && ~/.venvs/stamped-translate/bin/pip install anthropic
    ant auth login            # or set ANTHROPIC_API_KEY
Run:
    ~/.venvs/stamped-translate/bin/python tools/translate_landmarks.py de          # one language
    ~/.venvs/stamped-translate/bin/python tools/translate_landmarks.py de es fr    # several
    ~/.venvs/stamped-translate/bin/python tools/translate_landmarks.py all
Options:
    --limit N     translate at most N landmarks (for trying it out)
    --now         send right away instead of as a batch, whatever the size
"""

import argparse
import hashlib
import json
import sys
import time
from pathlib import Path

import anthropic

ROOT = Path(__file__).resolve().parent
APP = ROOT.parent / "Stamped! A City Passport"
REGISTRY = APP / "Resources" / "BuildingRegistry.json"

MODEL = "claude-opus-5-5"
LANGUAGES = {"de": "German", "es": "Spanish (Spain)", "fr": "French", "it": "Italian",
             "ja": "Japanese", "ko": "Korean", "pt": "Portuguese (Brazil)", "zh-Hans": "Simplified Chinese"}

DESCRIPTIONS_PER_REQUEST = 25
STYLES_PER_REQUEST = 120
SYNC_LIMIT = 50
# Values the app treats as "no style" (Building.knownStyle): never translated
NOT_A_STYLE = {"", "unknown"}

SCHEMA = {
    "type": "object",
    "properties": {"items": {"type": "array", "items": {
        "type": "object",
        "properties": {"id": {"type": "string"}, "text": {"type": "string"}},
        "required": ["id", "text"], "additionalProperties": False}}},
    "required": ["items"], "additionalProperties": False,
}


def system_prompt(language: str) -> str:
    return f"""You translate text for Stamped! A City Passport, a travel app about landmark buildings, from English into {language}.

You get a JSON list of items, each with an id and English text. Return every item with the same id and its translation, nothing left out.

- Write the way a good {language} travel guide would: natural, clear, not word for word.
- Building, place and people names: use the name readers of {language} know (for example an established exonym such as "Kölner Dom" or "Tour Eiffel"); otherwise keep the original name. Do not translate film, show or team names that are normally left in English.
- Keep every fact, number, date and measurement exactly as given. Do not add, drop or explain anything.
- Architectural styles: use the established art-history term in {language} (for example in German "Gothic Revival" is "Neugotik", "Beaux-Arts" stays "Beaux-Arts", "Art Deco" is "Art déco"). Keep a short style label short; keep "/" between styles.
- Return plain text only: no quotation marks around the translation, no notes."""


def source_hash(building: dict) -> str:
    text = building["description"] + "␞" + building.get("buildingStyle", "")
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def has_style(building: dict) -> bool:
    return building["buildingStyle"].strip().lower() not in NOT_A_STYLE


def request_params(language: str, items: list[tuple[str, str]], kind: str) -> dict:
    payload = json.dumps([{"id": i, "text": t} for i, t in items], ensure_ascii=False)
    what = "architectural style labels" if kind == "style" else "landmark descriptions"
    return {
        "model": MODEL,
        "max_tokens": 16000,
        "output_config": {"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
        "system": [{"type": "text", "text": system_prompt(language), "cache_control": {"type": "ephemeral"}}],
        "messages": [{"role": "user", "content": f"Translate these {what}:\n{payload}"}],
    }


def parse(message, expected: list[str]) -> dict[str, str]:
    """The translations from one reply, keyed by id; anything missing is left for the next run."""
    if message.stop_reason != "end_turn":
        print(f"    skipped a request: stop_reason {message.stop_reason}")
        return {}
    text = next((b.text for b in message.content if b.type == "text"), "")
    try:
        items = json.loads(text)["items"]
    except (ValueError, KeyError):
        print("    skipped a request: reply was not valid JSON")
        return {}
    wanted = set(expected)
    return {it["id"]: it["text"].strip() for it in items if it["id"] in wanted and it["text"].strip()}


def build_requests(language: str, todo: list[dict]):
    """Returns ({custom_id: (params, ids it covers)}, styles). Style items use 'style:<n>' ids."""
    requests = {}
    styles = sorted({b["buildingStyle"] for b in todo if has_style(b)})
    for n, start in enumerate(range(0, len(styles), STYLES_PER_REQUEST)):
        items = [(f"style:{start + k}", s) for k, s in enumerate(styles[start:start + STYLES_PER_REQUEST])]
        requests[f"styles-{n}"] = (request_params(language, items, "style"), [i for i, _ in items])
    for n, start in enumerate(range(0, len(todo), DESCRIPTIONS_PER_REQUEST)):
        items = [(b["id"], b["description"]) for b in todo[start:start + DESCRIPTIONS_PER_REQUEST]]
        requests[f"desc-{n}"] = (request_params(language, items, "description"), [i for i, _ in items])
    return requests, styles


def run_now(client, requests) -> dict[str, str]:
    out = {}
    for custom_id, (params, ids) in requests.items():
        out.update(parse(client.messages.create(**params), ids))
        print(f"  {custom_id}: done")
    return out


def run_batch(client, requests, state_path: Path) -> dict[str, str]:
    state = json.loads(state_path.read_text()) if state_path.exists() else None
    if state and set(state["custom_ids"]) == set(requests):
        batch_id = state["batch_id"]
        print(f"  picking up batch {batch_id}")
    else:
        batch = client.messages.batches.create(requests=[
            {"custom_id": cid, "params": params} for cid, (params, _) in requests.items()])
        batch_id = batch.id
        state_path.write_text(json.dumps({"batch_id": batch_id, "custom_ids": sorted(requests)}))
        print(f"  sent batch {batch_id} ({len(requests)} requests)")
    while True:
        batch = client.messages.batches.retrieve(batch_id)
        if batch.processing_status == "ended":
            break
        c = batch.request_counts
        print(f"  waiting: {c.succeeded} done, {c.processing} processing", flush=True)
        time.sleep(60)
    out = {}
    for result in client.messages.batches.results(batch_id):
        if result.custom_id not in requests:
            continue
        if result.result.type == "succeeded":
            out.update(parse(result.result.message, requests[result.custom_id][1]))
        else:
            print(f"    {result.custom_id}: {result.result.type}")
    state_path.unlink(missing_ok=True)
    return out


def run(lproj: str, limit: int | None, now: bool) -> None:
    language = LANGUAGES[lproj]
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    buildings = {b["id"]: {**b, "city": city} for city, items in registry.items() for b in items}
    out_path = APP / f"{lproj}.lproj" / "LandmarkText.json"
    existing = json.loads(out_path.read_text(encoding="utf-8")) if out_path.exists() else {}

    # Keep entries that are still current; drop landmarks no longer in the registry
    done = {i: e for i, e in existing.items() if i in buildings and e.get("source") == source_hash(buildings[i])}
    todo = [b for i, b in buildings.items() if i not in done][:limit]
    print(f"{lproj}: {len(done)} current, {len(todo)} to translate", flush=True)
    if todo:
        client = anthropic.Anthropic()
        requests, styles = build_requests(language, todo)
        if now or len(todo) <= SYNC_LIMIT:
            got = run_now(client, requests)
        else:
            got = run_batch(client, requests, ROOT / f".landmark-batch-{lproj}.json")
        style_map = {s: got[f"style:{k}"] for k, s in enumerate(styles) if f"style:{k}" in got}
        missing = 0
        for b in todo:
            text = got.get(b["id"])
            if text is None or (has_style(b) and b["buildingStyle"] not in style_map):
                missing += 1  # left out; the next run tries it again
                continue
            entry = {"description": text, "source": source_hash(b)}
            if has_style(b):
                entry["buildingStyle"] = style_map[b["buildingStyle"]]
            done[b["id"]] = entry
        print(f"  {len(todo) - missing} translated, {missing} left for the next run")

    # Names: "name" is kept only when it differs from the English; "nameOf" is the English
    # name it was made from, so renaming a landmark asks again
    name_todo = [b for b in buildings.values() if b["id"] in done and done[b["id"]].get("nameOf") != b["name"]][:limit]
    if name_todo:
        client = anthropic.Anthropic()
        got = translate_names(client, language, [(b["id"], b["name"], b["city"]) for b in name_todo], "landmark")
        for b in name_todo:
            if b["id"] not in got:
                continue
            entry = done[b["id"]]
            entry.pop("name", None)
            if got[b["id"]] != b["name"]:
                entry["name"] = got[b["id"]]
            entry["nameOf"] = b["name"]
        print(f"  names: {len(got)} of {len(name_todo)} done")
    out_path.write_text(json.dumps(dict(sorted(done.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    translate_city_names(lproj)


# MARK: - Names

NAMES_PER_REQUEST = 150


def names_prompt(language: str, kind: str) -> str:
    what = ("landmark names (each with its city)" if kind == "landmark"
            else "names of cities, regions and universities")
    return f"""You give the {language} names of {what} for Stamped! A City Passport, a travel app, as they would appear in a {language} travel guide.

You get a JSON list of items with an id, the English name and sometimes context. Return every item with the same id and its {language} name.

- Use the established name readers of {language} know, such as the title of the {language} Wikipedia article (for example "Kölner Dom", "Torre Eiffel", "東京タワー", "ハーバード大学", "München").
- If there is no established {language} name: in Japanese, Korean and Chinese, write the name the usual way for that language (transliterate the proper name, translate generic words such as Station, Museum, Bridge, Cathedral, University); in other languages, keep the original name, translating only a generic word when guidebooks normally do.
- Keep brand-like and proper names that are normally left as they are (stadium sponsor names, hotel and shop names, "Wrigley Field").
- Translate the whole name and keep every part of it: a part in parentheses stays (translated) in parentheses, and words such as Gatehouse, Tower, Wing, Main Building or Headquarters stay. Never shorten it to a broader place or swap in a different building's name.
- Keep the short everyday form: "New York" stays the city name, not "New York City"; do not add the country or state.
- Return only the name, without the city or notes."""


def translate_names(client, language: str, items: list[tuple[str, str, str | None]], kind: str) -> dict[str, str]:
    """{id: name}, sent right away (a whole language is only a few requests)."""
    from concurrent.futures import ThreadPoolExecutor
    chunks = [items[i:i + NAMES_PER_REQUEST] for i in range(0, len(items), NAMES_PER_REQUEST)]

    def one(chunk):
        payload = json.dumps([{"id": i, "text": n, **({"city": c} if c else {})} for i, n, c in chunk], ensure_ascii=False)
        params = {
            "model": MODEL, "max_tokens": 16000,
            "output_config": {"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
            "system": [{"type": "text", "text": names_prompt(language, kind), "cache_control": {"type": "ephemeral"}}],
            "messages": [{"role": "user", "content": f"Give the {language} names:\n{payload}"}],
        }
        return parse(client.messages.create(**params), [i for i, _, _ in chunk])

    out = {}
    with ThreadPoolExecutor(max_workers=6) as pool:
        for got in pool.map(one, chunks):
            out.update(got)
    return out


CITY_NAMES = "CityNames.strings"


def city_names() -> list[str]:
    """Every City case's English name (its raw value) from Model.swift."""
    import re
    source = (APP / "Models" / "Model.swift").read_text(encoding="utf-8")
    start = source.index("public enum City:")
    return re.findall(r'= "([^"]+)"', source[start:source.index("var id: String", start)])


def translate_city_names(lproj: str) -> None:
    """{lang}.lproj/CityNames.strings: "English name" = "Local name"; (looked up by City.displayName)."""
    import re
    path = APP / f"{lproj}.lproj" / CITY_NAMES
    existing = {}
    if path.exists():
        for key, value in re.findall(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$', path.read_text(encoding="utf-8"), re.M):
            existing[key.replace('\\"', '"')] = value.replace('\\"', '"')
    names = city_names()
    todo = [n for n in names if n not in existing]
    if todo:
        got = translate_names(anthropic.Anthropic(), LANGUAGES[lproj], [(n, n, None) for n in todo], "city")
        existing.update(got)
        print(f"  city names: {len(got)} of {len(todo)} done")
    esc = lambda s: s.replace("\\", "\\\\").replace('"', '\\"')
    lines = [f'"{esc(n)}" = "{esc(existing[n])}";' for n in names if n in existing]
    path.write_text("/* City, region and university names (tools/translate_landmarks.py) */\n" + "\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("languages", nargs="*", default=["de"])
    parser.add_argument("--limit", type=int)
    parser.add_argument("--now", action="store_true")
    args = parser.parse_args()
    langs = list(LANGUAGES) if args.languages == ["all"] else args.languages
    for lang in langs:
        if lang not in LANGUAGES:
            sys.exit(f"unknown language {lang}; use one of {', '.join(LANGUAGES)} or all")
        run(lang, args.limit, args.now)
