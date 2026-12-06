// Prova automatica della demo dei sistemi (dialoghi, zaino, salvataggio) nella build web.
// Uso: node tools/demo_sistemi_test.mjs <cartella_build_web> <cartella_screenshot>
// Apre index.html?scena=demo_sistemi su due telefoni simulati e, toccando lo schermo come un giocatore:
//  1. raccoglie gli oggetti a terra;
//  2. parla con Hjalda, scambia le pelli con l'ascia e chiede una pozione;
//  3. usa una cura, salva, inizia una nuova partita e carica;
//  4. controlla che dopo il caricamento lo stato sia identico a quello salvato.
// La demo scrive in console le coordinate dei pulsanti ("[demo] pos ...") e lo stato ("[demo] stato: ...").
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
}).listen(8061);

// Telefoni in verticale; se il gioco è orizzontale (project.godot) si girano.
const project = fs.existsSync("project.godot") ? fs.readFileSync("project.godot", "utf8") : "";
const baseW = Number(project.match(/viewport_width=(\d+)/)?.[1] ?? 720);
const baseH = Number(project.match(/viewport_height=(\d+)/)?.[1] ?? 1280);
const phones = [
	{ name: "telefono-allungato", width: 412, height: 920, scale: 2.625 },
	{ name: "telefono-16-9", width: 360, height: 640, scale: 3 },
].map((p) => (baseW > baseH ? { ...p, width: p.height, height: p.width } : p));

// Tempo per far scorrere una battuta (effetto macchina da scrivere a 45 caratteri/s).
const LINE_WAIT = 2800;

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	const pos = {}; // nome -> { x, y } in pixel CSS
	const states = [];
	const fail = (msg) => errors.push(`[${p.name}] ${msg}`);
	page.on("console", (m) => {
		const text = m.text();
		if (m.type() === "error") fail(text);
		if (!text.startsWith("[demo]")) return;
		console.log(`[${p.name}] ${text}`);
		const mp = text.match(/^\[demo\] pos (\S+) (-?\d+) (-?\d+) (\d+)$/);
		if (mp) {
			const k = p.width / Number(mp[4]); // da pixel di gioco a pixel CSS (larghezza vista dal gioco)
			pos[mp[1]] = { x: Number(mp[2]) * k, y: Number(mp[3]) * k };
		}
		const ms = text.match(/^\[demo\] stato: (.*)$/);
		if (ms) states.push(ms[1]);
	});
	page.on("pageerror", (e) => fail(e.message));

	const tap = async (name, wait = 500) => {
		if (!pos[name]) { fail(`pulsante "${name}" non trovato`); return; }
		await page.touchscreen.tap(Math.round(pos[name].x), Math.round(pos[name].y));
		await page.waitForTimeout(wait);
	};
	// Tocco nella parte alta dello schermo: fa avanzare il dialogo.
	const next = async () => {
		await page.touchscreen.tap(Math.round(p.width / 2), Math.round(p.height * 0.15));
		await page.waitForTimeout(LINE_WAIT);
	};
	// Le scelte cambiano posizione a ogni battuta: si azzerano e si aspetta che la demo le ricomunichi.
	const choose = async (index) => {
		await page.waitForTimeout(300);
		await tap(`scelta_${index}`, 0);
		for (const k of Object.keys(pos)) if (k.startsWith("scelta_")) delete pos[k];
		await page.waitForTimeout(LINE_WAIT);
	};

	await page.goto("http://localhost:8061/index.html?scena=demo_sistemi");
	await page.waitForTimeout(7000);
	await page.screenshot({ path: `${outDir}/${p.name}-demo-1-avvio.png` });

	for (const name of ["PelleA", "PelleB", "Idromele", "Chiave"]) await tap(name, 400);
	await page.screenshot({ path: `${outDir}/${p.name}-demo-2-raccolti.png` });

	await tap("parla", LINE_WAIT);   // "Un viso nuovo a Skarnvik..."
	await next();                    // "Sono Hjalda..."
	await next();                    // "Che ti serve?" con 4 scelte
	await page.screenshot({ path: `${outDir}/${p.name}-demo-3-scelte.png` });
	await choose(1);                 // "Ecco 5 pelli di lupo."
	await next();                    // torna al menu
	await choose(0);                 // "Hai una pozione per il viaggio?"
	await next();                    // menu: ora 2 scelte (cripta, niente)
	await choose(1);                 // "Niente, grazie."
	await next();                    // fine dialogo

	await tap("usa", 600);
	await tap("salva", 800);
	const saved = states.at(-1);
	await page.screenshot({ path: `${outDir}/${p.name}-demo-4-salvato.png` });
	await tap("nuova", 2000);
	const afterNew = states.at(-1);
	await tap("carica", 2500);
	const loaded = states.at(-1);
	await page.screenshot({ path: `${outDir}/${p.name}-demo-5-caricato.png` });

	console.log(`[${p.name}] salvato:  ${saved}\n[${p.name}] nuova:    ${afterNew}\n[${p.name}] caricato: ${loaded}`);
	if (!saved || !saved.includes("ascia_di_ferro:1")) fail(`dopo il dialogo manca l'ascia nello zaino: ${saved}`);
	if (!saved || !saved.includes("a_terra=0")) fail(`non tutti gli oggetti sono stati raccolti: ${saved}`);
	if (!afterNew || !afterNew.includes("zaino= ")) fail(`"Nuova partita" non svuota lo zaino: ${afterNew}`);
	if (loaded !== saved) fail(`lo stato caricato è diverso da quello salvato:\n  salvato:  ${saved}\n  caricato: ${loaded}`);
	await ctx.close();
}
await browser.close();
server.close();

fs.writeFileSync(`${outDir}/errori-demo.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Demo sistemi: raccolta, dialogo, salvataggio e caricamento funzionano su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
