// Prova automatica della spedizione nella build web.
// Uso: node tools/demo_spedizione_test.mjs <cartella_build_web> <cartella_screenshot>
// Apre index.html?scena=demo_spedizione su due telefoni simulati e, toccando il pulsante "interagisci":
//  1. apre un sacco del viandante: il bottino deve uscire e finire nello zaino;
//  2. suona il corno alla pietra: deve arrivare l'ondata e partire il conto alla rovescia;
//  3. aspetta la barca: si torna all'accampamento con il riepilogo del bottino.
// La demo scrive in console dove si trova il pulsante ("[demo] pos interagisci x y larghezza").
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
}).listen(8062);

// Stessi telefoni di tools/smoke_test.mjs.
// Con TELEFONI (nomi separati da virgola) si prova solo una parte dei telefoni: la CI ne fa uno per job.
const scelti = (process.env.TELEFONI || "").split(",").map((t) => t.trim()).filter(Boolean);
const phones = [
	{ name: "telefono-allungato", width: 920, height: 412, scale: 1.5 },
	{ name: "telefono-16-9", width: 640, height: 360, scale: 2 },
].filter((p) => !scelti.length || scelti.includes(p.name));
if (phones.length === 0) {
	console.error(`Nessun telefono con nome in TELEFONI=${process.env.TELEFONI}`);
	process.exit(1);
}

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.setDefaultTimeout(120000);
	const log = [];
	let button = null; // posizione del pulsante in pixel CSS
	let prendiTutto = null; // posizione di "Prendi tutto" nella schermata di loot
	const ui = {}; // altri pulsanti dell'interfaccia: nome -> posizione
	const fail = (msg) => errors.push(`[${p.name}] ${msg}`);
	page.on("console", (m) => {
		const text = m.text();
		// Chrome rifiuta la vibrazione finché il primo tocco non è finito e lo scrive come errore:
		// succede al primo pulsante premuto (ora lo stendardo), non è un difetto del gioco.
		if (m.type() === "error" && !text.includes("navigator.vibrate")) fail(text);
		const ml = text.match(/^\[ui\] pos bottino_prendi_tutto (-?\d+) (-?\d+) (\d+)$/);
		if (ml) {
			const k = p.width / Number(ml[3]);
			prendiTutto = { x: Number(ml[1]) * k, y: Number(ml[2]) * k };
			log.push(text);
		}
		const mu = text.match(/^\[ui\] pos (incarichi_\w+) (-?\d+) (-?\d+) (\d+)$/);
		if (mu) {
			const k = p.width / Number(mu[4]);
			ui[mu[1]] = { x: Number(mu[2]) * k, y: Number(mu[3]) * k };
			log.push(text);
		}
		if (!text.startsWith("[demo]") && !text.startsWith("[gioco]")) return;
		console.log(`[${p.name}] ${text}`);
		log.push(text);
		// Dopo lo spostamento al sacco vale solo la posizione scritta dopo: quella dello stendardo è vecchia.
		if (text === "[demo] al sacco") button = null;
		const mp = text.match(/^\[demo\] pos interagisci (-?\d+) (-?\d+) (\d+)$/);
		if (mp) {
			const k = p.width / Number(mp[3]); // da pixel di gioco a pixel CSS
			button = { x: Number(mp[1]) * k, y: Number(mp[2]) * k };
		}
	});
	page.on("pageerror", (e) => fail(e.message));

	// Aspetta una riga di console (fino a `ms`), poi segnala se non è arrivata.
	const attendi = async (pezzo, ms, cosa) => {
		const fine = Date.now() + ms;
		while (Date.now() < fine) {
			if (log.some((t) => t.includes(pezzo))) return true;
			await page.waitForTimeout(250);
		}
		fail(cosa);
		return false;
	};
	const tocca = async () => {
		if (!button) { fail('pulsante "interagisci" non comparso'); return; }
		await page.touchscreen.tap(Math.round(button.x), Math.round(button.y));
		button = null;
	};

	await page.goto("http://localhost:8062/index.html?scena=demo_spedizione");
	// Stendardo degli incarichi: si apre la schermata, si accetta il primo incarico e si chiude.
	await attendi("[demo] pos interagisci", 90000, "allo stendardo non compare il pulsante degli incarichi");
	await page.waitForTimeout(1000);
	await tocca();
	await attendi("[ui] pos incarichi_chiudi", 30000, "la schermata degli incarichi non si apre");
	await page.waitForTimeout(1200);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-0-incarichi.png` });
	if (ui.incarichi_primo) await page.touchscreen.tap(Math.round(ui.incarichi_primo.x), Math.round(ui.incarichi_primo.y));
	await attendi("[demo] incarico accettato", 20000, "il primo incarico non si accetta dalla schermata");
	await page.waitForTimeout(600);
	if (ui.incarichi_chiudi) await page.touchscreen.tap(Math.round(ui.incarichi_chiudi.x), Math.round(ui.incarichi_chiudi.y));
	await attendi("[demo] al sacco", 30000, "chiusa la schermata degli incarichi la demo non prosegue");
	for (let i = 0; i < 360 && !button; i++) await page.waitForTimeout(250);
	if (!button) fail("vicino al sacco non compare il pulsante per aprirlo");
	await page.waitForTimeout(1500);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-1-sacco.png` });

	await tocca();
	await attendi("[gioco] contenitore aperto", 20000, "il sacco non si è aperto con il pulsante");
	// Dopo aver frugato si apre la schermata di loot: niente entra nello zaino finché non si preme "Prendi tutto".
	await attendi("[ui] pos bottino_prendi_tutto", 30000, "aperto il sacco non compare la schermata di loot");
	await page.waitForTimeout(1200);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-2-bottino.png` });
	if (log.some((t) => t.includes("[gioco] bottino raccolto"))) fail("il bottino è entrato nello zaino da solo");
	if (prendiTutto) await page.touchscreen.tap(Math.round(prendiTutto.x), Math.round(prendiTutto.y));
	await attendi("[gioco] bottino raccolto", 90000, "il bottino del sacco non è finito nello zaino");

	// Di passaggio da un segreto: si scopre arrivandoci vicino, con l'avviso in alto.
	await attendi("[gioco] segreto trovato", 120000, "arrivando vicino al segreto non lo si scopre");
	await page.waitForTimeout(1500);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-2b-segreto.png` });

	await attendi("[demo] alla pietra del corno", 180000, "la demo non è arrivata alla pietra del corno");
	await page.waitForTimeout(2500);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-3-pietra.png` });
	await tocca();
	await attendi("[gioco] ondata del corno", 90000, "il corno non ha chiamato l'ondata");
	await page.waitForTimeout(3000);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-4-ondata.png` });

	// Sulla macchina della CI il gioco gira a pochi fotogrammi al secondo: i 6 secondi di resistenza possono durarne 70.
	await attendi("[gioco] ritorno all'accampamento", 180000, "resistendo all'ondata non si torna all'accampamento");
	await page.waitForTimeout(1500);
	await page.screenshot({ path: `${outDir}/${p.name}-spedizione-5-ritorno.png` });
	await ctx.close();
}
await browser.close();
server.close();

fs.writeFileSync(`${outDir}/errori-spedizione${scelti.length ? "-" + scelti.join("-") : ""}.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Nessun errore: sacco, corno e ritorno funzionano su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
