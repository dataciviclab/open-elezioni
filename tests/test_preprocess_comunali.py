"""Regressioni preprocess elezioni comunali (header e formati fonte).

Protegge due casi reali della fonte DAIT:
- 2015-11-15 usa header ``DESCRREGIONE/DESCRPROVINCIA/DESCRCOMUNE``;
- 2017-11-05 pubblica un file senza riga di intestazione (12 colonne).
"""

from __future__ import annotations

import importlib.util
import io
import zipfile
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
PREPROCESS = REPO_ROOT / "datasets" / "elezioni-comunali" / "preprocess.py"

pytestmark = pytest.mark.regression


def _load_module():
    spec = importlib.util.spec_from_file_location("preprocess_comunali", PREPROCESS)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _zip_bytes(name: str, text: str) -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr(name, text)
    return buffer.getvalue()


def test_process_2015_descr_header(monkeypatch) -> None:
    module = _load_module()
    content = (
        "DESCRREGIONE;DESCRPROVINCIA;DESCRCOMUNE;TURNO;ELETTORI;ELETTORI_MASCHI;"
        "VOTANTI;VOTANTI_MASCHI;SCHEDE_BIANCHE;COGNOME;NOME;VOTI_CANDIDATO;"
        "ELETTO;LISTA;VOTI_LISTA;SEGGI_LISTA\n"
        "CALABRIA;REGGIO CALABRIA;TAURIANOVA;1;15474;7467;9293;4534;28;"
        "BIASI;ROCCO;3621;C;LISTA CIVICA;1561;2\n"
    )
    payload = _zip_bytes("comunali-20151115.txt", content)
    monkeypatch.setattr(module, "download", lambda url: payload)

    records = module.process_2016_2020("url", "2015-11-15")

    assert len(records) == 1
    assert records[0]["regione"] == "CALABRIA"
    assert records[0]["provincia"] == "REGGIO CALABRIA"
    assert records[0]["comune"] == "TAURIANOVA"
    assert records[0]["candidato"] == "BIASI ROCCO"


def test_process_2017_headerless(monkeypatch) -> None:
    module = _load_module()
    content = (
        "CALABRIA;VIBO VALENTIA;NARDODIPACE;1747;861;7;NARDODIPACE RIPARTE;"
        "477;7;DEMASI;ANTONIO;23/11/1948 00:00:00\n"
    )
    payload = _zip_bytes("comunali-20171105.txt", content)
    monkeypatch.setattr(module, "download", lambda url: payload)

    records = module.process_2016_2020("url", "2017-11-05")

    assert len(records) == 1
    assert records[0]["regione"] == "CALABRIA"
    assert records[0]["comune"] == "NARDODIPACE"
    assert records[0]["lista"] == "NARDODIPACE RIPARTE"
    assert records[0]["voti_lista"] == "477"
    assert records[0]["candidato"] == "DEMASI ANTONIO"
