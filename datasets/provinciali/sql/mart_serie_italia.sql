-- Mart: affluenza alle elezioni provinciali per anno e turno (serie nazionale)
--
-- Grano: anno × turno. Dedup per unità elettorale (data_elezione, regione,
-- provincia, collegio, comune, turno): in clean elettori/votanti sono
-- ripetuti su ogni lista/candidato. Un anno può avere più tornate.
WITH per_unita AS (
    SELECT
        data_elezione,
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
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5, 6
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    turno,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni,
    COUNT(DISTINCT provincia) AS province
FROM per_unita
GROUP BY 1, 2
ORDER BY 1, 2
