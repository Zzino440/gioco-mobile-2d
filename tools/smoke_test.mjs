// Prova automatica della build web in un browser con schermo da telefono.
// Uso: node tools/smoke_test.mjs <cartella_build_web> <cartella_screenshot>
// Avvia un piccolo server locale, apre il gioco e su ogni telefono simulato:
//  1. screenshot della schermata iniziale, poi apre le opzioni, accende il contatore FPS e passa alla grafica
//     successiva (screenshot), le chiude ed entra in partita (il contatore resta acceso negli screenshot);
//  3. nella valle 3D preme più volte il pulsante d'attacco vicino al nemico e fa uno screenshot,
//     poi preme il pulsante di schivata (il personaggio deve rotolare) e fa uno screenshot;
//  4. trascina il joystick virtuale (il personaggio deve spostarsi davvero) e fa uno screenshot;
//  5. apre il menu di pausa e fa uno screenshot.
// Fallisce se ci sono errori nella console, se nessun nemico viene colpito, se la schivata non parte
// o se il personaggio non si sposta.
// Il browser di prova disegna il 3D senza scheda grafica, quindi è lento: le attese sono generose.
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
// La densità dei pixel è più bassa di quella vera: il 3D qui è disegnato dal processore e a piena
// definizione il browser di prova non riesce nemmeno a fare gli screenshot.
const phones = [
	{ name: "telefono-allungato", width: 920, height: 412, scale: 1.5 },
	{ name: "telefono-16-9", width: 640, height: 360, scale: 2 },
];

// Dimensioni di base del gioco (project.godot) e distanza dei comandi dai bordi (scripts/ui/hud.gd).
const BASE = { w: 1280, h: 720 };
const HUD_MARGIN = { x: 190, y: 170 };

// Con stretch "expand" il gioco scala in base al lato più corto e mostra più area sull'altro.
function hudPoints(p) {
	const s = Math.min(p.width / BASE.w, p.height / BASE.h);
	const y = p.height - HUD_MARGIN.y * s;
	const attack = { x: p.width - HUD_MARGIN.x * s, y };
	// Pulsante di schivata accanto a quello d'attacco (scripts/combattimento/comandi_combattimento.gd).
	const dodge = { x: attack.x - 178 * s, y: attack.y + 52 * s };
	return { s, joystick: { x: HUD_MARGIN.x * s, y }, attack, dodge };
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Trascina un dito da "from" di (dx, dy) e lo tiene premuto per "holdMs".
async function dragAndHold(cdp, from, dx, dy, holdMs) {
	const pt = (x, y) => [{ x: Math.round(x), y: Math.round(y), id: 1 }];
	await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: pt(from.x, from.y) });
	for (let i = 1; i <= 8; i++) {
		await cdp.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: pt(from.x + (dx * i) / 8, from.y + (dy * i) / 8) });
		await sleep(30);
	}
	await sleep(holdMs);
}

async function release(cdp) {
	await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
const hits = {};
const moved = {};
const grafica = {};
const dodged = {};
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.setDefaultTimeout(120000);
	hits[p.name] = 0;
	moved[p.name] = false;
	grafica[p.name] = false;
	dodged[p.name] = false;
	page.on("console", (m) => {
		if (m.type() === "error") errors.push(`[${p.name}] ${m.text()}`);
		if (m.text().includes("[gioco]")) {
			console.log(`[${p.name}] ${m.text()}`);
			if (m.text().includes("colpito")) hits[p.name]++;
			if (m.text().includes("si è mosso")) moved[p.name] = true;
			if (m.text().includes("[gioco] schivata")) dodged[p.name] = true;
			if (m.text().includes("[gioco] grafica ")) grafica[p.name] = true;
		}
	});
	page.on("pageerror", (e) => errors.push(`[${p.name}] ${e.message}`));
	await page.goto("http://localhost:8060/index.html");
	await page.waitForTimeout(6000); // caricamento del motore
	await page.screenshot({ path: `${outDir}/${p.name}-1-avvio.png` });

	// Schermata iniziale (scenes/ui/schermata_iniziale.tscn). Le posizioni sono in pixel del gioco:
	// il lato corto resta quello di BASE, l'altro dipende dal telefono. Vanno tenute allineate alle scene.
	const scala = Math.min(p.width / BASE.w, p.height / BASE.h);
	const larghezza = p.width / scala;
	const altezza = p.height / scala;
	const tocca = async (x, y) => { await page.touchscreen.tap(Math.round(x * scala), Math.round(y * scala)); await page.waitForTimeout(700); };
	const pulsanteIniziale = (n) => altezza * 0.42 + 42 + 102 * n; // 0 Nuova partita, 1 Continua, 2 Opzioni
	await tocca(larghezza / 2, pulsanteIniziale(2));
	// Pannello opzioni (scenes/ui/pannello_opzioni.tscn): Mostra FPS e Grafica nella colonna destra.
	await tocca(larghezza / 2 + 325, 468); // Mostra FPS
	await tocca(larghezza / 2 + 325, 380); // Grafica: al primo avvio passa alla successiva
	await page.screenshot({ path: `${outDir}/${p.name}-2-opzioni.png` });
	await tocca(larghezza / 2, 562); // Indietro
	await tocca(larghezza / 2, pulsanteIniziale(0));
	await page.waitForTimeout(4000); // caricamento della valle 3D

	const hud = hudPoints(p);
	// Un nemico parte accanto al giocatore e lo raggiunge subito: si attacca prima di muoversi.
	for (let i = 0; i < 4; i++) {
		await page.touchscreen.tap(Math.round(hud.attack.x), Math.round(hud.attack.y));
		await page.waitForTimeout(i === 1 ? 60 : 450);
		if (i === 1) {
			await page.screenshot({ path: `${outDir}/${p.name}-3-attacco.png` });
			await page.waitForTimeout(390);
		}
	}

	// Schivata: il personaggio rotola in avanti.
	await page.touchscreen.tap(Math.round(hud.dodge.x), Math.round(hud.dodge.y));
	await page.waitForTimeout(250);
	await page.screenshot({ path: `${outDir}/${p.name}-3b-schivata.png` });
	await page.waitForTimeout(900);

	// Joystick verso destra e in basso: il personaggio deve spostarsi e la telecamera seguirlo.
	const cdp = await ctx.newCDPSession(page);
	await dragAndHold(cdp, hud.joystick, 80 * hud.s, 40 * hud.s, 3500);
	await page.screenshot({ path: `${outDir}/${p.name}-4-joystick.png` });
	await release(cdp);
	await page.waitForTimeout(300);
	await tocca(larghezza - 24 - 48, 24 + 48); // pulsante di pausa (scenes/ui/barra_stato.tscn)
	await page.screenshot({ path: `${outDir}/${p.name}-5-pausa.png` });
	await ctx.close();
}
await browser.close();
server.close();

for (const [name, n] of Object.entries(hits)) {
	if (n === 0) errors.push(`[${name}] nessun nemico colpito con il pulsante d'attacco`);
}
for (const [name, ok] of Object.entries(dodged)) {
	if (!ok) errors.push(`[${name}] la schivata non è partita con il suo pulsante`);
}
for (const [name, ok] of Object.entries(grafica)) {
	if (!ok) errors.push(`[${name}] il pulsante Grafica delle opzioni non ha cambiato preset`);
}
for (const [name, ok] of Object.entries(moved)) {
	if (!ok) errors.push(`[${name}] il personaggio non si è spostato con il joystick`);
}
fs.writeFileSync(`${outDir}/errori.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Nessun errore: joystick, attacco e schivata funzionano su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
