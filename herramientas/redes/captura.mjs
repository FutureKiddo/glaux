// Fotografía una página HTML local con Brave sin ventana (fondo transparente).
// Uso: node captura.mjs <página.html> <salida.png> <ancho> <alto>
// Usa las utilidades CDP de brave-newtab (dev/cdp.mjs).
import { writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// brave-newtab está en la carpeta personal (~/brave-newtab).
const { launch, sleep } = await import(pathToFileURL(join(homedir(), 'brave-newtab', 'dev', 'cdp.mjs')).href);

const [pagina, salida, ancho, alto] = process.argv.slice(2);
const b = await launch({ port: 9452, profile: process.env.TEMP + '\\lucero_cdp', size: `${ancho},${alto}` });
try {
  const p = await b.open('about:blank');
  await p.send('Emulation.setDeviceMetricsOverride', { width: Number(ancho), height: Number(alto), deviceScaleFactor: 2, mobile: false });
  await p.send('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
  await p.send('Page.enable');
  await p.send('Page.navigate', { url: pathToFileURL(pagina).href });
  await sleep(1500);
  const r = await p.send('Page.captureScreenshot', {
    format: 'png', captureBeyondViewport: true,
    clip: { x: 0, y: 0, width: Number(ancho), height: Number(alto), scale: 1 },
  });
  writeFileSync(salida, Buffer.from(r.result.data, 'base64'));
  console.log('ok', p.logs.join(' | '));
} finally {
  b.kill();
}
