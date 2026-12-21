-- Mart: partecipazione alle elezioni europee per anno (serie nazionale)
--
-- Grano: anno. Dedup per comune (MAX elettori/votanti) prima di sommare,
-- stessa regola di `mart_partecipazione`. La chiave del comune include la
-- regione: in ITALIA INSULARE esistono due SAN TEODORO (Sicilia e Sardegna)
-- e senza regione MAX ne perde uno, oltre a sottostimarne elettori/votanti.
WITH per_comune AS (
    SELECT
        anno,
        circoscrizione,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3, 4
)
SELECT
    anno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || comune) AS comuni,
    COUNT(DISTINCT circoscrizione) AS circoscrizioni
FROM per_comune
GROUP BY anno
ORDER BY anno
