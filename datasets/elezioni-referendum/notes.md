# elezioni-referendum

## Issue
DataCivicLab/dataset-incubator#633

## Fonte dati
Eligendo — https://elezionistorico.interno.gov.it/
Open data DAIT: https://dait.interno.gov.it/elezioni/open-data

## Schema raw
Colonne variabili per anno (normalizzate via COL_MAP regex):
- regione, provincia, comune, num_quesito, quesito, elettori, votanti, voti_si, voti_no, schede_bianche, ...

## Gap noti
- 1974, 1978, 1981, 1985: livello comunale
- 1987-2006: livello provinciale (colonna comune NULL)
- 2009 in poi: livello comunale
- 1985: ZIP senza riga di intestazione → schema posizionale `HEADERLESS_COLS`
- 1989 e 1991: un solo quesito su 95 province (per questo `min_rows` = 90)
- 2001: solo referendum costituzionale (Titolo V) — diverso dagli abrogativi
- 1946 (referendum istituzionale monarchia/repubblica): escluso, la fonte usa
  31 CIRCOSCRIZIONI senza REGIONE → candidato separato
- 2025 e 2026: inclusi; i ZIP sono stati ripubblicati in CSV (2025 con
  LivComune, 2026 LivComune con riga di titolo prima dell'header). Il parsing
  sceglie LivComune, salta il titolo e calcola `voti_no` = validi − sì quando
  la fonte non lo porta.
- Perimetro 2025/2026: **solo comuni italiani**. Il voto estero
  (`Referendum*_EsteroNazione.csv`, 2026: 181 righe, 1.563.377 votanti,
  803.632 sì) e' escluso: usa `RIPARTIZIONE`/`NAZIONE`, non
  regione/provincia/comune, e senza esclusione entrerebbero righe con comune
  vuoto. Il clean non copre quindi il voto dall'estero.
- 1995: tre quesiti hanno codice alfabetico (A, D, E). Il clean conserva il
  codice raw in `quesito_codice` e mappa A/D/E in 10/11/12 in `num_quesito`
  (1-9 restano i codici numerici): tutti i 12 quesiti sono distinti e
  aggregabili. `occorrenza` ora è 1 per tutte le righe.

## Note
- I quesiti multipli per anno hanno lo stesso num_quesito per tutti i comuni
- I totali voti SI+NO nei dati sono la somma per tutti i quesiti dell'anno

## Allineamento standard

- Clean: 245528 righe, 22 colonne (`descrizione_quesito`; NULL per il solo 2022, 39.515 righe senza descrizione nella fonte); chiave `[data_elezione, regione, provincia, comune, num_quesito, occorrenza]` unica; `not_null`: `[data_elezione, occorrenza]`; `min_rows`: 90; `anno` da `data_elezione`, regione canonica, `quesito_codice` raw e `num_quesito` 1-12 (1995 A/D/E → 10/11/12).
- `mart_voti_quesito_comune`: 245528 righe (i 3 quesiti 1995 non sono più collassati), 21 colonne; chiave `[data_elezione, regione, provincia, comune, num_quesito]`; `codice_istat` è un attributo (ANY_VALUE per gruppo), non fa parte del grano; `not_null`: `[data_elezione, regione, provincia]`; null: `codice_elettorale` 13393, `schede_contestate` 205807, `pct_no` 6, `comune` 5144, `schede_nulle` 205807, `codice_istat` 13393, `codice_belfiore` 13393, `pct_si` 6.
- `mart_trend`: 480 righe, 6 colonne; chiave `[regione, anno]`; `not_null`: `[regione, anno]`; null: nessuno.
- `mart_serie_quesito`: 83 righe, 11 colonne; chiave `[data_elezione, num_quesito]`; `not_null`: `[data_elezione, num_quesito, elettori, votanti]`; null: `descrizione_quesito` 5 (quesiti 2022 senza descrizione nella fonte); dedup MAX elettori/votanti per unità locale (comune, o provincia pre-2011); serie per KPI/series; include i 12 quesiti del 1995.
- `mart_serie_regione`: 1660 righe (83 elezioni-quesito × 20 regioni), 11 colonne; chiave `[data_elezione, regione, num_quesito]`; `not_null`: `[data_elezione, regione, num_quesito, elettori, votanti]`; null: nessuno; quote SI/NO e affluenza pesate; regioni canoniche già nel clean. **Caveat territoriale**: nei mart regionali (`mart_serie_regione`, `mart_trend`) Trento e Bolzano sono unite in `TRENTINO-ALTO ADIGE`; il dettaglio provinciale resta in `mart_voti_quesito_comune`/clean (`provincia`).
- Caveat serie: il 2016 ha due elezioni (`2016-04-17` e `2016-12-04`): `data_elezione` è nel grano e va usato per distinguerle; una serie card su `anno` avrebbe due righe per il 2016.
- Null nel clean: `codice_elettorale` 13629, `elettori_uomini` 72840, `comune` 5350, `schede_nulle` 206013, `schede_contestate` 206013, `votanti_uomini` 105208, `descrizione_quesito` 39515, `codice_istat` 13629, `codice_belfiore` 13629.
- Componenti nullable della chiave: `mart_voti_quesito_comune`: `comune` 5144; clean: `comune` 5350. `num_quesito` è ora valorizzato su tutte le righe; l'unicità resta verificata.
- `mart_trend` è multi-anno flat (`years` 1974-2026, `source_layer: clean`): una tabella unica 480 righe con PK `[regione, anno]` (prima veniva copiata in ogni partizione annuale).
