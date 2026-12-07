# Bilanciamento

Come sono scelti i numeri del gioco, dove stanno e come si controllano. Chi cambia un numero parte da qui.
Il ciclo da servire: esplorare, raccogliere, combattere, fare bottino, creare, diventare più forti, con poco grind.

## Dove stanno i numeri

| Cosa | File |
|---|---|
| Vita, danni, tempi e velocità di giocatore e nemici, moltiplicatori per rischio, formula della difesa | `data/bilanciamento/personaggi.json` |
| Attacco e difesa degli oggetti (`attack_bonus`, `defense_bonus`), cure (`effect_value`) | `data/items/*.tres` |
| Bottino di nemici e contenitori | `data/bottino/nemici.json`, `data/bottino/contenitori.json` |
| Colpi, rese e ricrescita delle risorse | `data/raccolta/nodi.json` |
| Prezzi delle ricette | `data/recipes/*.tres` |
| Ricomparsa dei nemici e zona sicura, per zona | `data/zone/*.json` |
| Tempo di riempimento dei contenitori, corredo base | `data/spedizione/regole.json` |
| Soglie del bot che gioca da solo | `tools/bot_playtest/soglie.json` |

`player.gd` ed `enemy.gd` non hanno più numeri di combattimento nelle scene: in `_ready()` chiamano
`Bilanciamento.applica()` (`scripts/systems/bilanciamento.gd`), che copia i valori del file nei campi con lo
stesso nome (`"vita"` va nel componente `Health`). Il tipo di un nemico è `Enemy.tipo()`: la sua
`tabella_bottino`, oppure il nome del file della scena. **Un nemico nuovo ha bisogno della sua voce in
`personaggi.json`**, altrimenti il test fallisce.

## Le regole della curva

Decise con Lorenzo il 05/12/2026. `tests/test_bilanciamento.tscn` le controlla su tutti i dati e blocca la build
se un numero esce dalla curva.

1. **Un nemico comune cade in 3-5 colpi** (i mini-boss hanno regole loro, più sotto) con l'arma adatta alla zona (viandante nella verde, ferro
   nell'arancione, runica nella rossa). A mani nude ne servono al massimo il doppio.
2. **Il giocatore regge 6-7 errori nella valle** contro il nemico più forte, 4-7 nelle zone arancioni, 3-5 nelle
   rosse (colpi presi senza armatura).
3. **Solo il colpo pesante (il terzo della serie) o un critico interrompono un nemico che carica.** Premere
   attacco a raffica non basta: la zona rossa a terra va schivata.
4. **Si può sempre schivare e sempre scappare**: preavviso di almeno mezzo secondo e più lungo di una schivata,
   nemici più lenti del giocatore.
5. **L'armatura aiuta ma non rende immuni**: con tutti i pezzi migliori si toglie al massimo metà del danno.
6. **Una cura rende tra il 5% e il 50% della vita.**
7. **Niente si ripopola uscendo e rientrando dal campo**: nemici, contenitori e risorse tornano col tempo.

## I numeri di oggi

Scala: il giocatore ha 100 punti vita, così le percentuali si leggono a occhio e c'è spazio per bonus piccoli.

| | Vita | Danno | Preavviso | Note |
|---|---|---|---|---|
| Giocatore, corredo base | 100 | 10 / 10 / 20 | | 4 a mani nude; critico 12%, danno doppio |
| Draugr minore | 30 | 10 | 0,6 s | Veloce: cade con una serie da tre |
| Draugr | 50 | 15 | 0,7 s | Serie da tre più un colpo |

| Guardiano del tumulo (mini-boss) | 180 | 25 | 0,9 s | 13-14 colpi, stende in 4 errori; colpo largo 2,1 m |

**Mini-boss** (`"boss": true` nel file): scontro lungo ma leggibile, 10-16 colpi con l'arma della zona, 3-5 errori,
preavviso di almeno 0,8 s, sempre un bottino garantito. Il Guardiano sta al tumulo a nord-ovest della Pietraia (dalla 0.49.0; prima era nella valle), accanto
al sarcofago e allo scrigno runico: lascia sempre la **chiave della cripta** che apre lo scrigno, più ossa e ferro,
e ogni tre uccisioni al massimo un pezzo raro. Torna dopo 10 minuti.
Si annunciano con un banner (nome e una riga di consiglio, campi `annuncio` e `annuncio_sconfitta`) quando si accorgono
del giocatore, al massimo una volta ogni 45 s, e quando cadono.

Per rischio della zona (`"rischio"` nel file): arancione vita ×1,6 e danno ×1,5; rossa vita ×2,4 e danno ×2.

| Arma | Attacco totale | Come si ottiene |
|---|---|---|
| Ascia del viandante | 10 | Corredo base |
| Ascia di ferro | 14 | Banco da lavoro |
| Ascia runica | 20 | Forzieri rari |

Difesa: `danno subito = danno × 100 / (100 + difesa)`, mai meno di 1. Scudo di legno 8, scudo di betulla 10, elmo di
ferro 10, corazza di pelle 15: con betulla, elmo e corazza (35) si subisce il 26% in meno.

Tempi che chiudono i trucchi: un nemico caduto torna alla partenza successiva solo dopo 120 s
(`attesa_ripopolamento`), altrimenti con la ricomparsa normale della zona (300 s); un contenitore aperto si riempie
alla prima partenza dopo 300 s di gioco (`contenitori_secondi`).

Segreti: bottino fisso, una volta per partita, sempre migliore di un contenitore comune della zona ma senza pezzi
unici (nella valle: 2 frammenti runici, 2 lingotti e una pozione dietro il tumulo; 2 pelli di lupo, idromele e bende
dietro il lago). Non contano nell'economia ripetibile.

## Come si prova

- `godot --headless res://tests/test_bilanciamento.tscn`: le regole qui sopra, in un secondo.
- Bot playtest (`tools/bot_playtest/`, istruzioni in `AGENTS.md`): quattro stili giocano la valle e misurano tempo
  per uccisione, danni subiti, morti, risorse al minuto, primo oggetto creabile, zona vista. Le soglie di
  `soglie.json` seguono questa curva: chi preme solo attacco deve subire danni, chi schiva non deve morire.
  Il tempo per uccisione è la mediana sui nemici della zona (quelli dell'ondata del corno non contano) e cambia
  molto da un giro all'altro secondo chi incontra il bot: le soglie sul tempo sono larghe apposta.
- Ogni modifica a combattimento, nemici, bottino, raccolta, ricette o numeri in `data/` riporta la tabella del bot
  prima e dopo nella PR e nel CHANGELOG.

## Cambiare un numero

1. Cambiarlo nel file della tabella "Dove stanno i numeri", mai nelle scene o negli script.
2. Lanciare `test_bilanciamento` e il bot. Se una regola o una soglia salta, o il numero è sbagliato o va cambiata
   la regola: in quel caso aggiornare test, soglie e questo documento nello stesso commit, spiegando perché.
3. Una regola della curva si cambia solo con l'accordo di Lorenzo.

## Economia della valle

Regola: **ogni materiale ha almeno una fonte e un uso** (lo controlla `test_bilanciamento`; i materiali delle zone
successive stanno in `MATERIALI_PER_DOPO`). Un giro completo della valle rende circa 17 legno, 12 pietra, 7 rame,
10 erbe, 9 ossa di draugr e, con il piccone temprato, 8 ferro grezzo (5 dalle vene, il resto da casse e draugr).

| Ricetta | Costo | Quando arriva |
|---|---|---|
| Pozione di cura | 3 erbe | Sempre |
| Bende (2) | 1 pelle di lupo, 1 erbe | Quando si trova una pelle |
| Accetta e piccone di pietra | 3 legno + 2 pietra; 2 legno + 3 pietra | Subito: rami e sassi presi a mani nude. 30 colpi, poi si rifanno |
| Accetta e piccone di ferro | 2 lingotti, 2 legno ciascuno | Dopo le prime vene di ferro. 70 colpi |
| Accetta e piccone temprati | 6 rame, 1 lingotto, 3 legno ciascuno | Seconda o terza uscita. 120 colpi |
| Lingotto di ferro | 2 ferro grezzo, 1 legno | |
| Scudo di betulla | 4 legno, 1 lingotto, 2 ossa | Seconda uscita |
| Ascia di ferro | 3 lingotti, 2 legno | Terza uscita |
| Elmo di ferro | 2 lingotti | Terza o quarta uscita |
| Corazza di pelle | 2 pelli di lupo, 6 ossa | Quando le casse hanno dato due pelli |
| Accetta e piccone runici | 3 lingotti, 6 pietra, 1 frammento runico, 4 legno ciascuno | Fine della valle. 200 colpi |

Tutto l'equipaggiamento della valle chiede circa 28 ferro grezzo (più 8 per ogni coppia di attrezzi di ferro, che si consumano: vedi docs/raccolta.md): cinque o sei uscite, cioè 30-40 minuti. L'osso di
draugr, che cade da quasi ogni nemico, serve per scudo e corazza: combattere paga in difesa, raccogliere in armi e
attrezzi. La pelle di lupo esce dai lupi (65% a lupo, un branco di tre a sud-est della valle: circa due pelli a giro), oltre che da
casse e sacchi. Il lupo è il nemico veloce: 26 di vita (tre colpi con l'ascia del viandante), 10 di danno come il draugr
minore, ma corre quasi quanto il giocatore (5,2 contro 5,5), avvisa per mezzo secondo e morde ogni 1,3 s. Da Hjalda
cinque pelli valgono, una volta sola, un'ascia di ferro: il ponte verso la Gola.

## Rune

Una runa è una scelta di stile, non un'arma in più: bonus piccoli (attacco fino al valore dell'ascia del viandante,
difesa fino a 10, critico fino al 15%; lo controlla `test_bilanciamento`) e una sola alla volta, nello slot dell'amuleto.

| Runa | Bonus | Costo al banco |
|---|---|---|
| Runa del ferro | Attacco +3 | 2 frammenti runici, 2 lingotti di ferro |
| Runa della quercia | Difesa +8 | 2 frammenti runici, 8 legno |
| Runa del corvo | Critico +10% | 2 frammenti runici, 6 ossa di draugr |

Il frammento runico esce da altari, sarcofagi, forzieri dello jarl e nodi luminosi: nella valle 0-3 a giro, nella Gola
2-5 (misurato dal bot). Quindi la prima runa arriva con il primo giro nella Gola, ed è il suo premio. L'amuleto del
corvo, che si trova e non si crea, dà critico +6%. Chi cade nella Gola perde anche la runa, come il resto.

## Abilità

Un'abilità attiva è un colpo forte ogni tanto, non un secondo attacco: danno tra un colpo normale e il colpo pesante
(x1,5 contro x2), ricarica tra 4 e 30 secondi (`test_abilita`). La carica con lo scudo (8 s) vale come colpo forte e
ferma un nemico che sta caricando, ma non protegge (niente invulnerabilità): la schivata difende, la carica attacca.
L'urlo di guerra è l'abilità di controllo: nessun danno, 2 s di stordimento entro 6 m (1 s ai boss) ogni 18 s, cioè
un nemico resta fermo al massimo un nono del tempo; serve a uscire da un accerchiamento, non a tenere fermo un boss.
Nella Gola il bot la usa 4-6 volte in tre minuti e chi attacca a raffica uccide in 2,5-3,4 s (prima 2,7-5,1 s)
subendo il 13-53% della vita al minuto (prima 26-60%). Le soglie della Gola tengono conto dei pochi nemici (nove in
tre minuti): danni minimi di chi attacca a raffica 10% come nella valle, tempo per uccisione di chi schiva fino a 18 s
(i nemici hanno vita x1,6 e il conto comprende il tempo passato a rotolare via).

## Armi a due mani

Un'arma con `due_mani = true` (oggi l'**ascia da guerra**, +18: 22 a colpo) toglie lo scudo e cambia il colpo
(`player.gd`, gruppo "Arma a due mani"): un fendente ogni secondo invece di due al secondo, raggio 2,2 m invece di
1,7, niente terzo colpo pesante ma **ogni colpo interrompe** il nemico che carica (resta la sua
`resistenza_dopo_stordimento`). Fa meno danno al secondo dell'ascia di ferro: si sceglie per tenere a bada i gruppi,
rinunciando alla difesa dello scudo e alla carica con lo scudo. Numeri scelti col bot nella Gola: a +24 e 0,85 s lo
stile "attacco" uccideva in 1,2 s prendendo l'8% di vita al minuto (fuori soglia); a +18 e 1,0 s uccide in 3,2-4,7 s
prendendo il 16-28%, mentre lo stile "schiva" fatica (7-12 s per uccisione, 52-62% di vita al minuto).

## La Gola di Frassino (zona arancione)

Seconda zona, rischio 2: i nemici hanno vita x1,6 e danno x1,5 (un draugr ha 80 di vita: sei colpi con l'ascia di
ferro, quattro con la runica) e chi cade perde davvero lo zaino. Si entra con l'equipaggiamento di ferro della valle.

- 9 nemici in tre gruppi (imbocco, strettoia, fortino in fondo), nessuno entro 8 m dall'arrivo.
- Due dei nove sono **draugr arcieri** (`scenes/enemies/draugr_arciere.tscn`, uno alla strettoia e uno nel fortino):
  si fermano a 9 m (`gittata`), prendono la mira per 0,9 s con un lampo e scagliano una freccia
  (`scripts/enemies/freccia.gd`, 13 m/s) dritta verso dove sei: un passo di lato o una rotolata la evita. Poca vita
  (30, cioè 48 nella Gola: quattro colpi col ferro), danno come un draugr minore, lenti a inseguire: vanno raggiunti
  per primi. Un nemico diventa tiratore con `gittata` > 0 e un `proiettile`; niente zona rossa a terra.
- 5 contenitori, dal sacco all'ingresso al forziere dello jarl nel fortino; lo scrigno runico sull'altare vuole la
  chiave della cripta (dal Guardiano del tumulo o dal sarcofago).
- 4 vene di ferro su 12 nodi di raccolta: qui il ferro si trova più in fretta che nella valle, in cambio del rischio.
- Due pietre del corno (all'arrivo e a nord-est, prima del fortino) e due segreti.

Il bot la gioca con `--zona=gola_di_frassino`: arriva col corredo di ferro della valle (ascia di ferro, elmo, scudo
di betulla, corazza di pelle, tre pozioni; `soglie.json`, `zone`) e ha le sue soglie. Con quel corredo un draugr cade
in 2,5-5 s a chi attacca a raffica, che subisce il 25-60% della vita al minuto e ogni tanto cade; chi schiva non
subisce quasi niente, come nella valle. La differenza con la valle la fa la posta: qui lo zaino si perde davvero.

## Ancora da fare

- Rame dopo i due attrezzi temprati e pietra oltre quelli runici: servono altri usi (edifici dell'accampamento).
- Quarta arma (acciaio stellare) per le zone rosse, e nemici diversi dai draugr (lupi per le pelli).

## Usura di armi e armature

Come gli attrezzi (vedi `docs/raccolta.md`), anche armi e armature si consumano e alla fine si rompono
(`ItemData.durabilita`, 0 = non si consuma mai). L'usura è una sola per tipo di oggetto: quella della copia in uso.

- **Arma**: un punto per ogni colpo andato a segno, uno solo anche se il colpo prende più nemici
  (`Spedizione.consuma_equip(&"arma")` da `Player._colpisci`). Un colpo a vuoto o su un albero non la consuma.
- **Scudo, elmo, corazza**: un punto ciascuno per ogni colpo che toglie vita (`Spedizione.consuma_difese()` da
  `Player.take_damage`). Un colpo schivato non consuma niente.
- Quando un pezzo si rompe (`Spedizione.equip_rotto(slot, oggetto, rimpiazzato)`): se nello zaino c'è una copia uguale
  la si indossa da sola; se no lo slot resta vuoto, e per l'arma torna in mano l'ascia del viandante. Il corredo base,
  gli amuleti, le rune e la sacca non si consumano.

| Pezzo | Durabilità | Quanto dura |
|---|---|---|
| Ascia di ferro | 120 colpi | circa 30 nemici della valle |
| Ascia da guerra | 110 colpi | meno colpi, ma ognuno ne prende di più |
| Ascia runica | 220 colpi | |
| Scudo di legno / di betulla | 35 / 45 colpi subiti | |
| Corazza di pelle | 60 colpi subiti | |
| Elmo di ferro | 70 colpi subiti | |

Regola: un'arma deve durare più spedizioni (il bot fa circa 60 colpi a segno in 3 minuti di soli combattimenti), ma
non per sempre: i materiali che si riportano a casa hanno sempre un uso.

## La Catacomba del Tumulo (sotto-dungeon in zona verde)

Tre stanze sotto il tumulo della Pietraia, dietro la porta che il Guardiano sorveglia: 3 draugr minori nella
prima, 3 draugr e un arciere tra la seconda e la terza, sarcofago e scrigno runico in fondo, un sacco e una
cassa lungo la strada. Il rischio è quello della Pietraia (verde: niente moltiplicatori, la caduta non fa
perdere lo zaino), ma i nemici sono più fitti che fuori: ci si scende col primo corredo fatto al banco
(scudo di betulla, corazza di pelle, bende), ed è il corredo con cui la gioca il bot
(`--zona=catacomba_del_tumulo`). Soglie in `soglie.json`: attacco 1-8 s per uccisione, schiva fino a 14 s
senza morire, esploratore almeno il 60% delle stanze.

I nemici sconfitti non tornano in piedi uscendo e rientrando dalla porta (né il Guardiano fuori): ricompaiono
solo dopo la loro `attesa_ripopolamento`, come i contenitori dopo `contenitori_secondi`.
