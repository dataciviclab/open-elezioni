-- Mart: partecipazione alle elezioni europee — anno × circoscrizione
--
-- ATTENZIONE: in clean `elettori` e `votanti` sono valori di comune ripetuti
-- su ogni riga lista. Sommarli per riga gonfia il totale di 12-22×
-- (2024: 588,8 M invece di 49,5 M). Si prende il MAX per comune, poi si somma.
-- La chiave del comune include la regione: in ITALIA INSULARE esistono due
-- SAN TEODORO (Sicilia e Sardegna) e senza regione MAX ne perde uno.

WITH per_comune AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        circoscrizione,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3, 4
)

SELECT
    anno,
    circoscrizione,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(regione, '') || '|' || comune) AS comuni
FROM per_comune
GROUP BY anno, circoscrizione
ORDER BY anno, circoscrizione
