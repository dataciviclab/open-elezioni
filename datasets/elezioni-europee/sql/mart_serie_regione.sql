-- Mart: partecipazione alle elezioni europee per anno e regione (serie)
--
-- Grano: anno × regione (etichette canoniche regionali). Dedup per comune
-- (MAX elettori/votanti) prima di sommare. La fonte europea usa nomi regione
-- diversi tra anni (`Abruzzi`, `Emilia Romagna`, `Friuli-Venezia Giulia`,
-- `Trentino-Alto Adige`, ...): qui sono ricondotti al nome canonico.
WITH per_comune AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        CASE
            WHEN UPPER(TRIM(regione)) = 'ABRUZZI' THEN 'ABRUZZO'
            WHEN UPPER(TRIM(regione)) LIKE 'EMILIA%' THEN 'EMILIA-ROMAGNA'
            WHEN UPPER(TRIM(regione)) LIKE 'FRIULI%' THEN 'FRIULI-VENEZIA GIULIA'
            WHEN UPPER(TRIM(regione)) LIKE 'TRENTINO%' THEN 'TRENTINO-ALTO ADIGE'
            WHEN UPPER(TRIM(regione)) LIKE 'VALLE D%AOS%' THEN 'VALLE D''AOSTA'
            ELSE UPPER(TRIM(regione))
        END AS regione,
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
