-- Mart: affluenza alle elezioni comunali per anno e turno (serie nazionale)
--
-- Grano: anno × turno. Dedup per singola elezione e comune (MAX elettori e
-- votanti: in clean sono ripetuti su ogni lista/candidato) prima di sommare.
-- Un anno può contenere più tornate e comuni diversi: `anno` aggrega tutte le
-- elezioni comunali dell'anno (stessa convenzione della scheda), non è un
-- elettorato nazionale omogeneo.
WITH per_comune AS (
    SELECT
        data_elezione,
        turno,
        regione,
        provincia,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    turno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY 1, 2
ORDER BY 1, 2
