// Prova automatica della build web in un browser con schermo da telefono.
// Uso: node tools/smoke_test.mjs <cartella_build_web> <cartella_screenshot>
// Avvia un piccolo server locale, apre il gioco e lo attraversa toccando lo schermo:
// schermata iniziale, opzioni, partita (con un tocco per muoversi) e menu di pausa.
// Salva uno screenshot per ogni passo. Fallisce se ci sono errori nella console.
import { chromium } from "playwright";
import http from "node:http";
import fs from "node:fs";
import path from "node:path";

const [buildDir = "build/web", outDir = "screenshots"] = process.argv.slice(2);
fs.mkdirSync(outDir, { recursive: true });

const types = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png" };
const server = http.createServer((req, res) => {
	const root = path.resolve(buildDir);
	const file = path.resolve(root, "." + decodeURIComponent(new URL(req.url, "http://x").pathname));
	if (!file.startsWith(root)) { res.writeHead(403).end(); return; }
	fs.readFile(file, (err, data) => {
		if (err) { res.writeHead(404).end(); return; }
		res.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream" }).end(data);
	});
}).listen(8060);

// Telefoni di prova: uno molto allungato (come il tuo) e uno classico 16:9.
const phones = [
	{ name: "telefono-allungato", width: 412, height: 920, scale: 2.625 },
	{ name: "telefono-16-9", width: 360, height: 640, scale: 3 },
];

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.on("console", (m) => { if (m.type() === "error") errors.push(`[${p.name}] ${m.text()}`); });
	page.on("pageerror", (e) => errors.push(`[${p.name}] ${e.message}`));
	// Le posizioni sono in pixel del gioco (larghezza sempre 720, altezza che dipende dal telefono):
	// tocca() le converte in pixel della pagina. Devono restare allineate alle scene in scenes/ui/.
	const scala = p.width / 720;
	const altezza = p.height / scala;
	const tocca = async (x, y) => { await page.touchscreen.tap(Math.round(x * scala), Math.round(y * scala)); await page.waitForTimeout(700); };
	const pulsanteIniziale = (n) => altezza * 0.52 + 50 + 124 * n; // Nuova partita, Continua, Opzioni
	await page.goto("http://localhost:8060/index.html");
	await page.waitForTimeout(6000); // caricamento del motore
	await page.screenshot({ path: `${outDir}/${p.name}-1-avvio.png` });
	await tocca(360, pulsanteIniziale(2)); // Opzioni
	await page.screenshot({ path: `${outDir}/${p.name}-2-opzioni.png` });
	await tocca(360, altezza / 2 + 255); // Indietro
	await tocca(360, pulsanteIniziale(0)); // Nuova partita
	await page.waitForTimeout(1000);
	// Tocco in basso a sinistra, vicino al bordo: il personaggio deve andarci restando visibile.
	await page.touchscreen.tap(Math.round(p.width * 0.2), Math.round(p.height * 0.9));
	await page.waitForTimeout(2500);
	await page.screenshot({ path: `${outDir}/${p.name}-3-gioco.png` });
	await tocca(720 - 24 - 48, 24 + 48); // pulsante di pausa nell'HUD
	await page.screenshot({ path: `${outDir}/${p.name}-4-pausa.png` });
	await ctx.close();
}
await browser.close();
server.close();

fs.writeFileSync(`${outDir}/errori.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Nessun errore nella console.");
process.exit(errors.length ? 1 : 0);
