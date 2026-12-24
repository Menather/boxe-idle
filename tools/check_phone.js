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
  const browser = await chromium.launch();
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
      await tap(...name.includes('landscape') ? [0.725, 0.69] : [0.725, 0.558]); // Nouvelle carrière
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
