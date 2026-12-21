-- Mart: affluenza alle elezioni politiche per anno, ramo e circoscrizione
--
-- Grano: anno × camera_senato × circoscrizione. Dedup per comune (MAX
-- elettori/votanti) prima di sommare: è l'aggregato che la pagina usa per
-- il confronto territoriale e che `mart_trend` teneva insieme al growth.
WITH per_comune AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        camera_senato,
        circoscrizione,
        comune,
        MAX(elettori_totali) AS elettori_comune,
        MAX(votanti_totali) AS votanti_comune
    FROM clean_input
    WHERE elettori_totali > 0
      AND votanti_totali > 0
      AND comune IS NOT NULL
      AND camera_senato IS NOT NULL
      AND circoscrizione IS NOT NULL
    GROUP BY 1, 2, 3, 4
)
SELECT
    anno,
    camera_senato,
    circoscrizione,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY anno, camera_senato, circoscrizione
ORDER BY anno, camera_senato, circoscrizione
