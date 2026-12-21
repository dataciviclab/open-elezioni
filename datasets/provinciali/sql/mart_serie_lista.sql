-- Mart: voti per lista alle elezioni provinciali per anno e turno (serie)
--
-- Grano: anno × lista × turno. In clean `voti_lista` è ripetuto su tutti i
-- candidati della stessa lista nel collegio/comune: si prende il MAX per
-- lista × unità elettorale e poi si somma. `pct_voti` è la quota sul totale
-- delle liste dell'anno e turno.
WITH per_lista_unita AS (
    SELECT
        data_elezione,
        turno,
        lista,
        regione,
        provincia,
        collegio,
        comune,
        MAX(voti_lista) AS voti_lista_unita
    FROM clean_input
    WHERE lista IS NOT NULL
      AND lista <> ''
      AND voti_lista IS NOT NULL
      AND comune IS NOT NULL
      AND turno IS NOT NULL
    GROUP BY 1, 2, 3, 4, 5, 6, 7
),
per_lista AS (
    SELECT
        CAST(EXTRACT(YEAR FROM data_elezione) AS INTEGER) AS anno,
        turno,
        lista,
        SUM(voti_lista_unita) AS tot_voti_lista
    FROM per_lista_unita
    GROUP BY 1, 2, 3
),
totali AS (
    SELECT anno, turno, SUM(tot_voti_lista) AS totale_anno_turno
    FROM per_lista
    GROUP BY 1, 2
)
SELECT
    l.anno,
    l.turno,
    l.lista,
    l.tot_voti_lista,
    ROUND(100.0 * l.tot_voti_lista / NULLIF(t.totale_anno_turno, 0), 2) AS pct_voti
FROM per_lista l
JOIN totali t USING (anno, turno)
ORDER BY l.anno, l.turno, l.tot_voti_lista DESC, l.lista
