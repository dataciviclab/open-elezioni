-- Mart: amministratori locali per regione e anno (serie storica 1986-2025)
--
-- Grano: anno_snapshot × regione. Esclude la carica non comunale
-- "Commissario Regionale" (come `mart_serie_comune`). Quote ed età sono
-- calcolate al 31/12 dell'anno di snapshot.
SELECT
    anno_snapshot,
    CASE
        WHEN UPPER(TRIM(descrizione_regione)) = 'EMILIA ROMAGNA' THEN 'EMILIA-ROMAGNA'
        ELSE UPPER(TRIM(descrizione_regione))
    END AS regione,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT codice_dait_completo) AS n_comuni,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(anno_snapshot, 12, 31))), 1) AS eta_media
FROM clean_input
WHERE descrizione_carica IS NOT NULL
  AND descrizione_carica <> 'Commissario Regionale'
  AND descrizione_regione IS NOT NULL
GROUP BY anno_snapshot, CASE
        WHEN UPPER(TRIM(descrizione_regione)) = 'EMILIA ROMAGNA' THEN 'EMILIA-ROMAGNA'
        ELSE UPPER(TRIM(descrizione_regione))
    END
ORDER BY anno_snapshot, regione
