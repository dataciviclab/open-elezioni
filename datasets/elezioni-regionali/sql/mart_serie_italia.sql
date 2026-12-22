-- Mart: partecipazione alle elezioni regionali per anno (serie nazionale)
--
-- Grano: anno. Dedup per comune (MAX elettori/votanti) prima di sommare,
-- stessa regola di `mart_partecipazione`. `anno` aggrega le tornate regionali
-- dell'anno (regioni diverse votano in date diverse).
-- I comuni si contano sulla chiave regione|comune: omonimi in regioni diverse
-- sono comuni distinti (la somma dei mart regionali coincide con il nazionale).
WITH per_comune AS (
    SELECT
        anno,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3
)
SELECT
    anno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || comune) AS comuni,
    COUNT(DISTINCT regione) AS regioni
FROM per_comune
GROUP BY anno
ORDER BY anno
