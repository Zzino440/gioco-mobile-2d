// Prova automatica delle porte tra scene (Catacomba del Tumulo, sotto la Pietraia) nella build web.
// Uso: node tools/demo_catacomba_test.mjs <cartella_build_web> <cartella_screenshot>
// Apre index.html?scena=demo_catacomba su due telefoni simulati: la demo attraversa la porta del tumulo, la
// catacomba si deve aprire con la spedizione ancora in corso, e uscendo si deve tornare nella Pietraia.
// Fallisce anche per errori nella console. Screenshot: dentro la catacomba, di nuovo fuori.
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
}).listen(8063);

const AVVISO_MAPPA = ["Navigation region synchronization had", "More than 2 edges tried to occupy", "logical error in the navigation mesh geometry",
	"Consider baking with a higher 'cell_size'", "merge_rasterizer_cell_scale", "navmesh_edge_merge_errors", "_build_step_find_edge_connection_pairs"];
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
		// La demo apre la porta senza un tocco vero: il browser rifiuta la vibrazione e lo scrive, non è un errore del gioco.
		// Nella Pietraia (già su main) la mappa dei nemici dà un avviso di Godot su un bordo doppio: è noto e
		// non riguarda le porte, quindi qui si scrive nel registro senza far fallire la prova.
		const noto = text.includes("navigator.vibrate") || AVVISO_MAPPA.some((pezzo) => text.includes(pezzo));
		if (m.type() === "error" && noto) console.log(`[${p.name}] (avviso noto) ${text}`);
		if (m.type() === "error" && !noto) errors.push(`[${p.name}] ${text}`);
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
	await page.goto("http://localhost:8063/index.html?scena=demo_catacomba");
	await attendi("[gioco] porta: PortaDelTumulo", 150000, "la porta del tumulo non si è aperta");
	await attendi("[demo] catacomba pronta", 150000, "la Catacomba del Tumulo non si è aperta");
	if (!log.some((t) => t.includes("[demo] catacomba pronta") && t.includes("in spedizione: true"))) errors.push(`[${p.name}] dentro la catacomba la spedizione non continua`);
	if (!log.some((t) => t.includes("[gioco] arrivo dalla porta: PortaUscita"))) errors.push(`[${p.name}] nella catacomba non si compare accanto alla porta d'uscita`);
	await page.waitForTimeout(4000);
	await page.screenshot({ path: `${outDir}/${p.name}-catacomba-1-dentro.png` });
	// La demo esce dalla porta: si deve tornare nella Pietraia, sempre in spedizione, accanto alla porta del tumulo.
	await attendi("[demo] di nuovo fuori, in spedizione: true", 240000, "uscendo dalla porta non si torna nella Pietraia in spedizione");
	if (!log.some((t) => t.includes("[gioco] arrivo dalla porta: PortaDelTumulo"))) errors.push(`[${p.name}] uscendo non si compare accanto alla porta del tumulo`);
	await page.waitForTimeout(3000);
	await page.screenshot({ path: `${outDir}/${p.name}-catacomba-2-fuori.png` });
	await ctx.close();
}
await browser.close();
server.close();
fs.writeFileSync(`${outDir}/errori-catacomba.txt`, errors.join("\n") || "nessun errore\n");
console.log(errors.length ? errors.join("\n") : "Catacomba: si entra e si esce dalla porta restando in spedizione su tutti i telefoni.");
process.exit(errors.length ? 1 : 0);
