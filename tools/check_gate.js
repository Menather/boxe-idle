// La porte de la bêta (web/gate.html) : node tools/check_gate.js [dossier] [captures]
// Une clé d'essai remplace la vraie, qui n'est écrite nulle part. Une partie d'avant la porte doit en sortir.
const http = require('http'), fs = require('fs'), path = require('path'), crypto = require('crypto');
const { chromium, devices } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shots = process.argv[3] || 'build/shots';
const { lock } = require('../web/beta.json');
const KEY = 'ESSAIEUR';
const trial = crypto.pbkdf2Sync(KEY, 'one-round-at-a-time', 300000, 32, 'sha256').toString('hex');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const asked = [];
const server = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, path.normalize(name.endsWith('/') ? name + 'index.html' : name));
  asked.push(name);
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  if (file.endsWith('.html')) return res.end(fs.readFileSync(file, 'utf8').replace(lock, trial));
  fs.createReadStream(file).pipe(res);
});

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  await new Promise((ok) => server.listen(0, ok));
  const site = `http://localhost:${server.address().port}/`;
  const browser = await chromium.launch();
  let failures = 0;
  const check = (ok, label) => { console.log(`  [${ok ? 'ok' : 'ÉCHEC'}] ${label}`); if (!ok) failures++; };
  const visit = async (options) => {
    const context = await browser.newContext({ locale: 'fr-FR', viewport: { width: 1280, height: 720 }, acceptDownloads: true, ...options });
    const page = await context.newPage();
    page.setDefaultTimeout(20000);
    const logs = [], errors = [];
    page.on('console', (m) => { logs.push(m.text()); if (m.type() === 'error') errors.push(m.text()); });
    page.on('pageerror', (e) => errors.push(String(e)));
    const seen = async (text) => {
      for (let i = 0; i < 600 && !logs.some((l) => l.includes(text)); i++) await page.waitForTimeout(100);
      if (!logs.some((l) => l.includes(text))) throw new Error('Absent de la console : ' + text);
    };
    return { context, page, logs, errors, seen, snap: (n) => page.screenshot({ path: `${shots}/porte_${n}.png` }) };
  };
  const shown = (v, id) => v.page.locator('#' + id).isVisible();
  try {
    const pc = await visit({});
    await pc.page.goto(site);
    await pc.page.waitForTimeout(1500);
    check(await shown(pc, 'gate') && !pc.logs.some((l) => l.includes('BOOT_OK')), 'sans clé, le jeu ne démarre pas');
    check(!asked.some((n) => /\.(pck|wasm)$/.test(n)), 'et ne télécharge rien');
    check(!(await shown(pc, 'gatetake')), 'sans partie, aucune sauvegarde proposée');
    check((await pc.page.evaluate(async () => (await indexedDB.databases()).length)) === 0, 'regarder ne crée pas de base vide');
    await pc.snap('pc');
    await pc.page.goto(site + 'atelier/');
    check(await shown(pc, 'gate'), 'l\'atelier est fermé aussi');
    check((await pc.page.goto(site + 'guide/')).ok() && !(await pc.page.content()).includes('betaGate'), 'le guide reste ouvert');
    await pc.page.goto(site);
    await pc.page.fill('#gatekey', 'mauvaise');
    await pc.page.keyboard.press('Enter');
    await pc.page.locator('#gatesaid').waitFor();
    check(!pc.logs.some((l) => l.includes('BOOT_OK')), 'une mauvaise clé n\'ouvre rien');
    await pc.snap('mauvaise');
    await pc.page.fill('#gatekey', ' éssaieur ');
    await pc.page.keyboard.press('Enter');
    await pc.seen('SAVE false');
    check(true, 'la clé ouvre, en minuscules, avec un accent et des espaces');
    await pc.page.waitForTimeout(1500);
    await pc.page.mouse.click(927, 515, { delay: 80 }); // Nouvelle carrière
    await pc.seen('SCREEN CreateScreen');
    await pc.page.waitForTimeout(800);
    await pc.page.mouse.click(917, 592, { delay: 80 }); // Monter sur le ring
    await pc.seen('SCREEN StoryScreen');
    await pc.page.waitForTimeout(900);
    await pc.page.mouse.click(1027, 684, { delay: 80 }); // Passer
    await pc.seen('SCREEN CampScreen');
    await pc.page.waitForTimeout(7000); // La partie s'écrit
    pc.logs.length = 0;
    await pc.page.reload();
    await pc.seen('SAVE true');
    check(!(await shown(pc, 'gate')), 'la clé n\'est demandée qu\'une fois');

    // Un joueur d'avant la porte : une partie, pas de clé.
    const state = () => pc.page.evaluate(() => new Promise((ok) => {
      const ask = indexedDB.open('/userfs');
      ask.onsuccess = () => { if (!ask.result.objectStoreNames.length) return ok(-1); const all = ask.result.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys(); all.onsuccess = () => { ask.result.close(); ok(all.result.length); }; };
    }));
    await pc.page.evaluate(() => localStorage.removeItem('one-round-beta'));
    const files = await state();
    pc.logs.length = 0;
    await pc.page.reload();
    await pc.page.locator('#gatetake').waitFor();
    await pc.snap('partie');
    await pc.page.click('#gatetake');
    await pc.page.locator('#gatefile').waitFor({ timeout: 60000 });
    await pc.page.waitForTimeout(500);
    await pc.snap('prete');
    check(files > 0 && await shown(pc, 'gate') && !pc.logs.some((l) => l.includes('SCREEN')), 'la sauvegarde sort sans ouvrir le jeu');
    await pc.page.click('#gatefile');
    const [saved] = await Promise.all([pc.page.waitForEvent('download'), pc.page.locator('#bag button.first').click()]);
    await saved.saveAs(`${shots}/porte_sauvegarde.txt`);
    const content = fs.readFileSync(`${shots}/porte_sauvegarde.txt`, 'utf8');
    check(/^one-round-at-a-time-.*\.txt$/.test(saved.suggestedFilename()) && /ROUND\d+-[\s\S]*-KO\s*$/.test(content), `le fichier est entier (${saved.suggestedFilename()})`);
    await pc.snap('fichier');
    await pc.page.locator('#bag button').nth(2).click();
    await pc.page.click('#gatecode');
    const code = await pc.page.locator('#bag textarea').inputValue();
    check(/^ROUND\d+-.*-KO$/.test(code) && content.includes(code), 'le code aussi');
    await pc.page.locator('#bag button').nth(2).click();
    check((await state()) === files, 'la partie d\'ici n\'a pas bougé');
    await pc.page.fill('#gatekey', KEY);
    await pc.page.click('#gate button[type=submit]');
    await pc.seen('SAVE true');
    check(true, 'la clé donnée après coup retrouve la partie');
    check(!pc.errors.length, `aucune erreur ${pc.errors}`);

    // La mise en page au doigt, sauvegarde proposée comprise.
    await Promise.all(['Pixel 7', 'Pixel 7 landscape', 'iPhone 13', 'iPhone SE', 'iPhone SE landscape'].map(async (device) => {
      const v = await visit({ ...devices[device], locale: device === 'iPhone 13' ? 'en-US' : 'fr-FR' });
      await v.page.goto(site);
      await v.page.locator('#gate').waitFor();
      await v.page.evaluate(() => ['gatesave', 'gatehow', 'gatetake'].forEach((id) => { document.getElementById(id).hidden = false; }));
      await v.page.waitForTimeout(500);
      await v.snap(device.replace(/ /g, '_'));
      const fits = await v.page.evaluate(() => gate.scrollWidth <= innerWidth && [...gate.querySelectorAll('button, a, input')].every((b) => b.hidden || b.offsetHeight >= 44));
      await v.page.locator('#gatetake').scrollIntoViewIfNeeded();
      check(fits && await v.page.locator('#gatetake').isVisible(), `${device} : rien ne dépasse, boutons assez grands`);
    }));
  } catch (e) {
    check(false, String(e.stack));
  }
  console.log(failures ? 'PORTE KO' : 'PORTE OK');
  await browser.close();
  process.exit(failures ? 1 : 0);
})();
