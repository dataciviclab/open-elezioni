-- Mart: amministratori comunali per regione e anno (serie, snapshot corrente)
--
-- Grano: anno × regione. Filtra livello_ente='comune'. Etichette regionali
-- canoniche derivate dal codice regione DAIT (2 cifre); n_comuni è il numero
-- di comuni distinti con almeno un amministratore.
SELECT
    anno,
    codice_regione AS codice_regione_dait,
    CASE codice_regione
        WHEN '01' THEN 'PIEMONTE'
        WHEN '02' THEN 'VALLE D''AOSTA'
        WHEN '03' THEN 'LOMBARDIA'
        WHEN '04' THEN 'TRENTINO-ALTO ADIGE'
        WHEN '05' THEN 'VENETO'
        WHEN '06' THEN 'FRIULI-VENEZIA GIULIA'
        WHEN '07' THEN 'LIGURIA'
        WHEN '08' THEN 'EMILIA-ROMAGNA'
        WHEN '09' THEN 'TOSCANA'
        WHEN '10' THEN 'UMBRIA'
        WHEN '11' THEN 'MARCHE'
        WHEN '12' THEN 'LAZIO'
        WHEN '13' THEN 'ABRUZZO'
        WHEN '14' THEN 'MOLISE'
        WHEN '15' THEN 'CAMPANIA'
        WHEN '16' THEN 'PUGLIA'
        WHEN '17' THEN 'BASILICATA'
        WHEN '18' THEN 'CALABRIA'
        WHEN '19' THEN 'SICILIA'
        WHEN '20' THEN 'SARDEGNA'
    END AS regione,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT codice_dait_completo) AS n_comuni,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media
FROM clean_input
WHERE livello_ente = 'comune'
  AND codice_regione IS NOT NULL
GROUP BY 1, 2
ORDER BY 1, 2
