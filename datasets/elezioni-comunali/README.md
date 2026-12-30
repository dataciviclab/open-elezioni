# elezioni-comunali

Risultati delle elezioni comunali in Italia per comune, candidato e lista (1964-2026).

**Fonte**: Eligendo — Archivio storico elettorale del DAIT (Ministero dell'Interno)
**Licenza**: dati pubblici

## Domanda guida

Come si distribuisce il voto alle elezioni comunali nei comuni italiani? Quali candidati e liste vincono?

## Dataset

- **Copertura**: 1964–2026 (42 anni, 160 tornate)
- **Granularità**: comunale per candidato, lista e turno
- **Righe**: 326.092
- **Colonne**: 21 (anno, data_elezione, regione, provincia, comune, turno, candidato, lista, voti_candidato, voti_lista, ...)
- **Comuni coperti**: varia per tornata (scadenze mandato)

## Mart

- `mart_voti_lista_comune` — voti lista/candidato per comune e tornata
- `mart_serie_italia` — affluenza nazionale per anno × turno (75 righe)
- `mart_serie_regione` — affluenza regionale per anno × regione × turno (1.182 righe)
- `mart_ranking_candidato` — candidati sindaco al primo turno per elezione e comune (137.133 righe)

## Stato

`candidate` — run verificato su 42 annualità.

## Gap noti
- 2024-11-17 e 2025 (3 tornate): formato per sezione (ListeLivSez XLSX + Scrutini per sezione), parser dedicato da fare
