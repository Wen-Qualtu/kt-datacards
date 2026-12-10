"""Ranged / melee comes from the icon in front of each weapon row on the card."""
from pathlib import Path

import fitz
import pytest

from pipeline.steps.content_analysis import _extract_operative_from_page

ROOT = Path(__file__).resolve().parents[1]
CARDS = ROOT / "layers" / "integration"


@pytest.mark.parametrize("card, expected", [
    # "Gun butt" has "gun" in its name but is melee.
    ("kasrkin/kasrkin-datacard-kasrkin-combat-medic.pdf",
     [("Hot-shot lasgun", "ranged"), ("Gun butt", "melee")]),
    # The same word on both sides: a throwing knife is ranged, the knives melee.
    ("hernkyn-yaegirs/hernkyn-yaegirs-datacard-yaegir-bladekyn.pdf",
     [("Throwing plasma knife", "ranged"), ("Dual plasma knives", "melee")]),
])
def test_weapon_type_is_read_from_the_row_icon(card, expected):
    page = fitz.open(CARDS / card)[0]
    operative = _extract_operative_from_page(page, 0, card)
    assert [(w["name"], w["type"]) for w in operative["weapons"]] == expected
