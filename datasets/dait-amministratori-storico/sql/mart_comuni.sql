-- Mart: amministratori locali per comune e anno (serie storica 1986-2025)
--
-- Un comune = codice_dait_completo (9 cifre); `codice_istat_comune` è il codice
-- ISTAT fornito dal DAIT, zero-padded a 6 cifre e joinabile con comuni_master.
-- Esclusa l'unica carica non comunale ("Commissario Regionale", 50 righe).
SELECT
    anno_snapshot,
    codice_dait_completo,
    MAX(LPAD(istat_codice_comune, 6, '0')) AS codice_istat_comune,
    MAX(descrizione_comune) AS comune,
    MAX(sigla_provincia) AS sigla_provincia,
    MAX(descrizione_regione) AS regione,
    MAX(popolazione_censita) AS popolazione_censita,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT descrizione_carica) AS n_cariche,
    COUNT(DISTINCT lista_appartenenza) AS n_liste,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(anno_snapshot, 12, 31))), 1) AS eta_media
FROM clean_input
WHERE descrizione_carica IS NOT NULL
  AND descrizione_carica <> 'Commissario Regionale'
GROUP BY anno_snapshot, codice_dait_completo
ORDER BY anno_snapshot, codice_dait_completo
