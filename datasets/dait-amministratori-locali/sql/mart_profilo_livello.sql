-- mart_profilo_livello — Profilo per livello di ente e carica
--
-- 1 riga = 1 anno × livello_ente × descrizione_carica: conteggi, età media
-- (al 31/12 dell'anno), % femmine. Include tutti e 3 i livelli del clean.
--
-- PK: (anno, livello_ente, descrizione_carica)

SELECT
    anno,
    livello_ente,
    descrizione_carica,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT CASE
        WHEN livello_ente = 'comune' THEN codice_dait_completo
        WHEN livello_ente = 'provincia' THEN codice_provincia
        WHEN livello_ente = 'regione' THEN codice_regione
    END) AS n_enti,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'M' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_maschi_pct
FROM clean_input
WHERE livello_ente IS NOT NULL
  AND descrizione_carica IS NOT NULL
GROUP BY anno, livello_ente, descrizione_carica
ORDER BY anno, livello_ente, n_amministratori DESC
