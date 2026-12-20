# Store images

- **`live/`** shows exactly what the App Store has right now, in English. It's rebuilt from App Store Connect, not edited by hand.
  - `<platform>-on-sale/` is what shoppers see today.
  - `<platform>-in-progress/` is the next version, in review or not yet submitted.
  - `live/MANIFEST.md` gives each set's version, state and the source folder it came from.
  - To rebuild it after an upload or an approval, run `~/squishy-build/play-venv/bin/python -I ~/squishy-build/store_live.py`.
- **`archive/<version>/`** holds sets that have been replaced. Move a source folder here once nothing in `live/` comes from it.
- **Everything else** is work: `engine`, `templates`, `rounds`, `screens`, `assets`, and the folders the renderers write into (`final-…`, `out-…`). Render scripts point at these paths, so don't rename them without updating the scripts.
- Google Play images are listed in the Play Console. Tally's come from `final-ruler-126/android-*`, and Squishy's from `out-play/<lang>/`.
