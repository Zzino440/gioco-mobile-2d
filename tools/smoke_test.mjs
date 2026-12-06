// Prova automatica della build web in un browser con schermo da telefono.
// Uso: node tools/smoke_test.mjs <cartella_build_web> <cartella_screenshot>
// Avvia un piccolo server locale, apre il gioco e su ogni telefono simulato:
//  1. screenshot della schermata iniziale, poi apre le opzioni, accende il contatore FPS e passa alla grafica
//     successiva (screenshot), le chiude ed entra in partita (il contatore resta acceso negli screenshot);
//  3. nella valle 3D preme più volte il pulsante d'attacco vicino al nemico e fa uno screenshot,
//     poi preme il pulsante di schivata (il personaggio deve rotolare) e fa uno screenshot;
//  4. trascina il joystick virtuale (il personaggio deve spostarsi davvero) e fa uno screenshot;
//  5. apre il menu di pausa e fa uno screenshot;
//  6. apre lo zaino, sceglie un oggetto (screenshot), va al banco da lavoro e sceglie una ricetta (screenshot).
// Fallisce se ci sono errori nella console, se nessun nemico viene colpito, se il personaggio non si sposta
// se la schivata non parte o se il banco da lavoro non mostra le ricette.
// I pulsanti si trovano dalle righe "[ui] pos <nome> <x> <y> <larghezza>" che il gioco scrive in console
// (scripts/ui/componenti/punti_prova.gd): se l'interfaccia cambia, la prova li trova lo stesso.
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
// Con la variabile TELEFONI (nomi separati da virgola) si prova solo una parte dei telefoni:
// la CI lancia un telefono per job, in parallelo, così la prova dura la metà.
const tuttiTelefoni = [
	{ name: "telefono-allungato", width: 920, height: 412, scale: 1.5 },
	{ name: "telefono-16-9", width: 640, height: 360, scale: 2 },
];
const scelti = (process.env.TELEFONI || "").split(",").map((t) => t.trim()).filter(Boolean);
const phones = scelti.length ? tuttiTelefoni.filter((p) => scelti.includes(p.name)) : tuttiTelefoni;
if (phones.length === 0) {
	console.error(`Nessun telefono con nome in TELEFONI=${process.env.TELEFONI}`);
	process.exit(1);
}

// Dimensioni di base del gioco (project.godot): serve solo per la lunghezza del trascinamento del joystick.
const BASE = { w: 1280, h: 720 };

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
const dodged = {};
const grafica = {};
const tutorial = {};
const depositato = {};
const prelevato = {};
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.setDefaultTimeout(120000);
	hits[p.name] = 0;
	moved[p.name] = false;
	dodged[p.name] = false;
	grafica[p.name] = false;
	tutorial[p.name] = false;
	const pos = {}; // nome -> { x, y } in pixel CSS
	let graficaPronta = false; // la copertura "Preparo la grafica…" è stata tolta
	page.on("console", (m) => {
		const text = m.text();
		if (m.type() === "error") errors.push(`[${p.name}] ${text}`);
		const mp = text.match(/^\[ui\] pos (\S+) (-?\d+) (-?\d+) (\d+)$/);
		if (mp) {
			const k = p.width / Number(mp[4]); // da pixel di gioco a pixel CSS
			pos[mp[1]] = { x: Number(mp[2]) * k, y: Number(mp[3]) * k };
		}
		if (text.includes("[gioco]")) {
			console.log(`[${p.name}] ${text}`);
			if (text.includes("colpito")) hits[p.name]++;
			if (text.includes("si è mosso")) moved[p.name] = true;
			if (text.includes("[gioco] schivata")) dodged[p.name] = true;
			if (text.includes("[gioco] grafica ")) grafica[p.name] = true;
			if (text.includes("[gioco] tutorial passo 1")) tutorial[p.name] = true;
			if (text.includes("[gioco] magazzino: messo")) depositato[p.name] = true;
			if (text.includes("[gioco] magazzino: preso")) prelevato[p.name] = true;
			if (text.includes("[gioco] grafica pronta")) graficaPronta = true;
		}
	});
	// Tocca un pulsante comunicato dal gioco; se non è mai arrivato la prova fallisce.
	const premi = async (nome, attesa = 700) => {
		// Con il 3D a 1-3 fotogrammi al secondo un pulsante può comparire in ritardo: si aspetta fino a 10 s.
		for (let t = 0; !pos[nome] && t < 20; t++) await page.waitForTimeout(500);
		if (!pos[nome]) { errors.push(`[${p.name}] pulsante "${nome}" non trovato`); return false; }
		await page.touchscreen.tap(Math.round(pos[nome].x), Math.round(pos[nome].y));
		await page.waitForTimeout(attesa);
		return true;
	};
	page.on("pageerror", (e) => errors.push(`[${p.name}] ${e.message}`));
	await page.goto("http://localhost:8060/index.html");
	await page.waitForTimeout(6000); // caricamento del motore
	await page.screenshot({ path: `${outDir}/${p.name}-1-avvio.png` });

	// Schermata iniziale (scenes/ui/schermata_iniziale.tscn).
	const scala = Math.min(p.width / BASE.w, p.height / BASE.h);
	await premi("opzioni");
	await premi("opzioni_mostra_fps", 400);
	await premi("opzioni_grafica", 600); // passa al preset successivo
	await page.screenshot({ path: `${outDir}/${p.name}-2-opzioni.png` });
	await premi("opzioni_indietro");
	await premi("nuova_partita", 4000); // caricamento della valle 3D
	// Entrando la zona è coperta da "Preparo la grafica…" (al massimo 3 s): si aspetta che sparisca.
	for (let t = 0; !graficaPronta && t < 30; t++) await page.waitForTimeout(500);

	// Un nemico parte accanto al giocatore e lo raggiunge subito: si attacca prima di muoversi.
	for (let i = 0; i < 4; i++) {
		await premi("attacco", i === 1 ? 60 : 450);
		if (i === 1) {
			await page.screenshot({ path: `${outDir}/${p.name}-3-attacco.png` });
			await page.waitForTimeout(390);
		}
	}

	// Schivata: il personaggio rotola in avanti.
	await premi("schivata", 250);
	await page.screenshot({ path: `${outDir}/${p.name}-3b-schivata.png` });
	await page.waitForTimeout(900);

	// Ancora all'accampamento: il magazzino (scheda dello zaino, la apre anche il forziere del campo).
	// Si deposita il primo oggetto dello zaino e lo si riprende.
	depositato[p.name] = false;
	prelevato[p.name] = false;
	await premi("zaino", 1200);
	await premi("scheda_magazzino", 1000);
	await premi("mag_zaino_0", 800);
	await page.screenshot({ path: `${outDir}/${p.name}-3c-magazzino.png` });
	await premi("mag_0", 800);
	await premi("chiudi", 800);

	// Joystick verso destra e in basso: il personaggio deve spostarsi e la telecamera seguirlo.
	const cdp = await ctx.newCDPSession(page);
	if (pos.joystick) {
		await dragAndHold(cdp, pos.joystick, 80 * scala, 40 * scala, 3500);
	} else {
		errors.push(`[${p.name}] joystick non trovato`);
	}
	await page.screenshot({ path: `${outDir}/${p.name}-4-joystick.png` });
	await release(cdp);
	await page.waitForTimeout(300);

	// Menu di pausa, poi si riprende.
	await premi("pausa");
	await page.screenshot({ path: `${outDir}/${p.name}-5-pausa.png` });
	// Dal menu di pausa si apre la mappa del mondo; chiudendola si torna a giocare.
	await premi("pausa_mappa", 1500);
	await page.screenshot({ path: `${outDir}/${p.name}-5b-mappa.png` });
	await premi("mappa_chiudi", 800);

	// Zaino: si sceglie il primo oggetto, poi al banco da lavoro si sceglie una ricetta (a inizio partita mancano i materiali: si trovano col bottino)
	// (la nuova partita dà bacche e muschio: GameState.STARTING_ITEMS).
	await premi("zaino", 1200);
	await premi("slot_0");
	await page.screenshot({ path: `${outDir}/${p.name}-6-zaino.png` });
	await premi("scheda_banco", 1000);
	await premi("ricetta_0");
	await premi("crea", 1000);
	await page.screenshot({ path: `${outDir}/${p.name}-7-banco.png` });
	await premi("chiudi");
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
for (const [name, ok] of Object.entries(tutorial)) {
	if (!ok) errors.push(`[${name}] alla nuova partita il tutorial non è partito`);
}
for (const [name, ok] of Object.entries(depositato)) {
	if (!ok) errors.push(`[${name}] toccando un oggetto nella scheda Magazzino non è stato depositato`);
}
for (const [name, ok] of Object.entries(prelevato)) {
	if (!ok) errors.push(`[${name}] toccando un oggetto del magazzino non è tornato nello zaino`);
}
for (const [name, ok] of Object.entries(moved)) {
	if (!ok) errors.push(`[${name}] il personaggio non si è spostato con il joystick`);
}
fs.writeFileSync(`${outDir}/${scelti.length ? `errori-${scelti.join("-")}` : "errori"}.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Nessun errore: joystick, attacco, schivata, magazzino, mappa del mondo, zaino e banco da lavoro funzionano su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
