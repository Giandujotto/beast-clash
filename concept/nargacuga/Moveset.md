# Nargacuga: moveset

Montato nel gioco. ID `shadow_razor`. I tempi sono in tick (60 al secondo) e sono già quelli definitivi, allo stesso ritmo degli altri cinque mostri completi.

## Idea

Il più veloce e il più fragile: 134 PV, contro i 142-164 degli altri. Colpisce, sparisce, punisce. Non vince gli scambi: vince se ti fa mancare il colpo. L'unica mossa pesante è lo Schianto di coda, e se la sbaglia resta incastrato.

**Passiva, Passo ombra.** Se schiva un colpo all'ultimo istante, o se riesce il contrattacco ←B, entra in Ombra per 90 tick (1,5 s): il primo colpo che va a segno fa +3 danni.

**Rage.** L'Ombra non scade finché non la usa, e la coda non si incastra più.

## Mosse

| Comando | Nome | Danni | Avvio / attivo / recupero | Ricarica | Cosa fa |
|---|---|---|---|---|---|
| A | Graffio | 4 | 4 / 4 / 10 | - | Il colpo più rapido tra i mostri completi. Apre la catena. |
| A A | Taglio incrociato | 4 | 5 / 4 / 12 | - | L'altra ala torna indietro e tiene vicino il rivale. |
| A A A | Frusta notturna | 7 | 8 / 5 / 21 | - | Si gira e frusta con la coda: lancia lontano. Catena da 15. |
| →A | Lama d'ala | 8 | 8 / 5 / 15 | - | Avanza di 18 px con la lama dell'ala. Tenendo premuto arriva a 12. |
| ↑A | Taglio a V | 7 | 7 / 5 / 16 | - | Le due lame si incrociano sopra la testa. Contro chi salta. |
| ↓A | Scivolata | 6 | 8 / 5 / 15 | - | Striscia per 24 px rasoterra. Solo a terra. |
| ←A | Codata di spalle | 8 | 8 / 5 / 18 | - | Si gira, frusta sui due lati e balza indietro di 16 px. |
| ↓A in aria | Lama in discesa | 8 | 8 / 6 / 17 | - | Cade con le lame puntate in basso. |
| B | Aculei | 6 | 11 / 1 / 19 | 75 | Tre aculei a ventaglio dalla coda. Ne conta uno solo. |
| →B | Balzo a zigzag | 10 | 12 / 7 / 24 | 85 | Scarta indietro di 14 px, poi si lancia avanti di 70. |
| ↑B | Salto acrobatico | 8 | 8 / 8 / 25 | - | Capriola verso l'alto con le lame aperte. Una volta per volo. |
| ↓B | Schianto di coda | 14 | 20 / 5 / 34 | 135 | Salta e abbatte la coda 48 px davanti. **Se manca resta incastrata: +16 di recupero.** Solo a terra. |
| ←B | Passo ombra | 11 | 4 / 14 / 26 | 140 | Per 14 tick annulla un colpo diretto e risponde. Non ferma prese e proiettili. |

## Cosa cambia rispetto a oggi

- **Schianto di coda** è nuovo: è la mossa simbolo del mostro e mancava.
- **Passo ombra** passa da ↓B a ←B: arretrare per evitare è più naturale.
- **Balzo a zigzag** sostituisce lo Scatto tagliente: lo scarto iniziale può far mancare un colpo.
- **Lama d'ala** sostituisce la Falce, che colpiva con un orecchio.
- **Codata di spalle** sostituisce il Calcio doppio, che non raggiungeva il rivale davanti.
- La Frustata evasiva esce: con la Codata sarebbe un doppione.
- PV, peso, velocità e salto restano uguali.

## Pose usate da ogni animazione

I numeri sono quelli delle 36 pose dello script per ChatGPT.

| Animazione | Pose | Animazione | Pose |
|---|---|---|---|
| attesa | 1 2 | Scivolata | 7 19 7 |
| camminata | 3 1 4 1 | Codata di spalle | 32 20 21 32 1 |
| corsa | 5 6 | Lama in discesa | 28 31 9 |
| salto, caduta, atterraggio | 7 8 9 7 | Aculei | 25 26 1 |
| schivata | 7 10 1 | Balzo a zigzag | 10 7 27 9 1 |
| colpito, KO | 11 12 | Salto acrobatico | 7 28 30 9 |
| Graffio | 13 14 1 | Schianto di coda | 7 22 23 24 34 1 |
| Taglio incrociato | 14 15 1 | Passo ombra | 29, poi 33 se riesce |
| Frusta notturna | 32 20 21 32 1 | Rage | 7 35 |
| Lama d'ala | 16 17 1 | vittoria | 35 36 |
| Taglio a V | 7 18 1 | | |

Scie, aculei, polvere, occhi luminosi e ombre li aggiunge il gioco.
