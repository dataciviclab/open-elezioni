-- Mart: affluenza alle elezioni provinciali per anno, regione e turno (serie)
--
-- Grano: anno × regione (canonica) × turno. Dedup per unità elettorale
-- (collegio × comune × turno) prima di sommare; elettori/votanti in clean sono
-- ripetuti su ogni lista/candidato.
WITH per_unita AS (
    SELECT
        data_elezione,
        anno,
        turno,
        regione,
        provincia,
        collegio,
        comune,
        MAX(elettori) AS elettori_unita,
        MAX(votanti) AS votanti_unita
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
      AND regione IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5, 6, 7
)
SELECT
    anno,
    regione,
    turno,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni,
    COUNT(DISTINCT provincia) AS province
FROM per_unita
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
