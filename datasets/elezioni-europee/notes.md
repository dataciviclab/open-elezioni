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

- Clean: 1189877 righe, 14 colonne; chiave `[data_elezione, circoscrizione, regione, provincia, comune, lista]` unica; `not_null`: `[data_elezione]`; `min_rows`: 100.
- `mart_partecipazione`: 50 righe, 6 colonne; chiave `[anno, circoscrizione]`; `not_null`: `[anno, circoscrizione, elettori, votanti]`; null: nessuno.
- `mart_voti_per_lista`: 169 righe, 4 colonne; chiave `[anno, lista]`; `not_null`: `[anno, lista, tot_voti_lista]`; null: nessuno.
- `mart_partecipazione_comuni`: 80.523 righe, 9 colonne; chiave `[anno, regione, comune]`; `not_null`: `[anno, regione, comune, elettori]`; `votanti`/`affluenza_pct` nullable se la fonte non li valorizza.
- Null nel clean: `codice_elettorale` 73956, `schede_bianche` 41, `codice_istat` 73956, `codice_belfiore` 73956.

## Mart comunale (2026-12-21)

`mart_partecipazione_comuni`: anno × regione × comune (80.523 righe, 1979-2024), con `provincia`, `circoscrizione`, `codice_istat_comune` (VARCHAR 6, nullable), elettori, votanti, affluenza. I totali per anno coincidono con `mart_partecipazione` (delta relativo 0,000%).

- 4.793 righe senza codice (6,0%): 100 omonimi (NULL voluto dal bridge SUT) e 4.693 nomi non risolti, in gran parte comuni soppressi/fusi. Stesso limite del join per nome sul SUT attuale visto in `elezioni-regionali`.
