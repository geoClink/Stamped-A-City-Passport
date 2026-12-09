// node render-mac.mjs [lang ...] → mac/out/<lang>/01.png … (2880x1800)
import { chromium } from '../engine/node_modules/playwright-core/index.mjs';
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL, fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url));
const langs = process.argv.slice(2).length ? process.argv.slice(2) : ['en','de','es','fr','it','ja','ko','pt','zh'];
const b = await chromium.launch({ channel: 'chrome' });
for (const lang of langs) {
  const p = await b.newPage({ viewport: { width: 2880, height: 1800 } });
  await p.goto(pathToFileURL(path.join(here, 'pages', `${lang}.html`)).href, { waitUntil: 'networkidle' });
  await p.evaluate(() => document.fonts.ready);
  const out = path.join(here, 'out', lang); fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
  const n = await p.evaluate(() => document.querySelectorAll('.slide').length);
  for (let i = 0; i < n; i++) await p.screenshot({ path: path.join(out, `${String(i + 1).padStart(2, '0')}.png`), fullPage: true, clip: { x: 0, y: i * 1800, width: 2880, height: 1800 } });
  console.log(lang, n); await p.close();
}
await b.close();
