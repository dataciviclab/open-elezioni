# sut_codici_comuni — note

## Fonte

- DAIT — Sistema Unico Territoriale (SUT), `elenco-codici-comuni-csv.php` (`https://dait.interno.gov.it/territorio-e-autonomie-locali/indice-sut/open-data/`), snapshot corrente 2026.

## Struttura

- Clean: 7894 righe, 6 colonne (`nr`, `comune`, `sigla`, `codice_elettorale`, `codice_istat`, `codice_belfiore`).
- Mart: `mart_comuni` (7894 righe, 5 colonne).

## Grano e chiave

- Clean: chiave `[codice_istat]` unica; `not_null`: `[comune, sigla, codice_istat, codice_belfiore]`; `min_rows`: 7000.
  - `mart_comuni`: chiave `[codice_istat]`, `not_null`: `[codice_istat]`, `min_rows`: 7000.

## Qualità

- Null nel clean: nessuno.

## Cautele

- CSV `;` UTF-8, header in prima riga; `CODICE ISTAT` arriva in formato Excel `="028001"` e il clean rimuove `="` e `"`; `codice_belfiore` è il codice catastale a 4 caratteri.
- Snapshot corrente non storicizzato: i comuni soppressi/fusi prima del 2009 non sono coperti; usare come lookup, non come serie storica.
