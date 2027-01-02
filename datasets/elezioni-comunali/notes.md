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

- Clean: 326092 righe, 21 colonne (`anno`, regione canonica, etichette geografiche maiuscole); preprocess corretto per 2015-11-15 (`DESCRREGIONE/PROVINCIA/COMUNE`) e 2017-11-05 (file senza header); rimossi 5 duplicati esatti (1985/1989/2003); nessuna riga con geo NULL; chiave `[data_elezione, regione, provincia, comune, turno, candidato, lista, occorrenza]` unica; `not_null`: `[data_elezione, occorrenza]`; `min_rows`: 100.
- `mart_voti_lista_comune`: 322575 righe, 14 colonne; chiave `[data_elezione, regione, provincia, comune, turno, candidato, lista]`; `codice_istat` è un attributo (MAX per gruppo), non fa parte del grano; `not_null`: `[data_elezione]`; null: `turno` 124198, `candidato` 124189, `codice_istat` 9741. Le 3.517 righe clean con `occorrenza > 1` (2.806 gruppi con liste omonime nello stesso comune × turno, es. Messina 2005) sono collassate nella riga del gruppo: `voti_candidato = MAX` (evita il ×N sulle liste omonime), `voti_lista = SUM` delle liste con lo stesso nome, `occorrenza` = numero di righe aggregate; per questo il mart ha 322.575 righe = righe clean con `occorrenza = 1`.
- `mart_serie_italia`: 75 righe (42 anni, turni 1 e 2), 6 colonne; chiave `[anno, turno]`; `not_null`: `[anno, turno, elettori, votanti]`; null: nessuno. Dedup MAX elettori/votanti per singola elezione × regione × comune; `turno` NULL (tornate 1964-1992 e date suppletive) → 1, così la serie non perde gli anni storici; `comuni` = COUNT(DISTINCT regione|comune) (omonimi in regioni diverse distinti); `anno` aggrega tutte le tornate comunali dell'anno. I totali coincidono con la somma di `mart_serie_regione`.
- `mart_serie_regione`: 1182 righe, 7 colonne; chiave `[anno, regione, turno]`; `not_null`: `[anno, regione, turno, elettori, votanti]`; null: nessuno; regioni canoniche (20); `turno` NULL → 1 come nella serie nazionale; i totali coincidono con `mart_serie_italia`. **Caveat territoriale**: nel mart regionale Trento e Bolzano sono unite in `TRENTINO-ALTO ADIGE` (il clean canonizza `TRENTINO%`); il dettaglio provinciale resta in `mart_voti_lista_comune` e `mart_ranking_candidato` (`provincia`).
- `mart_ranking_candidato`: 137133 righe, 11 colonne; chiave `[data_elezione, regione, provincia, comune, candidato]` (turno 1); `not_null`: `[data_elezione, regione, provincia, comune, candidato, voti_candidato]`; null: `codice_istat` 3753. `voti_candidato` = MAX per candidato×comune (non moltiplicato per liste omonime); `lista` scelta con ARG_MAX sui voti di lista. **Caveat fonte**: mancano Bolzano e quasi tutto il Trentino perché la fonte non riporta i candidati in quelle righe (in clean `BOLZANO` ha `candidato` NULL su tutte le righe; `TRENTO` ne valorizza solo una parte); il mart filtra `candidato IS NOT NULL` e `voti_candidato > 0`. Non è un difetto del mart.
- Null nel clean: `turno` 126050, `candidato` 126041, `voti_candidato` 126044, `seggi_lista` 113, `elettori_maschi` 153165, `votanti_maschi` 153310, `schede_bianche` 36, `codice_istat` 9945, `codice_belfiore` 9945, `codice_elettorale` 9945.
- Componenti nullable della chiave: `mart_voti_lista_comune`: `turno` 124198, `candidato` 124189; clean: `turno` 126050, `candidato` 126041. L'unicità resta verificata (i NULL sono raggruppati), ma `not_null` copre solo le colonne sempre valorizzate.
