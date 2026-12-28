// Joue au doigt, dans un cadre d'une autre adresse comme sur itch.io : node tools/check_phone.js [dossier] [dossier des captures]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium, devices } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shots = process.argv[3] || 'build/shots';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };

const game = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, name === '/' ? 'index.html' : path.normalize(name));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});
const host = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/html' });
  res.end(`<meta name="viewport" content="width=device-width, initial-scale=1"><body style="margin:0"><iframe allowfullscreen allow="autoplay; fullscreen" style="border:0;position:fixed;inset:0;width:100%;height:100%" src="http://localhost:${game.address().port}/"></iframe>`);
});

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  await new Promise((ok) => game.listen(0, ok));
  await new Promise((ok) => host.listen(0, ok));
  const browser = await require('./beta_pass')(await chromium.launch());
  let failures = 0;
  const check = (ok, label) => { console.log(`  [${ok ? 'ok' : 'ÉCHEC'}] ${label}`); if (!ok) failures++; };
  await Promise.all(['Pixel 7', 'Pixel 7 landscape', 'iPhone 13', 'iPhone 13 landscape'].map(async (name) => {
    // 127.0.0.1 et localhost : deux adresses pour le navigateur.
    const context = await browser.newContext({ ...devices[name], deviceScaleFactor: 1, locale: 'fr-FR' });
    const page = await context.newPage();
    const logs = [], errors = [];
    page.on('console', (m) => { logs.push(m.text()); if (m.type() === 'error') errors.push(m.text()); });
    page.on('pageerror', (e) => errors.push(String(e)));
    const say = (ok, label) => check(ok, `${name} : ${label}`);
    const waitLog = async (text) => {
      for (let i = 0; i < 400; i++) {
        if (logs.some((l) => l.includes(text))) return;
        await page.waitForTimeout(100);
      }
      throw new Error('Absent de la console : ' + text);
    };
    const snap = (what) => page.screenshot({ path: `${shots}/tel_${name.replace(/ /g, '_')}_${what}.png` });
    try {
      await page.goto(`http://127.0.0.1:${host.address().port}/`);
      await waitLog('BOOT_OK');
      const frame = page.frames()[1];
      await page.waitForTimeout(1000);
      await snap('accueil');
      await frame.evaluate(() => { const place = nameField.place; nameField.place = (...a) => { window.nameArea = a; place(...a); }; });
      const size = page.viewportSize();
      const tap = async (x, y) => { await page.touchscreen.tap(x * size.width, y * size.height); await page.waitForTimeout(500); };
      const wide = name.includes('landscape');
      const touch = (px, py) => tap(px / size.width, py / size.height);
      const drag = async (px, from, to) => {
        const finger = await context.newCDPSession(page);
        const send = (type, py) => finger.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: px, y: py }] });
        await send('touchStart', from);
        for (let i = 1; i <= 10; i++) { await send('touchMove', from + (to - from) * i / 10); await page.waitForTimeout(40); }
        await page.waitForTimeout(150);
        await send('touchEnd');
        await page.waitForTimeout(900);
      };
      await (wide ? touch(size.width * 0.7, size.height * 0.59) : touch(size.width * 0.5, size.height - 130)); // Nouvelle carrière
      await waitLog('SCREEN CreateScreen');
      await page.waitForTimeout(1500);
      await snap('creation');
      const [x, y, w, h] = await frame.evaluate(() => nameArea);
      await tap(x + w / 2, y + h / 2);
      const until = (test) => frame.waitForFunction(test, null, { timeout: 8000 }).then(() => true, () => false);
      say(await until(() => !namesheet.hidden && document.activeElement.id === 'nameinput'), 'toucher le nom ouvre le champ de la page');
      await page.keyboard.type('Zoé Uppercut');
      await page.waitForTimeout(1500);
      await snap('nom');
      await page.keyboard.press('Enter');
      await page.waitForTimeout(500);
      say(await until(() => namesheet.hidden), 'Entrée le referme');
      await snap('nom_tape');
      await tap(x + w / 2, y + h / 2);
      say(await until(() => !namesheet.hidden && nameinput.value === 'Zoé Uppercut'), 'le nom est resté');
      await frame.locator('#namesheet button[type=button]').tap({ timeout: 5000 });
      say(await until(() => nameinput.value === '' && nameinput.placeholder !== 'Zoé Uppercut'), 'un nom au hasard');
      await frame.locator('#namesheet button[type=submit]').tap({ timeout: 5000 });
      say(await until(() => namesheet.hidden), 'Valider le referme');
      await page.waitForTimeout(600);
      const form = wide ? size.width * 0.75 : size.width * 0.5;
      const bottom = size.height * 0.75, high = size.height * 0.45;
      // Le doigt part d'un bouton : la liste défile, et rien n'est choisi au passage.
      await drag(form, bottom, high);
      await snap('creation_defilee');
      say(await frame.evaluate((y0) => nameArea[2] <= 0 || nameArea[3] <= 0 || nameArea[1] < y0 - 0.05, y), 'la liste défile au doigt');
      logs.length = 0;
      await touch(form, size.height - 38); // Monter sur le ring
      await waitLog('SCREEN StoryScreen');
      await page.waitForTimeout(800);
      await snap('histoire');
      await touch(size.width * (wide ? 0.795 : 0.6), size.height - 28); // Passer
      await waitLog('SCREEN CampScreen');
      await page.waitForTimeout(800);
      await snap('camp');
      await (wide ? touch(size.width * 0.595, 74) : touch(size.width * 0.3, size.height - 30)); // Combats
      await snap('combats');
      await drag(form, bottom, high);
      await snap('combats_defiles');
      await drag(form, high, size.height * 0.95);
      // Le premier bouton Combattre, cherché de haut en bas.
      for (let at = size.height * 0.3; at < size.height * 0.95 && !logs.some((l) => l.includes('SCREEN FightScreen')); at += 22) await touch(size.width * (wide ? 0.88 : 0.7), at);
      await waitLog('SCREEN FightScreen');
      await page.waitForTimeout(2500);
      await snap('combat');
      await page.setViewportSize({ width: size.height, height: size.width });
      await page.waitForTimeout(1500);
      await snap('combat_tourne');
      say(!errors.length, `aucune erreur ${errors}`);
    } catch (e) {
      say(false, String(e));
    }
    await context.close();
  }));
  console.log(failures ? 'TÉLÉPHONE KO' : 'TÉLÉPHONE OK');
  await browser.close();
  process.exit(failures ? 1 : 0);
})();
