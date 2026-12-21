-- Mart: candidati sindaco al primo turno per elezione e comune (ranking)
--
-- Grano: data_elezione × regione × provincia × comune × candidato (turno 1).
-- `voti_candidato` è costante per candidato × comune × turno anche quando
-- compare su più liste (omonime o coalizione): si prende il MAX. `lista` è
-- quella con più voti_lista per il candidato nel comune.
WITH per_candidato AS (
    SELECT
        data_elezione,
        CASE
            WHEN UPPER(TRIM(regione)) = 'ABRUZZI' THEN 'ABRUZZO'
            WHEN UPPER(TRIM(regione)) LIKE 'EMILIA%' THEN 'EMILIA-ROMAGNA'
            WHEN UPPER(TRIM(regione)) LIKE 'FRIULI%' THEN 'FRIULI-VENEZIA GIULIA'
            WHEN UPPER(TRIM(regione)) LIKE 'TRENTINO%' THEN 'TRENTINO-ALTO ADIGE'
            WHEN UPPER(TRIM(regione)) LIKE 'VALLE D%AOS%' THEN 'VALLE D''AOSTA'
            ELSE UPPER(TRIM(regione))
        END AS regione,
        UPPER(TRIM(provincia)) AS provincia,
        UPPER(TRIM(comune)) AS comune,
        UPPER(TRIM(candidato)) AS candidato,
        ARG_MAX(UPPER(TRIM(lista)), COALESCE(voti_lista, 0)) AS lista,
        MAX(COALESCE(voti_candidato, 0)) AS voti_candidato,
        MAX(COALESCE(elettori, 0)) AS elettori,
        MAX(COALESCE(votanti, 0)) AS votanti,
        MAX(codice_istat) AS codice_istat
    FROM clean_input
    WHERE turno = 1
      AND candidato IS NOT NULL
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    data_elezione,
    regione,
    provincia,
    comune,
    candidato,
    lista,
    voti_candidato,
    elettori,
    votanti,
    codice_istat
FROM per_candidato
WHERE voti_candidato > 0
ORDER BY anno, voti_candidato DESC
