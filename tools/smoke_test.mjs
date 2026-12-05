// Prova automatica della build web in un browser con schermo da telefono.
// Uso: node tools/smoke_test.mjs <cartella_build_web> <cartella_screenshot>
// Avvia un piccolo server locale, apre il gioco, fa uno screenshot,
// simula un tocco e fa un secondo screenshot. Fallisce se ci sono errori.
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
	await page.goto("http://localhost:8060/index.html");
	await page.waitForTimeout(6000); // caricamento del motore
	await page.screenshot({ path: `${outDir}/${p.name}-1-avvio.png` });
	// Tocco in basso a sinistra, vicino al bordo: il personaggio deve andarci restando visibile.
	await page.touchscreen.tap(Math.round(p.width * 0.2), Math.round(p.height * 0.9));
	await page.waitForTimeout(2500);
	await page.screenshot({ path: `${outDir}/${p.name}-2-dopo-tocco.png` });
	await ctx.close();
}
await browser.close();
server.close();

fs.writeFileSync(`${outDir}/errori.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Nessun errore nella console.");
process.exit(errors.length ? 1 : 0);
