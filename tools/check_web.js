// Vérifie l'export web dans Chromium : node tools/check_web.js [dossier] [capture.png]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shot = process.argv[3] || 'build/web.png';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

// Pas d'en-têtes COOP/COEP, comme sur GitHub Pages.
const server = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, name === '/' ? 'index.html' : path.normalize(name));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});

(async () => {
  await new Promise((ok) => server.listen(0, ok));
  const browser = await chromium.launch();
  const logs = [], errors = [];
  let code = 1;
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
    page.on('console', (m) => {
      logs.push(m.text());
      if (m.type() === 'error') errors.push(m.text());
    });
    page.on('pageerror', (e) => errors.push(String(e)));
    const waitLog = async (text) => {
      for (let i = 0; i < 600; i++) {
        if (logs.some((l) => l.includes(text))) return;
        await page.waitForTimeout(100);
      }
      throw new Error('Absent de la console : ' + text);
    };
    await page.goto(`http://localhost:${server.address().port}/`);
    await waitLog('BOOT_OK');
    await page.waitForTimeout(500);
    const box = await page.locator('canvas').boundingBox();
    // Coordonnées dans la fenêtre de référence 1280 × 720.
    const click = async (x, y) => {
      await page.mouse.click(box.x + x * box.width / 1280, box.y + y * box.height / 720, { delay: 100 });
      await page.waitForTimeout(400);
    };
    const snap = (name) => page.screenshot({ path: shot.replace(/\.png$/, `_${name}.png`) });
    await click(927, 482); // Nouvelle carrière
    await waitLog('SCREEN CreateScreen');
    const start = Date.now();
    await click(917, 592); // Monter sur le ring
    await waitLog('SCREEN CampScreen');
    console.log(`Monde prêt en ${Date.now() - start} ms`);
    for (let i = 0; i < 3; i++) await click(1085, 33); // Vitesse ×300
    await click(1222, 33); // Argent de test
    const fps = await page.evaluate(() => new Promise((ok) => {
      let n = 0; const t0 = performance.now();
      const tick = () => { n++; performance.now() - t0 > 4000 ? ok(n / 4) : requestAnimationFrame(tick); };
      requestAnimationFrame(tick);
    }));
    console.log(`${fps.toFixed(0)} images par seconde en ×300 (rendu logiciel)`);
    await snap('camp');
    await click(933, 101); // Onglet Combats
    await click(1178, 665); // Travailler
    await snap('travail');
    await page.waitForTimeout(1500); // La mission passe en ×300, l'onglet Combats reste ouvert
    await click(1183, 358); // Combattre
    await waitLog('SCREEN FightScreen');
    await page.waitForTimeout(4000);
    await snap('combat');
    await click(1200, 684); // Passer
    await page.waitForTimeout(500);
    await snap('resume');
    // La sauvegarde doit survivre à un rechargement de la page.
    await page.waitForTimeout(1500);
    logs.length = 0;
    await page.reload();
    await waitLog('BOOT_OK');
    if (!logs.some((l) => l.includes('SAVE true'))) throw new Error('Sauvegarde perdue au rechargement');
    await page.waitForTimeout(500);
    await snap('reprise');
    code = errors.length ? 1 : 0;
  } catch (e) {
    errors.push(String(e));
  } finally {
    console.log(logs.join('\n'));
    if (errors.length) console.error('ERREURS :\n' + errors.join('\n'));
    console.log(code ? 'WEB KO' : 'WEB OK');
    await browser.close();
    server.close();
    process.exit(code);
  }
})();
