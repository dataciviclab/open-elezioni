# elezioni-europee

Risultati delle elezioni del Parlamento Europeo in Italia per comune e lista (1979-2024).

**Fonte**: Eligendo — Archivio storico elettorale del DAIT (Ministero dell'Interno)
**Licenza**: dati pubblici

## Domanda guida

Come è cambiato il voto degli italiani alle elezioni europee dal 1979 a oggi? Quali liste hanno guadagnato o perso consensi nel tempo?

## Dataset

- **Copertura**: 1979–2024 (10 tornate)
- **Granularità**: comunale per lista
- **Righe**: 1.189.877
- **Colonne**: 15 (anno, data_elezione, circoscrizione, regione, provincia, comune, lista, voti_lista, elettori, votanti, codici SUT/occorrenza)
- **Affluenza storica**: 85% (1979) → 50% (2024)

## Mart

- `mart_partecipazione` — affluenza per anno × circoscrizione (50 righe)
- `mart_voti_per_lista` — voti per anno × lista (169 righe)
- `mart_serie_comune` — affluenza per anno × regione × comune (80.523 righe)
- `mart_serie_italia` — affluenza nazionale per anno (10 righe)
- `mart_serie_regione` — affluenza regionale per anno × regione (200 righe)

## Stato

`candidate` — run verificato su tutte le 10 tornate.
