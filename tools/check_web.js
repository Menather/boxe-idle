// Vérifie l'export web de tools/release.sh dans Chromium, atelier compris : node tools/check_web.js [dossier] [capture.png]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shot = process.argv[3] || 'build/web.png';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

// Pas d'en-têtes COOP/COEP, comme sur GitHub Pages.
const server = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, path.normalize(name.endsWith('/') ? name + 'index.html' : name));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});

(async () => {
  await new Promise((ok) => server.listen(0, ok));
  const browser = await require('./beta_pass')(await chromium.launch());
  const logs = [], errors = [];
  let code = 1;
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
    // Écoute à la sortie : tout ce qui part vers les haut-parleurs passe aussi par une sonde.
    await page.addInitScript(() => {
      const connect = AudioNode.prototype.connect;
      window.sonde = { peak: 0, power: 0, blocks: 0, state: () => window.sonde.context?.state ?? 'absent' };
      AudioNode.prototype.connect = function (to, ...rest) {
        if (to instanceof AudioDestinationNode && !this.sonde) {
          const context = this.context, probe = context.createScriptProcessor(4096, 2, 2);
          probe.sonde = true;
          probe.onaudioprocess = (e) => {
            for (let c = 0; c < 2; c++) for (const v of e.inputBuffer.getChannelData(c)) {
              window.sonde.peak = Math.max(window.sonde.peak, Math.abs(v)); window.sonde.power += v * v / 8192;
            }
            window.sonde.blocks++;
          };
          window.sonde.context = context;
          connect.call(this, probe);
          connect.call(probe, context.destination);
        }
        return connect.call(this, to, ...rest);
      };
    });
    const listen = async (label, ms) => {
      await page.evaluate(() => Object.assign(window.sonde, { peak: 0, power: 0, blocks: 0 }));
      await page.waitForTimeout(ms);
      const s = await page.evaluate(() => ({ peak: window.sonde.peak, rms: Math.sqrt(window.sonde.power / Math.max(1, window.sonde.blocks)), state: window.sonde.state() }));
      const db = (v) => (20 * Math.log10(v + 1e-9)).toFixed(1);
      console.log(`Son, ${label} : ${s.state}, crête ${db(s.peak)} dB, moyenne ${db(s.rms)} dB`);
      return s;
    };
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
    const site = `http://localhost:${server.address().port}/`;
    // Les outils de test servent à aller vite : la partie se joue dans l'atelier.
    await page.goto(site + 'atelier/');
    await waitLog('BOOT_OK');
    await page.waitForTimeout(500);
    const box = await page.locator('canvas').boundingBox();
    // Coordonnées dans la fenêtre de référence 1280 × 720.
    const click = async (x, y) => {
      await page.mouse.click(box.x + x * box.width / 1280, box.y + y * box.height / 720, { delay: 100 });
      await page.waitForTimeout(400);
    };
    const snap = (name) => page.screenshot({ path: shot.replace(/\.png$/, `_${name}.png`) });
    await listen('avant le premier clic', 500);
    await click(640, 20); // Dans le vide : le navigateur autorise enfin le son
    await page.waitForTimeout(1500);
    if ((await listen('après le premier clic', 1500)).rms < 1e-4) throw new Error('Pas de musique après un clic');
    await page.keyboard.press('m');
    await page.waitForTimeout(300);
    if ((await listen('coupé avec M', 800)).peak > 1e-4) throw new Error('M ne coupe pas le son');
    await page.keyboard.press('m');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(400);
    await snap('son');
    await page.keyboard.press('Escape');
    await click(927, 515); // Nouvelle carrière
    await waitLog('SCREEN CreateScreen');
    const start = Date.now();
    await click(917, 592); // Monter sur le ring
    await waitLog('SCREEN StoryScreen');
    console.log(`Monde prêt en ${Date.now() - start} ms`);
    await page.waitForTimeout(1500);
    await snap('histoire');
    await click(640, 400); // La réplique suivante
    await click(1027, 684); // Passer
    await waitLog('SCREEN CampScreen');
    for (let i = 0; i < 3; i++) await click(1020, 33); // Vitesse ×300
    await click(1157, 33); // Argent de test
    const fps = await page.evaluate(() => new Promise((ok) => {
      let n = 0; const t0 = performance.now();
      const tick = () => { n++; performance.now() - t0 > 4000 ? ok(n / 4) : requestAnimationFrame(tick); };
      requestAnimationFrame(tick);
    }));
    console.log(`${fps.toFixed(0)} images par seconde en ×300 (rendu logiciel)`);
    await listen('camp en ×300', 2500);
    await snap('camp');
    await click(859, 101); // Onglet Combats
    await click(1178, 665); // Travailler
    await snap('travail');
    await page.waitForTimeout(1500); // La mission passe en ×300, l'onglet Combats reste ouvert
    await click(1183, 358); // Combattre
    await waitLog('SCREEN FightScreen');
    const fight = await listen('combat', 4000);
    if (fight.peak >= 1) throw new Error('Le son sature en combat');
    await snap('combat');
    await click(1200, 684); // Passer
    await page.waitForTimeout(500);
    await snap('resume');
    // La même partie se retrouve sur la page des joueurs, sans les outils de test.
    await page.waitForTimeout(1500);
    logs.length = 0;
    await page.goto(site);
    await waitLog('BOOT_OK');
    if (!logs.some((l) => l.includes('SAVE true'))) throw new Error('Partie perdue entre l\'atelier et la page des joueurs');
    await page.waitForTimeout(500);
    await snap('reprise');
    await click(927, 470); // Reprendre la carrière
    await waitLog('SCREEN CampScreen');
    await page.waitForTimeout(500);
    await snap('joueur');
    // La langue du navigateur, puis celle du joueur, qui survit à un rechargement.
    for (const [locale, first, other] of [['fr-FR', 'fr', 'en'], ['de-DE', 'en', 'fr']]) {
      const context = await browser.newContext({ locale, viewport: { width: 1280, height: 720 } });
      const visitor = await context.newPage();
      const said = [];
      visitor.on('console', (m) => said.push(m.text()));
      const expect = async (code) => {
        for (let i = 0; i < 600 && !said.some((l) => l.startsWith('LANG ')); i++) await visitor.waitForTimeout(100);
        if (!said.includes('LANG ' + code)) throw new Error(`${locale} : ${code} attendu`);
        await visitor.waitForTimeout(1500);
        said.length = 0;
      };
      await visitor.goto(site);
      await expect(first);
      await visitor.screenshot({ path: shot.replace(/\.png$/, `_${locale}.png`) });
      await visitor.mouse.click(845, 578, { delay: 100 });
      await visitor.waitForTimeout(1500);
      await visitor.screenshot({ path: shot.replace(/\.png$/, `_${locale}_change.png`) });
      await visitor.reload();
      await expect(other);
      await context.close();
    }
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
