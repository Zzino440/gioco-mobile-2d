// Prova automatica della raccolta nella build web.
// Uso: node tools/demo_raccolta_test.mjs <cartella_build_web> <cartella_screenshot>
// Apre index.html?scena=demo_raccolta (valle senza nemici, nodi attorno al giocatore) su due telefoni
// simulati e preme il pulsante d'attacco come un giocatore: il giocatore si gira da solo verso il pino,
// lo colpisce e lo abbatte. Il legno resta a terra in un mucchio (niente entra nello zaino da solo):
// si tocca "interagisci", si apre la schermata di loot e "Prendi tutto" lo mette nello zaino.
// Fallisce se ci sono errori nella console, se nessun colpo arriva su un nodo, se il pino non cade,
// se il legno entra nello zaino prima di "Prendi tutto" o se non ci entra dopo.
// Screenshot: avvio, durante i colpi, dopo l'abbattimento (mucchio a terra), schermata di loot.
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
}).listen(8062);

const phones = [
	{ name: "telefono-allungato", width: 920, height: 412, scale: 1.5 },
	{ name: "telefono-16-9", width: 640, height: 360, scale: 2 },
];
// Dimensioni di base del gioco (project.godot) e distanza del pulsante d'attacco dai bordi (scripts/ui/hud.gd).
const BASE = { w: 1280, h: 720 };
const HUD_MARGIN = { x: 190, y: 170 };

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.setDefaultTimeout(120000);
	const stato = { colpi: 0, abbattuti: 0, raccolti: 0, pronta: false, interagisci: null, prendiTutto: null };
	page.on("console", (m) => {
		const text = m.text();
		if (m.type() === "error") errors.push(`[${p.name}] ${text}`);
		const mp = text.match(/^\[demo\] pos interagisci (-?\d+) (-?\d+) (\d+)$/);
		if (mp) { const k = p.width / Number(mp[3]); stato.interagisci = { x: Number(mp[1]) * k, y: Number(mp[2]) * k }; }
		const ml = text.match(/^\[ui\] pos bottino_prendi_tutto (-?\d+) (-?\d+) (\d+)$/);
		if (ml) { const k = p.width / Number(ml[3]); stato.prendiTutto = { x: Number(ml[1]) * k, y: Number(ml[2]) * k }; }
		if (!text.includes("[gioco]")) return;
		console.log(`[${p.name}] ${text}`);
		if (text.includes("demo raccolta pronta")) stato.pronta = true;
		if (text.includes("raccolta colpo:")) stato.colpi++;
		if (/raccolta: pino ->/.test(text)) stato.abbattuti++;
		if (text.includes("bottino raccolto:") && text.includes("Legno")) stato.raccolti++;
	});
	page.on("pageerror", (e) => errors.push(`[${p.name}] ${e.message}`));
	await page.goto("http://localhost:8062/index.html?scena=demo_raccolta");
	await page.waitForTimeout(9000); // motore e valle 3D
	await page.screenshot({ path: `${outDir}/${p.name}-raccolta-1-avvio.png` });

	const s = Math.min(p.width / BASE.w, p.height / BASE.h);
	const attacco = { x: Math.round(p.width - HUD_MARGIN.x * s), y: Math.round(p.height - HUD_MARGIN.y * s) };
	// Il browser di prova disegna pochi fotogrammi al secondo: un colpo ogni secondo e mezzo.
	for (let i = 0; i < 7 && stato.abbattuti === 0; i++) {
		await page.touchscreen.tap(attacco.x, attacco.y);
		await page.waitForTimeout(1500);
		if (i === 1) await page.screenshot({ path: `${outDir}/${p.name}-raccolta-2-colpi.png` });
	}
	await page.waitForTimeout(3500); // il pino cade, il mucchio di legna resta a terra
	await page.screenshot({ path: `${outDir}/${p.name}-raccolta-3-abbattuto.png` });
	if (stato.raccolti > 0) errors.push(`[${p.name}] il legno è entrato nello zaino da solo`);
	// "Interagisci" sul mucchio apre la schermata di loot, poi "Prendi tutto".
	if (stato.interagisci) await page.touchscreen.tap(Math.round(stato.interagisci.x), Math.round(stato.interagisci.y));
	else errors.push(`[${p.name}] il pulsante "interagisci" non è comparso`);
	for (let i = 0; i < 30 && !stato.prendiTutto; i++) await page.waitForTimeout(1000);
	await page.waitForTimeout(1200);
	await page.screenshot({ path: `${outDir}/${p.name}-raccolta-4-bottino.png` });
	if (stato.prendiTutto) await page.touchscreen.tap(Math.round(stato.prendiTutto.x), Math.round(stato.prendiTutto.y));
	else errors.push(`[${p.name}] toccando "interagisci" non si apre la schermata di loot`);
	for (let i = 0; i < 20 && stato.raccolti === 0; i++) await page.waitForTimeout(1000);

	if (!stato.pronta) errors.push(`[${p.name}] la demo della raccolta non si è aperta`);
	if (stato.colpi === 0) errors.push(`[${p.name}] nessun colpo è arrivato su un nodo di raccolta`);
	if (stato.abbattuti === 0) errors.push(`[${p.name}] il pino non è stato abbattuto (${stato.colpi} colpi)`);
	if (stato.raccolti === 0) errors.push(`[${p.name}] con "Prendi tutto" il legno non è finito nello zaino`);
	await ctx.close();
}
await browser.close();
server.close();
fs.writeFileSync(`${outDir}/errori-raccolta.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Raccolta: il pino si abbatte, il legno resta a terra e con Prendi tutto arriva nello zaino su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
