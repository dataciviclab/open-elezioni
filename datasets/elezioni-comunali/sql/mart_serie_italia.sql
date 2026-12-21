-- Mart: affluenza alle elezioni comunali per anno e turno (serie nazionale)
--
-- Grano: anno × turno. Dedup per singola elezione e comune (MAX elettori e
-- votanti: in clean sono ripetuti su ogni lista/candidato) prima di sommare.
-- Un anno può contenere più tornate e comuni diversi: `anno` aggrega tutte le
-- elezioni comunali dell'anno (stessa convenzione della scheda), non è un
-- elettorato nazionale omogeneo.
-- `turno` NULL (tornate storiche 1964-1992 e date suppletive) → turno 1:
-- unico turno disponibile nella fonte, così la serie non perde quegli anni.
-- I comuni si contano sulla chiave regione|comune: omonimi in regioni diverse
-- (es. PEGLIO in Lombardia e Marche) sono comuni distinti.
WITH per_comune AS (
    SELECT
        data_elezione,
        anno,
        COALESCE(turno, 1) AS turno,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    anno,
    turno,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || comune) AS comuni
FROM per_comune
GROUP BY 1, 2
ORDER BY 1, 2
