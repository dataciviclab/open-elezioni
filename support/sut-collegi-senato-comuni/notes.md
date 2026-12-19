# sut_collegi_senato_comuni — note

## Fonte

- DAIT — SUT, `elenco-collegi-senato-comuni-csv.php` (`https://dait.interno.gov.it/territorio-e-autonomie-locali/indice-sut/open-data/`), mappatura comuni → collegi Senato (D.Lgs. 177/2020, Rosatellum), snapshot corrente 2026.

## Struttura

- Clean: 7898 righe, 7 colonne (`circoscrizione_regionale`, `collegio_plurinominale`, `collegio_uninominale`, `comune`, `sigla_provincia`, `comune_norm`, `sigla_norm`).
- Mart: `mart_collegi_comuni` (7898 righe, 7 colonne).

## Grano e chiave

- Clean: chiave `[comune, collegio_uninominale]` unica; `not_null`: `[comune, sigla_provincia, collegio_uninominale]`; `min_rows`: 7000.
  - `mart_collegi_comuni`: chiave `[comune, collegio_uninominale]`, `not_null`: `[comune, collegio_uninominale]`, `min_rows`: 7000.

## Qualità

- Null nel clean: `collegio_plurinominale` 356.
- Null in `mart_collegi_comuni`: `collegio_plurinominale` 356.

## Cautele

- Prima riga del CSV = titolo (`D.Lgs. 177/2020`), saltata in lettura (`skip: 1`); 7.898 righe comune × collegio uninominale; `circoscrizione_regionale` distingue il collegio Senato.
- Mapping valido per elezioni politiche 2018/2022 (Rosatellum): non usarlo per elezioni pre-2018.
- Join consigliato su `comune_norm` + `sigla_norm`; usare `LEFT JOIN`.
