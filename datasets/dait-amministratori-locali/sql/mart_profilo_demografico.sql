-- mart_profilo_demografico — Profilo demografico per carica
--
-- 1 riga = 1 anno × carica × sesso: distribuzione per classe di età, età media
-- (al 31/12 dell'anno). Filtro livello_ente='comune'.
--
-- PK: (anno, descrizione_carica, sesso)

SELECT
    anno,
    descrizione_carica,
    sesso,
    COUNT(*) AS n_amministratori,
    ROUND(AVG(DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31))), 1) AS eta_media,
    SUM(CASE WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) < 30 THEN 1 ELSE 0 END) AS n_under_30,
    SUM(CASE WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) BETWEEN 30 AND 49 THEN 1 ELSE 0 END) AS n_30_49,
    SUM(CASE WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) BETWEEN 50 AND 64 THEN 1 ELSE 0 END) AS n_50_64,
    SUM(CASE WHEN DATE_DIFF('year', data_nascita, MAKE_DATE(CAST(anno AS INTEGER), 12, 31)) >= 65 THEN 1 ELSE 0 END) AS n_over_65
FROM clean_input
WHERE livello_ente = 'comune'
  AND descrizione_carica IS NOT NULL
  AND sesso IS NOT NULL
  AND data_nascita IS NOT NULL
GROUP BY anno, descrizione_carica, sesso
ORDER BY anno, descrizione_carica, sesso
