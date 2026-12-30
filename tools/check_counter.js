// Le compteur d'étapes dans Chromium, sur un export dont data/counter.json a une adresse :
// node tools/check_counter.js [dossier] [captures]. Rien ne sort : itch.io, github.io et le compteur sont imités.
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(process.argv[2] || 'build/web'), shots = process.argv[3] || 'build/shots';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

const HOSTS = ['html-classic.itch.zone', 'menather.github.io'];

// Une nouvelle carrière, puis de quoi recevoir la première étape.
async function play(browser, host, reply) {
  const context = await browser.newContext({ locale: 'fr-FR', viewport: { width: 1280, height: 720 } });
  const page = await context.newPage(), logs = [], sent = [], errors = [];
  page.on('console', (m) => logs.push(m.text()));
  page.on('pageerror', (e) => errors.push(String(e)));
  await context.route('**/*', (route) => {
    const url = new URL(route.request().url());
    if (url.hostname === host) return route.continue();
    if (!url.hostname.endsWith('.workers.dev')) return route.abort();
    sent.push({ method: route.request().method(), path: url.pathname, headers: route.request().headers(), body: route.request().postData() });
    return reply ? route.fulfill({ status: reply, headers: { 'Access-Control-Allow-Origin': '*' } }) : route.abort();
  });
  const seen = async (text) => {
    for (let i = 0; i < 900 && !logs.some((l) => l.includes(text)); i++) await page.waitForTimeout(100);
    if (!logs.some((l) => l.includes(text))) throw new Error('Absent de la console : ' + text);
  };
  await page.goto(`http://${host}/`);
  await seen('BOOT_OK');
  await page.waitForTimeout(800);
  await page.keyboard.press('Escape');
  await page.waitForTimeout(500);
  await page.screenshot({ path: `${shots}/compteur_${host}_${reply}.png` });
  await page.keyboard.press('Escape');
  await page.mouse.click(927, 515, { delay: 100 }); // Nouvelle carrière
  await seen('SCREEN CreateScreen');
  await page.waitForTimeout(400);
  await page.mouse.click(917, 592, { delay: 100 }); // Monter sur le ring
  await seen('SCREEN StoryScreen');
  await page.waitForTimeout(2500);
  await page.mouse.click(1027, 684, { delay: 100 }); // Passer
  await seen('SCREEN CampScreen');
  await page.waitForTimeout(1500);
  await page.screenshot({ path: `${shots}/compteur_${host}_${reply}_camp.png` });
  await context.close();
  return { sent, errors };
}

(async () => {
  fs.mkdirSync(shots, { recursive: true });
  const server = http.createServer((req, res) => {
    const name = req.url.split('?')[0], file = path.join(root, path.normalize(name === '/' ? '/index.html' : name));
    if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
    fs.createReadStream(file).pipe(res);
  });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  // Les deux sites mènent au serveur d'ici, et passent pour sûrs comme en ligne : le son en a besoin.
  const browser = await require('./beta_pass')(await chromium.launch({ args: ['--no-proxy-server', `--host-resolver-rules=${HOSTS.map((h) => `MAP ${h} 127.0.0.1:${server.address().port}`).join(',')}`,
    `--unsafely-treat-insecure-origin-as-secure=${HOSTS.map((h) => 'http://' + h).join(',')}`] }));
  let bad = 0;
  const check = (ok, label) => { console.log(`[${ok ? 'ok' : 'ÉCHEC'}] ${label}`); bad += !ok; };
  try {
    const [itch, beta, blocked, full] = await Promise.all([play(browser, HOSTS[0], 204), play(browser, HOSTS[1], 204), play(browser, HOSTS[0], 0), play(browser, HOSTS[0], 503)]);
    console.log(JSON.stringify(itch.sent, null, 1));
    check(itch.sent.length === 1 && itch.sent[0].method === 'POST' && /^\/\d+\.\d+\.\d+\/start$/.test(itch.sent[0].path), 'itch.io : « partie commencée », une seule fois');
    check(!itch.sent[0]?.body && !itch.sent[0]?.headers.cookie, 'sans contenu ni cookie');
    check(beta.sent.length === 0, 'la bêta n\'envoie rien');
    check(blocked.sent.length === 1 && full.sent.length === 1, 'envoi bloqué ou compteur plein : pas d\'insistance');
    check([itch, beta, blocked, full].every((r) => !r.errors.length), 'le jeu continue sans erreur');
    [itch, beta, blocked, full].forEach((r) => r.errors.forEach((e) => console.log(e)));
  } catch (e) { console.error(e); bad++; }
  console.log(bad ? 'COMPTEUR KO' : 'COMPTEUR OK');
  await browser.close();
  server.close();
  process.exit(bad ? 1 : 0);
})();
