# Integrazione Beast Clash · Classic Beta 03

Integra i tre personaggi nel progetto Godot 4 completo dell’utente. Usa il progetto nella cartella Beta/Godot come prova separata. Il duello HTML è il riferimento giocabile. Applica le modifiche, esegui le prove disponibili e riporta i risultati, compresi eventuali problemi rimasti.

## Prima della modifica

1. Individua il project.godot del gioco, controlla il lavoro locale e conserva le personalizzazioni dell’utente. Mantieni selezione, salvataggi, controller, arene e gli altri undici mostri. Evita di annidare il progetto di prova o sostituire la scena iniziale.
2. Leggi README.md e consulta Indice_Beta.html e Mosse_Beta.csv. Le cartelle in Godot/bc_beta sono la fonte delle clip e dei dati dei tre combattenti. Associa per ID, mai per posizione nel roster. Ember Wing corrisponde a ember_wing, alias storico pyrax. Dune Titan corrisponde a dune_titan e Savage Rex a savage_rex.
3. Controlla se Savage Rex è già stato importato. Mantieni una sola implementazione per mosse, spari, audio e stati. Adotta gli aggiornamenti di collisione e di scambio proiettili della beta per evitare che i comportamenti di Tigrex si applichino agli altri mostri.

## Risorse

Copia le tre cartelle degli asset nel percorso res://bc_beta/ o adatta i riferimenti interni dei .tres e dei preload. Copia anche flame.wav, impact.wav, rumble.wav, sand.wav e il roar.wav di Savage Rex. Verifica i filtri di esportazione per i JSON. Mantieni le risorse specifiche del gioco se già presenti e migliori.

Ogni atlante trasparente contiene 8 × 7 celle da 192 × 128 px, con perno a (96,105). Su AnimatedSprite2D centrato usa offset (0,-41) e flip_h quando guarda a sinistra. Filtro nearest, niente mipmap, compressione lossless. Le celle da 0 a 39 contengono le azioni, da 40 a 55 gli idle. Ogni frames.tres contiene clip nominative. In clips.json ogni coppia indica cella e durata in tick a 60 Hz. Il totale è di 25 animazioni per Ember Wing e 24 per ciascuno degli altri due. Sono riutilizzate pose tra più mosse. Il cambio di quota, il movimento e gli effetti dipendono dalla simulazione. La planata usa glide. Ferma il tempo delle clip durante pausa e hitstop. Verifica che il ciclo di camminata si inverta solo arretrando.

## Logica e vincoli

Trasferisci le regole da Duel.gd nella macchina a stati esistente. Play.gd mostra il campionamento delle animazioni e gli eventi sonori. Mantieni un solo ciclo fisico. step riceve due dizionari con assi x e y, pressioni normal, special, jump, dodge e stati continui held e jumpHeld. Su è y negativa. La simulazione usa h e v positive verso l’alto. Converti il segno una sola volta nel sistema Godot. Usa le azioni rimappabili del progetto. Le scorciatoie di prova vanno riservate al laboratorio.

- Classic gioca a 150 PV e due round vinti. Controlla i muri con metà della larghezza del corpo e l’atterraggio sul piano continuo anche in carica e scavo. Due salti. Applica i colpi simultanei prima di decidere il round. Ripulisci proiettili, scie, veleno, contatori, planata, Rage, stordimento e memorie degli input. Doppio KO senza punto.
- Ogni fighter.json contiene dieci mosse in moves e tre in tech. T indica terra, A aria, TA entrambe. Il normale neutro apre la serie di tre pressioni. Un solo seguito in memoria. Finestra fino a 8 tick dopo il contatto, inclusa la possibilità di anticipare l’input. Il terzo colpo può usare la variante alta o bassa. A vuoto la serie termina. Avanti più normale a terra mantiene la carica da 8 a 36 tick con danno massimo ×1,5 e fino a 6 tick di recupero extra. Le mosse basse in aria usano air_down. Schivata facoltativa, invulnerabilità nei tick 3–8 inclusi. Nessuna guardia, parata perfetta o presa generale.
- Ember Wing usa la planata solo in discesa da stato libero con salto tenuto. Il budget di 30 tick si ripristina al vero atterraggio. Con Rage aggiungi 15 tick una volta all’attivazione. Applica il veleno solo quando normal_forward oppure special_forward colpisce, per 180 o 300 tick. Conserva la durata maggiore, senza accodare un secondo danno periodico. Il veleno può chiudere il round. B genera una palla dalla bocca, con velocità 200 px/s e durata 54 tick. Un impatto per proiettile. In aria ↓B rallenta la discesa negli 8 tick attivi. ←B arretra di 28 px, →B avanza di 70 px. Usa gli effetti di fuoco e l’audio al primo tick attivo.
- Dune Titan abbassa l’area vulnerabile a un terzo dell’altezza durante gli ultimi 8 tick di avvio di →B e gli ultimi 12 di ↓B. La prima mossa avanza di 64 px, la seconda resta ferma. Mostra la scia alla posizione effettiva. Un colpo basso interrompe lo scavo e ripristina il corpo. In Rage aggiungi 2 danni a entrambe le riemersioni. B stordisce per 24 tick nel raggio di 58 px, senza danni o lancio. Protezione contro il solo ruggito per 120 tick. Cornata caricata da 18 a 60 px. Coda e nube di sabbia condividono il contatto.
- Savage Rex conserva le tre pietre con un solo danno per salva, l’urlo da 8 PV, la carica da 96 px con seguito ↓B solo all’impatto, il balzo e la rotazione. Conferma la Frenesia a 70 PV, indipendente dalla Rage. La rotazione guadagna 6 px in Rage.
- Le speciali ↑B sono limitate a una per fase aerea. Controlla i tempi di attivazione, le ricariche e i danni base nei JSON. Le proposte evidenziate nell’indice restano fuori dalla beta. Mantieni le meccaniche individuali già esistenti dei restanti undici.

## Verifica

Dalla cartella Beta, con il nome dell’eseguibile di Godot installato localmente, esegui i comandi seguenti.

```sh
node QA/assets.cjs
node QA/test.cjs
godot --headless --path Godot --import
godot --headless --path Godot --script res://bc_beta/Test.gd
godot --path Godot
```

Per rigenerare il solo file web dopo modifiche ai dati o ai sorgenti esegui `node Web/build.cjs`. Il simulatore web e il sorgente Godot sono implementazioni separate. Verifica entrambi e aggiorna le schede se cambi i valori.

Ripeti nel gioco principale tutte le nove coppie ordinate sui due lati. A 58 px prova tre pressioni ai tick 0, 6 e 14. Danni base attesi 17, 19, 17 rispettivamente. Verifica il veleno fino all’ultimo tick, la schivata dei proiettili, il passaggio sotto una palla di fuoco durante lo scavo, l’interruzione con ↓A e la carica al muro. Verifica il ruggito a 0 danni, il doppio KO, la rivincita e due controller fisici. Prova una build esportata per confermare il caricamento di JSON, texture e suoni. Consegna un riepilogo dei file modificati e degli esiti effettivi. Indica esplicitamente le prove non eseguite.
