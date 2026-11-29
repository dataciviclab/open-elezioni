-- Mart: partecipazione alle elezioni regionali — anno × regione
--
-- ATTENZIONE: in clean `elettori` e `votanti` sono valori di comune ripetuti
-- su ogni riga lista×candidato. Sommarli per riga gonfia il totale; la pagina
-- explorer che li leggeva senza aggregare mostrava l'affluenza di un singolo
-- comune come se fosse quella della regione (Piemonte 2024: 71,3% invece di
-- 55,3%). Si prende il MAX per comune, poi si somma.

WITH per_comune AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        regione,
        comune,
        MAX(elettori) AS elettori_comune,
        MAX(votanti) AS votanti_comune
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3
)

SELECT
    anno,
    regione,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT comune) AS comuni
FROM per_comune
GROUP BY anno, regione
ORDER BY anno, regione
