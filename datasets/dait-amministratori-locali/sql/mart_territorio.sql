-- mart_territorio — Composizione amministratori per territorio
--
-- 1 riga = 1 anno × regione × carica: conteggi, % femmine, età media (al
-- 31/12 dell'anno), n comuni. La regione è identificata dal codice DAIT
-- (2 cifre, non ISTAT) e dalla sua etichetta canonica; il filtro resta
-- livello_ente='comune'.
--
-- PK: (anno, codice_regione, descrizione_carica)

SELECT
    anno,
    codice_regione,
    regione,
    descrizione_carica,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT codice_dait_completo) AS n_comuni,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media
FROM clean_input
WHERE livello_ente = 'comune'
  AND codice_regione IS NOT NULL
  AND descrizione_carica IS NOT NULL
GROUP BY anno, codice_regione, regione, descrizione_carica
ORDER BY anno, codice_regione, n_amministratori DESC
