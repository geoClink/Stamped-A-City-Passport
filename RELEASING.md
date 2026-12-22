# Releasing Stamped

Preview first (standard 23): every build is tried from TestFlight before it goes to the App Store.

1. Work on a `george/...` branch, open a pull request, merge it when the tests pass.
2. Bump the version and build in Xcode (app and widget must match), archive, and upload to App
   Store Connect.
3. Install that build from **TestFlight** on a real iPhone (and the Vision Pro for visionOS
   changes). Walk the main flow: open a city, collect a stamp, the passport, settings. The tip
   jar uses Apple's sandbox in TestFlight, so no real money moves.
4. Only then attach the same build to the App Store version and submit:
   `~/squishy-build/.venv/bin/python3 scripts/release_check.py` first (read-only), and once more
   after release.

Never submit a build that was not opened from TestFlight first.
