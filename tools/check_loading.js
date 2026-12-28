// Vérifie l'écran de chargement web, réseau ralenti : node tools/check_loading.js [dossier] [dossier des captures]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shots = process.argv[3] || 'build/shots';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const SLOW_MS = 7500;
let broken = false;

// Les gros fichiers arrivent en vingt morceaux, comme sur une connexion lente.
const server = http.createServer(async (req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, name === '/' ? 'index.html' : path.normalize(name));
  if (!fs.existsSync(file) || (broken && name.endsWith('.pck'))) { res.writeHead(404); return res.end(); }
  const data = fs.readFileSync(file);
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Content-Length': data.length });
  if (data.length < 5e6) return res.end(data);
  for (let i = 0; i < 20; i++) {
    res.write(data.subarray(Math.floor(data.length * i / 20), Math.floor(data.length * (i + 1) / 20)));
    await new Promise((ok) => setTimeout(ok, SLOW_MS / 20));
  }
  res.end();
});

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  await new Promise((ok) => server.listen(0, ok));
  const url = `http://localhost:${server.address().port}/`;
  const browser = await require('./beta_pass')(await chromium.launch());
  let failures = 0;
  const check = (ok, label) => { console.log(`  [${ok ? 'ok' : 'ÉCHEC'}] ${label}`); if (!ok) failures++; };
  const orders = [];
  const sizes = [['paysage', 1280, 720], ['telephone', 390, 844], ['telephone_couche', 844, 390]];
  for (const [name, width, height, locale] of ['fr-FR', 'en-US'].flatMap((l) => sizes.map(([n, ...s]) => [`${n}_${l.slice(0, 2)}`, ...s, l]))) {
    const page = await browser.newPage({ viewport: { width, height }, locale });
    const errors = [];
    page.on('pageerror', (e) => errors.push(String(e)));
    page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
    await page.goto(url);
    check(await page.locator('#word').textContent() === (locale === 'fr-FR' ? 'Chargement...' : 'Loading...'), `${name} : la langue du navigateur`);
    const first = await page.locator('#tip').textContent();
    await page.waitForTimeout(5200);
    await page.screenshot({ path: `${shots}/chargement_${name}.png` });
    check(await page.locator('#tip').textContent() !== first, `${name} : le conseil change`);
    const bar = await page.evaluate(() => new DOMMatrix(getComputedStyle(fill).transform).m41 / fill.offsetWidth + 1);
    check(bar > 0.2 && bar < 0.9, `${name} : barre à ${Math.round(bar * 100)} % en cours de route`);
    orders.push(await page.evaluate(() => TIPS.join('|')));
    // Chaque conseil doit tenir dans son bandeau.
    const wide = await page.evaluate(() => {
      const span = tip.firstChild, before = span.textContent;
      const out = TIPS.filter((t) => { span.textContent = WORDS.tip + t; return span.offsetHeight > tip.clientHeight || span.scrollWidth > tip.clientWidth; });
      span.textContent = before;
      return out;
    });
    check(!wide.length, `${name} : les conseils tiennent dans le bandeau ${wide}`);
    await page.waitForFunction(() => !document.getElementById('loading'), null, { timeout: 60000 });
    await page.screenshot({ path: `${shots}/accueil_${name}.png` });
    check(!errors.length, `${name} : aucune erreur ${errors}`);
    await page.close();
  }
  check(new Set(orders).size === orders.length, 'un ordre différent à chaque chargement');
  broken = true;
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, locale: 'fr-FR' });
  await page.goto(url);
  await page.waitForFunction(() => tip.textContent.includes('échoué'), null, { timeout: 60000 }).then(() => check(true, 'une panne est annoncée'), () => check(false, 'une panne est annoncée'));
  await page.waitForTimeout(400);
  await page.screenshot({ path: `${shots}/chargement_panne.png` });
  console.log(failures ? 'CHARGEMENT KO' : 'CHARGEMENT OK');
  await browser.close();
  server.close();
  process.exit(failures ? 1 : 0);
})();
