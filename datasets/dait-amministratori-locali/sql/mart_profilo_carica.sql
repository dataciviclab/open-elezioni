-- mart_profilo_carica — Profilo degli amministratori per carica
--
-- 1 riga = 1 anno × carica (Sindaco, Assessore, Consigliere, ...): conteggi,
-- età media (al 31/12 dell'anno), % femmine, n comuni.
-- Filtro livello_ente='comune' — province/regioni sono nel clean layer
-- per analisi ad hoc, non in questa mart.
--
-- PK: (anno, descrizione_carica)

SELECT
    anno,
    descrizione_carica,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT codice_dait_completo) AS n_comuni,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'M' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_maschi_pct
FROM clean_input
WHERE livello_ente = 'comune'
  AND descrizione_carica IS NOT NULL
GROUP BY anno, descrizione_carica
ORDER BY anno, n_amministratori DESC
