# elezioni_provinciali — note

## Fonte

- Eligendo — Archivio storico elettorale DAIT (Ministero dell'Interno), `https://elezionistorico.interno.gov.it/` / open data `https://dait.interno.gov.it/elezioni/open-data`; copertura 2004-2011 (10 tornate, elezioni provinciali poi superate dalla legge Delrio).

## Struttura

- Clean: 393441 righe, 20 colonne (`data_elezione`, `anno`, `regione`, `provincia`, `collegio`, `comune`, `turno`, `candidato`, `lista`, `voti_candidato`, `voti_lista`, `elettori`, `elettori_maschi`, `votanti`, `votanti_maschi`, `schede_bianche`, `codice_istat`, `codice_belfiore`, `codice_elettorale`, `match_sut`; etichette geografiche canoniche/maiuscole).
- Mart: `mart_voti_lista_collegio` (320462 righe, 17 colonne) + serie aggregate per le schede DE: `mart_serie_italia`, `mart_serie_regione`, `mart_serie_provincia`, `mart_serie_lista`.

## Grano e chiave

- Clean: chiave `[data_elezione, regione, provincia, collegio, comune, turno, candidato, lista]` unica; `not_null`: `[data_elezione]`; `min_rows`: 100.
  - `mart_voti_lista_collegio`: chiave `[data_elezione, regione, provincia, collegio, comune, lista, candidato]`, `codice_istat` è un attributo (MAX per gruppo), non fa parte del grano; `not_null`: `[data_elezione, regione, provincia, collegio, comune, lista, candidato]`, `min_rows`: 100.
  - `mart_serie_italia`: 15 righe, 7 colonne; chiave `[anno, turno]`; dedup MAX elettori/votanti per data_elezione × regione × provincia × collegio × comune × turno (i collegi di una città hanno elettorati distinti); `comuni` = COUNT(DISTINCT regione|comune) e `province` = COUNT(DISTINCT regione|provincia): omonimi in regioni diverse distinti e totali coerenti con `mart_serie_regione` (2004 turno 1: 5.049 comuni, prima 5.047; 2009 turno 1: 4.591, prima 4.590).
  - `mart_serie_regione`: 98 righe, 8 colonne; chiave `[anno, regione, turno]`; solo 16 regioni nella fonte (mancano le regioni a statuto speciale / senza elezioni provinciali nel perimetro). Il Trentino-Alto Adige non è nel perimetro: nessuna riga per Trento o Bolzano.
  - `mart_serie_provincia`: 236 righe, 9 colonne; chiave `[anno, regione, provincia, turno]`; `collegi` conta i collegi distinti nell'anno.
  - `mart_serie_lista`: 1540 righe, 5 colonne; chiave `[anno, turno, lista]`; `tot_voti_lista` = SUM dopo MAX di `voti_lista` per lista × unità elettorale (in clean il valore è ripetuto sui candidati della lista); `pct_voti` sul totale liste anno×turno.
  - Il 2005 e il 2010 hanno due date di elezione nello stesso anno: `anno` aggrega entrambe (usare `turno` per filtrare).

## Qualità

- Null nel clean: `codice_elettorale` 17278, `elettori_maschi` 156946, `votanti_maschi` 15855, `codice_istat` 17278, `codice_belfiore` 17278.
- Null in `mart_voti_lista_collegio`: `codice_elettorale` 13798, `codice_istat` 13798, `codice_belfiore` 13798.

## Cautele

- Una riga per collegio/comune × lista × candidato × turno; il campo `COMUNE` della fonte a volte contiene il nome del collegio (es. `ACQUI TERME I`) e non matcha il SUT: `match_sut` lo dichiara.
- Le elezioni provinciali sono state abolite/superate dalla riforma Delrio (2014): la serie si ferma al 2011; non confrontare con elezioni successive.
- Join a support `sut_comuni_bridge` via nome comune normalizzato (`comune_norm`); usare `LEFT JOIN` e `match_sut` per filtrare i non agganciati.
