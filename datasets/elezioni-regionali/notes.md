# Note tecniche — elezioni-regionali

## Struttura

```
datasets/elezioni-regionali/
├── dataset.yml        # script source multi-anno
├── preprocess.py      # download, unzip, normalizza
├── sql/
│   ├── clean.sql                        # schema unificato 17 colonne
│   ├── mart_partecipazione.sql          # anno × regione
│   ├── mart_serie_comune.sql            # anno × regione × comune (serie)
│   ├── mart_serie_italia.sql            # anno (serie nazionale)
│   └── mart_voti_per_lista.sql          # anno × lista
├── README.md
└── notes.md
```

## Perimetro

22 anni, 35 tornate (1970-2025). Esclusi:
- **2011-10-16** e **2020-09-20**: la fonte pubblica solo XLSX.
- I file delle tornate 2024 e 2025 con dati per sezione vengono aggregati a
  comune nel preprocess (somma voti, affluenza deduplicata per sezione).

## Mappa fonti

| Periodo | File principale | Note |
|---|---|---|
| 1970-1990 | `regionali-YYYYMMDD.txt` | solo liste, nessun candidato |
| 1995-2015 | `regionali-YYYYMMDD.txt` | liste + candidato |
| 2001-06-24 | `regionali-20010624.csv` (in ZIP) | schema abbreviato REG/CIRC/PROV |
| 2008 | `regionali-20081214.txt` | `VOTICANDIDLEADER`, `ELETTORI_M` |
| 2015 | `regionali-20150531.txt` | aggiunge `CIRCOSCRIZIONE` |
| 2018-2024 | vari | vedi README |

## Variazioni schema raw normalizzate

| Concetto | 1970-1990 | 1995-2015 | 2001-06 | 2008 | 2021-2024 |
|---|---|---|---|---|---|
| Regione | `REGIONE` | `REGIONE` | `REG` | `REGIONE` | `REGIONE`/`REG` |
| Circoscrizione | — | 2015: `CIRCOSCRIZIONE` | `CIRC` | — | `CIRCOSCRIZIONE`/`CIRC` |
| Provincia | `PROVINCIA` | `PROVINCIA` | `PROV` | `PROVINCIA` | `PROVINCIA`/`PROV` |
| Elettori | `ELETTORI` | `ELETTORI` | `ELETTORITOT` | `ELETTORI` | `ELETTORI(TOT)` |
| Voti candidato | — | `VOTI_CANDIDATO` | `VOTICANDIDATO` | `VOTICANDIDLEADER` | `VOTICAND…` |
| Lista | `LISTA` | `LISTA` | `DESCRLISTA` | `LISTA` | `LISTA`/`DESCRLISTA` |
| Voti lista | `VOTI_LISTA` | `VOTI_LISTA` | `VOTILISTA` | `VOTILISTA` | `VOTI_LISTA`/`VOTILISTA` |

`main()` garantisce sempre le 12 colonne di `clean.sql` (anche quando la tornata
non le porta): per 1970-1990 `candidato` e `voti_candidato` restano vuoti.

### Formato numeri
- 2018-2021: comma decimale (`5849,00`) — normalizzato a interi
- 2023-2024: interi diretti

### Encoding
- 2019-05-26 (Piemonte): ISO-8859-1
- Tutti gli altri: ASCII / UTF-8
- Preprocess: UTF-8 → latin-1 → cp1252

## Note implementative

### Perché preprocess invece di http_file diretto
- URL diversi per tornata
- ZIP con 2 file di cui serve solo 1 (scrutini)
- Nomi colonna e formati numerici variano per anno
- Encoding misto

### TOOLKIT_ALLOW_SCRIPT_SOURCE
Il source type `script` è disabilitato di default per sicurezza.
Va attivato con `TOOLKIT_ALLOW_SCRIPT_SOURCE=1` nell'ambiente di run.

### Esclusioni
- **2011-10-16** e **2020-09-20**: file XLSX.
- **File preferenze**: ogni ZIP ha un secondo file con le preferenze ai
  consiglieri. Non incluso nel perimetro.

### Copertura della fonte (verificata 2026-11-29)

L'archivio `documenti/opendata/regionali/` pubblica 35 tornate (1970-2025),
tutte mappate in `preprocess.py`; le 35 URL della mappa rispondono 200.

Non esiste invece nulla per le elezioni delle **regioni a statuto speciale**
né per le tornate **siciliane dopo il 2001**. Verificato con 135 richieste
(45 date candidate ±1 giorno) più 12 varianti di nome/cartella: esistono solo
`19700607`, `19750615` e `20200920` (quest'ultimo XLSX-only) oltre a quelle
già in mappa. La directory non è listabile (403), quindi non si può escludere
un nome diverso, ma `regionali-YYYYMMDD.zip` è il pattern di tutte le 35
tornate presenti.

Controllo diretto sul contenuto: il pacchetto `20200920` contiene Toscana più
CAMPANIA, LIGURIA, PUGLIA, VENETO — **non** la Valle d'Aosta, che pure votò in
quei giorni.

Conseguenza: Valle d'Aosta, Trentino-Alto Adige, Friuli-Venezia Giulia e
Sardegna non sono recuperabili da questa fonte. Servirebbe un intake per le
rispettive fonti regionali (4 dataset, schemi diversi), non una correzione
del parser.

## Verifica

```bash
cd open-elezioni
TOOLKIT_ALLOW_SCRIPT_SOURCE=1 toolkit run -c datasets/elezioni-regionali/dataset.yml
```

## Output pipeline

| Anno | Righe clean |
|---|---|
| 1970 | 59.077 |
| 1975 | 53.835 |
| 1980 | 64.051 |
| 1985 | 76.266 |
| 1990 | 91.672 |
| 1995 | 77.628 |
| 2000 | 103.120 |
| 2001 | 7.871 |
| 2005 | 100.670 |
| 2006 | 2.124 |
| 2008 | 4.114 |
| 2010 | 94.234 |
| 2013 | 39.605 |
| 2014 | 34.180 |
| 2015 | 35.999 |
| 2018 | 35.060 |
| 2019 | 24.645 |
| 2020 | 10.299 |
| 2021 | 8.484 |
| 2023 | 24.125 |
| 2024 | 31.055 |
| 2025 | 31.851 |
| **Totale** | **~1,01 M** |

## Caveat territoriali

- Il Trentino-Alto Adige non è coperto dalla fonte (vedi «Copertura della fonte»): i mart regionali non contengono né Trento né Bolzano.

## Mart comunale (2026-12-21)

`mart_serie_comune`: anno × regione × comune, **78.275 righe** (1970-2025), colonne `provincia`, `codice_istat` (VARCHAR 6, nullable), `elettori`, `votanti`, `affluenza_pct`. Riusa la deduplica `MAX(elettori/votanti)` del mart regionale: i totali per anno coincidono con `mart_partecipazione` (verificato su tutti gli anni). Etichette `regione`/`comune`/`provincia` normalizzate in maiuscolo nel clean.

- `codice_istat` è NULL per 3.107 righe (3,97%). Il join del clean è per **nome** (`UPPER(TRIM(comune)) = sut.comune_norm`), non per codice: il bridge SUT ha solo i comuni attuali e per gli omonimi restituisce NULL di proposito. Dei gruppi nulli: 68 sono omonimi, i restanti sono soprattutto comuni soppressi/fusi (es. Abetone → Abetone Cutigliano, Acquarica del Capo → Presicce-Acquarica, Alano di Piave → Setteville) che oggi non esistono nel SUT.
- 2 gruppi storici (Cortenova 1995 e 2000) hanno due province nello stesso anno: la chiave regione × comune li unisce e `provincia` prende il MAX. `provincia` è NULL in 2.700 righe (la fonte non la valorizza in alcuni anni).
- `affluenza_pct` è calcolata per comune, non è una media di percentuali; è NULL per Potenza 2024 (votanti non valorizzati dalla fonte).

## Cross-repo

Issue: https://github.com/DataCivicLab/dataset-incubator/issues/588
Scorporata da: https://github.com/DataCivicLab/dataset-incubator/issues/523
Fonte SO: `eligendo` (radar-only)

## Allineamento standard

- Clean: 1009965 righe, 17 colonne (`anno` e etichette geografiche canoniche/maiuscole); chiave `[data_elezione, regione, circoscrizione, provincia, comune, candidato, lista]` unica; `not_null`: `[data_elezione]`; `min_rows`: 100.
- `mart_partecipazione`: 173 righe, 6 colonne; chiave `[anno, regione]`; `not_null`: `[anno, regione, elettori, votanti]`; null: nessuno.
- `mart_voti_per_lista`: 918 righe, 4 colonne; chiave `[anno, lista]`; `not_null`: `[anno, lista, tot_voti_lista]`; null: nessuno.
- `mart_serie_italia`: 22 righe, 6 colonne; chiave `[anno]`; `not_null`: `[anno, elettori, votanti]`; null: nessuno. Serie nazionale (somma dei comuni deduplicati con MAX; `regioni`/`comuni` di supporto): `comuni` = COUNT(DISTINCT regione|comune), omonimi in regioni diverse distinti; coincide con la somma di `mart_partecipazione` (es. 1970: 6.683 comuni).
- Null nel clean: `voti_lista` 1139, `codice_elettorale` 36833, `provincia` 42277, `lista` 1948, `voti_candidato` 345482, `schede_bianche` 353, `candidato` 344901, `codice_istat` 36833, `codice_belfiore` 36833, `circoscrizione` 829076.
- Componenti nullable della chiave: clean: `circoscrizione` 829076, `provincia` 42277, `candidato` 344901, `lista` 1948. L'unicità resta verificata (i NULL sono raggruppati), ma `not_null` copre solo le colonne sempre valorizzate.
