-- Mart: amministratori locali per comune e anno (serie storica 1986-2025)
--
-- Grano: anno_snapshot × codice_dait_completo (un comune = 9 cifre).
-- `codice_istat` è il codice ISTAT fornito dal DAIT, zero-padded a 6 cifre e
-- joinabile con i comuni master (sempre valorizzato).
-- Esclusa l'unica carica non comunale ("Commissario Regionale", 50 righe).
-- `eta_media` è calcolata al 31/12 dell'anno di snapshot.
SELECT
    anno_snapshot,
    codice_dait_completo,
    MAX(LPAD(istat_codice_comune, 6, '0')) AS codice_istat,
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
