WITH base AS (
    -- Clean: elezioni referendum — risultati per comune/quesito (1974-2026)
    -- Usa macro standard del toolkit: normalize_italian_integer, normalize_string

    SELECT
        TRY_CAST(data_elezione AS DATE) AS data_elezione,
        normalize_string(regione) AS regione,
        normalize_string(provincia) AS provincia,
        normalize_string(comune) AS comune,
        CAST(normalize_italian_integer(elettori_uomini) AS BIGINT) AS elettori_uomini,
        CAST(normalize_italian_integer(elettori) AS BIGINT) AS elettori,
        CAST(normalize_italian_integer(votanti_uomini) AS BIGINT) AS votanti_uomini,
        CAST(normalize_italian_integer(votanti) AS BIGINT) AS votanti,
        CAST(normalize_italian_integer(voti_si) AS BIGINT) AS voti_si,
        CAST(normalize_italian_integer(voti_no) AS BIGINT) AS voti_no,
        CAST(normalize_italian_integer(schede_nulle) AS BIGINT) AS schede_nulle,
        CAST(normalize_italian_integer(schede_bianche) AS BIGINT) AS schede_bianche,
        CAST(normalize_italian_integer(schede_contestate) AS BIGINT) AS schede_contestate,
        CAST(normalize_italian_integer(num_quesito) AS BIGINT) AS num_quesito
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
)
SELECT *, ROW_NUMBER() OVER (PARTITION BY data_elezione, regione, provincia, comune, num_quesito) AS occorrenza FROM final;
