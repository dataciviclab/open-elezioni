# elezioni-referendum

Risultati dei referendum abrogativi e costituzionali in Italia per comune e quesito (1974-2026).

**Fonte**: Eligendo — Archivio storico elettorale del DAIT (Ministero dell'Interno)
**Licenza**: dati pubblici

## Domanda guida

Come ha votato l'Italia nei referendum? Quali territori hanno votato SI o NO e come è cambiata la partecipazione?

## Dataset

- **Copertura**: 1974–2026 (25 tornate)
- **Granularità**: comunale (1974-1985), provinciale (1987-2006), comunale (2009-2026)
- **Righe**: ~245.000
- **Colonne**: 14 (data_elezione, regione, provincia, comune, elettori, votanti, voti_si, voti_no, ...)

## Schema (14 colonne)

| Colonna | Tipo | Descrizione |
|---|---|---|
| `data_elezione` | DATE | Data del voto |
| `regione` | VARCHAR | Regione |
| `provincia` | VARCHAR | Provincia |
| `comune` | VARCHAR | Comune (NULL per 1987-2006: dati provinciali) |
| `elettori` / `elettori_uomini` | BIGINT | Elettori |
| `votanti` / `votanti_uomini` | BIGINT | Votanti |
| `voti_si` / `voti_no` | BIGINT | Voti |
| `schede_*` | BIGINT | Nulle, bianche, contestate |
| `num_quesito` | BIGINT | Numero quesito |

## Mart analitici

| Mart | Granularità | Cosa produce |
|---|---|---|
| `mart_voti_quesito_comune` | comune × quesito | Voti SI/NO, affluenza%, pct_si, pct_no, esito |
| `mart_serie_quesito` | data_elezione × quesito | Affluenza ed esito per elezione e quesito (83 righe) |
| `mart_serie_regione` | data_elezione × regione × quesito | Affluenza ed esito regionali, quote pesate (1.660 righe) |
| `mart_trend` | regione × anno | Trend affluenza referendaria (legacy, media semplice) |

## Dati salienti

| Tornata | Quesiti | Affluenza media | Quorum |
|---|---|---|---|
| 2011 | 4 | 57.5% | 4/4 raggiunto |
| 2016 | 1 (trivellazioni) | 49.1% | NON raggiunto |
| 2020 | 1 (taglio parlamentari) | 56.6% | NON raggiunto (valido per costo) |
| 2022 | 5 | 20.1% | NON raggiunto |

**Crollo affluenza**: da 57.5% (2011) a 20.1% (2022) — -37 punti in 11 anni. Il calo maggiore in Trentino-Alto Adige (-52pt), il minore in Sicilia (-29pt).

## Note

- **1987-2006**: solo granularità provinciale (comune = NULL)
- **1974-1985 e 2009-2026**: granularità comunale completa
- **2025-2026**: solo comuni italiani; il voto estero (file `EsteroNazione`) è escluso dal perimetro
- `mart_trend`: legacy, legge da tutti i clean parquet locali via glob (`{root}/data/clean/elezioni_referendum/*/...`) e usa la media semplice dei rapporti per regione. Per serie e analisi usare `mart_serie_quesito` / `mart_serie_regione` (quote pesate su elettori/votanti).
- 2016: due elezioni distinte (`2016-04-17` e `2016-12-04`); `data_elezione` è nel grano e va usato per distinguerle.

## Stato

`candidate` — run verificato su tutte le 24 annualità (25 tornate).
