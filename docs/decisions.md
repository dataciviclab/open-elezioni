# Decision log

## D-001 — Repo dedicato alle elezioni (split da open-politica)

- decisione: spostare i dataset Eligendo e DAIT (amministratori) in
  `open-elezioni`, lasciando Camera/Senato in `open-politica`.
- motivo: fonti, protocolli e cadenze diverse; il repo parlamentare è già
  ~3/4 del volume; la famiglia elettorale crescerà (provinciali, assemblea,
  tornate recenti, SUT).
- impatto: nuovo prefisso GCS/registry `open-elezioni`; migrazione coordinata
  di registry, catalogo e data-explorer.
- alternative: riorganizzazione interna di `open-politica` (rinviata).

## D-002 — SUT come support dataset

- decisione: `sut-codici-comuni` è un support dataset (lookup), non un dataset
  principale.
- motivo: i codici ISTAT/Belfiore/elettorali servono ai join dei dataset
  elettorali; oggi i join avvengono per nome comune in maiuscolo.
- impatto: i dataset principali possono dichiarare il support e joinare per
  `codice_istat`.
- alternative: lookup locale duplicato nei singoli dataset (scartata).

## D-003 — Prefisso GCS/registry

- decisione: `repo-slug: open-elezioni` per GCS e registry.
- motivo: coerenza col nome del repo e leggibilità nel catalogo pubblico.
- impatto: i path passano da `gs://.../open-politica/<slug>/` a
  `gs://.../open-elezioni/<slug>/`; l'explorer legge il path dal registry.
- nota: i vecchi path restano orfani fino al cleanup.

## D-004 — Finanza locale fuori perimetro

- decisione: non includere la finanza locale DAIT.
- motivo: non è open data in bulk; è un'interfaccia HTML per singolo ente,
  senza export CSV/JSON. Richiederebbe un progetto di scraping separato.
- impatto: nessuno sui dataset elettorali.

## D-005 — Adattamento contract test del template

- decisione: `clean.validate.min_rows` è accettato come soglia `>= 1`
  (non forzato a 1) e `output.artifacts` è dichiarato esplicitamente.
- motivo: il support SUT ha 7.894 righe e vuole una soglia anti-vuoto reale
  (7.000), non 1; il test del template era più rigido del runtime.
- impatto: solo `tests/test_contract.py` locale; nessun cambio al toolkit.

## D-006 — Strategia di join col bridge SUT

- decisione: joinare i dataset elettorali su `UPPER(TRIM(comune))` con
  `LEFT JOIN` verso `mart_comuni`, che ha **una riga per `comune_norm`**.
  I 5 nomi omonimi (`ambiguous`) hanno `codice_istat` NULL: meglio nessun
  codice che un codice sbagliato.
- motivo: le province storiche hanno nomi diversi dallo snapshot SUT
  (`VERBANIA`/`VERB.-CUS.OSSOLA`/`VERBANO-CUSIO-OSSOLA`, `FORLI`/`RIMINI`/…),
  e il match comune+provincia scende da ~91% a ~78%. Inoltre un `OR` nella
  condizione di join su 3,8M righe (politiche) causava nested loop (>15 min).
- join amministratori: `SUBSTR(sut.codice_elettorale, 2) = codice_dait_completo`
  (la prima cifra del codice elettorale è un prefisso variabile, non sempre
  `1`); match 99,9%.
- impatto: `codice_istat` può essere NULL; tenere sempre la riga e usare il
  flag `match_sut`.



## D-007 — Adattamento contract test ai dataset migrati

- decisione: il contract test richiede una regola di validazione
  (`primary_key` **o** `not_null`); `mart.required_tables` è opzionale e
  `output.artifacts` ha default `standard`.
- motivo: i dataset Eligendo/DAIT hanno grani non sempre univoci
  (persona × carica, lista × comune × turno) e non dichiaravano
  `required_tables`; forzare chiavi artificiali avrebbe potuto far fallire
  la validazione.
- impatto: solo `tests/test_contract.py` locale.

## D-008 — Correttezza semantica dei mart (audit 2026-11-29)

- decisione: le misure aggregate nei mart devono usare `MAX` quando il valore
  è costante per il grano del gruppo, e i mart devono esporre le chiavi
  territoriali (`codice_istat`, `codice_belfiore`, `codice_elettorale`,
  `match_sut`).
- motivo: audit sui parquet pubblicati. Due mart contenevano misure sbagliate:
  `elezioni_politiche__mart_trend` sommava `elettori_totali` (ripetuto per
  lista) gonfiandolo di 11-16× (2022 Camera: 685,6 M invece di 42,72 M);
  `elezioni_comunali__mart_voti_lista_comune` sommava `voti_candidato`
  moltiplicandolo per le liste omonime (Messina 2005, Ragno Luigi: 746.163
  invece di 67.833, 443 righe con voti > votanti). Inoltre tutti i mart
  elettorali perdevano le chiavi ISTAT: il `match_sut` del clean (~94%) non
  era raggiungibile da un consumatore dei mart.
- impatto: `mart_trend` (politiche) e `mart_voti_lista_comune` (comunali)
  corretti; `codice_istat`/`belfiore`/`elettorale`/`match_sut` aggiunti a
  politiche, referendum e provinciali (colonne additive, righe invariate).
  Nuovo `tests/test_mart_semantica.py`: esegue i mart SQL su fixture DuckDB,
  con i casi che hanno rotto i dati.
- aperto: restano anomalie di fonte non corrette qui (es. GAIRO 1996,
  `voti_candidato` > `votanti` nel clean: 52 righe su 195.000, concentrate
  1964-1996; 62 righe con `voti_lista` > `votanti`). La fonte DAIT non ha un
  id di lista (solo `DESCRLISTA`), quindi le liste omonime non sono
  distinguibili: il mart comunali espone `liste_omonime` (`COUNT(*)` nel
  gruppo, 2.810 righe > 1, max 11) per rendere l'ambiguità visibile.

## D-009 — I mart elettorali aggregati davvero (europee, regionali)

- decisione: `mart_voti_lista_comune` di `elezioni_europee` e
  `elezioni_regionali` è sostituito da due aggregati reali, multi-anno:
  `mart_partecipazione` (anno × circoscrizione/regione, elettori e votanti
  con MAX per comune) e `mart_voti_per_lista` (anno × lista).
- motivo: il vecchio mart aveva le stesse righe del clean (1.189.877 e
  1.009.965, chiave univoca) e toglieva le chiavi ISTAT: non riduceva nulla.
  Inoltre era la sola sorgente che poteva correggere l'affluenza per regione:
  il loader explorer prendeva una riga arbitraria per regione e mostrava
  l'affluenza di un comune (Piemonte 2024: 71,3% invece di 55,3%).
- impatto: 2 tabelle per dataset al posto di 1, output multi-anno flat
  (`.../{dataset}/{table}.parquet`), 173 righe per la partecipazione
  regionale invece di 1.009.965. I vecchi path per-anno restano orfani su
  GCS fino al cleanup.
- nota: `SUM(...) OVER (PARTITION BY anno)` va in INTERNAL Error su DuckDB
  1.5.4 (quello usato dal binario `toolkit`); il totale per anno si calcola in
  una CTE separata.

## D-010 — `mart.required_tables` obbligatorio e completo (2026-12-31)

- decisione: ogni config dichiara `required_tables` con tutte le tabelle di
  `mart.tables`; `table_rules` copre lo stesso insieme e il contract test
  verifica l'uguaglianza dei tre insiemi. Supera la parte `required_tables`
  di D-007.
- motivo: `validate_mart` controlla la presenza delle tabelle solo se sono
  in `required_tables`: senza, un mart dichiarato ma non prodotto passa la
  validazione (verificato con test controllato). Il fallback
  `get("required_tables") or names` del test mascherava il gap.
- impatto: `datasets/elezioni-{comunali,europee,referendum,regionali,politiche}/dataset.yml`
  e `tests/test_contract.py`.
