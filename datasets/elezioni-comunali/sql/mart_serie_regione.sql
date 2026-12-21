-- Mart: affluenza alle elezioni comunali per anno, regione e turno (serie)
--
-- Grano: anno × regione × turno. Dedup per
-- singola elezione e comune (MAX elettori/votanti) prima di sommare.
-- Un anno può aggregare tornate diverse; `turno` permette di filtrare il
-- primo turno.
WITH per_comune AS (
    SELECT
        data_elezione,
        anno,
        turno,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
      AND regione IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    anno,
    regione,
    turno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
