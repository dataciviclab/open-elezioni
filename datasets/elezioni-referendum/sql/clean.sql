WITH base AS (
    -- Clean: elezioni referendum — risultati per comune/quesito (1974-2026)
    -- Usa macro standard del toolkit: normalize_italian_integer, normalize_string

    SELECT
        TRY_CAST(data_elezione AS DATE) AS data_elezione,
        normalize_string(regione) AS regione,
        normalize_string(provincia) AS provincia,
        normalize_string(comune) AS comune,
        normalize_italian_integer(elettori_uomini) AS elettori_uomini,
        normalize_italian_integer(elettori) AS elettori,
        normalize_italian_integer(votanti_uomini) AS votanti_uomini,
        normalize_italian_integer(votanti) AS votanti,
        normalize_italian_integer(voti_si) AS voti_si,
        normalize_italian_integer(voti_no) AS voti_no,
        normalize_italian_integer(schede_nulle) AS schede_nulle,
        normalize_italian_integer(schede_bianche) AS schede_bianche,
        normalize_italian_integer(schede_contestate) AS schede_contestate,
        normalize_italian_integer(num_quesito) AS num_quesito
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
