-- Mart: affluenza alle elezioni provinciali per anno e turno (serie nazionale)
--
-- Grano: anno × turno. Dedup per unità elettorale (data_elezione, regione,
-- provincia, collegio, comune, turno): in clean elettori/votanti sono
-- ripetuti su ogni lista/candidato. Un anno può avere più tornate.
-- Comuni e province si contano su chiavi composite con la regione: omonimi
-- in regioni diverse restano distinti e il totale coincide con la somma dei
-- mart regionali.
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
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5, 6, 7
)
SELECT
    anno,
    turno,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || comune) AS comuni,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || provincia) AS province
FROM per_unita
GROUP BY 1, 2
ORDER BY 1, 2
