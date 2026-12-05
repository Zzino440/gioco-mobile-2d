# Design del ciclo di gioco

> Documento vivo: descrive **come deve sentirsi** il gioco e in che ordine costruirlo.
> I sistemi tecnici già pronti sono in [`sistemi.md`](sistemi.md). Storia e lore arriveranno dopo:
> qui i nomi (Skarnvik, Hjalda, draugr) sono segnaposto.

## In una frase

Un RPG d'azione nordico da telefono in cui ogni uscita di 5-15 minuti dall'accampamento porta a casa
qualcosa che cambia davvero il personaggio o la base: **esplori, combatti, torni più forte**.
Riferimento per UI, grafica e ritmo: Frostborn. Differenza di fondo: niente grind, niente attese, niente muri a pagamento.

## Pilastri

1. **Ogni uscita vale.** Nessuna sessione finisce a mani vuote: almeno un passo avanti visibile (oggetto nuovo, ricetta, zona sbloccata, segreto).
2. **Combattimento che si impara.** Pochi nemici con attacchi leggibili, schivata e colpo pesante: vinci perché giochi meglio, non solo perché hai più numeri.
3. **Il mondo nasconde cose.** Ogni zona ha segreti fatti a mano, non solo nodi di raccolta.
4. **Rispetto del tempo.** Si gioca quando si vuole e quanto si vuole: niente energia, niente timer che bloccano, niente perdita della base mentre sei offline. Si può perdere solo ciò che hai rischiato tu, in spedizione.

## Core loop (5-15 minuti)

```
Accampamento ──► scegli una zona sulla mappa ──► esplora e combatti ──► punto di interesse / evento
     ▲                                                                          │
     └──── crafta, migliora, sblocca ◄──── torna (a piedi, falò o fuga) ◄───────┘
```

1. **Preparazione (30 s - 1 min)**: all'accampamento scegli equipaggiamento e 1-2 consumabili, prendi fino a 3 **incarichi** dagli abitanti (vedi Gray Zone Warfare più sotto) e guardi la mappa ("Hjalda vuole 4 ossa di draugr dal tumulo della Gola di Frassino").
2. **Spedizione (4-12 min)**: una zona di dimensione contenuta, con 3-5 punti di interesse, 2-4 gruppi di nemici, raccolta lungo il percorso (non a parte) e un luogo più pericoloso con il bottino migliore in fondo. Lo **zaino della spedizione** ha posti limitati: decidi cosa vale la pena portare a casa.
3. **Uscita (scelta del giocatore)**: in ogni momento puoi tornare da un'uscita della zona (falò o pietra runica) suonando il **corno**: arriva la barca, ma il suono attira i nemici e devi resistere qualche secondo. Più ti spingi in fondo, più bottino rischi e guadagni. Se muori perdi quello che avevi addosso e nello zaino, tranne gli oggetti nella **sacca sicura**; tutto il resto resta in un tumulo dove sei caduto e si può recuperare (vedi "Morte e oggetti sicuri").
4. **Investimento (1-2 min)**: consegni gli incarichi, crafti o migliori un pezzo, smonti quello che non serve, potenzi una struttura dell'accampamento, leggi cosa hai sbloccato.

Una sessione corta sul bus = una spedizione. Una sessione lunga = più spedizioni concatenate, perché la
zona successiva è già sbloccata e la ricompensa successiva è sempre in vista.

## Meta-loop (giorni e settimane)

- **Aprire la mappa**: le zone si sbloccano per colore (verdi → arancioni → rosse → speciali, vedi "Mondo, zone ed esplorazione"). Ogni zona richiede un incarico completato, un oggetto o la reputazione, non tempo.
- **Guadagnare la fiducia degli abitanti**: incarichi brevi e reputazione con 3-4 abitanti dell'accampamento sbloccano ricette, merce e zone (idea presa da Gray Zone Warfare).
- **Far crescere l'accampamento**: da un falò con tenda a un piccolo insediamento con fucina, conciatore, altare delle rune, magazzino, recinto. Ogni struttura sblocca una categoria di oggetti o un servizio, non una produzione passiva da raccogliere ogni ora.
- **Completare la collezione**: armi con un effetto unico, armature a set, rune rare, trofei dei boss esposti all'accampamento.
- **Sfide ripetibili opzionali** (più avanti): una cripta generata a piani per chi vuole giocare di più, con ricompense cosmetiche e rune rare. Mai obbligatorie per andare avanti nella mappa.

## Ricompense: cosa e quanto spesso

| Frequenza | Ricompensa | Esempio |
|---|---|---|
| Ogni 20-40 s | Piccolo bottino o risorsa raccolta lungo la strada | 2 pelli, ferro grezzo, bacche |
| Ogni 1-3 min | Punto di interesse o combattimento con bottino migliore | Cassa in un rudere, gruppo di draugr |
| Ogni 1-2 spedizioni | Incarico consegnato: monete, reputazione, a volte una ricetta | "Ossa per la fucina" → ricetta ascia d'osso |
| Ogni spedizione | Una cosa nuova: oggetto raro, ricetta, segreto o boss | Ricetta "Ascia runica", mappa del tesoro |
| Ogni 2-4 spedizioni | Un salto di potenza: nuovo pezzo craftato o struttura potenziata | Fucina livello 2: armi d'acciaio |
| Ogni zona completata | Sblocco grosso: zona nuova, abilità nuova, boss | La spada si carica di gelo |

Regole:
- **Bottino garantito + bottino a sorpresa**: ogni boss e ogni cassa importante ha un drop sicuro, più una piccola possibilità di qualcosa di raro. Mai "0 drop dopo 10 tentativi" (protezione dalla sfortuna: la probabilità sale a ogni tentativo andato male).
- **Il bottino è leggibile**: colori per rarità (comune, raro, epico, leggendario), confronto immediato con quello che indossi (freccia verde/rossa).
- **Niente doppioni inutili**: un doppione si smonta in materiali per migliorare l'originale.

## Progressione

**Deciso (05/12): per ora niente livelli del personaggio; la forza viene dall'equipaggiamento e dalle abilità.** Lorenzo vuole lasciare la porta aperta: se più avanti servisse, un livello leggero (es. punti abilità extra) si aggiunge senza rifare il resto.
Così ogni potenziamento è una cosa che si vede (un'arma, un'armatura, una runa) e non un numero che sale da solo con il grind.
Un "livello di equipaggiamento" (media degli oggetti indossati, come un punteggio) indica quali zone sono alla portata.

- **Equipaggiamento**: arma, scudo/arma secondaria, elmo, corazza, stivali, amuleto. Ogni pezzo ha 1-2 statistiche e i pezzi rari un effetto unico (es. "il terzo colpo di fila congela"). Si migliora alla fucina fino a +5 con i materiali della zona.
- **Stili d'arma**: ascia e scudo (equilibrato), ascia a due mani (lento e pesante), arco (distanza), doppia lama (veloce). Ogni stile ha 3 attacchi e un'abilità propria; si cambia stile cambiando arma, come in Frostborn.
- **Abilità**: 2 abilità attive con tempo di ricarica (es. carica con lo scudo, urlo che stordisce) e 3-4 passive scelte da un piccolo albero per stile. Punti abilità dai boss e dai segreti, non dall'esperienza.
- **Rune**: si incastonano nell'equipaggiamento per personalizzare (vita, critico, gelo, fuoco). Danno varietà senza aggiungere risorse.

## Morte e oggetti sicuri

**Deciso (05/12): alla morte si perde anche l'equipaggiamento indossato**, come in Gray Zone Warfare, tranne gli
oggetti protetti dalla sacca sicura. Perché resti una tensione piacevole e non una punizione:

- **Sacche sicure**: borse speciali con 1, 2 o 3 posti protetti. Qualunque oggetto ci metti dentro, anche l'arma o la corazza che indossi, torna a casa anche se muori. La prima (1 posto) si ha dall'inizio; le altre si craftano col conciatore o si trovano nei segreti. È la scelta prima di ogni spedizione: "cosa non posso permettermi di perdere?".
- **Le ricette non si perdono mai**: un pezzo perso si può ricraftare. Si perde l'oggetto, non il progresso.
- **Recupero**: dove muori resta un tumulo con tutto quello che avevi. Se ci torni nella spedizione successiva riprendi tutto; se muori di nuovo prima, il vecchio tumulo sparisce. Il tumulo è segnato sulla mappa.
- **Corredo base sempre disponibile**: la fucina dà gratis (o quasi) un corredo semplice di ascia, scudo e pelli, così non si resta mai senza poter uscire.
- **Zone verdi protette**: in tutte le zone verdi (e nel tutorial) la morte non fa perdere nulla; la regola vera vale nelle zone arancioni, rosse e speciali, quando il giocatore ha capito sacche e corno.
- **Rischio scelto**: si sa sempre quanto si rischia (valore dello zaino mostrato prima dell'uscita col corno) e si può tornare in qualunque momento.
- **Più copie dei pezzi utili**: il crafting è economico per i pezzi comuni e rari, caro solo per i leggendari, che è giusto proteggere con la sacca.

## Risorse e crafting

Poche risorse, ognuna con un ruolo chiaro. Bersaglio: **8-10 materiali in tutto il gioco**, 2-3 nuovi per zona.

| Materiale | Da dove | Serve per |
|---|---|---|
| Legno | Alberi abbattuti, rovine | Strutture, archi, manici |
| Pietra | Rocce, rovine | Strutture |
| Ferro grezzo | Vene in miniera, nemici armati | Armi e armature base |
| Pelle di lupo | Lupi, orsi | Armature leggere, borse |
| Fibra / erbe | Lungo i sentieri | Pozioni, bende, corde |
| Osso di draugr | Draugr e cripte | Rune, armi del gelo |
| Acciaio stellare (raro) | Boss, segreti | Pezzi leggendari, potenziamenti +4/+5 |
| Frammento runico (raro) | Altari, sfide | Rune rare, abilità |

Regole del crafting:
- **Ricette, non elenchi infiniti**: ogni zona sblocca poche ricette chiare. Si sa sempre cosa manca e dove trovarlo (tocchi il materiale mancante e la mappa indica la zona).
- **Raccolta dentro l'esplorazione**: i materiali si trovano lungo il percorso o sono il premio di un punto di interesse. Niente "abbatti 200 alberi".
- **Tempi di crafting istantanei**: nessuna coda di produzione con timer.
- **Zaino della spedizione**: 24 posti all'inizio (già così in `GameState`), si allarga con le borse craftate; le risorse comuni si impilano tanto, così si sceglie solo tra gli oggetti di valore. A casa tutto va nel magazzino dell'accampamento, che non si riempie mai di materiali.
- **Tutto si smonta**: ogni oggetto che non serve diventa materiali, quindi nessun bottino è inutile.

## Mondo, zone ed esplorazione

**Deciso (05/12): struttura ibrida.** Fuori è alla Frostborn (accampamento + mappa del mondo a zone colorate),
dentro ogni zona è alla Gray Zone Warfare (area aperta, rischio che cresce verso i luoghi speciali, estrazione).
Perché è la più divertente per un telefono: la mappa a colori dice subito dove andare e quanto si rischia
(sessioni corte, zero confusione), mentre l'interno aperto dà libertà, scoperta e la tensione del "spingersi
oltre o tornare" che rende gratificante la raccolta. Una mappa unica enorme alla Gray Zone, invece, chiederebbe
sessioni lunghe e peserebbe troppo su un telefono.

### La mappa del mondo (fuori)

Dall'accampamento si apre una **mappa del mondo illustrata** (pergamena dipinta) dove si vedono i luoghi: boschi,
laghi, rovine, montagne. Si tocca una zona e si parte: il viaggio è **istantaneo o dura pochi secondi**
(una breve animazione sulla mappa), **senza energia né costi di viaggio**. Ogni zona ha un colore di rischio:

| Colore | Cosa offre | Morte | Si sblocca |
|---|---|---|---|
| **Verde** | Risorse base (legno, pietra, ferro, pelli, erbe), nemici facili, incarichi iniziali | **Protetta**: non si perde nulla, si torna all'accampamento | Aperte dall'inizio |
| **Arancione** | Materiali intermedi (osso di draugr, ferro buono), più contenitori di valore, mini-boss | Si perde l'equipaggiamento tranne le sacche sicure | Con un incarico o un oggetto chiave preso nelle verdi |
| **Rosso** | Materiali rari per l'endgame (acciaio stellare, frammenti runici), boss, ricette leggendarie | Come arancione, nemici più duri | Con la reputazione degli abitanti e un oggetto da boss |
| **Speciali** (dungeon, cripte, eventi) | Percorsi a stanze o piani, ricompense uniche, sfide ripetibili | Come la zona da cui si entra, o indicata sull'ingresso | Più avanti, con chiavi e incarichi |

- All'inizio sono aperte **solo le verdi**: servono a imparare e a raccogliere le risorse base senza paura. Restano sempre utili, perché le risorse base servono fino alla fine.
- **Ogni zona ha un suo perché**: un'identità (bioma, nemici tipici, atmosfera), una difficoltà e delle sfide proprie (es. il lago ghiacciato che si crepa, la gola battuta dal vento, la palude con la nebbia), oltre ai materiali che solo lì si trovano.
- Ogni zona mostra sulla mappa il colore, il livello di equipaggiamento consigliato, i materiali che si trovano e i segreti trovati (es. 1/3).
- Nei file dati ogni zona ha `rischio` (1 verde, 2 arancione, 3 rosso) e `morte_protetta` (`data/zone/*.json`, già usato da `Spedizione`).

### Dentro una zona (alla Gray Zone)

Ogni zona è una **mappa piccola fatta a mano, caricata a parte** (come l'attuale valle innevata), di **2-4 minuti
di cammino da un capo all'altro**. Mappe piccole separate sono anche una scelta di ottimizzazione, che è una
priorità: si carica e si disegna solo la zona in cui si gioca.

- **Rischio dai bordi al centro**: si entra da un bordo tranquillo; verso il centro e i luoghi speciali (rovine, fortini, cripte) i nemici sono più forti e il bottino migliore.
- **Punti di interesse (3-5)**: rudere con cassa, tumulo da aprire, accampamento di banditi, altare runico, grotta. Si vedono da lontano (fumo, luce, sagoma) così il giocatore sceglie dove andare.
- **Stanze chiuse a chiave** e **segreti (2-3)**: una parete crollabile, un sentiero dietro una cascata ghiacciata, un forziere su un'isoletta del lago. Ricompensa sempre migliore della media.
- **Più punti di estrazione**: 2-3 falò o pietre runiche dove suonare il corno, così l'uscita fa parte della strategia.
- **Incarichi che mandano in posti precisi** della zona ("apri il tumulo a nord"), segnati come area sulla mappa.
- **Mappa da scoprire**: la mappa della zona parte coperta e si rivela camminando; segreti e tumuli restano segnati.
- **Eventi casuali leggeri (0-1 per spedizione)**: mercante di passaggio, branco di lupi che caccia un cervo, tempesta di neve con un nemico raro. Mai punitivi.
- **Sotto-dungeon**: dentro una zona normale può esserci un ingresso (grotta, cripta, miniera) che porta a una piccola area chiusa a parte, più pericolosa, con il suo bottino e a volte un boss. Si torna alla zona dalla stessa porta. I dungeon speciali della mappa del mondo usano lo stesso sistema, solo con l'ingresso sulla mappa.
- **Boss o mini-boss** nel luogo più pericoloso, con un'arena riconoscibile e un premio garantito.
- **In futuro, avamposti**: nelle zone grandi un piccolo campo sicuro da sbloccare, dove depositare il bottino e ripartire senza tornare all'accampamento.

Le zone si ripetono senza annoiare perché i nemici e le risorse si ripopolano, alcuni punti di interesse
cambiano contenuto e gli eventi variano; i segreti e i forzieri unici restano presi (già gestito dal flag `raccolto:` dei pickup).

### Partire piccoli, ma scalabili

Per ora: **una mappa del mondo con 2-3 zone e un sotto-dungeon**. L'architettura però deve reggere decine di zone
senza riscrivere codice, quindi tutto è guidato dai dati:

- **Zona** = un file in `data/zone/` (nome, colore/rischio, `morte_protetta`, scena da caricare, materiali, requisito di sblocco, segreti totali, posizione sulla mappa del mondo) + una scena in `scenes/levels/`.
- **Collegamenti** = nella scena, nodi "porta" che indicano la zona o sotto-area di destinazione e il punto d'arrivo (ingressi dei dungeon, uscite verso l'accampamento). Un sotto-dungeon è una zona come le altre, con un campo che dice da quale zona si entra.
- **Una zona alla volta in memoria**: si carica la scena della zona (o del sotto-dungeon) e si libera la precedente; lo stato che deve sopravvivere (zaino, corno, tumulo, flag) sta negli autoload (`Spedizione`, `GameState`).
- Aggiungere una zona = un file dati + una scena, senza toccare il codice.

## Combattimento (linee guida per il thread dedicato)

- Attacco base a combo di 3 colpi (già c'è l'attacco con mira automatica), **schivata con invulnerabilità breve**, attacco pesante tenendo premuto, 2 tasti abilità.
- Nemici con **segnale prima del colpo** (bagliore, posa, suono) e pochi pattern ciascuno: draugr minore (lento), lupo (veloce, in branco), arciere (a distanza), draugr scudato (va aggirato), boss con 2 fasi.
- Feedback forte: fermo immagine di pochi centesimi al colpo, numeri del danno, vibrazione (`Impostazioni.vibra()`), rinculo.
- Difficoltà dalla combinazione di nemici e dal loro posizionamento, non da barre di vita enormi.

## Interfaccia (linee guida, stile Frostborn)

- Joystick a sinistra, attacco grande a destra con schivata e 2 abilità a ventaglio attorno.
- In alto: vita, (eventuale) resistenza, obiettivo corrente. Bottino raccolto che scorre di lato.
- Accampamento e menu con pannelli in legno e pietra, icone grandi, tutto raggiungibile con i pollici.
- Mappa delle zone come pergamena: zone sbloccate, livello di equipaggiamento consigliato, segreti trovati.

## Ispirazioni da Gray Zone Warfare

Gray Zone Warfare (Madfinger Games, PC) è uno sparatutto tattico a estrazione, molto lontano da noi come genere,
ma con una raccolta che dà soddisfazione perché **ogni oggetto ha uno scopo** (incarico, vendita, potenziamento) e
**ogni uscita è una scelta di rischio**. Le sue partite durano però 30-60 minuti e punire la morte con la perdita
di tutto è parte del suo fascino: su telefono, in 5-15 minuti, va addolcito. Valutazione meccanica per meccanica:

| Meccanica di GZW | Da noi | Come la adattiamo |
|---|---|---|
| **Incarichi dei venditori** come progressione principale (centinaia di task, aprono zone e livelli di equipaggiamento) | **Sì, è il cuore del meta-loop** | 3-4 abitanti dell'accampamento (fabbra, cacciatrice, veggente, mercante) danno incarichi brevi, completabili in 1-2 spedizioni e legati a un luogo ("apri il tumulo", "porta 3 pelli di lupo bianco"). Massimo 3 attivi. Niente "uccidi 50 lupi". Gli incarichi della storia arriveranno poi con lo stesso sistema. |
| **Reputazione** con ogni venditore che sblocca merce e ricette migliori | **Sì** | Ogni abitante ha 5 livelli di fiducia: sbloccano ricette, merce nuova e potenziamenti della sua struttura. Si sale con gli incarichi, non col tempo. |
| **Bottino legato al luogo**, punti caldi ad alto rischio, contenitori diversi | **Sì** | Il tipo di contenitore dice cosa c'è dentro: sacco del viandante (materiali comuni), forziere dello jarl (equipaggiamento), sarcofago (ossa e rune), altare (frammenti runici). I luoghi più pericolosi, in fondo alla zona, hanno i contenitori migliori. |
| **Chiavi rare** e stanze chiuse con bottino migliore | **Sì** | Chiavi trovate su boss e segreti (la `chiave_della_cripta` esiste già) aprono stanze e scorciatoie. A differenza di GZW le chiavi non si consumano. |
| **Ricette/progetti** trovati solo in zone pericolose che sbloccano per sempre un'arma | **Sì** | Pergamene di ricetta nei luoghi più rischiosi: una volta lette la ricetta resta sbloccata per sempre. |
| **Smontare oggetti** in materiali per i potenziamenti (Rifugio, 0.5) | **Sì** | Ogni oggetto si smonta in materiali: nessun bottino è inutile e lo zaino si svuota senza pensarci. |
| **Rifugio con stazioni a 3 livelli** potenziate con materiali trovati in missione | **Sì, è l'accampamento** | Fucina, conciatore, altare delle rune, magazzino a 3 livelli. Potenziamento istantaneo, senza timer. |
| **Mappa che si scopre** esplorando, obiettivi degli incarichi segnati | **Sì** | La mappa della zona parte coperta e si scopre camminando; gli incarichi segnano un'area, non un punto esatto; i segreti trovati restano segnati. |
| **Estrazione** da punti precisi, chiamata dell'elicottero rumorosa e pericolosa | **Sì, addolcita** | Il corno: si esce da falò e pietre runiche, il richiamo attira un'ondata breve. Tensione alla fine della spedizione senza punizione. |
| **Perdita dell'equipaggiamento alla morte**, contenitore sicuro, recupero del corpo | **Sì, con paracadute** | Si perde equipaggiamento e zaino tranne la sacca sicura (1-3 posti); tumulo recuperabile, ricette permanenti, corredo base gratis, prime zone protette. |
| **Peso e capienza** che rallentano e fanno scegliere | **In parte** | Zaino della spedizione a posti limitati (le risorse comuni si impilano tanto). Niente peso che rallenta: su touch è solo fastidio. |
| **Economia a soldi**: la corsa serve a guadagnare per comprare equipaggiamento | **In parte** | Le monete d'argento comprano consumabili, ricette base e servizi; l'equipaggiamento migliore viene da crafting, boss e segreti, così l'obiettivo non diventa farmare soldi. |
| **Consegna sotto pressione** di un carico riconoscibile verso un punto (contrabbando, 0.5) | **Sì, come evento facoltativo** | Ogni tanto una reliquia pesante da portare all'uscita: si cammina più lenti e senza attacco pesante, ma il premio è grande. Niente giocatori avversari, solo nemici. |
| **Ferite per parti del corpo**, medicine dettagliate, sopravvivenza realistica | **No** | Troppo complesse da gestire con i pollici. Al massimo uno stato semplice (gelo, sanguinamento) che si cura con una benda. |
| **PvP**, wipe periodici che azzerano soldi e magazzino | **No** | Contrari al pilastro "rispetto del tempo": niente perdite che non dipendono da te. |

In pratica GZW ci dà **il perché raccogliere** (incarichi, reputazione, smontaggio, ricette rare) e **la tensione
dell'uscita** (zaino limitato, corno, luoghi rischiosi); Frostborn ci dà il **come appare e si controlla**.

## Cosa prendere da Frostborn e cosa evitare

**Prendere**
- Telecamera dall'alto ravvicinata, controlli touch semplici, combattimento action leggibile.
- Struttura "base + spedizioni in zone" e la soddisfazione di far crescere la propria base (per ora edifici fissi da migliorare; la costruzione libera si valuterà più avanti).
- Stili d'arma diversi legati all'equipaggiamento, rune, boss con premio.
- Atmosfera nordica cupa con UI materica (legno, ferro, pergamena).

**Evitare**
- **Energia o resistenza da ricaricare per viaggiare** e timer di produzione o costruzione da accelerare pagando.
- **Raccolta ripetitiva** di grandi quantità di legno e pietra prima di poter giocare davvero.
- **Pay-to-win**: niente potere acquistabile, niente casse a sorpresa a pagamento.
- **Perdita dei progressi da offline** (incursioni alla base mentre non giochi) e penalità di morte che cancellano ore di progresso (ricette, reputazione e base non si perdono mai).
- Zaino minuscolo che obbliga a tornare di continuo, menu pieni di notifiche e offerte a comparsa.

## Monetizzazione (da decidere più avanti)

Principio: **niente pay-to-win** (deciso 05/12). Resta aperto se abbia senso un modo di pagare per **andare avanti più veloce** (es. più materiali per spedizione), purché non compri potenza che non si possa ottenere giocando. Opzioni da valutare quando il gioco sarà vicino all'uscita:
- Prezzo unico (premium), oppure gratis con **un acquisto che sblocca il gioco completo** dopo le prime zone.
- Cosmetici (aspetti di armi, armature, decorazioni dell'accampamento) venduti direttamente, con prezzo chiaro.
- Eventuale espansione con nuove zone.
- Niente pubblicità forzata; al massimo pubblicità facoltativa con premio piccolo, solo se il modello è gratuito.

## Roadmap per i prossimi thread

Ogni passo è un thread e un rilascio su itch.io, provabile sul telefono.

1. **Combattimento base completo** (0.6.0, fatto): schivata, attacco pesante, danni al giocatore, morte e ritorno al falò, 2 tipi di nemico con segnale prima del colpo.
2. **Bottino, zaino ed estrazione** (sistemi in 0.7.0 e 0.8.0, schermate in corso): drop dai nemici e da contenitori con rarità, schermata zaino ed equipaggiamento con confronto statistiche (si appoggia a `Inventory` e `ItemData`), sacche sicure, uscita col corno, perdita dell'equipaggiamento alla morte con tumulo recuperabile e corredo base.
3. **Accampamento, crafting e incarichi**: l'accampamento come scena hub con fucina e magazzino; 6-8 ricette, smontaggio, potenziamento +1/+3; 2 abitanti con incarichi e reputazione (usa già `DialogueManager` e i flag di `GameState`).
4. **Prima zona completa (vertical slice)**: la valle diventa una zona verde vera, caricata a parte dall'accampamento, con 4 punti di interesse, 2 segreti, un mini-boss e il ritorno all'accampamento. Obiettivo: **15 minuti di gioco divertenti dall'inizio alla fine**, da far provare a 3-5 persone.
5. **Mappa del mondo e prima zona arancione**: mappa del mondo illustrata con viaggio istantaneo, zone colorate e sblocchi, zone e collegamenti guidati dai dati, la Gola di Frassino come zona arancione (rischio dai bordi al centro, stanza a chiave, 2-3 estrazioni), nuovo bioma e 2 nemici nuovi.
6. **Dungeon e avamposti**: un sotto-dungeon con ingresso dentro una zona e una prima cripta speciale dalla mappa del mondo, con lo stesso sistema di collegamenti; avamposto sicuro nelle zone grandi.
7. **Abilità e rune**: 2 abilità attive per lo stile ascia e scudo, alberello di passive, incastonare rune.
8. **Rifinitura per il negozio**: tutorial in gioco, audio e musica, salvataggio su cloud, bilanciamento, poi storia e lore.

## Decisioni prese (05/12)

1. **Livelli**: per ora no, porta aperta per il futuro.
2. **Morte**: si perde anche l'equipaggiamento indossato, tranne gli oggetti nelle sacche sicure (sezione "Morte e oggetti sicuri").
3. **Giocatori**: singolo per ora, ma potrebbe diventare online. Il codice tiene separati stato della partita (`GameState`, `SaveManager`) e scene, così un salvataggio su server o una modalità online restano possibili.
4. **Monetizzazione**: niente pay-to-win.
5. **Base**: edifici fissi da migliorare; la costruzione libera si penserà più avanti.
6. **Mondo**: struttura ibrida. Mappa del mondo alla Frostborn con zone verdi (sicure, risorse base, aperte dall'inizio), arancioni, rosse e speciali; dentro ogni zona esplorazione aperta alla Gray Zone con estrazioni multiple. Mappe piccole caricate separatamente, anche per l'ottimizzazione. Mappa del mondo illustrata, viaggio istantaneo o di pochi secondi, niente energia (per ora); ogni zona con identità e sfide proprie; dungeon sia sulla mappa del mondo sia come sotto-dungeon dentro le zone. Partire piccoli, architettura scalabile e guidata dai dati.

## Domande ancora aperte

1. Ha senso un acquisto per **andare avanti più veloce**, e dove sta il limite col pay-to-win?
2. Modello di vendita: **premium**, **gratis + sblocco completo**, o gratis con cosmetici?
3. Se arriva l'online: cooperativo con amici, mondo condiviso, o solo classifiche e salvataggio su cloud?
4. Costruzione libera della base: quando e quanto libera?
