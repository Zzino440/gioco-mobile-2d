// Prova automatica della seconda zona (Gola di Frassino) nella build web.
// Uso: node tools/demo_gola_test.mjs <cartella_build_web> <cartella_screenshot>
// Apre index.html?scena=demo_gola su due telefoni simulati: la gola si deve aprire già in spedizione, e quando
// la demo torna col corno si deve riaprire la scena dell'accampamento. Fallisce anche per errori nella console.
// Con l'incarico fatto e lo scudo indossato si deve vedere anche il tasto della prima abilità.
// Screenshot: arrivo nella gola (con il tasto dell'abilità), ritorno all'accampamento.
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
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const errors = [];
for (const p of phones) {
	const ctx = await browser.newContext({ viewport: { width: p.width, height: p.height }, deviceScaleFactor: p.scale, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	page.setDefaultTimeout(120000);
	const log = [];
	page.on("console", (m) => {
		const text = m.text();
		if (m.type() === "error") errors.push(`[${p.name}] ${text}`);
		if (!text.startsWith("[demo]") && !text.startsWith("[gioco]")) return;
		console.log(`[${p.name}] ${text}`);
		log.push(text);
	});
	page.on("pageerror", (e) => errors.push(`[${p.name}] ${e.message}`));
	const attendi = async (pezzo, ms, cosa) => {
		const fine = Date.now() + ms;
		while (Date.now() < fine) {
			if (log.some((t) => t.includes(pezzo))) return true;
			await page.waitForTimeout(250);
		}
		errors.push(`[${p.name}] ${cosa}`);
		return false;
	};
	await page.goto("http://localhost:8062/index.html?scena=demo_gola");
	await attendi("[demo] gola pronta", 150000, "la Gola di Frassino non si è aperta");
	if (!log.some((t) => t.includes("spedizione partita: gola_di_frassino"))) errors.push(`[${p.name}] arrivando nella gola non si è in spedizione`);
	await attendi("[demo] abilità pronta: true, tasto in vista: true", 20000, "con incarico fatto e scudo indossato il tasto della carica con lo scudo non si vede");
	await attendi("[demo] urlo pronto: true, tasto in vista: true", 20000, "con tutti i segreti della valle trovati il tasto dell'urlo di guerra non si vede");
	await page.waitForTimeout(4000);
	await page.screenshot({ path: `${outDir}/${p.name}-gola-1-arrivo.png` });
	// La demo torna col corno: deve riaprirsi la scena dell'accampamento.
	await attendi("[gioco] ritorno alla scena dell'accampamento", 180000, "col corno non parte il ritorno all'accampamento");
	await attendi("[demo] tornato al campo", 180000, "dopo il corno non si riapre la scena dell'accampamento");
	await page.waitForTimeout(4000);
	await page.screenshot({ path: `${outDir}/${p.name}-gola-2-ritorno.png` });
	await ctx.close();
}
await browser.close();
server.close();
fs.writeFileSync(`${outDir}/errori-gola.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Gola: si arriva in spedizione e col corno si torna alla scena dell'accampamento su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
