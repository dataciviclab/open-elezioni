# elezioni-comunali

## Issue
DataCivicLab/dataset-incubator#633

## Fonte dati
Eligendo — https://elezionistorico.interno.gov.it/
Open data DAIT: https://dait.interno.gov.it/elezioni/open-data

## Perimetro
42 anni, 162 tornate (1964-2026). Restano fuori:
- 2024-11-17 e 2025 (3 tornate): formato per sezione (ListeLivSez XLSX +
  Scrutini per sezione), parser dedicato da fare.

## Schema raw
Colonne variabili per tornata (normalizzate via COL_MAP regex):
regione, provincia, comune, turno, elettori, votanti, lista, voti_lista,
seggi_lista, cognome, nome, data_nascita, sesso, cod_tipo_elettore,
voti_candidato.

`ensure_canonical` garantisce le 15 colonne di clean.sql: per 1989-1992
`turno`, `candidato` e `voti_candidato` restano vuoti.

## Formato fonti
- 1964-1990: XLSX Scrutini+Liste, join su (regione, provincia, comune)
- 1989-2021: TXT/CSV in ZIP (schema per epoca)
- 2022-06-12: XLSX (Scrutini Primo/Secondo Turno), `turno` iniettato
- 2022-11-27: TXT
- 2023: XLSX single-file
- 2024-06-09: ZIP con Scrutini + Liste separati (merge)
- 2024-07-28: CSV combinato in ZIP
- 2026-05-24 e 2026-06-07: TXT Liste&Cand + Scrutini LivComune (merge)
- Non gestiti: 2024-11-17 e 2025 (formato per sezione)

## Differenze sorgente degne di nota
- 1970: liste con `VOTI`/`SEGGI` (non `VOTILISTA`/`SEGGILISTA`)
- 1980: Scrutini con refuso `ComuneSut` al posto di `Comune`

## Lettura CSV
`clean.read` usa `all_varchar: true` + `ignore_errors: true`, **senza**
`strict_mode: false`: la combinazione `strict_mode`+`ignore_errors` di DuckDB
scartava silenziosamente le righe con valori non numerici nelle colonne
numeriche (1975: -122 righe). Le cast restano in `clean.sql`
(`TRY_CAST`/macro).

## Codice condiviso
`datasets/_shared/eligendo.py` (`select_entries`, `read_table`, `merge_on`)
evita di duplicare download/ZIP/CSV/XLSX nei preprocess dei dataset elettorali.

## Encoding
UTF-8 con BOM o ISO-8859-1, delimitatore punto e virgola.

## Note
- Non tutti i comuni votano ogni anno: ogni comune ha elezioni ogni 5 anni.
- Molte annualità hanno più tornate (1989: 31, 1991: 24, 2019: 6).
- Alcuni ZIP (es. 2006, 2008) includono fogli XLSX accanto ai CSV;
  `iter_text_entries` filtra le entry non testuali.

## Allineamento standard

- Clean: 326096 righe, 21 colonne (`anno`, regione canonica, etichette geografiche maiuscole); 42 righe con comune/regione NULL rimangono nel clean (dati 2015-11-15 non localizzabili) e sono escluse dai mart; chiave `[data_elezione, regione, provincia, comune, turno, candidato, lista, occorrenza]` unica; `not_null`: `[data_elezione, occorrenza]`; `min_rows`: 100.
- `mart_voti_lista_comune`: 322573 righe, 14 colonne; chiave `[data_elezione, regione, provincia, comune, turno, candidato, lista]`; `codice_istat` è un attributo (MAX per gruppo), non fa parte del grano; `not_null`: `[data_elezione]`; null: `provincia` 41, `comune` 41, `turno` 124196, `regione` 41, `lista` 1, `candidato` 124190, `codice_istat` 9757.
- `mart_serie_italia`: 66 righe, 6 colonne; chiave `[anno, turno]`; `not_null`: `[anno, turno, elettori, votanti]`; null: nessuno. Dedup MAX elettori/votanti per singola elezione × comune; `anno` aggrega tutte le tornate comunali dell'anno.
- `mart_serie_regione`: 1011 righe, 7 colonne; chiave `[anno, regione, turno]`; `not_null`: `[anno, regione, turno, elettori, votanti]`; null: nessuno; regioni canoniche (20).
- `mart_ranking_candidato`: 137117 righe, 11 colonne; chiave `[data_elezione, regione, provincia, comune, candidato]` (turno 1); `not_null`: `[data_elezione, regione, provincia, comune, candidato, voti_candidato]`; null: `codice_istat` 3742. `voti_candidato` = MAX per candidato×comune (non moltiplicato per liste omonime); `lista` scelta con ARG_MAX sui voti di lista.
- Null nel clean: `provincia` 42, `regione` 42, `voti_lista` 2, `elettori` 2, `votanti` 2, `codice_elettorale` 9962, `comune` 42, `turno` 126053, `lista` 2, `elettori_maschi` 153166, `voti_candidato` 126047, `votanti_maschi` 153311, `candidato` 126047, `seggi_lista` 115, `codice_istat` 9962, `codice_belfiore` 9962, `schede_bianche` 38.
- Componenti nullable della chiave: `mart_voti_lista_comune`: `regione` 41, `provincia` 41, `comune` 41, `turno` 124196, `candidato` 124190, `lista` 1; clean: `regione` 42, `provincia` 42, `comune` 42, `turno` 126053, `candidato` 126047, `lista` 2. L'unicità resta verificata (i NULL sono raggruppati), ma `not_null` copre solo le colonne sempre valorizzate.
