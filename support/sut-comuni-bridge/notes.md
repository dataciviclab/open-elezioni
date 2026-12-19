# sut_comuni_bridge — note

## Fonte

- DAIT — SUT open data: `elenco-codici-comuni-csv.php` unito a `elenco-sezioni-csv.php`; snapshot corrente 2026, bridge per collegare i dataset elettorali ai comuni tramite codice ISTAT.

## Struttura

- Clean: 7894 righe, 11 colonne (`comune`, `sigla`, `regione`, `provincia`, `codice_istat`, `codice_belfiore`, `codice_elettorale`, `comune_norm`, `provincia_norm`, `regione_norm`, `ambiguous`).
- Mart: `mart_comuni` (7889 righe, 10 colonne).

## Grano e chiave

- Clean: chiave `[codice_istat]` unica; `not_null`: `[comune, sigla, regione, provincia, codice_istat, codice_belfiore]`; `min_rows`: 7000.
  - `mart_comuni`: chiave `[comune_norm]`, `not_null`: `[comune_norm]`, `min_rows`: 7000.

## Qualità

- Null nel clean: nessuno.
- Null in `mart_comuni`: `codice_elettorale` 5, `codice_istat` 5, `codice_belfiore` 5.

## Cautele

- Una riga per comune con chiavi normalizzate `comune_norm`, `provincia_norm`, `regione_norm`; 5 nomi di comune sono ambigui (`CASTRO`, `LIVO`, `PEGLIO`, `SAMONE`, `SAN TEODORO`) e hanno `ambiguous = true` con codici NULL: meglio nessun codice che un codice sbagliato.
- Usare `comune_norm` come chiave di join (non `(comune, provincia)`: le province storiche hanno nomi diversi dallo snapshot SUT, match dal ~91% al ~78%); tenere `LEFT JOIN` e la riga anche con codice NULL.
- Snapshot corrente non storicizzato: comuni soppressi/fusi prima del 2009 non sono coperti; 7.894 righe clean, 7.889 nel mart aggregato per `comune_norm`.
