# Diablos A2 · Beast Clash

Apri project.godot in Godot 4.8, lascia completare l’importazione e premi F5. Seleziona Diablos (Dune Titan). Il progetto include Rathalos B2.

## 164 PV · Pesante da imboscata

Le frecce orizzontali indicano avanti e indietro rispetto al rivale. I tempi sono espressi in tick a 60 Hz. Il danno delle mosse doppie è complessivo.

| Comando | Mossa | PV | Uso | Avvio / attivi / recupero | Ricarica |
|---|---|---:|---|---|---:|
| A | Incornata | 6 | Terra e aria | 8 / 5 / 15 | — |
| → A | Carica selvaggia | 10–15 | Terra e aria | 10 / 5 / 20 | — |
| ↑ A | Cornata ascendente | 8 | Terra e aria | 9 / 5 / 17 | — |
| ↓ A | Spallata | 9 | Terra | 13 / 3 / 23 | — |
| ← A | Attacco con ala | 8 | Terra e aria | 9 / 6 / 18 | — |
| B | Caduta cornuta | 12 | Terra | 19 / 10 / 37 | 300 |
| → B | Doppia incornata | 8 + 8 | Terra | 40 / 15 / 30 | 180 |
| ↑ B | Eruzione verticale | 12 | Terra e aria | 13 / 7 / 35 | — |
| ↓ B | Scavo | 13 | Terra | 6 + permanenza / 7 / 25 | 240 |
| ← B | Colpo di coda | 3 + 4 | Terra e aria | 10 / 8 / 22 | — |
| A A | Colpo di spalla | 5 | Terra | 5 / 4 / 12 | — |
| A A A | Incornata doppia | 4 + 4 | Terra | 8 / 5 / 21 | — |
| ↓ A | Caduta cornuta | 10 | Aria | 8 / 6 / 17 | — |

**Combo a terra** · A A A e A A ↑A infliggono 19 PV. A A ↓A infligge 20 PV. Premi il comando successivo al contatto. A terra tieni →A per caricare fino a 15 PV e avanzare fino a 90 px. B schianta le corna a terra senza stordire.

**Scavo** · Premi ↓B, poi muoviti liberamente a destra e sinistra per un massimo di 1,5 s. Sottoterra è invulnerabile: non lo toccano colpi, prese, proiettili o esplosioni. Premi di nuovo B per riemergere lanciando in alto il rivale. B con destra o sinistra fa uscire in carica nella direzione scelta, avanzando di 84 px. Allo scadere Diablos riemerge in verticale. La ricarica parte alla riemersione.

**Rage** · Scavo dura fino a 2,5 s. Scavo, cariche, Spallata e attacchi con le corna infliggono 2 PV extra per mossa. Le due incornate di →B e del finale A A A guadagnano 1 PV ciascuna. Le codate e i colpi d’ala semplici restano invariati.

## Risorse e verifiche

Il master da 192 × 128 px, l’atlante, i tempi e le animazioni SpriteFrames sono in creatures/dune_titan/art. I dati delle mosse sono in creatures/dune_titan/attacks. I riferimenti storici nella cartella concept e i vecchi test sul ruggito o sullo scavo automatico descrivono la versione precedente.

Per ripetere i controlli mirati dopo l’importazione, esegui dalla radice del progetto

```sh
godot --headless res://tests/test_runner.tscn -- diablos_a2 classic_b2_bonus beta_glide beta_venom
```
