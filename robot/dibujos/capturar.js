// Saca una imagen de cada dibujo. Uso: node capturar.js dibujos.html carpeta/
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

(async () => {
  const [html, carpeta] = process.argv.slice(2);
  fs.mkdirSync(carpeta, { recursive: true });
  const b = await chromium.launch();
  const p = await b.newPage({
    viewport: { width: 720, height: 300 },
    deviceScaleFactor: 1.5,
  });
  await p.goto('file://' + path.resolve(html));
  for (const d of await p.$$('svg.d')) {
    await d.screenshot({
      path: path.join(carpeta, (await d.getAttribute('id')) + '.png'),
    });
  }
  await b.close();
})();
