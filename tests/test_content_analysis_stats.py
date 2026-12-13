from pipeline.steps.content_analysis import _extract_stats_from_blocks


def _block(text, x0, y0, x1, y1):
    span = {"text": text, "bbox": (x0, y0, x1, y1)}
    return {"type": 0, "bbox": (x0, y0, x1, y1), "lines": [{"spans": [span]}]}


def test_apl_inside_stat_region_does_not_shift_wounds():
    # Murderwing Chaos Lord: APL value sits inside the top-right stat region and
    # equals the save, which used to turn the save into the wounds (3 instead of 15).
    blocks = [
        _block("MURDERWING CHAOS LORD", 6, 8, 110, 16),
        _block("3", 239, 13, 245, 22),
        _block("APL", 230, 4, 245, 10),
        _block("WOUNDS", 308, 4, 333, 10),
        _block("SAVE", 285, 4, 300, 10),
        _block("MOVE", 256, 4, 273, 10),
        _block('6"', 265, 13, 273, 22),
        _block("3+", 291, 13, 300, 22),
        _block("15", 316, 13, 326, 22),
    ]
    stats = _extract_stats_from_blocks(blocks, 338.16, 193.68)
    assert stats == {"apl": 3, "movement": "6″", "save": "3+", "wounds": 15}
