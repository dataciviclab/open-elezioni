-- Mart: affluenza e esito referendum per elezione e quesito (serie)
--
-- Grano: data_elezione × num_quesito. `elettori`/`votanti` sono valori del
-- comune (o provincia pre-2011) ripetuti: si prende il MAX per unità locale
-- prima di sommare; i voti SI/NO sono sommati per unità e poi per elezione.
-- Esclusi i 3 quesiti del 1995 con codice alfabetico (`num_quesito` NULL nel
-- clean, non distinguibili): restano nel mart di dettaglio.
WITH per_unita AS (
    SELECT
        data_elezione,
        num_quesito,
        regione,
        provincia,
        comune,
        MAX(elettori) AS elettori_unita,
        MAX(votanti) AS votanti_unita,
        SUM(voti_si) AS voti_si_unita,
        SUM(voti_no) AS voti_no_unita
    FROM clean_input
    WHERE num_quesito IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
    data_elezione,
    num_quesito,
    SUM(elettori_unita) AS elettori,
    SUM(votanti_unita) AS votanti,
    SUM(voti_si_unita) AS voti_si,
    SUM(voti_no_unita) AS voti_no,
    ROUND(100.0 * SUM(votanti_unita) / NULLIF(SUM(elettori_unita), 0), 2) AS affluenza_pct,
    ROUND(
        100.0 * SUM(voti_si_unita)
        / NULLIF(SUM(voti_si_unita) + SUM(voti_no_unita), 0), 2
    ) AS pct_si,
    ROUND(
        100.0 * SUM(voti_no_unita)
        / NULLIF(SUM(voti_si_unita) + SUM(voti_no_unita), 0), 2
    ) AS pct_no
FROM per_unita
GROUP BY data_elezione, num_quesito
ORDER BY data_elezione, num_quesito
