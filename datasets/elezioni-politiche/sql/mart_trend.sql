-- Mart: trend affluenza elezioni politiche 1948-2022
-- Ogni riga: anno × camera_senato × circoscrizione
--
-- ATTENZIONE (regressione): in clean `elettori_totali` e `votanti_totali`
-- sono ripetuti su ogni riga lista dello stesso comune. Sommarli
-- direttamente moltiplica gli elettori per il numero di liste del comune
-- (1948 Camera: 328 M invece di 29 M, 2022 Camera: 685 M invece di 43 M).
-- Qui si prende prima il MAX per comune, poi si somma.

WITH per_comune AS (
    SELECT
        EXTRACT(YEAR FROM data_elezione) AS anno,
        camera_senato,
        circoscrizione,
        comune,
        MAX(elettori_totali) AS elettori_comune,
        MAX(votanti_totali) AS votanti_comune
    FROM clean_input
    WHERE elettori_totali > 0 AND votanti_totali > 0
      AND comune IS NOT NULL
    GROUP BY EXTRACT(YEAR FROM data_elezione), camera_senato, circoscrizione, comune
),

affluenza AS (
    SELECT
        anno,
        camera_senato,
        circoscrizione,
        -- Affluenza = votanti / elettori aggregati. Non è la media dei
        -- rapporti per riga: quella pesa i comuni con più liste.
        ROUND(SUM(votanti_comune) * 100.0 / NULLIF(SUM(elettori_comune), 0), 2) AS affluenza_media_pct,
        SUM(votanti_comune) AS votanti_totali,
        SUM(elettori_comune) AS elettori_totali,
        COUNT(DISTINCT comune) AS comuni
    FROM per_comune
    GROUP BY anno, camera_senato, circoscrizione
),

-- Primo e ultimo anno per ogni circoscrizione
finestre AS (
    SELECT
        camera_senato,
        circoscrizione,
        MIN(anno) AS primo_anno,
        MAX(anno) AS ultimo_anno,
        MIN(affluenza_media_pct) FILTER (WHERE anno = (SELECT MIN(anno) FROM affluenza a2 WHERE a2.camera_senato = affluenza.camera_senato AND a2.circoscrizione = affluenza.circoscrizione)) AS prima_affluenza,
        MAX(affluenza_media_pct) FILTER (WHERE anno = (SELECT MAX(anno) FROM affluenza a2 WHERE a2.camera_senato = affluenza.camera_senato AND a2.circoscrizione = affluenza.circoscrizione)) AS ultima_affluenza
    FROM affluenza
    GROUP BY camera_senato, circoscrizione
)

SELECT
    a.anno,
    a.camera_senato,
    a.circoscrizione,
    ROUND(a.affluenza_media_pct, 2) AS affluenza_media_pct,
    a.votanti_totali,
    a.elettori_totali,
    a.comuni,
    -- Trend
    f.primo_anno,
    f.ultimo_anno,
    ROUND(f.prima_affluenza, 2) AS prima_affluenza_pct,
    ROUND(f.ultima_affluenza, 2) AS ultima_affluenza_pct,
    ROUND(f.ultima_affluenza - f.prima_affluenza, 2) AS var_assoluta_punti,
    -- CAGR
    CASE
        WHEN f.prima_affluenza > 0 AND (f.ultimo_anno - f.primo_anno) > 0
        THEN ROUND((POW(f.ultima_affluenza / NULLIF(f.prima_affluenza, 0), 1.0 / (f.ultimo_anno - f.primo_anno)) - 1) * 100, 2)
        ELSE NULL
    END AS cagr_annuale_pct
FROM affluenza a
LEFT JOIN finestre f ON a.camera_senato = f.camera_senato AND a.circoscrizione = f.circoscrizione
ORDER BY a.camera_senato, a.circoscrizione, a.anno
