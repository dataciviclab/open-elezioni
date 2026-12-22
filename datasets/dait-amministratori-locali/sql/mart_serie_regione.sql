-- Mart: amministratori comunali per regione e anno (serie, snapshot corrente)
--
-- Grano: anno × regione. Filtra livello_ente='comune'. Etichette regionali
-- canoniche derivate dal codice regione DAIT (2 cifre); n_comuni è il numero
-- di comuni distinti con almeno un amministratore.
SELECT
    anno,
    codice_regione AS codice_regione_dait,
    regione,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT codice_dait_completo) AS n_comuni,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media
FROM clean_input
WHERE livello_ente = 'comune'
  AND codice_regione IS NOT NULL
GROUP BY 1, 2, 3
ORDER BY 1, 2
