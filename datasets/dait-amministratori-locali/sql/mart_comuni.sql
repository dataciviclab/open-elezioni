-- Mart: amministratori comunali per comune (snapshot)
--
-- Un comune = codice_dait_completo (9 cifre, univoco); `codice_istat_comune`
-- è l'attributo joinabile con i dataset ISTAT (può essere NULL se il bridge SUT
-- non risolve il codice elettorale).
SELECT
    anno,
    codice_dait_completo,
    MAX(codice_istat) AS codice_istat_comune,
    MAX(denominazione_ente) AS comune,
    MAX(sigla_provincia) AS sigla_provincia,
    MAX(codice_regione) AS codice_regione_dait,
    MAX(popolazione_censita) AS popolazione_censita,
    COUNT(*) AS n_amministratori,
    COUNT(DISTINCT descrizione_carica) AS n_cariche,
    COUNT(DISTINCT lista_appartenenza) AS n_liste,
    ROUND(100.0 * SUM(CASE WHEN sesso = 'F' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS quota_femmine_pct,
    ROUND(AVG(DATE_DIFF('year', data_nascita, DATE '2026-06-01')), 1) AS eta_media
FROM clean_input
WHERE livello_ente = 'comune'
  AND codice_dait_completo IS NOT NULL
GROUP BY anno, codice_dait_completo
ORDER BY anno, codice_dait_completo
