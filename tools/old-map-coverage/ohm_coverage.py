#!/usr/bin/env python3
"""Counts what OpenHistoricalMap can draw around each city or campus, for
HistoricMap.placesWithoutOldMap (Then & Now and the Time Walk are left out where it's under 100).

For each place: the nine zoom-13 vector tiles around its middle landmark; counts the
features the app draws (land use, water, buildings, streets and railways). Detroit had about
4,000 and Tokyo 11,000 on 14 Dec 2026. Fetches one tile at a time, politely.

Usage (from the repo root):
  python3 tools/old-map-coverage/ohm_coverage.py                 # every city and campus (~30 min)
  python3 tools/old-map-coverage/ohm_coverage.py "Montreal|Dubai" # just these
Prints "count errors name", sorted.
"""
import json, math, time, urllib.request, sys, gzip
def varint(b,i):
    r=s=0
    while True:
        c=b[i]; i+=1; r|=(c&0x7f)<<s; s+=7
        if c<0x80: return r,i
def fields(b):
    i=0
    while i<len(b):
        k,i=varint(b,i); f,t=k>>3,k&7
        if t==0: v,i=varint(b,i)
        elif t==2:
            l,i=varint(b,i); v=b[i:i+l]; i+=l
        elif t==1: v=b[i:i+8]; i+=8
        elif t==5: v=b[i:i+4]; i+=4
        else: raise ValueError(t)
        yield f,v
DRAWN={"landuse_areas","water_areas","water_lines","buildings","transport_lines"}
def count(data):
    if data[:2]==b"\x1f\x8b": data=gzip.decompress(data)
    n=0
    for f,layer in fields(data):
        if f!=3: continue
        name=None; feats=0
        for lf,lv in fields(layer):
            if lf==1: name=lv.decode()
            elif lf==2: feats+=1
        if name in DRAWN: n+=feats
    return n
d=json.load(open("Stamped! A City Passport/Resources/BuildingRegistry.json"))
names=sys.argv[1].split("|") if len(sys.argv)>1 else sorted(d)
results=[]
for city in names:
    pts=[(b["latitude"],b["longitude"]) for b in d[city] if b.get("latitude") is not None]
    lat=sorted(p[0] for p in pts)[len(pts)//2]; lon=sorted(p[1] for p in pts)[len(pts)//2]
    z=13; n=2**z; x=int((lon+180)/360*n); y=int((1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*n)
    total=0; errs=0
    for dx in (-1,0,1):
        for dy in (-1,0,1):
            try:
                r=urllib.request.Request(f"https://vtiles.openhistoricalmap.org/maps/ohm/{z}/{x+dx}/{y+dy}.pbf",headers={"User-Agent":"Stamped-coverage-check/1.0"})
                total+=count(urllib.request.urlopen(r,timeout=30).read())
            except Exception: errs+=1
            time.sleep(0.2)
    results.append((total,errs,city))
    print(f"{total:6d} {errs} {city}", file=sys.stderr, flush=True)
for total,errs,city in sorted(results):
    print(f"{total:6d} {errs} {city}")
