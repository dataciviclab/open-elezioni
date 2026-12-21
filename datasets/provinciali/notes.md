# elezioni_provinciali — note

## Fonte

- Eligendo — Archivio storico elettorale DAIT (Ministero dell'Interno), `https://elezionistorico.interno.gov.it/` / open data `https://dait.interno.gov.it/elezioni/open-data`; copertura 2004-2011 (10 tornate, elezioni provinciali poi superate dalla legge Delrio).

## Struttura

- Clean: 393441 righe, 19 colonne (`data_elezione`, `regione`, `provincia`, `collegio`, `comune`, `turno`, `candidato`, `lista`, `voti_candidato`, `voti_lista`, `elettori`, `elettori_maschi`, `votanti`, `votanti_maschi`, `schede_bianche`, `codice_istat`, `codice_belfiore`, `codice_elettorale`, `match_sut`).
- Mart: `mart_voti_lista_collegio` (320462 righe, 17 colonne).

## Grano e chiave

- Clean: chiave `[data_elezione, regione, provincia, collegio, comune, turno, candidato, lista]` unica; `not_null`: `[data_elezione]`; `min_rows`: 100.
  - `mart_voti_lista_collegio`: chiave `[data_elezione, regione, provincia, collegio, comune, lista, candidato]`, `codice_istat` è un attributo (MAX per gruppo), non fa parte del grano; `not_null`: `[data_elezione, regione, provincia, collegio, comune, lista, candidato]`, `min_rows`: 100.

## Qualità

- Null nel clean: `codice_elettorale` 17278, `elettori_maschi` 156946, `votanti_maschi` 15855, `codice_istat` 17278, `codice_belfiore` 17278.
- Null in `mart_voti_lista_collegio`: `codice_elettorale` 13798, `codice_istat` 13798, `codice_belfiore` 13798.

## Cautele

- Una riga per collegio/comune × lista × candidato × turno; il campo `COMUNE` della fonte a volte contiene il nome del collegio (es. `ACQUI TERME I`) e non matcha il SUT: `match_sut` lo dichiara.
- Le elezioni provinciali sono state abolite/superate dalla riforma Delrio (2014): la serie si ferma al 2011; non confrontare con elezioni successive.
- Join a support `sut_comuni_bridge` via nome comune normalizzato (`comune_norm`); usare `LEFT JOIN` e `match_sut` per filtrare i non agganciati.
