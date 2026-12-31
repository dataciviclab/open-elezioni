-- Mart: voti comunali per candidato × lista × comune × turno
--
-- ATTENZIONE (regressione): lo stesso candidato può comparire su più liste
-- con lo stesso nome (es. "LISTA CIVICA"). In clean `voti_candidato` è
-- ripetuto su ognuna di quelle righe: con SUM il totale del candidato viene
-- moltiplicato per il numero di liste omonime (Messina 2005, Ragno Luigi:
-- 67.833 → 746.163, ×11). `voti_candidato` è costante per candidato×comune×
-- turno, quindi si usa MAX.
--
-- `voti_lista` resta una SUM: senza un id di lista nel clean, le liste
-- omonime non sono distinguibili e la riga rappresenta l'insieme delle liste
-- con quel nome nel comune.

SELECT
    data_elezione,
    regione,
    provincia,
    comune,
    turno,
    candidato,
    lista,
    MAX(COALESCE(voti_candidato, 0)) AS voti_candidato,
    SUM(COALESCE(voti_lista, 0)) AS voti_lista,
    MAX(COALESCE(seggi_lista, 0)) AS seggi_lista,
    MAX(COALESCE(elettori, 0)) AS elettori,
    MAX(COALESCE(votanti, 0)) AS votanti,
    -- Codice ISTAT del comune (NULL se il bridge SUT non risolve il nome)
    MAX(codice_istat) AS codice_istat,
    -- Quante righe lista con lo stesso nome sono state aggregate qui.
    -- 1 = nessuna ambiguità; >1 = liste omonime (la fonte non ha un id di
    -- lista, quindi non sono distinguibili: `voti_lista` è la loro somma).
    COUNT(*) AS liste_omonime
FROM clean_input
GROUP BY data_elezione, regione, provincia, comune, turno, candidato, lista
