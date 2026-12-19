# sut_collegi_camera_comuni — note

## Fonte

- DAIT — SUT, `elenco-collegi-camera-comuni-csv.php` (`https://dait.interno.gov.it/territorio-e-autonomie-locali/indice-sut/open-data/`), mappatura comuni → collegi Camera (D.Lgs. 177/2020, Rosatellum), snapshot corrente 2026.

## Struttura

- Clean: 7906 righe, 7 colonne (`circoscrizione`, `collegio_plurinominale`, `collegio_uninominale`, `comune`, `sigla_provincia`, `comune_norm`, `sigla_norm`).
- Mart: `mart_collegi_comuni` (7906 righe, 7 colonne).

## Grano e chiave

- Clean: chiave `[comune, collegio_uninominale]` unica; `not_null`: `[comune, sigla_provincia, collegio_uninominale]`; `min_rows`: 7000.
  - `mart_collegi_comuni`: chiave `[comune, collegio_uninominale]`, `not_null`: `[comune, collegio_uninominale]`, `min_rows`: 7000.

## Qualità

- Null nel clean: `collegio_plurinominale` 74.
- Null in `mart_collegi_comuni`: `collegio_plurinominale` 74.

## Cautele

- Prima riga del CSV = titolo (`D.Lgs. 177/2020`), saltata in lettura (`skip: 1`); 7.906 righe comune × collegio uninominale.
- Mapping valido per elezioni politiche 2018/2022 (Rosatellum): per le elezioni pre-2018 il sistema di collegi è diverso, non usare questo mapping.
- Join consigliato su `UPPER(TRIM(comune)) = comune_norm` e `UPPER(TRIM(provincia)) = sigla_norm`; usare `LEFT JOIN`.
