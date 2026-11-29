"""Regressione e contratto dei mart elettorali — SQL eseguito su fixture.

Perché esiste: due mart pubblicati contenevano misure sbagliate e nessun test
guardava i numeri. Il contratto verificava solo che il mart esistesse
(`tests/test_contract.py`), quindi un `SELECT * FROM clean GROUP BY tutto`
passava tutte le verifiche.

Qui i mart SQL vengono eseguiti su un `clean_input` sintetico in DuckDB: i
casi riprodotti sono quelli che hanno rotto i dati pubblicati.

Markers: regression (bug visto nei dati pubblicati), contract (colonne esposte).
"""

from __future__ import annotations

from pathlib import Path
from typing import Any

import duckdb
import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
POLITICHE = REPO_ROOT / "datasets" / "elezioni-politiche" / "sql"
COMUNALI = REPO_ROOT / "datasets" / "elezioni-comunali" / "sql"
REFERENDUM = REPO_ROOT / "datasets" / "elezioni-referendum" / "sql"
PROVINCIALI = REPO_ROOT / "datasets" / "provinciali" / "sql"
EUROPEE = REPO_ROOT / "datasets" / "elezioni-europee" / "sql"
REGIONALI = REPO_ROOT / "datasets" / "elezioni-regionali" / "sql"


def run_mart(sql_path: Path, columns: list[str], values: str) -> list[dict[str, Any]]:
    """Esegue un mart SQL su un `clean_input` sintetico e ritorna le righe."""
    con = duckdb.connect()
    try:
        con.execute(
            f"CREATE TABLE clean_input AS SELECT * FROM (VALUES {values}) "
            f"AS t({', '.join(columns)})"
        )
        rel = con.execute(sql_path.read_text())
        names = [desc[0] for desc in rel.description]
        return [dict(zip(names, row)) for row in rel.fetchall()]
    finally:
        con.close()


# ── mart_trend politiche: elettori sommati per riga lista ──────────────────


@pytest.mark.regression
def test_mart_trend_somma_elettori_una_volta_per_comune() -> None:
    """`elettori_totali` è ripetuto su ogni riga lista: serve il MAX per comune.

    Dati pubblicati prima del fix: 1948 Camera 328,4 M invece di 29,03 M
    (×11,3); 2022 Camera 685,6 M invece di 42,72 M (×16,0).
    """
    rows = run_mart(
        POLITICHE / "mart_trend.sql",
        columns=[
            "data_elezione",
            "camera_senato",
            "circoscrizione",
            "comune",
            "elettori_totali",
            "votanti_totali",
        ],
        values=(
            # COMUNE_A: elettori/votanti ripetuti su 3 righe lista
            "(DATE '1948-04-18','C','CIRCO_A','COMUNE_A',1000,800),"
            "(DATE '1948-04-18','C','CIRCO_A','COMUNE_A',1000,800),"
            "(DATE '1948-04-18','C','CIRCO_A','COMUNE_A',1000,800),"
            # COMUNE_B: una sola lista
            "(DATE '1948-04-18','C','CIRCO_A','COMUNE_B',500,400)"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    assert row["elettori_totali"] == 1500, (
        f"elettori {row['elettori_totali']}: sommati per riga lista invece che per comune (1500)"
    )
    assert row["votanti_totali"] == 1200
    assert row["affluenza_media_pct"] == pytest.approx(80.0)
    assert row["comuni"] == 2


# ── mart comunali: voti candidato moltiplicati per liste omonime ───────────


@pytest.mark.regression
def test_mart_comunali_voti_candidato_non_moltiplicati() -> None:
    """Lo stesso candidato su più liste omonime non deve moltiplicare i voti.

    Dati pubblicati prima del fix: Messina 2005, Ragno Luigi, 67.833 voti
    diventati 746.163 (×11) perché `voti_candidato` era sommato per ogni
    riga "LISTA CIVICA".
    """
    rows = run_mart(
        COMUNALI / "mart.sql",
        columns=[
            "data_elezione",
            "regione",
            "provincia",
            "comune",
            "turno",
            "candidato",
            "lista",
            "voti_candidato",
            "voti_lista",
            "seggi_lista",
            "elettori",
            "votanti",
        ],
        values=(
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,10,0,1000,800),"
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,20,0,1000,800),"
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,30,0,1000,800)"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    assert row["voti_candidato"] == 500, (
        f"voti_candidato {row['voti_candidato']}: moltiplicato per le liste omonime"
    )
    assert row["voti_lista"] == 60
    assert row["elettori"] == 1000
    # L'ambiguità deve essere visibile al consumatore: 3 righe lista omonime.
    assert row["liste_omonime"] == 3


# ── Partecipazione: elettori mai sommati per riga lista ───────────────────


@pytest.mark.regression
@pytest.mark.parametrize(
    ("sql_path", "dim"),
    [
        (EUROPEE / "mart_partecipazione.sql", "circoscrizione"),
        (REGIONALI / "mart_partecipazione.sql", "regione"),
    ],
    ids=["europee", "regionali"],
)
def test_mart_partecipazione_elettori_per_comune(sql_path: Path, dim: str) -> None:
    """Elettori e votanti sono per comune: si somma il MAX, non ogni riga lista.

    Prima del fix la pagina explorer delle regionali mostrava l'affluenza di un
    singolo comune al posto di quella della regione (Piemonte 2024: 71,3%
    invece di 55,3%). Per le europee il totale elettori risultava 588,8 M
    invece di 49,5 M (2024).
    """
    rows = run_mart(
        sql_path,
        columns=["data_elezione", dim, "comune", "elettori", "votanti"],
        values=(
            # comune A su 3 liste
            "(DATE '2024-06-09','NORD-OVEST','COMUNE_A',1000,800),"
            "(DATE '2024-06-09','NORD-OVEST','COMUNE_A',1000,800),"
            "(DATE '2024-06-09','NORD-OVEST','COMUNE_A',1000,800),"
            # comune B su 1 lista
            "(DATE '2024-06-09','NORD-OVEST','COMUNE_B',500,400)"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    assert row[dim] == "NORD-OVEST"
    assert row["elettori"] == 1500, (
        f"elettori {row['elettori']}: sommati per riga lista invece che per comune (1500)"
    )
    assert row["votanti"] == 1200
    assert row["affluenza_pct"] == pytest.approx(80.0)


# ── Chiavi territoriali: i mart devono restare collegabili all'ISTAT ───────
_KEYS = ["codice_istat", "codice_belfiore", "codice_elettorale", "match_sut"]


@pytest.mark.contract
@pytest.mark.parametrize(
    ("sql_path", "columns", "values"),
    [
        (
            REFERENDUM / "mart_voti_quesito_comune.sql",
            [
                "data_elezione",
                "regione",
                "provincia",
                "comune",
                "num_quesito",
                "elettori",
                "votanti",
                "voti_si",
                "voti_no",
                "schede_nulle",
                "schede_bianche",
                "schede_contestate",
                *_KEYS,
            ],
            "(DATE '2022-06-12','LAZIO','ROMA','ROMA',1,1000,600,300,250,30,20,0,"
            "'058091','H501','1',TRUE)",
        ),
        (
            PROVINCIALI / "mart.sql",
            [
                "data_elezione",
                "regione",
                "provincia",
                "collegio",
                "comune",
                "lista",
                "candidato",
                "voti_lista",
                "voti_candidato",
                "elettori",
                "votanti",
                "schede_bianche",
                *_KEYS,
            ],
            "(DATE '2004-06-12','LAZIO','ROMA','01','ROMA','LISTA','MARIO ROSSI',"
            "100,50,1000,600,20,'058091','H501','1',TRUE)",
        ),
        (
            POLITICHE / "mart_voti_elezioni_politiche.sql",
            [
                "data_elezione",
                "camera_senato",
                "circoscrizione",
                "provincia",
                "comune",
                "lista",
                "descr_lista",
                "voti_lista",
                "elettori_totali",
                "votanti_totali",
                "schede_biache",
                *_KEYS,
            ],
            "(DATE '2022-09-25','C','LAZIO 1','ROMA','ROMA','L1','LISTA UNO',100,"
            "1000,700,10,'058091','H501','1',TRUE)",
        ),
    ],
    ids=["referendum", "provinciali", "politiche"],
)
def test_mart_espone_chiavi_territoriali(sql_path: Path, columns: list[str], values: str) -> None:
    """I mart elettorali non devono perdere le chiavi ISTAT del clean.

    Il repo dichiara di collegare i dati ai codici ISTAT (`match_sut` ~94% nel
    clean): un mart senza quelle colonne è un vicolo cieco per mappe e join.
    """
    rows = run_mart(sql_path, columns, values)

    assert len(rows) == 1
    row = rows[0]
    assert row["codice_istat"] is not None
    assert row["match_sut"] is True
