import numpy as np
from PIL import Image

from pipeline.steps import extract_artwork
from pipeline.utils import paths


def test_config_icon_override_writes_token_icons(tmp_path, monkeypatch) -> None:
    monkeypatch.setattr(paths, "CONFIG", tmp_path / "config")
    monkeypatch.setattr(paths, "INTEGRATION", tmp_path / "integration")
    team = "icon-test-team"
    src = paths.team_config_dir(team) / "icon" / f"{team}-icon-token.png"
    src.parent.mkdir(parents=True)
    img = np.zeros((80, 80, 3), np.uint8)
    img[20:60, 20:60] = (241, 93, 33)
    Image.fromarray(img).save(src)

    assert extract_artwork._apply_icon_overrides([team], force=False) == [team]

    icons = paths.artwork_team_dir(team) / "icons"
    token = icons / f"{team}-icon-token.jpg"
    transparent = Image.open(icons / f"{team}-icon-token-transparent.png")
    assert token.exists()
    assert transparent.mode == "RGBA"
    assert transparent.getpixel((0, 0))[3] == 0

    # Unchanged override: the icon is not rewritten.
    mtime = token.stat().st_mtime_ns
    assert extract_artwork._apply_icon_overrides([team], force=False) == [team]
    assert token.stat().st_mtime_ns == mtime


def test_teams_without_override_are_left_alone(tmp_path, monkeypatch) -> None:
    monkeypatch.setattr(paths, "CONFIG", tmp_path / "config")
    monkeypatch.setattr(paths, "INTEGRATION", tmp_path / "integration")

    assert extract_artwork._apply_icon_overrides(["no-override-team"], force=False) == []
    assert not paths.artwork_team_dir("no-override-team").exists()
