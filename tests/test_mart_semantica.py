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
LOCALI = REPO_ROOT / "datasets" / "dait-amministratori-locali" / "sql"
STORICO = REPO_ROOT / "datasets" / "dait-amministratori-storico" / "sql"


def run_mart(sql_path: Path, columns: list[str], values: str) -> list[dict[str, Any]]:
    """Esegue un mart SQL su un `clean_input` sintetico e ritorna le righe."""
    con = duckdb.connect()
    try:
        con.execute(
            f"CREATE TABLE clean_input AS SELECT * FROM (VALUES {values}) "
            f"AS t({', '.join(columns)})"
        )
        rel = con.execute(sql_path.read_text(encoding="utf-8"))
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
            "codice_istat",
        ],
        values=(
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,10,0,1000,800,'083048'),"
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,20,0,1000,800,'083048'),"
            "(DATE '2005-11-27','SICILIA','MESSINA','MESSINA',1,'RAGNO LUIGI','LISTA CIVICA',500,30,0,1000,800,'083048')"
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
    # La chiave territoriale resta esposta come attributo del comune.
    assert row["codice_istat"] == "083048"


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
        columns=["data_elezione", "circoscrizione", "regione", "comune", "elettori", "votanti"],
        values=(
            # comune A su 3 liste
            "(DATE '2024-06-09','NORD-OVEST','PIEMONTE','COMUNE_A',1000,800),"
            "(DATE '2024-06-09','NORD-OVEST','PIEMONTE','COMUNE_A',1000,800),"
            "(DATE '2024-06-09','NORD-OVEST','PIEMONTE','COMUNE_A',1000,800),"
            # comune B su 1 lista
            "(DATE '2024-06-09','NORD-OVEST','PIEMONTE','COMUNE_B',500,400)"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    expected = "NORD-OVEST" if dim == "circoscrizione" else "PIEMONTE"
    assert row[dim] == expected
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


# ── Nuovi mart comunali (standard mart v2) ──────────────────────────────────


@pytest.mark.contract
@pytest.mark.parametrize(
    ("sql_path", "has_circoscrizione"),
    [
        (REGIONALI / "mart_serie_comune.sql", False),
        (EUROPEE / "mart_serie_comune.sql", True),
    ],
    ids=["regionali", "europee"],
)
def test_mart_serie_comune_partecipazione(sql_path: Path, has_circoscrizione: bool) -> None:
    """Serie comunale: MAX per comune, etichette stabili, NULL legittimi.

    `elettori`/`votanti` sono ripetuti su ogni riga lista: senza MAX il totale
    del comune viene moltiplicato. Le etichette arrivano in casing misto dalla
    fonte e vengono normalizzate in maiuscolo. `votanti` può essere NULL
    (Potenza 2024): `affluenza_pct` resta NULL, non zero.
    """
    columns = [
        "data_elezione",
        "anno",
        "regione",
        "provincia",
        "comune",
        "elettori",
        "votanti",
        "codice_istat",
    ]
    if has_circoscrizione:
        columns.append("circoscrizione")

    def row(comune: str, elettori: str, votanti: str, codice: str, circ: str = "") -> str:
        base = (
            f"(DATE '2024-04-21',2024,'PIEMONTE','TORINO','{comune}',"
            f"{elettori},{votanti},'{codice}'"
        )
        return base + (f",'{circ}')" if has_circoscrizione else ")")

    rows = run_mart(
        sql_path,
        columns=columns,
        values=(
            ",".join(
                [
                    row("TORINO", "1000", "800", "001272", "NORD-OVEST"),
                    row("TORINO", "1000", "800", "001272", "NORD-OVEST"),
                    row("CANDIOLO", "500", "400", "001050", "NORD-OVEST"),
                    row("POTENZA", "100", "NULL", "076063", "SUD"),
                ]
            )
        ),
    )

    by_comune = {row["comune"]: row for row in rows}
    assert set(by_comune) == {"TORINO", "CANDIOLO", "POTENZA"}
    assert by_comune["TORINO"]["elettori"] == 1000
    assert by_comune["TORINO"]["votanti"] == 800
    assert by_comune["TORINO"]["affluenza_pct"] == pytest.approx(80.0)
    assert by_comune["TORINO"]["regione"] == "PIEMONTE"
    assert by_comune["TORINO"]["codice_istat"] == "001272"
    assert by_comune["CANDIOLO"]["elettori"] == 500
    assert by_comune["POTENZA"]["votanti"] is None
    assert by_comune["POTENZA"]["affluenza_pct"] is None
    if has_circoscrizione:
        assert by_comune["TORINO"]["circoscrizione"] == "NORD-OVEST"


@pytest.mark.contract
def test_mart_serie_comune_dait_locali() -> None:
    """Snapshot locali: solo comuni, età al 31/12 e codice ISTAT nullable."""
    rows = run_mart(
        LOCALI / "mart_serie_comune.sql",
        columns=[
            "anno",
            "livello_ente",
            "codice_dait_completo",
            "codice_istat",
            "denominazione_ente",
            "sigla_provincia",
            "codice_regione",
            "popolazione_censita",
            "descrizione_carica",
            "lista_appartenenza",
            "sesso",
            "data_nascita",
        ],
        values=(
            "(2026,'comune','01001001','001272','TORINO','TO','01',850000,'Consigliere','LISTA','F',DATE '1980-07-01'),"
            "(2026,'comune','01001001','001272','TORINO','TO','01',850000,'Consigliere','LISTA','M',DATE '1990-01-01'),"
            "(2026,'provincia','01000000',NULL,'TORINO','TO','01',NULL,'Consigliere','LISTA','M',DATE '1970-01-01')"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    assert row["comune"] == "TORINO"
    assert row["n_amministratori"] == 2
    assert row["n_cariche"] == 1
    assert row["n_liste"] == 1
    assert row["quota_femmine_pct"] == pytest.approx(50.0)
    # 1980-07-01 → 46 anni al 31/12/2026; 1990-01-01 → 36; media 41.0
    # (al 01/06/2026 sarebbe 40.5: la data di riferimento non è fissa).
    assert row["eta_media"] == pytest.approx(41.0)
    assert row["codice_istat"] == "001272"


@pytest.mark.contract
def test_mart_serie_comune_dait_storico() -> None:
    """Storico: codice ISTAT zero-padded ed esclusa la carica non comunale."""
    rows = run_mart(
        STORICO / "mart_serie_comune.sql",
        columns=[
            "anno_snapshot",
            "codice_dait_completo",
            "codice_istat",
            "descrizione_comune",
            "sigla_provincia",
            "descrizione_regione",
            "popolazione_censita",
            "descrizione_carica",
            "lista_appartenenza",
            "sesso",
            "data_nascita",
        ],
        values=(
            "(2025,'01001001','001272','TORINO','TO','PIEMONTE',850000,'Consigliere','LISTA','F',DATE '1980-07-01'),"
            "(2025,'01001001','001272','TORINO','TO','PIEMONTE',850000,'Consigliere','LISTA','M',DATE '1990-01-01'),"
            "(2025,'01001001','001272','TORINO','TO','PIEMONTE',850000,'Commissario Regionale','LISTA','M',DATE '1970-01-01')"
        ),
    )

    assert len(rows) == 1
    row = rows[0]
    assert row["codice_istat"] == "001272"
    assert row["comune"] == "TORINO"
    assert row["n_amministratori"] == 2
    assert row["eta_media"] == pytest.approx(40.0)


# ── Mart aggregati per schede DE ────────────────────────────────────────────


@pytest.mark.regression
def test_mart_serie_italia_comunali_dedup_per_comune() -> None:
    """Elettori/votanti comunali ripetuti per lista: MAX per comune, non SUM."""
    rows = run_mart(
        COMUNALI / "mart_serie_italia.sql",
        columns=["data_elezione", "anno", "turno", "regione", "provincia", "comune", "elettori", "votanti"],
        values=(
            "(DATE '2024-06-09',2024,1,'LOMBARDIA','MILANO','MILANO',1000,800),"
            "(DATE '2024-06-09',2024,1,'LOMBARDIA','MILANO','MILANO',1000,800),"
            "(DATE '2024-06-09',2024,1,'LOMBARDIA','MILANO','SESTO',500,400),"
            "(DATE '2024-06-09',2024,2,'LOMBARDIA','MILANO','MILANO',1000,700)"
        ),
    )
    by_turno = {row["turno"]: row for row in rows}
    assert set(by_turno) == {1, 2}
    assert by_turno[1]["elettori"] == 1500
    assert by_turno[1]["votanti"] == 1200
    assert by_turno[1]["affluenza_pct"] == pytest.approx(80.0)
    assert by_turno[1]["comuni"] == 2
    assert by_turno[2]["elettori"] == 1000


@pytest.mark.regression
def test_clean_referendum_mappa_quesiti_1995_e_regioni(tmp_path: Path) -> None:
    """Clean: A/D/E 1995 → 10/11/12, regione canonica, anno, occorrenza 1."""
    con = duckdb.connect()
    con.execute(
        "CREATE OR REPLACE MACRO normalize_string(val) AS NULLIF(TRIM(val::VARCHAR), '')"
    )
    con.execute(
        "CREATE OR REPLACE MACRO normalize_italian_integer(val) AS "
        "TRY_CAST(REPLACE(REPLACE(TRIM(val::VARCHAR), '.', ''), ',', '.') AS BIGINT)"
    )
    support = tmp_path / "support.parquet"
    con.execute(
        f"COPY (SELECT NULL::VARCHAR AS codice_istat, NULL::VARCHAR AS codice_belfiore, "
        f"NULL::VARCHAR AS codice_elettorale, NULL::VARCHAR AS comune_norm) "
        f"TO '{support}' (FORMAT PARQUET)"
    )
    con.execute(
        """
        CREATE TABLE raw_input AS SELECT * FROM (VALUES
        ('1995-06-11','Abruzzi','L''Aquila',NULL,'100','50','60','30','40','20',NULL,'1',NULL,'A','Quesito A'),
        ('1995-06-11','Abruzzi','L''Aquila',NULL,'100','50','60','30','40','20',NULL,'1',NULL,'D','Quesito D'),
        ('1995-06-11','Abruzzi','L''Aquila',NULL,'100','50','60','30','40','20',NULL,'1',NULL,'1','Quesito 1')
        ) AS t(data_elezione, regione, provincia, comune, elettori_uomini, elettori,
               votanti_uomini, votanti, voti_si, voti_no, schede_nulle,
               schede_bianche, schede_contestate, num_quesito, descrizione_quesito)
        """
    )
    sql = REFERENDUM.joinpath("clean.sql").read_text(encoding="utf-8").replace(
        "{support.sut_comuni.mart}", str(support)
    )
    rows = con.execute(sql).fetchdf()
    by_code = {row["quesito_codice"]: row for _, row in rows.iterrows()}
    assert set(by_code) == {"A", "D", "1"}
    assert by_code["A"]["num_quesito"] == 10
    assert by_code["A"]["descrizione_quesito"] == "Quesito A"
    assert by_code["D"]["num_quesito"] == 11
    assert by_code["1"]["num_quesito"] == 1
    assert set(rows["anno"]) == {1995}
    assert set(rows["regione"]) == {"ABRUZZO"}
    assert set(rows["occorrenza"]) == {1}


@pytest.mark.regression
def test_mart_ranking_candidato_dedup_liste_e_turno() -> None:
    """Il candidato su più liste non moltiplica i voti; solo turno 1."""
    rows = run_mart(
        COMUNALI / "mart_ranking_candidato.sql",
        columns=[
            "data_elezione", "anno", "regione", "provincia", "comune", "turno",
            "candidato", "lista", "voti_candidato", "voti_lista",
            "elettori", "votanti", "codice_istat",
        ],
        values=(
            "(DATE '2019-05-26',2019,'LOMBARDIA','MILANO','MILANO',1,'ROSSI MARIO','LISTA A',500,100,1000,800,'015146'),"
            "(DATE '2019-05-26',2019,'LOMBARDIA','MILANO','MILANO',1,'ROSSI MARIO','LISTA B',500,300,1000,800,'015146'),"
            "(DATE '2019-05-26',2019,'LOMBARDIA','MILANO','MILANO',2,'BIANCHI ANNA','LISTA A',400,100,1000,700,'015146')"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["anno"] == 2019
    assert row["candidato"] == "ROSSI MARIO"
    assert row["lista"] == "LISTA B"
    assert row["voti_candidato"] == 500
    assert row["codice_istat"] == "015146"


@pytest.mark.regression
def test_mart_serie_quesito_referendum_distingue_date() -> None:
    """Due referendum nello stesso anno restano due righe; esclusi i quesiti NULL."""
    rows = run_mart(
        REFERENDUM / "mart_serie_quesito.sql",
        columns=[
            "data_elezione", "anno", "num_quesito", "descrizione_quesito", "regione", "provincia", "comune",
            "elettori", "votanti", "voti_si", "voti_no",
        ],
        values=(
            "(DATE '2016-04-17',2016,1,'Trivelle','LAZIO','ROMA','ROMA',1000,600,300,250),"
            "(DATE '2016-04-17',2016,1,'Trivelle','LAZIO','VITERBO','VITERBO',500,300,150,120),"
            "(DATE '2016-12-04',2016,1,'Riforma','LAZIO','ROMA','ROMA',1000,700,400,250),"
            "(DATE '2016-12-04',2016,NULL,'Senza numero','LAZIO','ROMA','ROMA',1000,700,400,250)"
        ),
    )
    assert len(rows) == 2
    first, second = sorted(rows, key=lambda row: row["data_elezione"])
    assert first["elettori"] == 1500
    assert first["votanti"] == 900
    assert first["voti_si"] == 450
    assert first["voti_no"] == 370
    assert second["elettori"] == 1000
    assert second["voti_si"] == 400


@pytest.mark.regression
def test_mart_serie_lista_provinciali_dedup_per_unita() -> None:
    """voti_lista ripetuto sui candidati della lista: MAX per unità, poi SUM."""
    rows = run_mart(
        PROVINCIALI / "mart_serie_lista.sql",
        columns=["data_elezione", "anno", "turno", "lista", "regione", "provincia", "collegio", "comune", "voti_lista"],
        values=(
            "(DATE '2004-06-12',2004,1,'FORZA ITALIA','PIEMONTE','TORINO','TORINO-1','TORINO',100),"
            "(DATE '2004-06-12',2004,1,'FORZA ITALIA','PIEMONTE','TORINO','TORINO-1','TORINO',100),"
            "(DATE '2004-06-12',2004,1,'FORZA ITALIA','PIEMONTE','TORINO','TORINO-2','TORINO',200),"
            "(DATE '2004-06-12',2004,1,'LISTA B','PIEMONTE','TORINO','TORINO-1','TORINO',300)"
        ),
    )
    by_lista = {row["lista"]: row for row in rows}
    assert by_lista["FORZA ITALIA"]["tot_voti_lista"] == 300
    assert by_lista["LISTA B"]["tot_voti_lista"] == 300
    assert by_lista["FORZA ITALIA"]["pct_voti"] == pytest.approx(50.0)


@pytest.mark.contract
def test_mart_serie_regione_dait_locali_e_fasce_eta() -> None:
    """Dati locali: regione canonica dal codice DAIT e fasce di età al 31/12."""
    region_rows = run_mart(
        LOCALI / "mart_serie_regione.sql",
        columns=["anno", "livello_ente", "codice_dait_completo", "descrizione_carica", "sesso", "data_nascita", "codice_regione", "regione"],
        values=(
            "(2026,'comune','03001001','Sindaco','F',DATE '1980-07-01','03','LOMBARDIA'),"
            "(2026,'comune','03001002','Consigliere','M','1990-01-01'::DATE,'03','LOMBARDIA'),"
            "(2026,'provincia','03000000','Presidente','M',DATE '1970-01-01','03','LOMBARDIA')"
        ),
    )
    assert len(region_rows) == 1
    reg = region_rows[0]
    assert reg["codice_regione_dait"] == "03"
    assert reg["regione"] == "LOMBARDIA"
    assert reg["n_amministratori"] == 2
    assert reg["n_comuni"] == 2
    assert reg["quota_femmine_pct"] == pytest.approx(50.0)
    assert reg["eta_media"] == pytest.approx(41.0)

    fasce = run_mart(
        LOCALI / "mart_composizione_fascia_eta.sql",
        columns=["anno", "livello_ente", "sesso", "data_nascita"],
        values=(
            "(2026,'comune','F',DATE '2000-01-01'),"
            "(2026,'comune','M',DATE '1950-01-01')"
        ),
    )
    by_fascia = {(row["fascia_eta"], row["sesso"]): row["n_amministratori"] for row in fasce}
    assert by_fascia == {("under_30", "F"): 1, ("over_65", "M"): 1}


@pytest.mark.contract
def test_mart_serie_regione_dait_storico() -> None:
    """Storico: etichetta regione canonica ed esclusione Commissario Regionale."""
    rows = run_mart(
        STORICO / "mart_serie_regione.sql",
        columns=["anno_snapshot", "descrizione_carica", "descrizione_regione", "codice_dait_completo", "sesso", "data_nascita"],
        values=(
            "(2025,'Consigliere','EMILIA-ROMAGNA','08001001','F',DATE '1980-07-01'),"
            "(2025,'Consigliere','EMILIA-ROMAGNA','08001001','M',DATE '1990-01-01'),"
            "(2025,'Commissario Regionale','EMILIA-ROMAGNA','08001001','M',DATE '1970-01-01')"
        ),
    )
    assert len(rows) == 1
    assert rows[0]["regione"] == "EMILIA-ROMAGNA"
    assert rows[0]["n_amministratori"] == 2
    assert rows[0]["quota_femmine_pct"] == pytest.approx(50.0)
    assert rows[0]["eta_media"] == pytest.approx(40.0)


@pytest.mark.regression
def test_mart_serie_camera_senato_dedup_per_comune() -> None:
    """Politiche: elettori_totali ripetuti per lista: MAX per comune."""
    rows = run_mart(
        POLITICHE / "mart_serie_camera_senato.sql",
        columns=["data_elezione", "anno", "camera_senato", "circoscrizione", "comune", "elettori_totali", "votanti_totali"],
        values=(
            "(DATE '1948-04-18',1948,'C','CIRCO_A','COMUNE_A',1000,800),"
            "(DATE '1948-04-18',1948,'C','CIRCO_A','COMUNE_A',1000,800),"
            "(DATE '1948-04-18',1948,'C','CIRCO_A','COMUNE_B',500,400)"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["elettori"] == 1500
    assert row["votanti"] == 1200
    assert row["affluenza_pct"] == pytest.approx(80.0)


# ── Regressioni review PR #20: turno NULL e comuni omonimi ────────────────


@pytest.mark.regression
def test_mart_serie_italia_comunali_turno_null_e_omonimi() -> None:
    """Comunali: turno NULL non sparisce (→1) e omonimi in regioni diverse contano."""
    rows = run_mart(
        COMUNALI / "mart_serie_italia.sql",
        columns=["data_elezione", "anno", "turno", "regione", "provincia", "comune", "elettori", "votanti"],
        values=(
            # tornata storica: in clean turno è NULL
            "(DATE '1964-11-22',1964,NULL,'LOMBARDIA','MILANO','PEGLIO',100,80),"
            # data suppletiva 2024 senza turno (torna nel turno 1)
            "(DATE '2024-07-28',2024,NULL,'LOMBARDIA','LODI','CORTE PALASIO',400,200),"
            # omonimo PEGLIO in due regioni diverse
            "(DATE '2024-06-09',2024,1,'LOMBARDIA','MILANO','PEGLIO',200,150),"
            "(DATE '2024-06-09',2024,1,'MARCHE','PESARO E URBINO','PEGLIO',300,250)"
        ),
    )
    by_key = {(row["anno"], row["turno"]): row for row in rows}
    assert set(by_key) == {(1964, 1), (2024, 1)}
    assert by_key[(1964, 1)]["elettori"] == 100
    assert by_key[(1964, 1)]["comuni"] == 1
    assert by_key[(2024, 1)]["elettori"] == 900
    assert by_key[(2024, 1)]["comuni"] == 3


@pytest.mark.regression
def test_mart_serie_regione_comunali_turno_null() -> None:
    """Comunali: anche la serie regionale include le tornate con turno NULL."""
    rows = run_mart(
        COMUNALI / "mart_serie_regione.sql",
        columns=["data_elezione", "anno", "turno", "regione", "provincia", "comune", "elettori", "votanti"],
        values=(
            "(DATE '1964-11-22',1964,NULL,'LOMBARDIA','MILANO','PEGLIO',100,80),"
            "(DATE '2024-06-09',2024,1,'LOMBARDIA','MILANO','PEGLIO',200,150),"
            "(DATE '2024-07-28',2024,NULL,'LOMBARDIA','LODI','CORTE PALASIO',400,200)"
        ),
    )
    by_key = {(row["anno"], row["regione"], row["turno"]): row for row in rows}
    assert set(by_key) == {(1964, "LOMBARDIA", 1), (2024, "LOMBARDIA", 1)}
    assert by_key[(1964, "LOMBARDIA", 1)]["elettori"] == 100
    assert by_key[(2024, "LOMBARDIA", 1)]["elettori"] == 600
    assert by_key[(2024, "LOMBARDIA", 1)]["comuni"] == 2


@pytest.mark.regression
@pytest.mark.parametrize(
    "sql_path",
    [EUROPEE / "mart_serie_italia.sql", EUROPEE / "mart_partecipazione.sql"],
    ids=["serie_italia", "partecipazione"],
)
def test_mart_europee_omonimi_stessa_circoscrizione(sql_path: Path) -> None:
    """Europee: SAN TEODORO in Sicilia e Sardegna (ITA. INSULARE) non si fondono.

    Con GROUP BY (anno, circoscrizione, comune) il MAX perdeva uno dei due
    comuni (elettori/votanti sottostimati e comuni 743 invece di 744).
    """
    rows = run_mart(
        sql_path,
        columns=["data_elezione", "anno", "circoscrizione", "regione", "comune", "elettori", "votanti"],
        values=(
            "(DATE '2024-06-09',2024,'V : ITALIA INSULARE','SICILIA','SAN TEODORO',1000,600),"
            "(DATE '2024-06-09',2024,'V : ITALIA INSULARE','SICILIA','SAN TEODORO',1000,600),"
            "(DATE '2024-06-09',2024,'V : ITALIA INSULARE','SARDEGNA','SAN TEODORO',2000,1200)"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["elettori"] == 3000
    assert row["votanti"] == 1800
    assert row["affluenza_pct"] == pytest.approx(60.0)
    assert row["comuni"] == 2


@pytest.mark.regression
def test_mart_serie_italia_regionali_omonimi() -> None:
    """Regionali: due comuni omonimi in regioni diverse contano entrambi."""
    rows = run_mart(
        REGIONALI / "mart_serie_italia.sql",
        columns=["anno", "regione", "comune", "elettori", "votanti"],
        values=(
            "(2024,'LOMBARDIA','PEGLIO',1000,600),"
            "(2024,'LOMBARDIA','PEGLIO',1000,600),"
            "(2024,'MARCHE','PEGLIO',2000,1200)"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["elettori"] == 3000
    assert row["votanti"] == 1800
    assert row["comuni"] == 2
    assert row["regioni"] == 2


@pytest.mark.regression
def test_mart_serie_camera_senato_omonimi_circoscrizioni() -> None:
    """Politiche: lo stesso nome comune in due circoscrizioni conta due volte."""
    rows = run_mart(
        POLITICHE / "mart_serie_camera_senato.sql",
        columns=["data_elezione", "anno", "camera_senato", "circoscrizione", "comune", "elettori_totali", "votanti_totali"],
        values=(
            "(DATE '1948-04-18',1948,'C','CIRCO_A','PEGLIO',1000,800),"
            "(DATE '1948-04-18',1948,'C','CIRCO_B','PEGLIO',500,400)"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["elettori"] == 1500
    assert row["comuni"] == 2
    assert row["circoscrizioni"] == 2


@pytest.mark.regression
def test_mart_voti_per_lista_politiche_omonimi() -> None:
    """Politiche: `comuni` per lista conta gli omonimi in circoscrizioni diverse."""
    con = duckdb.connect()
    try:
        con.execute(
            """
            CREATE TABLE mart_voti_elezioni_politiche AS SELECT * FROM (VALUES
            (1948,'C','CIRCO_A','PEGLIO','LISTA A','LISTA A',100),
            (1948,'C','CIRCO_B','PEGLIO','LISTA A','LISTA A',50)
            ) AS t(anno, camera_senato, circoscrizione, comune, lista, descr_lista, tot_voti_lista)
            """
        )
        rel = con.execute((POLITICHE / "mart_voti_per_lista.sql").read_text(encoding="utf-8"))
        names = [desc[0] for desc in rel.description]
        rows = [dict(zip(names, row)) for row in rel.fetchall()]
    finally:
        con.close()
    assert len(rows) == 1
    row = rows[0]
    assert row["comuni"] == 2
    assert row["tot_voti_lista"] == 150
    assert row["pct_lista"] == pytest.approx(100.0)


@pytest.mark.regression
def test_mart_serie_italia_provinciali_omonimi_e_province() -> None:
    """Provinciali: comuni e province si contano con la regione nella chiave."""
    rows = run_mart(
        PROVINCIALI / "mart_serie_italia.sql",
        columns=["data_elezione", "anno", "turno", "regione", "provincia", "collegio", "comune", "elettori", "votanti"],
        values=(
            "(DATE '2004-06-12',2004,1,'PIEMONTE','TORINO','C1','PEGLIO',100,80),"
            "(DATE '2004-06-12',2004,1,'MARCHE','TORINO','C2','PEGLIO',200,150)"
        ),
    )
    assert len(rows) == 1
    row = rows[0]
    assert row["elettori"] == 300
    assert row["votanti"] == 230
    assert row["comuni"] == 2
    assert row["province"] == 2
