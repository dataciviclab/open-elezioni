-- Mart: partecipazione alle elezioni europee per anno e regione (serie)
--
-- Grano: anno × regione. Dedup per comune (MAX elettori/votanti) prima di
-- sommare. Le etichette regionali sono canoniche gia' nel clean.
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
      AND regione IS NOT NULL
    GROUP BY 1, 2, 3
)
SELECT
    anno,
    regione,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY anno, regione
ORDER BY anno, regione
