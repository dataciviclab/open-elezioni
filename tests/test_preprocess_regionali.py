"""Regressione: nel 2024 lo ZIP regionali contiene entrambi i livelli di voto.

La PK clean (`data_elezione, regione, circoscrizione, provincia, comune,
candidato, lista`) ha trovato 7.690 gruppi duplicati perché il preprocess
univa le entry comune-level e sezione-level della stessa tornata.

Markers: regression.
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

import pytest

PREPROCESS = (
    Path(__file__).resolve().parents[1]
    / "datasets"
    / "elezioni-regionali"
    / "preprocess.py"
)


def _load_module():
    spec = importlib.util.spec_from_file_location("regionali_preprocess", PREPROCESS)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@pytest.fixture(scope="module")
def mod():
    return _load_module()


@pytest.mark.regression
def test_select_vote_pool_prefers_comune_level_over_sezione(mod) -> None:
    """Se coesistono comune-level e sezione-level, non vengono concatenati."""
    entries = [
        ("Liste&Candidati.csv", [{"comune": "ALTINO", "voti_lista": "10"}]),
        ("listeLivSez.csv", [{"comune": "ALTINO", "sezione": "1", "voti_lista": "6"}]),
    ]
    pool = mod._select_vote_pool(entries)
    assert [name for name, _ in pool] == ["Liste&Candidati.csv"]


@pytest.mark.regression
def test_select_vote_pool_keeps_sezione_when_no_comune_level(mod) -> None:
    """Se la tornata ha solo dati per sezione, il fallback li usa."""
    entries = [
        ("listeLivSez.csv", [{"comune": "ALTINO", "sezione": "1", "voti_lista": "6"}]),
    ]
    pool = mod._select_vote_pool(entries)
    assert [name for name, _ in pool] == ["listeLivSez.csv"]


@pytest.mark.regression
def test_select_vote_pool_scrutini_remains_priority(mod) -> None:
    """Se c'e' scrutinio con voti resta la sorgente preferita."""
    entries = [
        ("Liste&Candidati.csv", [{"comune": "ALTINO", "voti_lista": "10"}]),
        ("Scrutini.csv", [{"comune": "ALTINO", "voti_lista": "10"}]),
    ]
    pool = mod._select_vote_pool(entries)
    assert [name for name, _ in pool] == ["Scrutini.csv"]
