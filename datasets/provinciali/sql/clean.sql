-- Clean: elezioni provinciali 2004-2011, per collegio/comune.
-- Macro standard del toolkit: normalize_italian_integer, cast_bigint, normalize_string.
-- Join al bridge SUT su comune normalizzato (best effort: alcuni COMUNE
-- della fonte sono nomi di collegio, es. "ACQUI TERME I").
WITH base AS (
    SELECT
        TRY_CAST(data_elezione AS DATE) AS data_elezione,
        CAST(EXTRACT(YEAR FROM TRY_CAST(data_elezione AS DATE)) AS INTEGER) AS anno,
        CASE
            WHEN normalize_string(regione) IS NULL THEN NULL
            WHEN UPPER(normalize_string(regione)) = 'ABRUZZI' THEN 'ABRUZZO'
            WHEN UPPER(normalize_string(regione)) LIKE 'EMILIA%' THEN 'EMILIA-ROMAGNA'
            WHEN UPPER(normalize_string(regione)) LIKE 'FRIULI%' THEN 'FRIULI-VENEZIA GIULIA'
            WHEN UPPER(normalize_string(regione)) LIKE 'TRENTINO%' THEN 'TRENTINO-ALTO ADIGE'
            WHEN UPPER(normalize_string(regione)) LIKE 'VALLE D%AOS%' THEN 'VALLE D''AOSTA'
            ELSE UPPER(normalize_string(regione))
        END AS regione,
        UPPER(normalize_string(provincia)) AS provincia,
        UPPER(normalize_string(collegio)) AS collegio,
        UPPER(normalize_string(comune)) AS comune,
        CAST(normalize_italian_integer(turno) AS BIGINT) AS turno,
        normalize_string(candidato) AS candidato,
        normalize_string(lista) AS lista,
        CAST(normalize_italian_integer(voti_candidato) AS BIGINT) AS voti_candidato,
        CAST(normalize_italian_integer(voti_lista) AS BIGINT) AS voti_lista,
        CAST(normalize_italian_integer(elettori) AS BIGINT) AS elettori,
        CAST(normalize_italian_integer(elettori_maschi) AS BIGINT) AS elettori_maschi,
        CAST(normalize_italian_integer(votanti) AS BIGINT) AS votanti,
        CAST(normalize_italian_integer(votanti_maschi) AS BIGINT) AS votanti_maschi,
        CAST(normalize_italian_integer(schede_bianche) AS BIGINT) AS schede_bianche
    FROM raw_input
),
sut AS (
    SELECT codice_istat, codice_belfiore, codice_elettorale, comune_norm
    FROM read_parquet('{support.sut_comuni.mart}')
)
SELECT
    base.*,
    sut.codice_istat,
    sut.codice_belfiore,
    sut.codice_elettorale,
    sut.codice_istat IS NOT NULL AS match_sut
FROM base
LEFT JOIN sut ON UPPER(TRIM(base.comune)) = sut.comune_norm
