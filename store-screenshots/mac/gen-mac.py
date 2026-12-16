#!/usr/bin/env python3
"""Mac App Store screenshots (2880x1800) in the Stamp Poster style.
Copy comes from rounds/round-1/c-stamp-poster[-lang].html so every language matches the iPhone set.
Raw window captures live in ../mac-raw/. Writes mac/pages/<lang>.html; render with render-mac.mjs."""
import re, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
R1 = os.path.join(HERE, '..', 'rounds', 'round-1')
LANGS = ['en', 'de', 'es', 'fr', 'it', 'ja', 'ko', 'pt', 'zh']
# (raw capture, index of the iPhone poster headline to reuse, alt background)
SLIDES = [
    ('04-tour',      6, False),   # Fly over it in 3D.
    ('01-city-map',  0, True),    # See the city as it was. (archive postcard in the city panel)
    ('03-landmark',  3, False),   # 2,400 landmarks. One passport.
    ('05-campus',    4, True),    # Know the campus before you go.
]
def copy(lang):
    f = os.path.join(R1, 'c-stamp-poster.html' if lang == 'en' else f'c-stamp-poster-{lang}.html')
    t = open(f, encoding='utf-8').read()
    t = t.replace('166', '174')   # city count since 2.24; the iPhone posters still say 166
    return re.findall(r'class="h[^"]*"[^>]*>(.*?)</div>\s*<div class="sub[^"]*"[^>]*>(.*?)</div>', t)
CSS = '''*{box-sizing:border-box;margin:0;padding:0}
html,body{width:2880px;height:calc(1800px*var(--n));background:#000}
:root{--base:#F2743F;--base2:#c4430d;--glow:#ffb08a;--accent:#fff1e2;--ink:#28140b}
.slide{position:relative;width:2880px;height:1800px;overflow:hidden;
 background:radial-gradient(1500px 1100px at 78% 55%,color-mix(in srgb,var(--glow) 55%,transparent),transparent 70%),linear-gradient(160deg,var(--base),var(--base2))}
.slide.alt{background:radial-gradient(1500px 1100px at 75% 55%,#fff,transparent 70%),var(--accent)}
.copy{position:absolute;left:130px;top:0;bottom:0;width:820px;display:flex;flex-direction:column;justify-content:center}
.h{font:800 124px/.95 "Bricolage Grotesque";font-variation-settings:"opsz" 96;letter-spacing:-.05em;color:#fff}
.h em{font-style:normal;display:inline-block;background:var(--accent);color:var(--ink);padding:0 .14em .05em;border-radius:.18em;transform:rotate(-2.5deg);margin-left:-.05em;margin-top:.08em}
.alt .h{color:var(--ink)} .alt .h em{background:var(--ink);color:var(--accent)}
.sub{margin-top:40px;font:500 42px/1.3 "Inter";color:rgba(255,255,255,.92);max-width:720px}
.alt .sub{color:rgba(40,20,11,.8)}
:lang(ja) .h,:lang(zh) .h,:lang(ko) .h{letter-spacing:-.02em;line-height:1.12;font-size:100px}
:lang(ko) .h,:lang(ko) .sub{word-break:keep-all}
:lang(ja) .h em,:lang(zh) .h em,:lang(ko) .h em{white-space:nowrap}
:lang(ja) .h{font-size:84px}
.sub{text-wrap:pretty}
.win{position:absolute;left:1000px;top:50%;width:1760px;transform:translateY(-50%);
 border-radius:26px;box-shadow:0 70px 120px -30px rgba(60,15,0,.55),0 24px 40px -18px rgba(0,0,0,.35),0 0 0 1.5px rgba(0,0,0,.18)}
.win img{display:block;width:100%;border-radius:26px}
.grain{position:absolute;inset:0;pointer-events:none;opacity:.07;mix-blend-mode:overlay;background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='300' height='300'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.85' numOctaves='3'/%3E%3C/filter%3E%3Crect width='300' height='300' filter='url(%23n)'/%3E%3C/svg%3E")}
'''
def page(lang):
    c = copy(lang)
    slides = []
    for raw, i, alt in SLIDES:
        if not os.path.exists(os.path.join(HERE, '..', 'mac-raw', raw + '.png')):
            continue
        h, sub = c[i]
        slides.append(f'<div class="slide{" alt" if alt else ""}"><div class="copy"><div class="h">{h}</div><div class="sub">{sub}</div></div>'
                      f'<div class="win"><img src="../../mac-raw/{raw}.png"></div><div class="grain"></div></div>')
    return (f'<!doctype html><html lang="{lang}" style="--n:{len(slides)}"><head><meta charset="utf-8">'
            '<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500..800&family=Inter:wght@400..700'
            '&family=Noto+Sans+JP:wght@500;800&family=Noto+Sans+KR:wght@500;800&family=Noto+Sans+SC:wght@500;800&display=block" rel="stylesheet">'
            f'<style>{CSS}:lang(ja) .h,:lang(ja) .sub{{font-family:"Noto Sans JP"}}:lang(ko) .h,:lang(ko) .sub{{font-family:"Noto Sans KR"}}:lang(zh) .h,:lang(zh) .sub{{font-family:"Noto Sans SC"}}</style></head><body>'
            + '\n'.join(slides) + '</body></html>')
os.makedirs(os.path.join(HERE, 'pages'), exist_ok=True)
for lang in (sys.argv[1:] or LANGS):
    open(os.path.join(HERE, 'pages', f'{lang}.html'), 'w', encoding='utf-8').write(page(lang))
    print('wrote', lang)
