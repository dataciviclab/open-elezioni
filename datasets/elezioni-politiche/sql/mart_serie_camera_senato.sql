-- Mart: affluenza alle elezioni politiche per anno e ramo (Camera/Senato)
--
-- Grano: anno × camera_senato. `elettori_totali` e `votanti_totali` sono
-- ripetuti su ogni riga lista dello stesso comune: si prende il MAX per
-- comune (già nel perimetro del comune/circoscrizione) e poi si somma.
-- I comuni si contano sulla chiave circoscrizione|comune: omonimi in
-- circoscrizioni diverse sono comuni distinti (coincide con la somma di
-- `mart_serie_circoscrizione`).
WITH per_comune AS (
    SELECT
        anno,
        camera_senato,
        circoscrizione,
        comune,
        MAX(elettori_totali) AS elettori_comune,
        MAX(votanti_totali) AS votanti_comune
    FROM clean_input
    WHERE elettori_totali > 0
      AND votanti_totali > 0
      AND comune IS NOT NULL
      AND camera_senato IS NOT NULL
    GROUP BY 1, 2, 3, 4
)
SELECT
    anno,
    camera_senato,
    SUM(elettori_comune) AS elettori,
    SUM(votanti_comune) AS votanti,
    ROUND(100.0 * SUM(votanti_comune) / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_pct,
    COUNT(DISTINCT COALESCE(circoscrizione, '') || '|' || comune) AS comuni,
    COUNT(DISTINCT circoscrizione) AS circoscrizioni
FROM per_comune
GROUP BY anno, camera_senato
ORDER BY anno, camera_senato
