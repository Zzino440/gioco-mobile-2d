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
4. **Rispetto del tempo.** Si gioca quando si vuole e quanto si vuole: niente energia, niente timer che bloccano, niente perdita della base mentre sei offline.

## Core loop (5-15 minuti)

```
Accampamento ──► scegli una zona sulla mappa ──► esplora e combatti ──► punto di interesse / evento
     ▲                                                                          │
     └──── crafta, migliora, sblocca ◄──── torna (a piedi, falò o fuga) ◄───────┘
```

1. **Preparazione (30 s - 1 min)**: all'accampamento scegli equipaggiamento e 1-2 consumabili, guardi la mappa e un obiettivo suggerito ("Nella Gola di Frassino c'è un tumulo non esplorato").
2. **Spedizione (4-12 min)**: una zona di dimensione contenuta, con 3-5 punti di interesse, 2-4 gruppi di nemici, raccolta lungo il percorso (non a parte) e un piccolo boss o un tesoro in fondo.
3. **Ritorno (immediato)**: si torna al falò più vicino o con l'uscita della zona. Se muori perdi solo il **bottino non ancora messo al sicuro di quella spedizione** (non l'equipaggiamento, non la base), e puoi recuperarne una parte tornando dove sei caduto.
4. **Investimento (1-2 min)**: crafti o migliori un pezzo, costruisci/potenzi una struttura dell'accampamento, leggi cosa hai sbloccato.

Una sessione corta sul bus = una spedizione. Una sessione lunga = più spedizioni concatenate, perché la
zona successiva è già sbloccata e la ricompensa successiva è sempre in vista.

## Meta-loop (giorni e settimane)

- **Aprire la mappa**: le zone si sbloccano in ordine di difficoltà (bosco → lago ghiacciato → cripte → montagna). Ogni zona richiede un oggetto o un livello di equipaggiamento, non tempo.
- **Far crescere l'accampamento**: da un falò con tenda a un piccolo insediamento con fucina, conciatore, altare delle rune, magazzino, recinto. Ogni struttura sblocca una categoria di oggetti o un servizio, non una produzione passiva da raccogliere ogni ora.
- **Completare la collezione**: armi con un effetto unico, armature a set, rune rare, trofei dei boss esposti all'accampamento.
- **Sfide ripetibili opzionali** (più avanti): una cripta generata a piani per chi vuole giocare di più, con ricompense cosmetiche e rune rare. Mai obbligatorie per andare avanti nella mappa.

## Ricompense: cosa e quanto spesso

| Frequenza | Ricompensa | Esempio |
|---|---|---|
| Ogni 20-40 s | Piccolo bottino o risorsa raccolta lungo la strada | 2 pelli, ferro grezzo, bacche |
| Ogni 1-3 min | Punto di interesse o combattimento con bottino migliore | Cassa in un rudere, gruppo di draugr |
| Ogni spedizione | Una cosa nuova: oggetto raro, ricetta, segreto o boss | Ricetta "Ascia runica", mappa del tesoro |
| Ogni 2-4 spedizioni | Un salto di potenza: nuovo pezzo craftato o struttura potenziata | Fucina livello 2: armi d'acciaio |
| Ogni zona completata | Sblocco grosso: zona nuova, abilità nuova, boss | La spada si carica di gelo |

Regole:
- **Bottino garantito + bottino a sorpresa**: ogni boss e ogni cassa importante ha un drop sicuro, più una piccola possibilità di qualcosa di raro. Mai "0 drop dopo 10 tentativi" (protezione dalla sfortuna: la probabilità sale a ogni tentativo andato male).
- **Il bottino è leggibile**: colori per rarità (comune, raro, epico, leggendario), confronto immediato con quello che indossi (freccia verde/rossa).
- **Niente doppioni inutili**: un doppione si smonta in materiali per migliorare l'originale.

## Progressione

**Proposta: niente livelli del personaggio; la forza viene dall'equipaggiamento e dalle abilità.**
Così ogni potenziamento è una cosa che si vede (un'arma, un'armatura, una runa) e non un numero che sale da solo con il grind.
Un "livello di equipaggiamento" (media degli oggetti indossati, come un punteggio) indica quali zone sono alla portata.

- **Equipaggiamento**: arma, scudo/arma secondaria, elmo, corazza, stivali, amuleto. Ogni pezzo ha 1-2 statistiche e i pezzi rari un effetto unico (es. "il terzo colpo di fila congela"). Si migliora alla fucina fino a +5 con i materiali della zona.
- **Stili d'arma**: ascia e scudo (equilibrato), ascia a due mani (lento e pesante), arco (distanza), doppia lama (veloce). Ogni stile ha 3 attacchi e un'abilità propria; si cambia stile cambiando arma, come in Frostborn.
- **Abilità**: 2 abilità attive con tempo di ricarica (es. carica con lo scudo, urlo che stordisce) e 3-4 passive scelte da un piccolo albero per stile. Punti abilità dai boss e dai segreti, non dall'esperienza.
- **Rune**: si incastonano nell'equipaggiamento per personalizzare (vita, critico, gelo, fuoco). Danno varietà senza aggiungere risorse.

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
- **Zaino generoso**: 24 posti all'inizio (già così in `GameState`), si allarga con le borse craftate; i materiali vanno nel magazzino dell'accampamento senza occupare posti.

## Zone ed esplorazione

Ogni zona è una mappa fatta a mano (come l'attuale valle innevata), di **2-4 minuti di cammino da un capo all'altro**, con:

- **Punti di interesse (3-5)**: rudere con cassa, tumulo da aprire, accampamento di banditi, altare runico, grotta. Si vedono da lontano (fumo, luce, sagoma) così il giocatore sceglie dove andare.
- **Segreti (2-3)**: una parete crollabile, un sentiero dietro una cascata ghiacciata, un forziere su un'isoletta del lago. Ricompensa sempre migliore della media; contatore "segreti trovati 1/3" sulla mappa.
- **Eventi casuali leggeri (0-1 per spedizione)**: mercante di passaggio, branco di lupi che caccia un cervo, tempesta di neve che riduce la vista e porta un nemico raro. Mai punitivi.
- **Scorciatoie e falò**: un falò a metà zona per tornare o salvare; scorciatoie che si aprono dall'altro lato.
- **Boss o mini-boss** in fondo, con un'arena riconoscibile e un premio garantito.

Le zone si ripetono senza annoiare perché i nemici e le risorse si ripopolano, alcuni punti di interesse
cambiano contenuto e gli eventi variano; i segreti e i forzieri unici restano presi (già gestito dal flag `raccolto:` dei pickup).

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

## Cosa prendere da Frostborn e cosa evitare

**Prendere**
- Telecamera dall'alto ravvicinata, controlli touch semplici, combattimento action leggibile.
- Struttura "base + spedizioni in zone" e la soddisfazione di costruire la propria base.
- Stili d'arma diversi legati all'equipaggiamento, rune, boss con premio.
- Atmosfera nordica cupa con UI materica (legno, ferro, pergamena).

**Evitare**
- **Energia o resistenza da ricaricare per viaggiare** e timer di produzione o costruzione da accelerare pagando.
- **Raccolta ripetitiva** di grandi quantità di legno e pietra prima di poter giocare davvero.
- **Pay-to-win**: niente potere acquistabile, niente casse a sorpresa a pagamento.
- **Perdita dei progressi da offline** (incursioni alla base mentre non giochi) e penalità di morte che cancellano ore.
- Zaino minuscolo che obbliga a tornare di continuo, menu pieni di notifiche e offerte a comparsa.

## Monetizzazione (da decidere più avanti)

Principio: **etica e senza vantaggi di gioco**. Opzioni da valutare quando il gioco sarà vicino all'uscita:
- Prezzo unico (premium), oppure gratis con **un acquisto che sblocca il gioco completo** dopo le prime zone.
- Cosmetici (aspetti di armi, armature, decorazioni dell'accampamento) venduti direttamente, con prezzo chiaro.
- Eventuale espansione con nuove zone.
- Niente pubblicità forzata; al massimo pubblicità facoltativa con premio piccolo, solo se il modello è gratuito.

## Roadmap per i prossimi thread

Ogni passo è un thread e un rilascio su itch.io, provabile sul telefono.

1. **Combattimento base completo** (thread già avviato): schivata, attacco pesante, danni al giocatore, morte e ritorno al falò, 2 tipi di nemico con segnale prima del colpo.
2. **Bottino e zaino a schermo**: drop dai nemici e dalle casse con rarità, schermata zaino ed equipaggiamento con confronto statistiche (si appoggia a `Inventory` e `ItemData`).
3. **Accampamento e crafting**: l'accampamento come scena hub con fucina e magazzino; 6-8 ricette; potenziamento +1/+3.
4. **Prima zona completa (vertical slice)**: la valle diventa una spedizione vera con 4 punti di interesse, 2 segreti, un mini-boss e il ritorno all'accampamento. Obiettivo: **15 minuti di gioco divertenti dall'inizio alla fine**, da far provare a 3-5 persone.
5. **Mappa del mondo e seconda zona**: selezione zona, sblocco tramite oggetto, nuovo bioma e 2 nemici nuovi.
6. **Abilità e rune**: 2 abilità attive per lo stile ascia e scudo, alberello di passive, incastonare rune.
7. **Rifinitura per il negozio**: tutorial in gioco, audio e musica, salvataggio su cloud, bilanciamento, poi storia e lore.

## Domande aperte per Lorenzo

1. Va bene **niente livelli del personaggio** (forza solo da equipaggiamento e abilità)?
2. Penalità di morte: perdere **solo il bottino della spedizione** (recuperabile) è il giusto equilibrio?
3. Il gioco resta **solo in singolo**, o vuoi una modalità cooperativa in futuro (cambia molto il codice)?
4. Monetizzazione preferita da subito come direzione: **premium**, **gratis + sblocco completo**, o cosmetici?
5. Quanto conta la **costruzione libera** della base (posizionare i pezzi dove vuoi) rispetto a strutture fisse da potenziare?
