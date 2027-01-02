## Tecnico

- **Fonte**: DAIT — snapshot corrente CSV via HTTP (3 file multi-livello)
- **URL diretti**: `ammcom.csv` (comuni), `ammprov.csv` (province), `ammreg.csv` (regioni) — stessa pagina open-data
- **Protocollo**: HTTP file (non CKAN)
- **CSV**: UTF-8, delim `;`, header alla riga 3 (prime 2 righe = metadati da skippare) — identico nei 3 file
- **Dimensioni raw**: ammcom ~30 MB, ammprov ~250 KB, ammreg ~200 KB
- **Granularità**: amministratori comunali + provinciali + regionali (snapshot corrente)
- **Unione multi-livello**: `inject_column: livello_ente` + `read.mode: all` + `union_by_name` (toolkit nativo, nessun preprocess). Colonne mancanti a un livello → NULL.

## Run

- **Dataset**: ammcom + ammprov + ammreg (snapshot 2026)
- **Run ID**: `20261009T111043Z` (feat/dait-amm-unificati)
- **Esito**: SUCCESS — readiness 8/8
- **Righe clean**: 127.805 (125.953 comuni + 986 province + 866 regioni)
- **Confronto**: il precedente run solo-comuni aveva 124.716 righe; la differenza (~1.2k) è dovuta all'aggiornamento del file ammcom.csv a monte

## Confronto altri CSV DAIT

I CSV della pagina open-data hanno schemi parzialmente diversi. Con `union_by_name` + `inject_column` il toolkit li unisce nativamente:

| CSV | Colonne raw | Unito nel dataset? |
|---|---|---|
| `ammcom.csv` | 18 | ✅ (primary) |
| `ammprov.csv` | 17 (+ data_elezione_max_carica, - codice_comune) | ✅ (union_by_name) |
| `ammreg.csv` | 14 (solo regione) | ✅ (union_by_name) |
| `maggiororgano.csv` | 18 (identico ad ammcom) | ❌ ridondante (sottoinsieme) |
| `sindaciincarica.csv` | 19 (sottoinsieme ammcom) | ❌ ridondante |
| `ammmetropolitani.csv` | 17 (come ammprov) | ❌ non incluso (nichilistica) |
| `organistraordinariincarica.csv` | 11 | ❌ non incluso |

## Analitico

- `livello_ente`: colonna iniettata da `inject_column` — `comune` / `provincia` / `regione`
- `denominazione_ente`: unificata da `denominazione_{comune,provincia,regione}` via COALESCE (prima era `denominazione_comune` — breaking change documentato)
- `codice_dait_completo`: 9 cifre (regione2+provincia3+comune4), valorizzato solo per `livello_ente='comune'`. Non è un codice ISTAT — serve mappatura verificata per join
- `popolazione_censita`: solo comuni; auto-detect DuckDB la tipizza BIGINT (non serve NULLIF per vuoti)
- `data_elezione_max_carica`: solo province (986/986 valorizzate)
- `codice_regione`: codice DAIT (2 cifre), non ISTAT
- Date (`data_nascita`, `data_elezione`, `data_entrata_in_carica`, `data_elezione_max_carica`): DD/MM/YYYY nel raw, DATE nel clean via `dateformat`
- `lista_appartenenza/collegamento`: colonna con slash — richiede quoting DuckDB nel clean.sql

## Licenza e trattamento dati personali

- **Fonte**: DAIT — Ministero dell'Interno, open data amministratori locali
- **URL**: https://dait.interno.gov.it/elezioni/open-data/amministratori-locali-e-regionali-in-carica
- **Sezione open data**: la pagina è pubblicata nell'archivio [open-data del DAIT](/elezioni/open-data) con etichetta esplicita "Open-data"
- **Licenza**: non espressa direttamente sulla pagina DAIT. Tuttavia:
  - Le [Note legali](https://www.interno.gov.it/it/note-legali) del Ministero dell'Interno (ente capofila) rilasciano i contenuti testuali in **CC BY 4.0**
  - DAIT è un dipartimento del Ministero — per analogia, la licenza applicabile ai dati è **CC BY 4.0**
  - L'**art. 52 del CAD (D.Lgs 82/2005)** stabilisce che i dati pubblicati dalla PA senza licenza espressa si intendono rilasciati come dati di tipo aperto
- **Base giuridica trattamento dati personali**: i dati anagrafici (nome, cognome, data nascita, sesso, titolo di studio, professione) sono pubblicati dalla PA in quanto relativi a cariche pubbliche. Base giuridica: art. 2-ter D.Lgs 196/2003 (GDPR nazionale) e art. 6(1)(c) GDPR (obbligo di legge). Il Lab non effettua operazioni di profilazione o arricchimento. Per qualsiasi riutilizzo downstream, verificare compatibilità con il GDPR e la licenza della fonte.
- **Conservazione**: lo snapshot 2026 è singolo anno. Una serie storica richiederebbe valutazione della liceità del trattamento su base continuativa.

## Cautele

- **mode: all obbligatorio**: con `mode: latest` il toolkit seleziona solo il file primary — per multi-source serve `mode: all`
- **Niente clean.read.columns espliciti**: disattiverebbero `union_by_name` e romperebbero l'unione con schemi diversi
- **Auto-inferenza tipi**: con union_by_name, DuckDB tipizza `popolazione` come BIGINT e le date come DATE — il clean.sql non deve rifare cast con NULLIF su stringhe
- **Mart filtrate su comune**: i mart sono `WHERE livello_ente='comune'` per preservare le metriche storiche; province/regioni analizzabili ad hoc sul clean
- **Encoding**: attuali UTF-8; la serie storica 1986–2022 usa latin-1 in parte (gestire nel preprocess del dataset storico)

## Gap upstream (verificati 2026-10-09)

I buchi sotto sono nei file raw del DAIT, non nel nostro processing. Verificati confrontando i CSV grezzi con la copertura attesa.

### ammreg.csv — 18 regioni su 20

- **Marche (11)**: assente — **anomalia vera**, regione ordinaria che dovrebbe essere presente. Merita segnalazione alla fonte.
- **Trentino-Alto Adige (04)**: assente — atteso: PA autonome, le province BZ/TN fanno da capo, niente governo regionale separato.
- **Emilia-Romagna (08)**: presente ma con **n=1** (solo il Presidente, zero consiglieri regionali) — semi-anomalia, verificare se il DAIT non pubblica i consiglieri ER a livello regionale.

### ammprov.csv — 19 regioni su 20

- **Valle d'Aosta (02)**: assente — atteso: regione a statuto speciale senza province.

### Copertura comuni vs ISTAT

- DAIT (snapshot 24/08/2026): **7.880** comuni unici
- ISTAT (1/1/2025): ~**7.896** → gap ~16 unità
- Verifica fusioni note: Lirio, Castegnero, Nanto **assenti** dal DAIT (fusi 2024 in Montalto Pavese / Nanto) — lo snapshot non è ancora allineato alle ultime aggregazioni comunali.

### Territorio Sardegna

- `ammprov.csv` include province storiche pre-riforma (CI, OG, OT, VS, SU) — classificazione territoriale non aggiornata alle riforme 2016/2021.
- Sud Sardegna (SU): presente a livello provincia ma **0 comuni** con sigla SU a livello comune — incoerenza interna al file DAIT.

## Aggiornamento 2026-10-09 (multi-livello)

- Esteso il dataset da solo-ammcom a 3 livelli (comune/provincia/regione)
- `inject_column: livello_ente` + `read.mode: all` + union_by_name (nessun preprocess)
- Breaking change: `denominazione_comune` → `denominazione_ente`; aggiunte `livello_ente` e `data_elezione_max_carica`
- Run: 127.805 righe, readiness 8/8; 4 mart (le 3 storiche filtrate su comune + mart_profilo_livello su tutti i livelli)
- Numeri chiave: 7.783 sindaci su 7.880 comuni; sindaci F 15,5% (età media 55,8); regione 03 (Lombardia) 23.558 amministratori totali
- Pattern da mart_profilo_livello: più si sale di livello, meno donne (Sindaci com F 15,5% → Presidenti prov F 9,0% → Presidenti reg F 11,8%) e più età (55,8 → 54,9 → 58,3)

## Allineamento standard

- Clean: 127797 righe, 28 colonne (aggiunta `regione` canonica dal codice DAIT; rimossi 8 duplicati esatti in 4 gruppi, `occorrenza`=1); chiave `[anno, livello_ente, codice_dait_completo, cognome, nome, data_nascita, descrizione_carica, incarico, data_elezione, data_entrata_in_carica, lista_appartenenza, occorrenza]` unica; `not_null`: `[anno, livello_ente, descrizione_carica, occorrenza]`; `min_rows`: 125000.
- `mart_profilo_carica`: 14 righe, 7 colonne; chiave `[anno, descrizione_carica]`; `not_null`: `[anno, descrizione_carica]`; null: `eta_media` 6.
- `mart_profilo_demografico`: 16 righe, 9 colonne; chiave `[anno, descrizione_carica, sesso]`; `not_null`: `[anno, descrizione_carica, sesso]`; null: nessuno.
- `mart_territorio`: 137 righe, 8 colonne; chiave `[anno, codice_regione, descrizione_carica]`; `not_null`: `[anno, codice_regione, regione, descrizione_carica]`; null: `eta_media` 29; `regione` è l'etichetta canonica (codice DAIT 01-20). **Caveat territoriale**: nei mart regionali (`mart_territorio`, `mart_serie_regione`) Trento e Bolzano sono unite in `TRENTINO-ALTO ADIGE` (codice regione DAIT `04`); il dettaglio provinciale resta in `mart_serie_comune` (`sigla_provincia`: `BZ`/`TN`) e nel clean.
- `mart_profilo_livello`: 27 righe, 8 colonne; chiave `[anno, livello_ente, descrizione_carica]`; `not_null`: `[anno, livello_ente, descrizione_carica]`; null: `eta_media` 8.
- `mart_serie_regione`: 20 righe, 7 colonne; chiave `[anno, codice_regione_dait]`; `not_null`: `[anno, codice_regione_dait, regione, n_amministratori]`; null: nessuno; regioni canoniche da clean.
- `mart_composizione_fascia_eta`: 8 righe (4 fasce × 2 sessi), 4 colonne; chiave `[anno, fascia_eta, sesso]`; `not_null`: tutte; null: nessuno; fasce `under_30`, `30_49`, `50_64`, `over_65`.
- Null nel clean: `luogo_nascita` 166, `codice_provincia` 866, `incarico` 119490, `data_elezione_max_carica` 126811, `professione` 39919, `popolazione_censita` 1852, `data_nascita` 147, `lista_appartenenza` 30192, `titolo_studio` 28339, `codice_istat` 1971, `codice_belfiore` 1971, `sesso` 147, `codice_elettorale` 1971, `codice_dait_completo` 1852, `sigla_provincia` 866, `codice_comune` 1852.
- Componenti nullable della chiave: clean: `codice_dait_completo` 1852, `data_nascita` 147, `incarico` 119490, `lista_appartenenza` 30192. L'unicità resta verificata (i NULL sono raggruppati), ma `not_null` copre solo le colonne sempre valorizzate.
- `mart_serie_comune`: 7.880 righe, 12 colonne; chiave `[anno, codice_dait_completo]`; `not_null`: `[anno, codice_dait_completo, comune]`; null: `eta_media` 82, `codice_istat` 10.

## Mart comunale (2026-12-21)

`mart_serie_comune`: un comune = `codice_dait_completo` (9 cifre, chiave univoca dello snapshot), con `codice_istat` come attributo joinabile (NULL in 10 casi su 7.880). Metriche: `n_amministratori`, `n_cariche`, `n_liste`, `quota_femmine_pct`, `eta_media`, `popolazione_censita`.

- La chiave è DAIT perché `codice_dait_completo` è sempre valorizzato a livello comune; `codice_istat` deriva dal join sul codice elettorale nel support SUT (`SUBSTR(codice_elettorale, 2)`). `regione` canonica (codice DAIT 01-20) e ora nel clean.
- `eta_media` è calcolata al 31/12 dell'anno di snapshot (`MAKE_DATE(anno, 12, 31)`), come in `dait_amministratori_storico`; è NULL per 82 comuni (data di nascita mancante nella fonte).
- Per le schede DE: `mart_profilo_carica` e `mart_profilo_demografico` hanno `anno` per composizione/ranking; `mart_serie_regione` per mappa/ranking regionale; `mart_composizione_fascia_eta` per la composizione per fascia d'età. Attenzione: la snapshot è dell'anno corrente 2026 e `build_cards` esclude di default l'anno in corso (`last_complete_year`): una scheda con `x: anno` su questi mart va coordinata con DE.
