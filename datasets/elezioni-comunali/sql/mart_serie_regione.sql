-- Mart: affluenza alle elezioni comunali per anno, regione e turno (serie)
--
-- Grano: anno × regione × turno (etichette regionali canoniche). Dedup per
-- singola elezione e comune (MAX elettori/votanti) prima di sommare.
-- Un anno può aggregare tornate diverse; `turno` permette di filtrare il
-- primo turno.
WITH per_comune AS (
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
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
      AND regione IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    regione,
    turno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
