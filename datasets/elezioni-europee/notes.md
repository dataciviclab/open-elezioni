# elezioni-europee

## Issue
DataCivicLab/dataset-incubator#633

## Fonte dati
Eligendo — https://elezionistorico.interno.gov.it/
Open data DAIT: https://dait.interno.gov.it/elezioni/open-data

## File raw
10 ZIP da Eligendo (europee-YYYYMMDD.zip), ciascuno contiene un file TXT/CSV con scrutini per comune.

## Schema raw
Colonne variabili per anno (normalizzate via COL_MAP regex):
- circoscrizione, regione, provincia, comune, lista, voti_lista, elettori, votanti, schede_bianche

## Encoding
UTF-8 con BOM, delimitatore punto e virgola.

## Note
- 2019: il file `_PrefEuropee2019_LivComune.txt` contiene preferenze (voti candidato).
  Il preprocess.py filtra `_Pref*` per usare il file scrutini standard.
- 1979-2014: unico file per anno. 2024: formato con file separati per livComune e sezioni.
- Anni pre-1994 hanno meno liste (11-13) vs picco 1999-2004 (25-26).
- COL_MAP normalizza nomi colonna con regex case-insensitive.

## Allineamento standard

- Clean: 1189877 righe, 15 colonne (`anno`, regione canonica e etichette geografiche maiuscole); chiave `[data_elezione, circoscrizione, regione, provincia, comune, lista]` unica; `not_null`: `[data_elezione]`; `min_rows`: 100.
- `mart_partecipazione`: 50 righe, 6 colonne; chiave `[anno, circoscrizione]`; `not_null`: `[anno, circoscrizione, elettori, votanti]`; null: nessuno. Dedup per comune con chiave anno × circoscrizione × regione × comune (senza regione i due SAN TEODORO in ITALIA INSULARE si fondevano con MAX, perdendo elettori/votanti e un comune: 2024 ITALIA INSULARE 768 comuni); `comuni` = COUNT(DISTINCT regione|comune).
- `mart_voti_per_lista`: 169 righe, 4 colonne; chiave `[anno, lista]`; `not_null`: `[anno, lista, tot_voti_lista]`; null: nessuno.
- `mart_serie_italia`: 10 righe, 6 colonne; chiave `[anno]`; `not_null`: `[anno, elettori, votanti]`; null: nessuno. Serie nazionale per KPI/series; stessa chiave comunale regione|comune di `mart_partecipazione`, totali coincidenti con `mart_partecipazione`, `mart_serie_regione` e clean (2024: 49.530.700 elettori, 24.602.209 votanti, 7.896 comuni; prima 49.529.558 elettori e 7.891 comuni).
- `mart_serie_regione`: 200 righe (20 regioni × 10 anni), 6 colonne; chiave `[anno, regione]`; `not_null`: `[anno, regione, elettori, votanti]`; null: nessuno; etichette regionali canoniche (varianti storiche ricondotte a `ABRUZZO`, `EMILIA-ROMAGNA`, `FRIULI-VENEZIA GIULIA`, `TRENTINO-ALTO ADIGE`, `VALLE D'AOSTA`). **Caveat territoriale**: nel mart regionale Trento e Bolzano sono unite in `TRENTINO-ALTO ADIGE`; il dettaglio provinciale resta nel clean e in `mart_serie_comune` (`provincia`).
- `mart_serie_comune`: 80.523 righe, 9 colonne; chiave `[anno, regione, comune]`; `not_null`: `[anno, regione, comune, elettori]`; `votanti`/`affluenza_pct` nullable se la fonte non li valorizza.
- Null nel clean: `codice_elettorale` 73956, `schede_bianche` 41, `codice_istat` 73956, `codice_belfiore` 73956.

## Mart comunale (2026-12-21)

`mart_serie_comune`: anno × regione × comune (80.523 righe, 1979-2024), con `provincia`, `circoscrizione`, `codice_istat` (VARCHAR 6, nullable), elettori, votanti, affluenza. I totali per anno coincidono con `mart_partecipazione` e `mart_serie_regione` (delta 0). Etichette normalizzate in maiuscolo.

- 4.793 righe senza codice (5,95%): 100 omonimi (NULL voluto dal bridge SUT) e 4.693 nomi non risolti, in gran parte comuni soppressi/fusi. Stesso limite del join per nome sul SUT attuale visto in `elezioni-regionali`.
- La fonte europea usa nomi di regione diversi tra anni (`Abruzzi`/`ABRUZZO`, `Emilia Romagna`/`EMILIA-ROMAGNA`, `Friuli-Venezia Giulia`/`FRIULI VENEZIA GIULIA`): per mappe o aggregazioni territoriali usare `codice_istat` o una mappa esplicita, non aggregare su `regione` senza normalizzazione.
