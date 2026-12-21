#!/usr/bin/env python3
"""Section 8 standards that read the source folder (simulator tests can't), 2026-12-21.

- copy: no "!" (the "Stamped!" brand mark aside) and no hype words in text written straight
  into views, in any language's strings files
- large text: no .lineLimit(1) / .minimumScaleFactor below 1 outside share cards; use
  .dsTextFit(), which wraps and never shrinks at accessibility sizes
- privacy: every outside service the Swift code calls is named on the privacy page
  (portfolio repo, stamped-privacy.html); a new domain fails until it is classified below

Run: python3 scripts/check_standards.py   (exit 1 on any problem)
"""
import os, re, sys, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(ROOT, "Stamped! A City Passport")
PRIVACY = os.path.join(os.path.dirname(ROOT), "GithubProjects", "portfolio", "stamped-privacy.html")

HYPE = ["amazing", "awesome", "incredible", "ultimate", "revolutionary", "world-class", "seamless",
        "effortless", "exclusive", "unbelievable", "game-changer", "best-ever"]

# Every outside service the app contacts, and the words the privacy page uses for it
CONTACTED = {
    "wikipedia.org": "Wikipedia", "wikimedia.org": "Wikimedia", "wikidata.org": "Wikidata", "unesco.org": "UNESCO",
    "apple.com": "WeatherKit", "frankfurter.app": "Frankfurter", "ticketmaster.com": "Ticketmaster", "seatgeek.com": "SeatGeek",
    "loc.gov": "Library of Congress", "si.edu": "Smithsonian", "dp.la": "Digital Public Library of America",
    "europeana.eu": "Europeana", "getty.edu": "Getty", "rijksmuseum.nl": "Rijksmuseum", "archive.org": "Internet Archive",
    "oclc.org": "OCLC", "openhistoricalmap.org": "OpenHistoricalMap", "data.gov": "College Scorecard", "ed.gov": "College Scorecard",
    "trumba.com": "Trumba", "libcal.com": "LibCal", "houstonlibrary.org": "library calendars", "librarieshawaii.org": "library calendars",
    "museumofmiami.org": "event calendars", "lyft.com": "Lyft", "nextbike.net": "nextbike", "freesound.org": "Freesound",
    # Partner links (opened in the browser), named under Partner Links
    "booking.com": "Booking.com", "hotels.com": "Hotels.com", "expedia.com": "Expedia", "getyourguide.com": "GetYourGuide",
    "prf.hn": "Partnerize", "tkqlhce.com": "CJ",
}
# Links the app only opens in the browser or shows as a source; the app itself never calls them
LINK_ONLY = {"viator.com", "vrbo.com", "opentable.com", "openstreetmap.org", "nps.gov", "nypl.org",
             "detroitpubliclibrary.org", "paris.fr", "georgeclinkscalesdev.com", "mitadmissions.org", "visittrinity.ie"}
UNIVERSITIES_ABROAD = {"aalto.fi", "kuleuven.be", "mcgill.ca", "ubc.ca", "utoronto.ca", "uc.pt", "unam.mx", "unipd.it",
                       "usal.es", "uu.se", "sorbonne.fr"}


def is_university(d):
    return d.endswith(".edu") or ".ac." in d or d.endswith(".edu.au") or d in UNIVERSITIES_ABROAD


def registrable(host):
    p = host.lower().split(".")
    if len(p) > 2 and len(p[-1]) == 2 and p[-2] in ("co", "ac", "org", "com", "edu", "gov", "net"):
        return ".".join(p[-3:])
    return ".".join(p[-2:])


def swift_files():
    return [f for f in glob.glob(os.path.join(APP, "**", "*.swift"), recursive=True)]


def without_brand(s):
    return re.sub(r"(?i)stamped!", "", s)


def main():
    problems = []
    literal = re.compile(r'(?:Text|String\(localized:|Label|Button|title:|message:)\(?\s*"((?:[^"\\]|\\.)*)"')
    hype = re.compile(r"(?i)\b(" + "|".join(map(re.escape, HYPE)) + r")\b")
    domains = set()
    for f in swift_files():
        text = open(f, encoding="utf-8").read()
        name = os.path.relpath(f, APP)
        for m in re.finditer(r"https://([a-zA-Z0-9.-]+\.[a-z]{2,})", text):
            domains.add(registrable(m.group(1)))
        if "ShareCard" not in name and name != "Models/Design.swift":
            for m in re.finditer(r"\.lineLimit\(1\)|\.minimumScaleFactor\(0", text):
                problems.append(f"{name}: {m.group(0)}... shrinks or cuts text at large sizes, use .dsTextFit()")
        if name == "Models/Model.swift":  # local greetings ("¡Hola!", "Ciao!") are content
            continue
        for m in literal.finditer(text):
            v = m.group(1)
            if "!" in without_brand(v):
                problems.append(f'{name}: "{v}" has an exclamation mark')
            if hype.search(v):
                problems.append(f'{name}: "{v}" uses a hype word')

    for d in sorted(domains):
        if d not in CONTACTED and d not in LINK_ONLY and not is_university(d):
            problems.append(f"{d} is new: name it on stamped-privacy.html and add it to CONTACTED, or to LINK_ONLY if the app only opens it")

    if os.path.exists(PRIVACY):
        html = open(PRIVACY, encoding="utf-8").read()
        for d, words in CONTACTED.items():
            if d in domains and words not in html:
                problems.append(f"stamped-privacy.html doesn't name {words} ({d})")
        for words in ("campus event calendars", "3D scans you share", "Apple Intelligence"):
            if words not in html:
                problems.append(f'stamped-privacy.html is missing "{words}"')
    else:
        print(f"note: {PRIVACY} not found, privacy page not checked")

    for p in problems:
        print("FAIL", p)
    print(f"{len(domains)} outside domains, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
