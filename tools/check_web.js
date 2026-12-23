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
    // Le bouton de test se trouve sous le centre de l'écran.
    await page.mouse.click(box.x + box.width / 2, box.y + box.height * 0.64, { delay: 100 });
    await waitLog('CLICKS=1');
    await page.waitForTimeout(300);
    await page.screenshot({ path: shot });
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
