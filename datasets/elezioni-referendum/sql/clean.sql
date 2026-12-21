WITH base AS (
    -- Clean: elezioni referendum — risultati per comune/quesito (1974-2026)
    -- Usa macro standard del toolkit: normalize_italian_integer, normalize_string
    -- `num_quesito` conserva il codice raw in `quesito_codice` e normalizza i
    -- codici alfabetici storici (A/D/E del 1995) in 10/11/12.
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
        UPPER(normalize_string(comune)) AS comune,
        CAST(normalize_italian_integer(elettori_uomini) AS BIGINT) AS elettori_uomini,
        CAST(normalize_italian_integer(elettori) AS BIGINT) AS elettori,
        CAST(normalize_italian_integer(votanti_uomini) AS BIGINT) AS votanti_uomini,
        CAST(normalize_italian_integer(votanti) AS BIGINT) AS votanti,
        CAST(normalize_italian_integer(voti_si) AS BIGINT) AS voti_si,
        CAST(normalize_italian_integer(voti_no) AS BIGINT) AS voti_no,
        CAST(normalize_italian_integer(schede_nulle) AS BIGINT) AS schede_nulle,
        CAST(normalize_italian_integer(schede_bianche) AS BIGINT) AS schede_bianche,
        CAST(normalize_italian_integer(schede_contestate) AS BIGINT) AS schede_contestate,
        normalize_string(num_quesito) AS quesito_codice,
        normalize_string(descrizione_quesito) AS descrizione_quesito,
        CASE
            WHEN UPPER(TRIM(COALESCE(num_quesito::VARCHAR, ''))) = 'A' THEN 10
            WHEN UPPER(TRIM(COALESCE(num_quesito::VARCHAR, ''))) = 'D' THEN 11
            WHEN UPPER(TRIM(COALESCE(num_quesito::VARCHAR, ''))) = 'E' THEN 12
            ELSE CAST(normalize_italian_integer(num_quesito) AS BIGINT)
        END AS num_quesito
    FROM raw_input
),
sut AS (
    SELECT codice_istat, codice_belfiore, codice_elettorale, comune_norm
    FROM read_parquet('{support.sut_comuni.mart}')
),
final AS (
SELECT
    base.*,
    sut.codice_istat,
    sut.codice_belfiore,
    sut.codice_elettorale,
    sut.codice_istat IS NOT NULL AS match_sut
FROM base
LEFT JOIN sut ON UPPER(TRIM(base.comune)) = sut.comune_norm
),
dedup AS (
    SELECT DISTINCT * FROM final
)
SELECT *, ROW_NUMBER() OVER (PARTITION BY data_elezione, regione, provincia, comune, num_quesito) AS occorrenza FROM dedup;
