// Protège-t-on vraiment les parties ? Mise à jour, fichier, cache vidé, téléphone, dans un cadre d'une autre
// adresse comme sur itch.io : node tools/check_save.js [dossier] [captures] [export d'une version d'avant]
// Laisse sauvegarde.txt dans le dossier des captures, pour l'essayer dans le .exe.
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium, devices } = require('playwright');
const now = path.resolve(process.argv[2] || 'build/web');
const shots = process.argv[3] || 'build/shots';
const before = process.argv[4] && path.resolve(process.argv[4]);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
let root = now;

const game = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, path.normalize(name === '/' ? 'index.html' : name));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
  fs.createReadStream(file).pipe(res);
});
const host = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/html' });
  res.end(`<meta name="viewport" content="width=device-width, initial-scale=1"><body style="margin:0"><iframe allow="autoplay; fullscreen" style="border:0;position:fixed;inset:0;width:100%;height:100%" src="http://localhost:${game.address().port}/"></iframe>`);
});

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  await new Promise((ok) => game.listen(0, ok));
  await new Promise((ok) => host.listen(0, ok));
  const browser = await require('./beta_pass')(await chromium.launch());
  let failures = 0;
  const check = (ok, label) => { console.log(`  [${ok ? 'ok' : 'ÉCHEC'}] ${label}`); if (!ok) failures++; };
  const visit = async (options, name) => {
    const context = await browser.newContext({ locale: 'fr-FR', viewport: { width: 1280, height: 720 }, acceptDownloads: true, ...options });
    const page = await context.newPage();
    const v = { context, page, logs: [], errors: [] };
    page.setDefaultTimeout(8000);
    page.on('console', (m) => { v.logs.push(m.text()); if (m.type() === 'error') v.errors.push(m.text()); });
    page.on('pageerror', (e) => v.errors.push(String(e)));
    v.wait = (ms) => page.waitForTimeout(ms);
    v.seen = async (text) => {
      for (let i = 0; i < 300; i++) {
        if (v.logs.some((l) => l.includes(text))) return;
        await v.wait(100);
      }
      await v.snap('bloque');
      throw new Error(`${name} : absent de la console : ${text}`);
    };
    v.click = async (x, y) => {
      if (options.hasTouch) await page.touchscreen.tap(x, y); else await page.mouse.click(x, y, { delay: 80 });
      await v.wait(800);
    };
    v.snap = (n) => page.screenshot({ path: `${shots}/sauve_${name}_${n}.png` });
    v.load = async () => {
      v.logs.length = 0;
      await page.goto(`http://127.0.0.1:${host.address().port}/`);
      await v.seen('BOOT_OK');
      await v.wait(1200);
      v.frame = page.frames()[1];
      // Dans le vide : le premier toucher réveille le son, et le jeu tousse un instant.
      await v.click(8, 8);
      await v.wait(1200);
    };
    v.bag = () => v.frame.evaluate(() => !bag.hidden);
    // Un bouton du jeu ouvre la fiche de la page : le chercher de haut en bas.
    v.open = async (x, from, to) => {
      for (let y = from; y < to && !(await v.bag()); y += 18) await v.click(x, y);
      if (!(await v.bag())) throw new Error(`${name} : la fiche ne s'ouvre pas`);
    };
    v.give = async (file) => {
      const [chooser] = await Promise.all([page.waitForEvent('filechooser'), v.frame.locator('#bag button.first').click()]);
      await chooser.setFiles(file);
      await v.wait(1500);
    };
    v.press = async (x, from, to, text) => {
      v.logs.length = 0;
      for (let y = from; y < to && !v.logs.some((l) => l.includes(text)); y += 18) await v.click(x, y);
      await v.seen(text);
      await v.wait(900);
    };
    await v.load();
    return v;
  };
  const create = async (v) => {
    await v.seen('SCREEN CreateScreen');
    await v.click(1000, 592); // Monter sur le ring
    await v.seen('SCREEN StoryScreen');
    await v.wait(900);
    await v.click(1027, 684); // Passer
    await v.seen('SCREEN CampScreen');
    await v.wait(1500);
  };
  // Assez pour que la partie soit écrite sur le disque du navigateur.
  const settle = (v) => v.wait(7000);
  try {
    if (before) root = before;
    const pc = await visit({}, 'pc');
    await pc.click(927, 515); // Nouvelle carrière
    await create(pc);
    await settle(pc);
    if (before) {
      root = now;
      await pc.load();
      check(pc.logs.some((l) => l.includes('SAVE true')), 'la partie de la version d\'avant est retrouvée');
      await pc.snap('nouveautes');
      await pc.click(640, 527); // Compris, coach
    } else await pc.load();
    await pc.snap('accueil');
    pc.logs.length = 0;
    await pc.page.mouse.dblclick(1148, 622, { delay: 60 }); // Nouvelle carrière, trop vite
    await pc.wait(800);
    check(!pc.logs.some((l) => l.includes('SCREEN')), 'un double clic sur « Nouvelle carrière » ne lance rien');
    await pc.load();
    await pc.click(1148, 622);
    await pc.seen('PANEL NewCareerPanel');
    await pc.wait(300);
    await pc.snap('confirmation');
    await pc.click(781, 520); // Garder ma carrière
    await pc.snap('gardee');
    await pc.click(927, 470); // Reprendre
    await pc.seen('SCREEN CampScreen');
    await pc.wait(800);
    await pc.snap('reprise');

    await pc.click(1230, 33); // Réglages
    await pc.seen('PANEL SettingsPanel');
    await pc.click(640, 508); // Ma sauvegarde
    await pc.seen('PANEL SavePanel');
    await pc.snap('panneau');
    await pc.click(482, 351); // Enregistrer un fichier
    check(await pc.bag(), 'la fiche du fichier s\'ouvre');
    const [saved] = await Promise.all([pc.page.waitForEvent('download'), pc.frame.locator('#bag button.first').click()]);
    const file = `${shots}/sauvegarde.txt`;
    await saved.saveAs(file);
    await pc.snap('fichier');
    const content = fs.readFileSync(file, 'utf8');
    console.log(`  ${saved.suggestedFilename()}, ${content.length} lettres`);
    check(/^one-round-at-a-time-.*\.txt$/.test(saved.suggestedFilename()) && /ROUND\d+-[\s\S]*-KO\s*$/.test(content), 'le fichier est entier');
    await pc.frame.locator('#bag button').nth(2).click();

    // Une nouvelle carrière, puis l'ancienne récupérée, après rechargement.
    await pc.load();
    await pc.click(1148, 622);
    await pc.seen('PANEL NewCareerPanel');
    await pc.wait(300);
    pc.logs.length = 0;
    await pc.click(495, 520); // Recommencer à zéro
    await create(pc);
    await settle(pc);
    await pc.load();
    await pc.click(714, 534); // Réglages
    await pc.seen('PANEL SettingsPanel');
    await pc.snap('reglages');
    await pc.click(781, 508); // Carrière effacée
    await pc.seen('PANEL SavePanel');
    await pc.snap('effacee');
    await pc.press(522, 540, 610, 'SCREEN CampScreen'); // Remplacer
    await pc.snap('recuperee');
    check(!pc.errors.length, `aucune erreur ${pc.errors}`);

    // Cache vidé : même navigateur, plus rien.
    await pc.page.goto('about:blank');
    const cdp = await pc.context.newCDPSession(pc.page);
    await cdp.send('Storage.clearDataForOrigin', { origin: `http://localhost:${game.address().port}`, storageTypes: 'all' });
    // Le stockage d'un cadre est rangé sous l'adresse de la page qui le contient.
    await cdp.send('Storage.clearDataForStorageKey', { storageKey: `http://localhost:${game.address().port}/^0http://127.0.0.1`, storageTypes: 'all' }).catch(() => {});
    await cdp.send('Network.clearBrowserCache');
    await pc.load();
    check(pc.logs.some((l) => l.includes('SAVE false')), 'cache vidé : la partie a disparu');
    const again = async (v, label, touch) => {
      const [x, y] = touch;
      await v.click(x, y);
      await v.seen('PANEL SavePanel');
      await v.snap('vide');
      const size = v.page.viewportSize();
      const left = size.width === 1280 ? 482 : size.width * (size.width > size.height ? 0.4 : 0.5);
      await v.open(left, size.height * 0.35, size.height * 0.85);
      const broken = `${shots}/abime.txt`;
      fs.writeFileSync(broken, content.slice(0, 30000));
      await v.give(broken);
      await v.snap('abime');
      check(!(await v.bag()), `${label} : fichier abîmé lu, fiche refermée`);
      await v.open(left, size.height * (size.width === 1280 ? 0.3 : 0.4), size.height * 0.85);
      await v.give(file);
      await v.snap('lu');
      await v.press(left, size.height * 0.4, size.height * 0.98, 'SCREEN CampScreen');
      await v.snap('repris');
      await settle(v);
      await v.load();
      check(v.logs.some((l) => l.includes('SAVE true')), `${label} : reprise, et toujours là après un rechargement`);
      check(!v.errors.length, `${label} : aucune erreur ${v.errors}`);
    };
    await Promise.all([again(pc, 'après un cache vidé', [960, 578]), (async () => again(await visit({}, 'autre'), 'dans un autre navigateur', [960, 578]))(),
      ...['Pixel 7', 'iPhone 13'].map(async (device) => {
      const v = await visit({ ...devices[device], deviceScaleFactor: 1, locale: 'fr-FR' }, device.replace(/ /g, '_'));
      const size = v.page.viewportSize();
      await v.snap('accueil');
      await again(v, device, [size.width * 0.72, size.height - (device === 'Pixel 7' ? 62 : 84)]);
    })]);
  } catch (e) {
    check(false, String(e.stack));
  }
  console.log(failures ? 'SAUVEGARDE KO' : 'SAUVEGARDE OK');
  await browser.close();
  process.exit(failures ? 1 : 0);
})();
