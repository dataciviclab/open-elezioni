-- Mart: affluenza alle elezioni provinciali per anno, provincia e turno
--
-- Grano: anno × regione × provincia × turno. Dedup per collegio × comune
-- (in provincia le sezioni/collegi hanno elettorati distinti) prima di
-- sommare; `collegi` conta i collegi distinti della provincia nell'anno.
WITH per_unita AS (
    SELECT
        data_elezione,
        turno,
        CASE
            WHEN regione IS NULL THEN NULL
            WHEN UPPER(TRIM(regione)) = 'ABRUZZI' THEN 'ABRUZZO'
            WHEN UPPER(TRIM(regione)) LIKE 'EMILIA%' THEN 'EMILIA-ROMAGNA'
            WHEN UPPER(TRIM(regione)) LIKE 'FRIULI%' THEN 'FRIULI-VENEZIA GIULIA'
            WHEN UPPER(TRIM(regione)) LIKE 'TRENTINO%' THEN 'TRENTINO-ALTO ADIGE'
            WHEN UPPER(TRIM(regione)) LIKE 'VALLE D%AOS%' THEN 'VALLE D''AOSTA'
            ELSE UPPER(TRIM(regione))
        END AS regione,
        UPPER(TRIM(provincia)) AS provincia,
        UPPER(TRIM(collegio)) AS collegio,
        UPPER(TRIM(comune)) AS comune,
        MAX(elettori) AS elettori_unita,
        MAX(votanti) AS votanti_unita
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
      AND regione IS NOT NULL
      AND provincia IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5, 6
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    regione,
    provincia,
    turno,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni,
    COUNT(DISTINCT collegio) AS collegi
FROM per_unita
GROUP BY 1, 2, 3, 4
ORDER BY 1, 2, 3, 4
