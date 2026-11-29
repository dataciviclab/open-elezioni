-- Mart: voti per lista alle elezioni regionali — anno × lista
-- Sostituisce la lettura del clean (1,01 M righe) per il grafico delle liste.
--
-- Il totale per anno è calcolato in una CTE separata: con
-- `SUM(...) OVER (PARTITION BY anno)` DuckDB 1.5.4 va in INTERNAL Error
-- ("Failed to bind column reference") su questo schema.

WITH per_lista AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        lista,
        SUM(voti_lista) AS tot_voti_lista
    FROM clean_input
    WHERE lista IS NOT NULL
      AND lista <> ''
      AND voti_lista IS NOT NULL
      AND voti_lista > 0
    GROUP BY 1, 2
),

totali AS (
    SELECT anno, SUM(tot_voti_lista) AS totale_anno
    FROM per_lista
    GROUP BY anno
)

SELECT
    l.anno,
    l.lista,
    l.tot_voti_lista,
    ROUND(100.0 * l.tot_voti_lista / NULLIF(t.totale_anno, 0), 2) AS pct_voti
FROM per_lista l
JOIN totali t USING (anno)
ORDER BY l.anno, l.tot_voti_lista DESC
