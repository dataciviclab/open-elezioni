-- Mart: amministratori comunali per fascia di età e sesso (composizione)
--
-- Grano: anno × fascia_eta × sesso. Le fasce replicano quelle di
-- `mart_profilo_demografico` (<30, 30-49, 50-64, >=65); l'età è calcolata al
-- 31/12 dell'anno di snapshot. Filtra livello_ente='comune' e i nati senza
-- data di nascita.
WITH base AS (
    SELECT
        anno,
        sesso,
        CASE
            WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) < 30 THEN 'under_30'
            WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) BETWEEN 30 AND 49 THEN '30_49'
            WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) BETWEEN 50 AND 64 THEN '50_64'
            ELSE 'over_65'
        END AS fascia_eta
    FROM clean_input
    WHERE livello_ente = 'comune'
      AND data_nascita IS NOT NULL
      AND sesso IS NOT NULL
)
SELECT
    anno,
    fascia_eta,
    sesso,
    COUNT(*) AS n_amministratori
FROM base
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
