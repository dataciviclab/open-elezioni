-- Mart: partecipazione alle elezioni regionali per comune e anno (serie)
--
-- Grano: anno × regione × comune. In clean `elettori` e `votanti` sono valori
-- di comune ripetuti su ogni riga lista×candidato: si prende il MAX per comune
-- (stessa regola di `mart_partecipazione`).
-- `codice_istat` è valorizzato solo quando il bridge SUT risolve il nome: per
-- gli omonimi resta NULL di proposito (meglio nessun codice che uno sbagliato).
-- `regione`/`comune` sono normalizzati in maiuscolo per rendere stabili le
-- etichette tra anni (stessa convenzione degli altri mart del repo).
-- 2 gruppi storici (CORTENOVA 1995 e 2000) hanno due province nello stesso
-- anno: la chiave regione × comune li unisce e `provincia` prende il MAX.
WITH per_comune AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        UPPER(TRIM(regione)) AS regione,
        UPPER(TRIM(comune)) AS comune,
        MAX(codice_istat) AS codice_istat,
        MAX(UPPER(TRIM(provincia))) AS provincia,
        MAX(elettori) AS elettori,
        MAX(votanti) AS votanti
    FROM clean_input
    WHERE elettori > 0
      AND comune IS NOT NULL
    GROUP BY 1, 2, 3
)
SELECT
    anno,
    regione,
    provincia,
    comune,
    codice_istat,
    elettori,
    votanti,
    ROUND(100.0 * votanti / NULLIF(elettori, 0), 2) AS affluenza_pct
FROM per_comune
ORDER BY anno, regione, comune
