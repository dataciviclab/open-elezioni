-- Mart: affluenza e esito referendum per elezione, regione e quesito
--
-- Grano: data_elezione × regione (canonica) × num_quesito. Dedup per unità
-- locale (comune, o provincia pre-2011) prima di sommare; quote SI/NO e
-- affluenza sono rapporti pesati, non medie di percentuali.
-- Le varianti storiche dei nomi regione (abbreviazioni incluse) sono ricondotte
-- alla nomenclatura canonica.
WITH per_unita AS (
    SELECT
        data_elezione,
        CASE
            WHEN UPPER(TRIM(regione)) = 'ABRUZZI' THEN 'ABRUZZO'
            WHEN UPPER(TRIM(regione)) LIKE 'EMILIA%' THEN 'EMILIA-ROMAGNA'
            WHEN UPPER(TRIM(regione)) LIKE 'FRIULI%' THEN 'FRIULI-VENEZIA GIULIA'
            WHEN UPPER(TRIM(regione)) LIKE 'TRENTINO%' THEN 'TRENTINO-ALTO ADIGE'
            WHEN UPPER(TRIM(regione)) LIKE 'VALLE D%AOS%' THEN 'VALLE D''AOSTA'
            ELSE UPPER(TRIM(regione))
        END AS regione,
        num_quesito,
        provincia,
        comune,
        MAX(elettori) AS elettori_unita,
        MAX(votanti) AS votanti_unita,
        SUM(voti_si) AS voti_si_unita,
        SUM(voti_no) AS voti_no_unita
    FROM clean_input
    WHERE num_quesito IS NOT NULL
      AND regione IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    data_elezione,
    regione,
    num_quesito,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    SUM(voti_si_unita) AS voti_si,
    SUM(voti_no_unita) AS voti_no,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    ROUND(
        100.0 * SUM(voti_si_unita)
        / NULLIF(SUM(voti_si_unita) + SUM(voti_no_unita), 0), 2
    ) AS pct_si,
    ROUND(
        100.0 * SUM(voti_no_unita)
        / NULLIF(SUM(voti_si_unita) + SUM(voti_no_unita), 0), 2
    ) AS pct_no
FROM per_unita
GROUP BY data_elezione, regione, num_quesito
ORDER BY data_elezione, regione, num_quesito
