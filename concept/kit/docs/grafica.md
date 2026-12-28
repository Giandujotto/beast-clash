# Prima correzione · Dune Titan e ritratto P1

Nel riferimento della partita il drago è più inciso della creatura sabbia. Anche la testa nel riquadro di P1 è sfumata. La superficie apparente è 1440 × 810, esattamente 3× rispetto a 480 × 270. È compatibile con uno zoom intero, senza provare come sia configurato il progetto. Le bande puntinate nel cielo sono un altro problema, probabilmente dithering dello sfondo.

## Diagnosi prima delle modifiche

1. Salva schermate della stessa posa a riposo e in movimento. Individua il file grezzo, l’eventuale passaggio di ritaglio, il PNG finale e le risorse di SpriteFrames, AtlasTexture e TextureRect. Registra dimensioni del corpo visibile, regione, filtro ereditato, scala globale, zoom camera e shader per P1 e P2. Verifica che il ritratto non sia un ingrandimento di una testa di pochi pixel.
2. Apri ControlloSprite.html e carica una posa singola alla volta. Confronta la posa originaria prima del resize e la versione in assets. Se il file grezzo è già morbido, il filtro nearest conserverà anche quella morbidezza. Torna al disegno più grande e prepara una nuova posa alla dimensione di gioco. Non applicare filtri di nitidezza a tutto lo schermo.
3. Per una prova A/B duplica la scena di test. Disegna lo stesso frame con scala locale e globale 1, senza shader, camera a zoom 1, su coordinate intere. Imposta sul nodo grafico e sul TextureRect del ritratto la proprietà texture_filter a CanvasItem.TEXTURE_FILTER_NEAREST. Controlla se uno shader impone filter_linear. In Godot 4 il filtro 2D dipende dal CanvasItem e dal valore ereditato. Per questi PNG prova compressione Lossless, Size Limit a 0 e mipmap disabilitate. Reimporta solo gli asset coinvolti.
4. Se la sfocatura riguarda tutta la finestra, verifica viewport 480×270, stretch viewport, aspect keep e scala integer dove disponibile. Controlla 960×540, 1440×810 e 1920×1080. Non modificare la simulazione fisica. Se tremola solo in movimento, arrotonda la posizione finale del nodo visivo e della camera dopo l’interpolazione, mantenendo le posizioni fisiche in virgola mobile.
5. Prepara un ritratto dedicato di 36×36 px, o della misura effettiva del riquadro. Per P1 parti dal disegno grande in alto a sinistra della tavola. Lascia margine a corna e occhi e verifica l’orientamento verso il centro. Non riutilizzare la miniatura di combattimento.
6. Confronta prima e dopo alla stessa scala. Se mancano sorgenti utilizzabili, documenta le pose da rifare. Non sostituire i file originali con immagini ingrandite artificialmente.

## Produzione dei 14 set

Le tre tavole nella cartella art sono riferimenti. Nessuna è un atlas validato. Dune Titan contiene etichette e blocchi di dimensioni diverse. Le altre due tavole hanno dieci sequenze indicative di sei pose. Separare le fiammate dai bordi vicini e controllare l’alfa. I numeri stampati sulle tavole non garantiscono la quantità di disegni distinti.

Conserva i master fuori dalla cartella runtime. Una striscia PNG RGBA per animazione, senza testo. Per l’inquadratura attuale prova corpi visibili larghi 76–94 px a riposo, controllando la leggibilità a 1×. Canvas trasparente più ampio per la coda e gli effetti, esempio 192×128 con perno (96,112). Il canvas non è la dimensione del corpo. Adatta il margine, non stirare la creatura. Registra offset e posa di contatto, mantieni i piedi sulla stessa linea e specchia anche hitbox e punti di emissione.

Per ogni ID salva assets/creatures/ID/ANIMAZIONE.png, portrait.png ed effects/. Separa corpo, scia, impatto e icona HUD. Contorni scuri, ombra netta, palette coerente, riflessi a gruppi di pixel. Prepara prima idle, movimento e una mossa. Confronta nel gioco, poi produci le altre strisce. Mantieni i 13 stati di data/rules.json e i dieci nomi delle mosse. Block resta solo un obiettivo grafico opzionale.

Distribuisci anticipazione, contatto e rientro sulle rispettive fasi logiche. Per una sequenza di sei pose prova 2+2+2, spostando il fotogramma d’impatto in base al disegno. Se c’è un solo tick attivo, mostra la posa d’impatto e prosegui visivamente nel recupero. Nessun movimento fisico duplicato dal disegno. Un tick di hitstop congela sia posa sia logica.

Sfondo opzionale per la scena al tramonto. Riduci la trama regolare del cielo se distrae. Dietro ai personaggi usa una fascia più uniforme, mantenendo sole e montagne. Verifica il contrasto di entrambi gli sprite sullo stesso tratto di terreno.

Riferimenti tecnici Godot

- https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html
- https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
