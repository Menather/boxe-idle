// Emporte une partie d'un navigateur à l'autre et partage une affiche, dans un cadre d'une autre
// adresse comme sur itch.io : node tools/check_share.js [dossier] [dossier des captures]
// Lancer d'abord tools/shots_share.gd vers le même dossier de captures : il y laisse code.txt.
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web');
const shots = process.argv[3] || 'build/shots';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };

const game = http.createServer((req, res) => {
  const name = req.url.split('?')[0];
  const file = path.join(root, path.normalize(name === '/' ? 'index.html' : name));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});
const host = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/html' });
  // Ni presse-papiers ni partage accordés au cadre : le pire des cas.
  res.end(`<meta name="viewport" content="width=device-width, initial-scale=1"><body style="margin:0"><iframe allow="autoplay; fullscreen" style="border:0;position:fixed;inset:0;width:100%;height:100%" src="http://localhost:${game.address().port}/"></iframe>`);
});

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  await new Promise((ok) => game.listen(0, ok));
  await new Promise((ok) => host.listen(0, ok));
  const browser = await require('./beta_pass')(await chromium.launch());
  let failures = 0;
  const check = (ok, label) => { console.log(`  [${ok ? 'ok' : 'ÉCHEC'}] ${label}`); if (!ok) failures++; };
  const open = async () => {
    const context = await browser.newContext({ locale: 'fr-FR', viewport: { width: 1280, height: 720 }, acceptDownloads: true });
    const page = await context.newPage();
    const logs = [];
    page.setDefaultTimeout(8000);
    page.on('console', (m) => { logs.push(m.text()); if (m.type() === 'error') check(false, m.text()); });
    page.on('pageerror', (e) => check(false, String(e)));
    const seen = async (text) => {
      for (let i = 0; i < 600; i++) {
        if (logs.some((l) => l.includes(text))) return;
        await page.waitForTimeout(100);
      }
      throw new Error('Absent de la console : ' + text);
    };
    await page.goto(`http://127.0.0.1:${host.address().port}/`);
    await seen('BOOT_OK');
    await page.waitForTimeout(1200);
    const click = async (x, y) => { await page.mouse.click(x, y, { delay: 80 }); await page.waitForTimeout(700); };
    return { page, logs, seen, click, frame: page.frames()[1], snap: (n) => page.screenshot({ path: `${shots}/web_${n}.png` }) };
  };
  try {
    const pc = await open();
    await pc.click(927, 515); // Nouvelle carrière
    await pc.seen('SCREEN CreateScreen');
    await pc.click(917, 592); // Monter sur le ring
    await pc.seen('SCREEN StoryScreen');
    await pc.page.waitForTimeout(800);
    await pc.click(1027, 684); // Passer
    await pc.seen('SCREEN CampScreen');
    await pc.page.waitForTimeout(800);
    await pc.click(1230, 33); // Réglages
    await pc.snap('reglages');
    await pc.click(640, 508); // Ma sauvegarde
    await pc.snap('code');
    await pc.click(781, 351); // Copier mon code
    check(await pc.frame.evaluate(() => !bag.hidden), 'la fiche du code s\'ouvre');
    const code = await pc.frame.locator('#bag textarea').inputValue();
    console.log(`  Code de ${code.length} lettres`);
    await pc.frame.locator('#bag button.first').click();
    await pc.page.waitForTimeout(400);
    await pc.snap('code_copie');
    check((await pc.frame.locator('#bag p').textContent()).startsWith('Copié'), 'copié, même dans un cadre sans permission');
    // Collé pour de bon, au clavier, dans une page vide du même navigateur.
    const pad = await pc.page.context().newPage();
    await pad.setContent('<textarea id="pad"></textarea>');
    await pad.focus('#pad');
    await pad.keyboard.press('Control+V');
    const pasted = await pad.inputValue('#pad');
    check(pasted === code && /^ROUND\d+-.*-KO$/.test(pasted), 'le presse-papiers porte le code entier');

    const phone = await open();
    await phone.snap('accueil_neuf');
    // Chaque navigateur a son presse-papiers : le code y arrive par un message.
    const mail = await phone.page.context().newPage();
    await mail.setContent('<textarea id="mail"></textarea>');
    await mail.fill('#mail', `Salut !\n${code}\nÀ plus`);
    await mail.focus('#mail');
    await mail.keyboard.press('Control+A');
    await mail.keyboard.press('Control+C');
    await phone.page.bringToFront();
    await phone.click(945, 578); // J'ai une sauvegarde
    await phone.snap('nouvel_appareil');
    // À droite : coller un code ; à gauche, ouvrir un fichier.
    for (let y = 300; y < 460 && await phone.frame.evaluate(() => bag.hidden); y += 25) await phone.click(781, y);
    check(await phone.frame.evaluate(() => !bag.hidden && document.activeElement.tagName === 'TEXTAREA'), 'la fiche où coller s\'ouvre');
    await phone.page.keyboard.press('Control+V');
    await phone.page.waitForTimeout(300);
    await phone.snap('colle');
    check((await phone.frame.locator('#bag textarea').inputValue()).includes(code), 'coller au clavier marche');
    await phone.frame.locator('#bag button.first').click();
    await phone.page.waitForTimeout(1500);
    await phone.snap('code_lu');
    phone.logs.length = 0;
    for (let y = 340; y < 520 && !phone.logs.some((l) => l.includes('SCREEN')); y += 25) await phone.click(520, y);
    await phone.seen('SCREEN CampScreen');
    await phone.page.waitForTimeout(800);
    await phone.snap('reprise');

    // Une lignée qui a déjà un champion (tools/shots_share.gd) remplace la partie, puis son affiche.
    await phone.frame.evaluate((c) => { window.given = c; }, fs.readFileSync(`${shots}/code.txt`, 'utf8'));
    await phone.click(1230, 33); // Réglages
    await phone.click(640, 508); // Ma sauvegarde
    await phone.click(781, 459); // Coller un code
    await phone.frame.evaluate(() => { document.querySelector('#bag textarea').value = given; });
    await phone.frame.locator('#bag button.first').click();
    await phone.page.waitForTimeout(1500);
    await phone.snap('remplacer');
    phone.logs.length = 0;
    await phone.click(522, 568); // Remplacer ma carrière
    await phone.seen('SCREEN CampScreen');
    await phone.page.waitForTimeout(600);
    await phone.snap('remplacee');
    await phone.click(782, 500); // Je prends le risque : Rocco propose de sauvegarder
    // Au boulot : le bilan s'ouvre si le code a plus de cinq minutes, et sa hauteur dépend des progrès.
    // En x = 705, ces clics ne touchent rien au camp quand il n'y a pas de bilan.
    for (let y = 540; y <= 640; y += 20) await phone.click(705, y);
    await phone.click(1213, 101); // Trophées
    await phone.click(1103, 149); // Lignée
    await phone.snap('lignee');
    await phone.click(1213, 480); // Affiche du premier
    for (let i = 0; i < 40 && await phone.frame.evaluate(() => bag.hidden); i++) await phone.page.waitForTimeout(200);
    await phone.page.waitForTimeout(500);
    await phone.snap('affiche');
    check(await phone.frame.evaluate(() => document.querySelector('#bag img').naturalWidth === 1080), 'l\'affiche imprimée par le jeu s\'affiche');
    for (const [w, h] of [[360, 640], [667, 331]]) {
      await phone.page.setViewportSize({ width: w, height: h });
      await phone.page.waitForTimeout(500);
      await phone.snap(`affiche_${w}`);
      check(await phone.frame.evaluate(() => [...document.querySelectorAll('#bag button')].filter((b) => !b.hidden).every((b) => b.getBoundingClientRect().bottom <= innerHeight)), `boutons à l'écran en ${w} × ${h}`);
    }
    const [file] = await Promise.all([phone.page.waitForEvent('download', { timeout: 8000 }), phone.frame.locator('#bag button').nth(1).click()]);
    check(file.suggestedFilename() === 'al-dente-champion-de-france.jpg', 'et s\'enregistre');
    await phone.frame.locator('#bag button').nth(2).click();
    check(await phone.frame.evaluate(() => bag.hidden), 'Fermer la referme');
  } catch (e) {
    check(false, String(e));
  }
  console.log(failures ? 'PARTAGE KO' : 'PARTAGE OK');
  await browser.close();
  process.exit(failures ? 1 : 0);
})();
