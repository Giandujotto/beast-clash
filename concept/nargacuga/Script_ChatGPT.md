# Script per ChatGPT: le 36 pose

**Come si usa**

1. Apri una chat nuova e allega `riferimento.png` e `guida_lame.png` insieme al Messaggio 1.
2. Manda i messaggi **uno alla volta**. Aspetta l'immagine, controllala, poi passa al successivo.
3. Se una tavola è sbagliata, usa uno dei messaggi di correzione in fondo.
4. Scarica ogni PNG alla massima risoluzione, senza screenshot, e chiamali `tavola_1.png` ... `tavola_6.png`, più `master.png`.
5. Metti tutto in uno zip e mandalo a Claude. Non chiedere a ChatGPT atlanti, codice, tempi o statistiche.

---

**Se hai già una chat aperta e sbaglia le lame**, allega le stesse due immagini e manda il messaggio "Le lame sono sbagliate" in fondo.

---

## Messaggio 1 (con riferimento.png e guida_lame.png allegati)

```
Sei un artista di sprite per un picchiaduro 2D. Devi disegnare le pose di UNA creatura, sempre identica. Ti allego due immagini. La prima è il riferimento ufficiale: rispetta anatomia, proporzioni, colori e stile. La seconda è uno schema che spiega come sono fatte le ali: serve solo a capire, NON copiarne colori, linee, numeri o scritte.

LA CREATURA
Una pantera-drago notturna, a quattro zampe, bassa e slanciata.
- Pelo nero-blu a ciuffi appuntiti, con luci blu acciaio.
- Testa felina affusolata, orecchie a punta, occhi rossi, due zanne superiori.
- Coda lunghissima e grossa, quanto tutto il corpo, che finisce a punta con aculei di pelo.
- Zampe con artigli chiari.
Ha SEMPRE due ali-lama, quattro zampe, una coda e una testa.

COME SONO FATTE LE ALI (leggi bene, è la parte che si sbaglia di più)
Non ha ali sulla schiena. Ogni zampa anteriore È un'ala. Pensa a un coltello a serramanico: il braccio è il manico, il POLSO è il perno, la lama ruota attorno al polso.
- Tutto parte dal polso, appena sopra la zampa: lama, membrana e raggio si aprono da lì come un ventaglio.
- LAMA: un solo pezzo rigido color acciaio, curvo come una sciabola, lungo quanto l'intera zampa. È stretta al polso, larga a metà, appuntita in cima. Il filo chiaro è sul bordo esterno, quello lontano dal braccio.
- MEMBRANA: pelle rosso scuro con il bordo strappato. Sono due spicchi: uno tra la lama e il braccio, uno tra la lama e il raggio. Non è mai staccata e non pende mai nel vuoto.
- RAGGIO: un osso sottile e dritto, dietro la lama, che chiude lo spicchio posteriore.
- Il BRACCIO resta davanti alla lama, coperto di pelo, e appoggia a terra con la zampa.
- ALA VICINA: si vede tutta. ALA LONTANA: è identica, sull'altra zampa anteriore. Il collo ne nasconde la base, quindi si vede solo la parte alta che spunta dietro la testa. Non nasce dal collo e non è un corno.
- Le ORECCHIE sono piccole e rosse all'interno, ma non c'entrano con le ali.

LE TRE POSIZIONI DELLA LAMA
- CHIUSA: ripiegata dietro il braccio, punta in alto e all'indietro, sopra il gomito. È la posizione normale.
- MEZZA APERTA: ruotata lontano dal braccio, membrana ben tesa.
- APERTA: ruotata del tutto, prolunga il braccio in avanti come una spada, membrana sotto la lama.
In tutte e tre la base resta attaccata al polso.

REGOLE PER TUTTE LE IMMAGINI
- Vista laterale pura. La creatura guarda verso DESTRA, salvo dove indico il contrario.
- Pixel art dettagliata come nel riferimento, contorno scuro netto, luce dall'alto a sinistra.
- Sfondo trasparente. Se non puoi, verde pieno #00FF00 uniforme, senza sfumature.
- Niente ombre a terra, scie, scintille, bagliori, sangue, polvere, testo, numeri, cornici o linee di griglia. Gli effetti li aggiunge il gioco.
- Stessa scala in ogni posa: testa, zampe e lame hanno sempre la stessa grandezza.

ORA FAI SOLO QUESTO
Una singola immagine orizzontale 1536x1024 con la creatura intera, ferma, in agguato, rivolta a destra, con entrambe le lame CHIUSE come nel riferimento. È il modello definitivo: tutte le tavole seguenti dovranno copiarlo. Non generare altro.
```

Salvala come `master.png`. Se non ti convince, falla rifare **adesso**: tutto il resto dipende da questa.

## Messaggio 2: tavola 1, base

```
Usa come modello la creatura che hai appena disegnato. Crea la TAVOLA 1: un'immagine 1536x1024 con ESATTAMENTE 6 pose, in 2 colonne e 3 righe di spazi uguali. Una sola creatura per spazio, intera, con margine vuoto attorno: nessuna parte deve toccare il bordo o entrare nello spazio vicino.
In ogni riga le zampe poggiano alla stessa altezza. Stessa scala in tutte e 6. Tutte rivolte a destra. Nessuna linea o numero. In tutta la tavola le lame sono CHIUSE, con la base sul polso.

Ordine: da sinistra a destra, dall'alto in basso.
1. Ferma in agguato, corpo basso, coda alta e curva dietro.
2. Come la 1, ma a metà respiro: petto un po' più alto, coda leggermente più bassa. Le zampe nella stessa identica posizione della 1.
3. Passo felino: zampa anteriore vicina avanti, posteriore vicina indietro.
4. Passo opposto: zampe raccolte sotto il corpo, l'altra zampa anteriore sollevata.
5. Corsa, massima estensione: zampe anteriori tese avanti, posteriori tese dietro, coda dritta.
6. Corsa, raccolta: schiena arcuata, le quattro zampe riunite sotto il corpo.
```

## Messaggio 3: tavola 2, movimento

```
TAVOLA 2, stesse regole della tavola 1: 1536x1024, 2 colonne e 3 righe, 6 pose, stessa creatura e stessa scala, tutte rivolte a destra.

7. Accucciata al massimo, muscoli carichi, pancia quasi a terra, pronta a scattare.
8. Salto in salita: muso in alto a destra, zampe posteriori distese, lame CHIUSE.
9. Caduta: corpo in aria, zampe pronte ad atterrare, lame MEZZE APERTE, coda verso l'alto.
10. Schivata laterale: corpo schiacciato e inclinato, scivola di lato, testa bassa, sguardo a destra.
11. Colpita: testa e busto spinti all'indietro verso sinistra, bocca aperta, una zampa anteriore sollevata.
12. Sconfitta: sdraiata a terra sul fianco, occhi chiusi, coda e ali abbandonate.
```

## Messaggio 4: tavola 3, artigli e lame

```
TAVOLA 3, stesse regole: 1536x1024, 2 colonne e 3 righe, 6 pose, stessa creatura e stessa scala, tutte rivolte a destra.

13. Preparazione del graffio: zampa anteriore vicina sollevata e tirata indietro.
14. Graffio: la stessa zampa completamente tesa in avanti a destra, artigli aperti, altezza del petto.
15. Taglio di ritorno: ora è l'ALTRA zampa anteriore a tagliare in avanti, busto ruotato dal lato opposto.
16. Carica della lama: zampa anteriore vicina sollevata e tirata indietro, la sua lama MEZZA APERTA, peso sulle zampe posteriori.
17. Fendente: la stessa zampa tesa in avanti a destra, la sua lama APERTA e orizzontale che la prolunga, corpo allungato dietro il colpo.
18. Taglio a V: busto sollevato, le due zampe anteriori alzate, le due lame APERTE verso l'alto a formare una V sopra la testa.
```

## Messaggio 5: tavola 4, coda

```
TAVOLA 4, stesse regole: 1536x1024, 2 colonne e 3 righe, 6 pose, stessa creatura e stessa scala. ATTENZIONE alla direzione indicata per ogni posa.

19. Rivolta a destra: scivolata rasoterra, corpo piattissimo, zampe anteriori tese in avanti, coda bassa.
20. Girata di spalle, testa a SINISTRA: coda raccolta e caricata in alto a destra, sguardo indietro verso destra.
21. Girata di spalle, testa a SINISTRA: coda frustata completamente tesa verso DESTRA, orizzontale, alla massima lunghezza.
22. In aria, capriola: corpo raccolto e capovolto, coda alta sopra di sé che sta per abbattersi verso destra.
23. Impatto, testa a SINISTRA: zampe a terra, coda abbattuta verso DESTRA con la punta piantata nel terreno.
24. Come la 23, ma la coda è incastrata: la creatura punta le zampe e tira, corpo teso verso sinistra.
```

## Messaggio 6: tavola 5, speciali

```
TAVOLA 5, stesse regole: 1536x1024, 2 colonne e 3 righe, 6 pose, stessa creatura e stessa scala, tutte rivolte a destra.

25. Aculei, preparazione: coda sollevata sopra la schiena, punta gonfia con gli aculei dritti e ben visibili.
26. Aculei, lancio: coda schioccata in avanti sopra la testa verso destra. NON disegnare gli aculei in volo.
27. Balzo d'attacco: corpo teso come una freccia verso destra, a pochi centimetri da terra, zampe anteriori tese in avanti, le due lame APERTE.
28. Salto acrobatico in salita: corpo quasi verticale, muso in alto, lame APERTE, una davanti e una dietro al corpo.
29. Guardia: immobile e bassissima, testa abbassata, zampe anteriori ravvicinate, le due lame MEZZE APERTE incrociate davanti al petto, occhi rossi fissi.
30. Culmine della capriola: corpo capovolto in aria, lame APERTE, coda che completa il giro.
```

## Messaggio 7: tavola 6, finale

```
TAVOLA 6, stesse regole: 1536x1024, 2 colonne e 3 righe, 6 pose, stessa creatura e stessa scala. Rivolte a destra salvo la 32 e la 34.

31. Picchiata: corpo inclinato verso il basso a destra, zampe anteriori tese verso terra, le due lame APERTE con la punta in basso.
32. A metà giro: corpo di tre quarti verso chi guarda, zampe raccolte, coda avvolta attorno al corpo.
33. Contrattacco: affondo improvviso verso destra, corpo basso, zampa anteriore vicina tesa in avanti, la sua lama APERTA con la punta in alto a destra.
34. Testa a SINISTRA: la coda si è appena liberata dal terreno, corpo sbilanciato in avanti, coda a mezz'aria a destra.
35. Ruggito: busto alto, bocca spalancata verso destra, pelo della schiena e della coda dritto, occhi rosso acceso.
36. Vittoria: seduta composta come un felino, testa alta, coda avvolta attorno alle zampe.
```

---

## Messaggi di correzione

**Le lame sono sbagliate** (allega `riferimento.png` e `guida_lame.png`)

```
Le ali-lama sono attaccate male. Guarda lo schema allegato: serve solo a capire la struttura, NON copiarne colori, linee, numeri o scritte.

La creatura non ha ali sulla schiena. Ogni zampa anteriore È un'ala, fatta come un coltello a serramanico: il braccio è il manico, il POLSO è il perno, la lama ruota attorno al polso.
1. Lama, membrana e raggio nascono tutti dal polso, appena sopra la zampa, e si aprono a ventaglio.
2. La lama è UN solo pezzo d'acciaio curvo, lungo quanto la zampa. Da ferma è chiusa: sale dal polso, passa dietro il braccio e finisce con la punta in alto, sopra il gomito.
3. La membrana rossa riempie due spicchi: tra lama e braccio, e tra lama e osso sottile dietro. Non pende e non si stacca.
4. L'ala lontana è identica, sull'altra zampa anteriore. Il collo ne copre la base: si vede solo la parte alta, dietro la testa. Non nasce dal collo e non è un corno.
5. Le orecchie sono rosse dentro ma non fanno parte delle ali.

Prima di ridisegnare la creatura fai SOLO uno studio: la zampa anteriore vicina, isolata dalla spalla agli artigli, in tre versioni affiancate: lama chiusa, mezza aperta, aperta. Stesso stile pixel art del riferimento, sfondo trasparente, nessuna scritta.
```

Quando lo studio è giusto, manda:

```
Perfetto, le ali sono queste. Ora ridisegna la creatura intera, ferma, in agguato, rivolta a destra, con entrambe le lame chiuse e costruite esattamente così. Da qui in poi non cambiarle più.
```

**La creatura è cambiata**

```
In questa tavola la creatura non è più uguale al modello. Rifalla copiando la prima immagine che hai disegnato: stesso muso, stesse lame, stessa coda, stessi colori. Mantieni le stesse 6 pose e lo stesso ordine.
```

**Le grandezze sono diverse tra loro**

```
Le pose hanno scale diverse. Rifai la tavola con testa, zampe e lame della stessa grandezza in tutte e 6 e uguali alla tavola 1. Se una posa è più lunga lascia meno margine, non rimpicciolirla.
```

**Parti tagliate o sovrapposte**

```
Alcune parti escono dal bordo o entrano nello spazio vicino. Rifai la stessa tavola con tutte le creature intere e ben separate, riducendole tutte nella stessa misura.
```

**Una posa sola è sbagliata** (sostituisci numero e descrizione)

```
Rifai solo la posa N: [descrizione]. Immagine singola, sfondo trasparente, stessa creatura e stessa scala della tavola 1.
```

Salva la posa rifatta come `posa_N.png` e aggiungila allo zip.

## Controllo prima di mandare lo zip

- [ ] 7 immagini: `master.png` e `tavola_1.png` ... `tavola_6.png`
- [ ] ogni tavola ha 6 pose nell'ordine giusto
- [ ] la testa guarda a sinistra solo nelle pose 20, 21, 23, 24 e 34
- [ ] sempre due lame, quattro zampe e una coda
- [ ] ogni lama parte dal polso, mai dalla schiena o dal collo
- [ ] nessun testo, ombra o effetto
