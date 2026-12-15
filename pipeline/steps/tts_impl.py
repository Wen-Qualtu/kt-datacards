"""
Step 7: Generate TTS Objects (with embedded stats)

Generates Tabletop Simulator (TTS) JSON save files from classified cards.
Embeds operative stats (GMNotes + Lua scripts) directly during generation.

Prerequisites:
    Step 3: Team data extracted (for stat embedding)
    Step 6: TTS assets (mesh/texture) generated

Input:
    layers/kt-app/classified/{team}/structure.json - Card organization
    output/{team}/cards/{card_type}/*.jpg - Card images
    output/{team}/cardbox/*.obj/*.jpg - 3D assets from step 6
    output/{team}/tokens/ - Token files
    output/{team}/data/{team}-team-data.json - Operative stats (optional)
    config/team-config.yaml - Team metadata
    
Output:
    output/{team}/tts_objects/{Team Name}.json - TTS card box as bare Custom_Model_Bag
        (clean/primary format, referenced by output/team-urls.json)
"""

import copy
import hashlib
import itertools
import json
import logging
import os
import re
import shutil
import yaml
from pathlib import Path
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Optional
import sys

# Add templates to path
from .templates.tts_templates import (
    create_single_card, create_deck, create_bag, create_custom_dice,
    generate_guid
)
from ..utils import paths as _paths
from ..utils import naming
from ..utils import tts_saved_objects
from ..utils import shared_tools
from ..utils.lua_minify import read_lua
from ..utils.ktui_model_script import (
    compose_command_node_loader, compose_ktui_model_script, compose_model_features, compose_model_scripts_bundle,
    EXTENDER_STATIC_DIR, MOVE_TOOL_TAG, SPRINT_TOOL_TAG, compose_extender_static, card_feature_matches,
    tagged_block,
)

# Setup logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    datefmt='%H:%M:%S'
)
logger = logging.getLogger(__name__)

PROJECT_ROOT = _paths.ROOT  # repo root
from pipeline.utils.url_branch import url_branch  # noqa: E402
URL_BRANCH = url_branch()
# Base path (under the repo) that hosts the generated output. Output lives at the
# repo-root ``output/``, so URLs point there directly. Overridable via env.
URL_OUTPUT_BASE = os.environ.get(
    "KT_DATACARDS_URL_BASE",
    "https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{branch}/output",
)


# ===================================================================
# BARE/CLEAN BOX FORMAT HELPERS
# ===================================================================
# Pipeline emits one TTS box file per team:
#   {Team}.json - bare/clean Custom_Model_Bag object. Spawned via
#                 spawnObjectJSON; referenced by team-urls.json.

def _bare_from_wrapper(bag_obj: dict) -> dict:
    """Extract the Custom_Model_Bag from a wrapper dict, or return as-is if
    already bare."""
    if isinstance(bag_obj, dict) and bag_obj.get("ObjectStates"):
        return bag_obj["ObjectStates"][0]
    return bag_obj


# Volatile timestamp keys inside LuaScriptState JSON blobs. Stamping these on
# every run would otherwise cascade-bust every team's box hash (and thus its
# object-urls.json entry) even when nothing meaningful changed.
_VOLATILE_LUA_STATE_KEYS = ("lastUpdate", "lastCardUpdate", "lastTokenUpdate")


def _strip_volatile_lua_states(obj) -> None:
    """In-place: walk the object tree and blank volatile timestamp values in
    every parsed LuaScriptState dict. Leaves non-dict / unparseable
    LuaScriptState strings untouched.
    """
    if isinstance(obj, dict):
        lss = obj.get("LuaScriptState")
        if isinstance(lss, str) and lss:
            try:
                state = json.loads(lss)
            except (json.JSONDecodeError, TypeError):
                state = None
            if isinstance(state, dict):
                touched = False
                for k in _VOLATILE_LUA_STATE_KEYS:
                    if k in state:
                        state[k] = ""
                        touched = True
                if touched:
                    obj["LuaScriptState"] = json.dumps(state)
        for v in obj.values():
            _strip_volatile_lua_states(v)
    elif isinstance(obj, list):
        for v in obj:
            _strip_volatile_lua_states(v)


def _normalize_for_compare(data, top_level_volatile_keys=()) -> str | None:
    """Return a deterministic JSON repr with volatile fields blanked, or None
    if `data` can't be parsed. Accepts a dict/list, raw bytes, or a JSON
    string.
    """
    import copy

    if isinstance(data, (bytes, bytearray)):
        try:
            data = json.loads(data.decode("utf-8-sig"))
        except (json.JSONDecodeError, UnicodeDecodeError):
            return None
    elif isinstance(data, str):
        try:
            data = json.loads(data)
        except json.JSONDecodeError:
            return None
    snap = copy.deepcopy(data)
    _strip_volatile_lua_states(snap)
    if isinstance(snap, dict):
        for k in top_level_volatile_keys:
            if k in snap:
                snap[k] = ""
    return json.dumps(snap, sort_keys=True)


def _write_json_stable(path: Path, data, *, indent: int = 2,
                       ensure_ascii: bool = True,
                       top_level_volatile_keys: tuple = (),
                       prior_bytes: bytes | None = None,
                       prior_mtime: float | None = None) -> bool:
    """Write `data` as JSON to `path`. If the prior file's normalized content
    matches the new content, restore the prior bytes AND mtime so the file is
    byte-identical to the previous generation. Returns True when the prior
    file was restored, False otherwise.

    If `prior_bytes` / `prior_mtime` are provided, they're used as the baseline
    (useful when caller already wrote a placeholder over the real prior file).
    Otherwise the function reads the file at `path` before writing.

    Downstream cache busters (sha256 of file bytes, mtime-based ?v= params)
    therefore stay quiet when nothing meaningful changed.
    """
    if prior_bytes is None and path.exists():
        try:
            prior_bytes = path.read_bytes()
            prior_mtime = path.stat().st_mtime
        except OSError:
            prior_bytes = None

    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=indent, ensure_ascii=ensure_ascii)

    if prior_bytes is None:
        return False  # no prior — nothing to preserve

    prior_norm = _normalize_for_compare(prior_bytes, top_level_volatile_keys)
    new_norm = _normalize_for_compare(data, top_level_volatile_keys)
    if prior_norm is None or new_norm is None or prior_norm != new_norm:
        return False  # meaningful change — keep new bytes

    # Content unchanged — restore prior bytes and mtime.
    path.write_bytes(prior_bytes)
    if prior_mtime is not None:
        import os
        os.utime(path, (prior_mtime, prior_mtime))
    return True


def write_team_box_files(bag_obj: dict, team_output_dir: Path, team_display_name: str,
                         clean_prior_bytes: bytes | None = None,
                         clean_prior_mtime: float | None = None) -> Path:
    """Write the clean bare team box object (spawned via spawnObjectJSON).

    If `clean_prior_bytes`/`clean_prior_mtime` are provided, they're used as the
    baseline for byte-stable preservation of the clean file (since the caller
    may have already written a placeholder over the real prior file).

    Returns: clean_path
    """
    inner = _bare_from_wrapper(bag_obj)
    clean_path = team_output_dir / f"{team_display_name}.json"
    _write_json_stable(
        clean_path, inner, indent=2, ensure_ascii=True,
        prior_bytes=clean_prior_bytes, prior_mtime=clean_prior_mtime,
    )
    return clean_path


def generate_urls_json_v3(repo_branch: str = URL_BRANCH):
    """Generate flat list format for internal box building.

    Card and cardbox URLs use the SAME content-stable cache-bust (?v=) policy as
    generate_object_urls_json (reuse the previously-published ?v= when the file
    content is unchanged). This keeps the URLs embedded in the box byte-identical
    to those published in {team}-object-urls.json, so the per-object "Update"
    context menu doesn't see a phantom ?v= mismatch (and trigger a needless
    reload) right after a box update.
    """
    output_dir = PROJECT_ROOT / 'output'
    base_url = URL_OUTPUT_BASE.format(branch=repo_branch)

    all_entries = []

    # Scan all team directories
    for team_dir in sorted(output_dir.iterdir()):
        if not team_dir.is_dir():
            continue

        team = team_dir.name
        cards_dir = team_dir / 'cards'
        cardbox_dir = team_dir / 'cardbox'

        if not cards_dir.exists():
            continue

        # Previous published metadata drives content-stable cache-busting. This
        # is the exact same source generate_object_urls_json reads, so both
        # produce identical ?v= values for unchanged content.
        prev_data = _load_prev_team_urls(output_dir, team)
        prev_objs_by_key = {
            (o.get("type"), o.get("name")): o
            for o in (prev_data.get("objects") or [])
        }

        # Add cardbox assets (mesh and texture)
        if cardbox_dir.exists():
            for asset_file in sorted(cardbox_dir.glob('*')):
                if asset_file.suffix == '.obj':
                    obj_type = 'cardbox-mesh'
                elif asset_file.suffix == '.jpg':
                    obj_type = 'cardbox-texture'
                else:
                    continue
                asset_base = f"{base_url}/{team}/cardbox/{asset_file.name}"
                prev = prev_objs_by_key.get((obj_type, asset_file.stem))
                stable = _reuse_or_new_single(prev, asset_file, asset_base, {})
                all_entries.append({
                    'team': team,
                    'type': 'tts',
                    'name': asset_file.stem,
                    'url': stable['url'],
                })

        # Scan card types
        for card_type_dir in sorted(cards_dir.iterdir()):
            if not card_type_dir.is_dir():
                continue

            card_type = card_type_dir.name

            # Convert v3 naming (underscores) to v2 naming (dashes)
            type_mappings = {
                'operatives_selection': 'operative-selection',
                'faction_rules': 'faction-rules',
                'firefight_ploys': 'firefight-ploys',
                'strategy_ploys': 'strategy-ploys',
                'token_guide': 'token-guide'
            }
            card_type_v2 = type_mappings.get(card_type, card_type.replace('_', '-'))

            # Group front/back pairs (matches generate_object_urls_json grouping
            # so the combined-hash reuse decision is identical on both sides).
            card_pairs = {}
            for card_file in card_type_dir.glob('*.jpg'):
                stem = card_file.stem
                if stem.endswith('-front'):
                    card_pairs.setdefault(stem[:-6], {})['front'] = card_file
                elif stem.endswith('-back'):
                    card_pairs.setdefault(stem[:-5], {})['back'] = card_file

            for base_name, files in sorted(card_pairs.items()):
                front_file = files.get('front')
                back_file = files.get('back')
                if not front_file:
                    continue

                front_url = f"{base_url}/{team}/cards/{card_type}/{front_file.name}"
                back_url = (f"{base_url}/{team}/cards/{card_type}/{back_file.name}"
                            if back_file else front_url)
                effective_back = back_file if back_file else front_file
                prev = prev_objs_by_key.get((card_type, base_name))
                stable = _reuse_or_new_pair(
                    prev, front_file, effective_back, front_url, back_url,
                    "face_url", "back_url", {}
                )

                all_entries.append({
                    'team': team,
                    'type': card_type_v2,
                    'name': f"{base_name}_front",
                    'url': stable["face_url"],
                })
                if back_file:
                    all_entries.append({
                        'team': team,
                        'type': card_type_v2,
                        'name': f"{base_name}_back",
                        'url': stable["back_url"],
                    })

    return all_entries


def _sha256_of_files(paths) -> str:
    """Combined SHA-256 hex of one or more files (order-sensitive)."""
    import hashlib
    h = hashlib.sha256()
    for p in paths:
        try:
            with open(p, 'rb') as f:
                for chunk in iter(lambda: f.read(65536), b''):
                    h.update(chunk)
        except Exception:
            h.update(b"<missing>")
        h.update(b"\x00")  # boundary
    return h.hexdigest()


def _load_prev_team_urls(output_dir: Path, team: str) -> dict:
    """Load the previous object-urls.json for a team (empty dict if absent)."""
    team_file = output_dir / team / f"{team}-object-urls.json"
    if not team_file.exists():
        return {}
    try:
        with open(team_file, 'r', encoding='utf-8') as f:
            return json.load(f)
    except Exception:
        return {}


def _git_unchanged_from_head(file_path: Path) -> bool | None:
    """Return True if file content matches git HEAD, False if it differs,
    or None if git is unavailable / file is not tracked. Used only as a
    bootstrap heuristic when prior entries lack a `hash` field."""
    try:
        import subprocess
        rel = file_path.relative_to(PROJECT_ROOT).as_posix()
        r = subprocess.run(
            ["git", "-C", str(PROJECT_ROOT), "diff", "--quiet", "HEAD", "--", rel],
            capture_output=True
        )
        if r.returncode == 0:
            return True
        if r.returncode == 1:
            return False
        return None
    except Exception:
        return None


_PUBLISHED_VERSIONS: dict[str, dict[str, str]] = {}
_HEAD_BLOBS: dict[str, str] | None = None
_HEAD_OBJECT_URLS: dict[str, dict[str, tuple[str, str | None]]] = {}


def _head_blobs() -> dict[str, str]:
    """Repo-relative path -> git blob id for everything under output/ at HEAD."""
    global _HEAD_BLOBS
    if _HEAD_BLOBS is None:
        _HEAD_BLOBS = {}
        try:
            import subprocess
            r = subprocess.run(
                ["git", "-C", str(PROJECT_ROOT), "ls-tree", "-r", "-z", "HEAD", "--", "output"],
                capture_output=True,
            )
            if r.returncode == 0:
                for rec in r.stdout.decode("utf-8", "replace").split("\0"):
                    meta, _, rel = rec.partition("\t")
                    parts = meta.split()
                    if rel and len(parts) == 3:
                        _HEAD_BLOBS[rel] = parts[2]
        except Exception:
            pass
    return _HEAD_BLOBS


def _same_as_head(file_path: Path) -> bool:
    """True when the file's bytes equal its committed (HEAD) version."""
    try:
        rel = Path(file_path).resolve().relative_to(PROJECT_ROOT.resolve()).as_posix()
        head = _head_blobs().get(rel)
        if not head:
            return False
        data = Path(file_path).read_bytes()
    except (OSError, ValueError):
        return False
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() == head


def _head_published(file_path: Path) -> tuple[str, str | None] | None:
    """(?v= value, entry modified) published for this file in HEAD's object-urls.json."""
    try:
        rel = Path(file_path).resolve().relative_to((PROJECT_ROOT / "output").resolve()).as_posix()
    except ValueError:
        return None
    team = rel.split("/", 1)[0]
    if team not in _HEAD_OBJECT_URLS:
        published: dict[str, tuple[str, str | None]] = {}
        try:
            import subprocess
            r = subprocess.run(
                ["git", "-C", str(PROJECT_ROOT), "show", f"HEAD:output/{team}/{team}-object-urls.json"],
                capture_output=True,
            )
            if r.returncode == 0:
                for obj in json.loads(r.stdout.decode("utf-8")).get("objects") or []:
                    for key, value in obj.items():
                        if key.endswith("_url") and isinstance(value, str) and "?v=" in value:
                            base, ver = value.split("?v=", 1)
                            if "/output/" in base:
                                published[base.split("/output/", 1)[1]] = (ver, obj.get("modified"))
        except Exception:
            pass
        _HEAD_OBJECT_URLS[team] = published
    return _HEAD_OBJECT_URLS[team].get(rel)


def _pin_unchanged_to_head(entry: dict, files: list[tuple[str, Path, str]]) -> None:
    """Keep the committed ?v= for every file whose bytes are unchanged from HEAD.

    The previous-entry baseline is the working copy, which a re-run on a branch
    may already have bumped; HEAD is what TTS clients have cached. Pinning per
    file also stops an unchanged card back from re-downloading when only its
    front changed.
    """
    pinned = []
    changed_mtimes = []
    for key, file_path, url in files:
        published = _head_published(file_path) if _same_as_head(file_path) else None
        if published is None:
            try:
                changed_mtimes.append(Path(file_path).stat().st_mtime)
            except OSError:
                pass
            continue
        entry[key] = f"{url}?v={published[0]}"
        pinned.append(published[1])
    if not pinned:
        return
    if not changed_mtimes:
        if pinned[0]:
            entry["modified"] = pinned[0]
    else:
        entry["modified"] = datetime.fromtimestamp(max(changed_mtimes), tz=timezone.utc).isoformat()


def _published_versions(team_name: str) -> dict[str, str]:
    """Map asset base URL -> ?v= value as committed (git HEAD) in the team box JSON."""
    if team_name not in _PUBLISHED_VERSIONS:
        rel = f"output/{team_name}/tts_objects/{team_name.replace('-', ' ').title()}.json"
        text = ""
        try:
            import subprocess
            r = subprocess.run(
                ["git", "-C", str(PROJECT_ROOT), "show", f"HEAD:{rel}"],
                capture_output=True
            )
            if r.returncode == 0:
                text = r.stdout.decode("utf-8", "replace")
        except Exception:
            pass
        _PUBLISHED_VERSIONS[team_name] = dict(re.findall(r'(https://[^"?\s\\]+)\?v=(\d+)', text))
    return _PUBLISHED_VERSIONS[team_name]


def _stable_asset_url(team_name: str, base_url: str, file_path: Path) -> str:
    """``base_url?v=`` that only changes when the asset's content changes.

    mtimes differ per checkout/machine, so an unchanged asset reuses its published ?v=.
    """
    published = _published_versions(team_name).get(base_url)
    if published is not None and _git_unchanged_from_head(file_path):
        return f"{base_url}?v={published}"
    return f"{base_url}?v={int(file_path.stat().st_mtime)}"


def _reuse_or_new_single(prev_entry, file_path, url, entry):
    """Single-file entry: reuse prev url/modified if hash matches.

    Shared by generate_object_urls_json (published metadata) and
    generate_urls_json_v3 (box embedding) so both emit identical, content-stable
    cache-bust (?v=) values for the same file.
    """
    new_hash = _sha256_of_files([file_path])
    prev_hash = (prev_entry or {}).get("hash")
    if prev_entry and prev_hash == new_hash:
        entry["url"] = prev_entry.get("url", url)
        entry["modified"] = prev_entry.get("modified")
    elif prev_entry and prev_hash is None:
        git_clean = _git_unchanged_from_head(file_path)
        if git_clean is False:
            mtime = file_path.stat().st_mtime
            entry["url"] = f"{url}?v={int(mtime)}"
            entry["modified"] = datetime.fromtimestamp(mtime, tz=timezone.utc).isoformat()
        else:
            entry["url"] = prev_entry.get("url", url)
            entry["modified"] = prev_entry.get("modified")
    else:
        # prev hash present but differs. If the deployed file is NONETHELESS
        # unchanged from git HEAD, the stored hash is merely stale (e.g. assets
        # regenerated non-deterministically on another machine) -- the published
        # ?v= still points at the current bytes, so reuse it (and heal the hash
        # below) instead of forcing a needless re-download.
        if prev_entry and _git_unchanged_from_head(file_path) is not False:
            entry["url"] = prev_entry.get("url", url)
            entry["modified"] = prev_entry.get("modified")
        else:
            mtime = file_path.stat().st_mtime
            entry["url"] = f"{url}?v={int(mtime)}"
            entry["modified"] = datetime.fromtimestamp(mtime, tz=timezone.utc).isoformat()
    _pin_unchanged_to_head(entry, [("url", file_path, url)])
    entry["hash"] = new_hash
    return entry


def _reuse_or_new_pair(prev_entry, file_a, file_b, url_a, url_b, key_a, key_b, entry):
    """Two-file entry (mesh/texture, front/back): reuse if combined hash matches.

    Shared by generate_object_urls_json and generate_urls_json_v3 (see
    _reuse_or_new_single) to keep box-embedded URLs and published URLs identical.
    """
    new_hash = _sha256_of_files([file_a, file_b])
    prev_hash = (prev_entry or {}).get("hash")

    def _emit_new():
        mtime_a = file_a.stat().st_mtime
        mtime_b = file_b.stat().st_mtime
        entry[key_a] = f"{url_a}?v={int(mtime_a)}"
        entry[key_b] = f"{url_b}?v={int(mtime_b)}"
        entry["modified"] = datetime.fromtimestamp(
            max(mtime_a, mtime_b), tz=timezone.utc
        ).isoformat()

    def _emit_prev():
        entry[key_a] = prev_entry.get(key_a, url_a)
        entry[key_b] = prev_entry.get(key_b, url_b)
        entry["modified"] = prev_entry.get("modified")

    if prev_entry and prev_hash == new_hash:
        _emit_prev()
    elif prev_entry and prev_hash is None:
        clean_a = _git_unchanged_from_head(file_a)
        clean_b = _git_unchanged_from_head(file_b)
        if clean_a is False or clean_b is False:
            _emit_new()
        else:
            _emit_prev()
    else:
        # prev hash present but differs. If BOTH deployed files are unchanged
        # from git HEAD, the stored hash is merely stale -- the published ?v=
        # still points at the current bytes, so reuse it (and heal the hash
        # below) rather than force a needless re-download.
        clean_a = _git_unchanged_from_head(file_a)
        clean_b = _git_unchanged_from_head(file_b)
        if prev_entry and clean_a is not False and clean_b is not False:
            _emit_prev()
        else:
            _emit_new()
    _pin_unchanged_to_head(entry, [(key_a, file_a, url_a), (key_b, file_b, url_b)])
    entry["hash"] = new_hash
    return entry


def generate_object_urls_json(repo_branch: str = URL_BRANCH):
    """
    Generate team detail URL metadata for TTS update checks.
    
    Structure: Keyed by team for efficient lookup in TTS Lua scripts.
    Each team has:
    - box: The TTS save JSON file with modified timestamp
    - objects: Array of all assets (cards, cardbox, tokens, lua script) with URLs and timestamps

    Cache-busting policy: each entry stores a content hash. When the underlying
    file(s) haven't changed (hash matches the previously-saved entry), the
    previous `url` and `modified` are reused verbatim so downstream consumers
    (TTS update checks) only see churn for objects that actually changed.
    Legacy entries without `hash` use a git HEAD comparison as a bootstrap
    heuristic — preserve on clean, regenerate on real diff.
    """
    output_dir = PROJECT_ROOT / 'output'
    config_dir = PROJECT_ROOT / 'config'
    base_url = f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{repo_branch}/output"
    
    teams_data = {}

    # Scan all team directories
    for team_dir in sorted(output_dir.iterdir()):
        if not team_dir.is_dir():
            continue
        
        team = team_dir.name
        team_display_name = team.replace('-', ' ').title()

        # Load previous entries for change-detection
        prev_data = _load_prev_team_urls(output_dir, team)
        prev_box = prev_data.get("box") or None
        prev_objs_by_key = {
            (o.get("type"), o.get("name")): o
            for o in (prev_data.get("objects") or [])
        }

        # Initialize team entry
        team_entry = {
            "team": team,
            "box": None,
            "objects": []
        }
        
        # Add TTS box JSON file. Point at the bare {Team}.json (clean format)
        # which is what spawnObjectJSON in the updater Lua expects.
        tts_objects_dir = team_dir / 'tts_objects'
        box_file = tts_objects_dir / f"{team_display_name}.json"
        if box_file.exists():
            box_base = f"{base_url}/{team}/tts_objects/{box_file.name.replace(' ', '%20')}"
            team_entry["box"] = _reuse_or_new_single(prev_box, box_file, box_base, {})

        team_data_file = team_dir / "data" / f"{team}-team-data.json"
        if team_data_file.exists():
            team_data_url = f"{base_url}/{team}/data/{team_data_file.name}"
            team_hash = _sha256_of_files([team_data_file])
            previous_team = prev_data.get("team_data") or {}
            modified = previous_team.get("modified") if previous_team.get("hash") == team_hash else None
            if not modified:
                modified = datetime.fromtimestamp(team_data_file.stat().st_mtime, tz=timezone.utc).isoformat()
            team_entry["team_data"] = {
                "url": f"{team_data_url}?v={team_hash}",
                "modified": modified,
                "hash": team_hash,
            }
        
        # Add Lua script
        lua_script_path = config_dir / "defaults" / "tts-script" / "tts-update-rules-in-box-script.lua"
        if lua_script_path.exists():
            lua_base = f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{repo_branch}/config/defaults/tts-script/tts-update-rules-in-box-script.lua"
            entry = {"type": "lua-script", "name": "update-script"}
            prev = prev_objs_by_key.get(("lua-script", "update-script"))
            team_entry["objects"].append(_reuse_or_new_single(prev, lua_script_path, lua_base, entry))
        
        # Add cardbox assets (mesh and texture)
        cardbox_dir = team_dir / 'cardbox'
        if cardbox_dir.exists():
            for asset_file in sorted(cardbox_dir.glob('*')):
                if asset_file.suffix == '.obj':
                    obj_type = 'cardbox-mesh'
                elif asset_file.suffix == '.jpg':
                    obj_type = 'cardbox-texture'
                else:
                    continue
                
                asset_base = f"{base_url}/{team}/cardbox/{asset_file.name}"
                entry = {"type": obj_type, "name": asset_file.stem}
                prev = prev_objs_by_key.get((obj_type, asset_file.stem))
                team_entry["objects"].append(_reuse_or_new_single(prev, asset_file, asset_base, entry))
        
        # Add tokens
        tokens_dir = team_dir / 'tokens'
        if tokens_dir.exists():
            for token_obj in sorted(tokens_dir.glob('*.obj')):
                token_png = token_obj.with_suffix('.png')
                if not token_png.exists():
                    continue
                
                obj_url = f"{base_url}/{team}/tokens/{token_obj.name}"
                png_url = f"{base_url}/{team}/tokens/{token_png.name}"
                entry = {"type": "token", "name": token_obj.stem}
                prev = prev_objs_by_key.get(("token", token_obj.stem))
                team_entry["objects"].append(_reuse_or_new_pair(
                    prev, token_obj, token_png, obj_url, png_url,
                    "mesh_url", "texture_url", entry
                ))
            
            # Add token bag mesh and icon
            tokenbag_dir = tokens_dir / 'tokenbag'
            if tokenbag_dir.exists():
                bag_mesh = tokenbag_dir / f'{team}-token-bag.obj'
                bag_icon = tokenbag_dir / f'{team}-token-bag-icon.png'
                
                if bag_mesh.exists() and bag_icon.exists():
                    mesh_url = f"{base_url}/{team}/tokens/tokenbag/{bag_mesh.name}"
                    icon_url = f"{base_url}/{team}/tokens/tokenbag/{bag_icon.name}"
                    entry = {"type": "token-bag", "name": f"{team}-token-bag"}
                    prev = prev_objs_by_key.get(("token-bag", f"{team}-token-bag"))
                    team_entry["objects"].append(_reuse_or_new_pair(
                        prev, bag_mesh, bag_icon, mesh_url, icon_url,
                        "mesh_url", "icon_url", entry
                    ))
        
        # Add card images
        cards_dir = team_dir / 'cards'
        if cards_dir.exists():
            for card_type_dir in sorted(cards_dir.iterdir()):
                if not card_type_dir.is_dir():
                    continue
                
                card_type = card_type_dir.name
                
                # Group front/back pairs
                card_pairs = {}
                for card_file in card_type_dir.glob('*.jpg'):
                    name = card_file.stem
                    if name.endswith('-front'):
                        base_name = name[:-6]
                        if base_name not in card_pairs:
                            card_pairs[base_name] = {}
                        card_pairs[base_name]['front'] = card_file
                    elif name.endswith('-back'):
                        base_name = name[:-5]
                        if base_name not in card_pairs:
                            card_pairs[base_name] = {}
                        card_pairs[base_name]['back'] = card_file
                
                # Add paired cards
                for base_name, files in sorted(card_pairs.items()):
                    front_file = files.get('front')
                    back_file = files.get('back')
                    
                    if not front_file:
                        continue
                    
                    front_url = f"{base_url}/{team}/cards/{card_type}/{front_file.name}"
                    back_url = f"{base_url}/{team}/cards/{card_type}/{back_file.name}" if back_file else front_url
                    effective_back = back_file if back_file else front_file
                    entry = {"type": card_type, "name": base_name}
                    prev = prev_objs_by_key.get((card_type, base_name))
                    team_entry["objects"].append(_reuse_or_new_pair(
                        prev, front_file, effective_back, front_url, back_url,
                        "face_url", "back_url", entry
                    ))
        
        # Add team to result if it has a box
        if team_entry["box"]:
            teams_data[team] = team_entry
    
    return teams_data


def _to_stamp(ts: str) -> int:
    """Convert ISO-like timestamp strings to comparable numeric stamp."""
    return int(''.join(ch for ch in str(ts or '') if ch.isdigit()) or 0)


def generate_object_urls_summary(teams_data: dict, repo_branch: str = URL_BRANCH) -> dict:
    """Build lightweight global summary for fast box-level update checks."""
    summary = {}
    base_url = f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{repo_branch}/output"

    for team, team_entry in sorted(teams_data.items()):
        max_modified = ""
        max_stamp = 0

        box = team_entry.get("box") or {}
        box_modified = box.get("modified") or ""
        box_stamp = _to_stamp(box_modified)
        if box_stamp > max_stamp:
            max_stamp = box_stamp
            max_modified = box_modified

        for obj in team_entry.get("objects") or []:
            obj_modified = (obj or {}).get("modified") or ""
            obj_stamp = _to_stamp(obj_modified)
            if obj_stamp > max_stamp:
                max_stamp = obj_stamp
                max_modified = obj_modified

        team_url = f"{base_url}/{team}/{team}-object-urls.json"
        version = str(max_stamp)
        team_hash = (team_entry.get("team_data") or {}).get("hash")
        if team_hash:
            version += f"-{team_hash[:12]}"
        summary[team] = {
            "team": team,
            "modified": max_modified,
            "team_url": f"{team_url}?v={version}",
            "box": team_entry.get("box"),
        }

    return summary


def save_object_urls_team_files(teams_data: dict, output_dir: Path) -> list[Path]:
    """Write per-team object URL metadata files for faster in-game update checks."""
    written_files: list[Path] = []

    for team, team_entry in sorted(teams_data.items()):
        team_meta_dir = output_dir / team
        team_meta_dir.mkdir(parents=True, exist_ok=True)
        team_file = team_meta_dir / f"{team}-object-urls.json"
        with open(team_file, 'w', encoding='utf-8') as f:
            json.dump(team_entry, f, indent=2, ensure_ascii=False)
        written_files.append(team_file)

        # Cleanup previous team-local filename from earlier implementation.
        old_team_file = team_meta_dir / "object-urls.json"
        if old_team_file.exists():
            try:
                old_team_file.unlink()
            except Exception:
                logger.warning(f"Could not remove legacy team metadata file: {old_team_file}")

    # Cleanup legacy central folder from earlier implementation.
    legacy_team_meta_dir = output_dir / 'object-urls'
    if legacy_team_meta_dir.exists():
        for existing_file in legacy_team_meta_dir.glob('*.json'):
            try:
                existing_file.unlink()
            except Exception:
                logger.warning(f"Could not remove legacy team metadata file: {existing_file}")
        try:
            legacy_team_meta_dir.rmdir()
        except OSError:
            pass

    return written_files


def load_lua_script(config_dir: Path) -> str:
    """Load the Lua script from config defaults folder"""
    script_path = config_dir / "defaults" / "tts-script" / "tts-update-rules-in-box-script.lua"
    try:
        with open(script_path, 'r', encoding='utf-8-sig') as f:
            content = f.read()
            if content.startswith('\ufeff'):
                content = content[1:]
            content = content.replace('\n', '\r\n')
            return content
    except Exception as e:
        logger.warning(f"Could not load Lua script: {e}")
        return ""


def load_single_object_updater_script(config_dir: Path) -> str:
    """Load reusable per-object updater Lua script from defaults folder.

    Embedded on every card/deck/token bag so users can right-click any single
    object and update it in place. Lives in both the standalone per-object
    JSON files and the in-box copies inside the clean {Team}.json. Whole-box
    spawn stays fast because the clean bare object skips TTS's slow save-file
    parser.
    """
    script_path = config_dir / "defaults" / "tts-script" / "single-object-updater.lua"
    try:
        with open(script_path, 'r', encoding='utf-8-sig') as f:
            content = f.read()
            if content.startswith('\ufeff'):
                content = content[1:]
            content = content.replace('\n', '\r\n')
            return content
    except Exception as e:
        logger.warning(f"Could not load single-object updater script: {e}")
        return ""


def load_display_table_manager_script(config_dir: Path) -> str:
    """Load display table manager Lua script from defaults folder."""
    script_path = config_dir / "defaults" / "tts-script" / "display-table-manager-script.lua"
    try:
        with open(script_path, 'r', encoding='utf-8-sig') as f:
            content = f.read()
            if content.startswith('\ufeff'):
                content = content[1:]
            content = content.replace('\n', '\r\n')
            return content
    except Exception as e:
        logger.warning(f"Could not load display manager script: {e}")
        return ""


def load_box_description(config_dir: Path) -> str:
    """Load default box description text from config defaults folder."""
    description_path = config_dir / "defaults" / "box" / "card-box-description.txt"
    try:
        with open(description_path, 'r', encoding='utf-8-sig') as f:
            return f.read().strip()
    except Exception as e:
        logger.warning(f"Could not load box description: {e}")
        return (
            "This box has two kinds of controls: table buttons and right-click (context menu) buttons.\n\n"
            "Table buttons:\n"
            "- Place: Puts cards/tokens in their play positions.\n"
            "- KT table: Places items using the Kill Team table layout.\n"
            "- Recall: Pulls tracked items back into the box.\n\n"
            "Right-click (context menu) buttons:\n"
            "- Update: Refreshes card stats/rules from this box onto matching cards already on the table.\n"
            "- Reset: Resets this box and respawns its tracked contents.\n"
            "- Clear Layout: Clears any saved custom layout and reverts Place behavior to defaults."
        )


def _build_token_memory_list(token_objects: list) -> dict:
    """Build default grid layout for token bag memory list (ml).
    
    Lays tokens out in rows of 4, spaced 1.5 units apart, starting at
    x=-2.25, z=-3.0 — the default layout.
    """
    cols = 4
    x_start = -2.25
    x_step = 1.5
    z_start = -3.0
    z_step = -1.5
    y = 0.0213

    ml = {}
    for i, token_obj in enumerate(token_objects):
        guid = token_obj.get("GUID")
        if not guid:
            continue
        col = i % cols
        row = i // cols
        ml[guid] = {
            "lock": False,
            "pos": {"x": x_start + col * x_step, "y": y, "z": z_start + row * z_step},
            "rot": {"x": 0.0, "y": 180.0, "z": 0.0},
        }
    return ml


def _build_token_tags_map(team_name: str, config_dir: Path) -> dict:
    """Build a mapping of normalized token name -> KTUI tags from team-config.

    The KTUI tags determine whether an object behaves as a token or a marker in
    the Kill Team UI mod. Driven by the config `type` field:
      - marker  -> ["KTUIToken", "KTUIMarker"]
      - token   -> ["KTUIToken", "KTUITokenSimple"]
      - custom  -> ["KTUIToken"] + the tags listed in config
    """
    tags_by_name = {}
    team_config_path = config_dir / "team-config.yaml"
    try:
        with open(team_config_path, 'r', encoding='utf-8') as f:
            team_config = yaml.safe_load(f)
    except Exception as e:
        logger.warning(f"Could not load team-config for token tags ({team_name}): {e}")
        return tags_by_name

    tokens_cfg = team_config.get('teams', {}).get(team_name, {}).get('tokens', []) or []
    for token_cfg in tokens_cfg:
        name = token_cfg.get('name', '')
        if not name:
            continue
        normalized = naming.slug(name)
        token_type = (token_cfg.get('type') or '').strip().lower()

        if token_type == 'marker':
            tags = ["KTUIToken", "KTUIMarker"]
        elif token_type == 'both':
            # A marker that can also be picked up / attached to a model.
            tags = ["KTUIToken", "KTUIMarker", "KTUITokenSimple"]
        elif token_type == 'custom':
            cfg_tags = token_cfg.get('tags', []) or []
            tags = ["KTUIToken"] + [t for t in cfg_tags if t != "KTUIToken"]
        else:
            # token (default for empty/unknown types)
            tags = ["KTUIToken", "KTUITokenSimple"]

        tags_by_name[normalized] = tags

    return tags_by_name


# In-game scale of a standard 20mm round token (the dispensed Custom_Token).
_TOKEN_BASE_SCALE = 0.21
# Measured in TTS: a round Custom_Token's cut-out shape is 36.4mm across at
# scale 0.42, so a token with an explicit `size` (mm) gets size / this.
_TOKEN_MM_PER_SCALE = 36.4 / 0.42


def _token_scale(size_mm) -> float:
    if size_mm is None:
        return _TOKEN_BASE_SCALE
    return round(size_mm / _TOKEN_MM_PER_SCALE, 4)


def _build_token_sizes_map(team_name: str, config_dir: Path) -> dict:
    """Map normalized token name -> physical token size (mm) from team-config.

    Standard round/marker tokens are 20mm. A token entry may set a `size` field
    (e.g. Skytorch = 28) to scale the DISPENSED token (not the dispenser bag).
    """
    sizes_by_name = {}
    team_config_path = config_dir / "team-config.yaml"
    try:
        with open(team_config_path, 'r', encoding='utf-8') as f:
            team_config = yaml.safe_load(f)
    except Exception as e:
        logger.warning(f"Could not load team-config for token sizes ({team_name}): {e}")
        return sizes_by_name

    tokens_cfg = team_config.get('teams', {}).get(team_name, {}).get('tokens', []) or []
    for token_cfg in tokens_cfg:
        name = token_cfg.get('name', '')
        size = token_cfg.get('size')
        if name and size:
            try:
                sizes_by_name[naming.slug(name)] = float(size)
            except (TypeError, ValueError):
                pass
    return sizes_by_name


def _build_token_stackable_map(team_name: str, config_dir: Path) -> dict:
    """Map normalized token name -> stackable flag from team-config.

    Tokens don't stack by default (a permanent x1 badge is noise). A token entry
    opts IN with ``stackable: true`` — use it for tokens whose rule counts up/down
    (e.g. activation/scramble counters, Crossfire, grudges, stacking points).
    """
    stackable_by_name = {}
    team_config_path = config_dir / "team-config.yaml"
    try:
        with open(team_config_path, 'r', encoding='utf-8') as f:
            team_config = yaml.safe_load(f)
    except Exception as e:
        logger.warning(f"Could not load team-config for token stackable ({team_name}): {e}")
        return stackable_by_name

    tokens_cfg = team_config.get('teams', {}).get(team_name, {}).get('tokens', []) or []
    for token_cfg in tokens_cfg:
        name = token_cfg.get('name', '')
        if name and 'stackable' in token_cfg:
            stackable_by_name[naming.slug(name)] = bool(token_cfg.get('stackable'))
    return stackable_by_name


def _card_scripts(team_name: str, config_dir: Path) -> dict:
    """Card nickname -> Lua appended to that card's script, from team-config
    ``card_scripts`` ({card: {script: file in defaults/tts-script, vars: {NAME: value}}}),
    e.g. the Kasrkin Skill at Arms option cards' "All my Kasrkin" items."""
    try:
        with open(config_dir / "team-config.yaml", 'r', encoding='utf-8') as f:
            team_config = yaml.safe_load(f)
    except Exception as e:
        logger.warning(f"Could not load team-config for card scripts ({team_name}): {e}")
        return {}
    out = {}
    entries = (team_config.get('teams', {}).get(team_name, {}) or {}).get('card_scripts') or {}
    for card, cfg in entries.items():
        body = read_lua(config_dir / "defaults" / "tts-script" / cfg['script'])
        header = "".join(f'{name} = {json.dumps(str(value))}\n' for name, value in (cfg.get('vars') or {}).items())
        out[card] = header + body
    return out


def _add_card_scripts(obj: dict, scripts: dict) -> None:
    """Append the configured scripts to the cards in ``obj`` (a card or a deck)."""
    for card in [obj] + list(obj.get('ContainedObjects') or []):
        script = scripts.get(card.get('Nickname'))
        if script:
            card['LuaScript'] = (card.get('LuaScript') or "") + "\n\n" + script


def _build_tile_token_objects(team_name: str, config_dir: Path, output_dir: Path,
                              github_base: str, single_object_updater_script: str = "") -> list:
    """Build double-sided ``Custom_Tile`` token dispensers from team-config
    ``type: tile`` entries.

    Unlike normal tokens (a single image shown on both faces), a tile has a
    distinct front and back. TTS requires two textures for that: ``ImageURL``
    (front) + ``ImageSecondaryURL`` (back) — a single texture can only show the
    same art on both sides. Finished source textures live (committed) in
    ``config/teams/{team}/custom-tiles/``. Following the custom-token pattern, the
    served copy is republished under ``output/{team}/tokens/tiles/`` and the box
    references THAT — so every TTS-referenced asset lives under ``output/``. The
    dispenser mirrors the in-game-validated structure: an infinite bag whose
    dispensed object is the double-sided tile and whose on-top display is a
    single-image token of the front.
    """
    objs: list = []
    team_config_path = config_dir / "team-config.yaml"
    try:
        with open(team_config_path, 'r', encoding='utf-8') as f:
            cfg = yaml.safe_load(f)
    except Exception as e:
        logger.warning(f"Could not load team-config for tile tokens ({team_name}): {e}")
        return objs

    tokens_cfg = cfg.get('teams', {}).get(team_name, {}).get('tokens', []) or []
    tile_entries = [t for t in tokens_cfg if (t.get('type') or '').strip().lower() == 'tile']
    if not tile_entries:
        return objs

    # Source art (committed) lives in config/; the served copy is republished under
    # output/{team}/tokens/tiles/ each run so the box only references output/ assets
    # (same split as custom tokens). tiles/ is a subfolder so the top-level token
    # stale-cleanup and the *.obj token loop never touch it.
    tiles_src_dir = config_dir / "teams" / team_name / "custom-tiles"
    tiles_out_dir = output_dir / team_name / "tokens" / "tiles"
    if tiles_out_dir.exists():
        for stale in tiles_out_dir.glob("*"):
            try:
                stale.unlink()
            except Exception:
                pass
    tiles_out_dir.mkdir(parents=True, exist_ok=True)

    # Dispenser mesh: the same shared quad the per-token dispensers use, copied in
    # so it, too, is served from output/.
    mesh_src = config_dir / "defaults" / "tts-token" / "token-mesh.obj"
    mesh_url = ""
    if mesh_src.exists():
        shutil.copy2(mesh_src, tiles_out_dir / "tile-mesh.obj")
        mesh_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/tokens/tiles/tile-mesh.obj",
            tiles_out_dir / "tile-mesh.obj")

    for tcfg in tile_entries:
        name = tcfg.get('name', '')
        front = tcfg.get('front')
        back = tcfg.get('back')
        if not name or not front or not back:
            logger.warning(f"  {team_name}: tile token '{name or '?'}' missing name/front/back — skipped")
            continue
        front_src = tiles_src_dir / front
        back_src = tiles_src_dir / back
        if not front_src.exists() or not back_src.exists():
            logger.warning(f"  {team_name}: tile token '{name}' front/back file missing under {tiles_src_dir} — skipped")
            continue

        # Publish the served copies under output/ and point the box at them.
        shutil.copy2(front_src, tiles_out_dir / front)
        shutil.copy2(back_src, tiles_out_dir / back)
        front_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/tokens/tiles/{front}", tiles_out_dir / front)
        back_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/tokens/tiles/{back}", tiles_out_dir / back)

        # On-table identity MUST be indistinguishable between tile variants (e.g. a
        # live HY-PEX vs a blank Minefield): the opponent must not learn which is which
        # by hovering. So the DISPENSED tile + its on-top display use a shared neutral
        # label (config `label`, else the name minus any " (variant)" suffix) and NO
        # description. Only the dispenser bag keeps the distinct name so the OWNER can
        # pick the right one.
        label = (tcfg.get('label') or re.sub(r"\s*\(.*\)\s*$", "", name)).strip() or name

        # KTUI tags: KTUIToken (always) + KTUIMarker + any extra tags from config.
        tile_tags = ["KTUIToken", "KTUIMarker"]
        for t in (tcfg.get('tags') or []):
            if t not in tile_tags:
                tile_tags.append(t)

        inner_tile = {
            "GUID": generate_guid(f"{team_name}:tiletoken:{name}"),
            "Name": "Custom_Tile",
            "Transform": {
                "posX": 0.0, "posY": 1.66, "posZ": 0.0,
                "rotX": 0.0, "rotY": 270.0, "rotZ": 0.0,
                "scaleX": 0.4086667, "scaleY": 1.0, "scaleZ": 0.4086667,
            },
            "Nickname": label,
            "Description": "",
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
            "Tags": list(tile_tags),
            "Locked": False, "Grid": True, "Snap": True, "IgnoreFoW": False,
            "MeasureMovement": False, "DragSelectable": True, "Autoraise": True,
            "Sticky": True, "Tooltip": True, "GridProjection": False,
            "HideWhenFaceDown": False, "Hands": False,
            "CustomImage": {
                "ImageURL": front_url,
                "ImageSecondaryURL": back_url,
                "ImageScalar": 1.0,
                "WidthScale": 0.0,
                "CustomTile": {"Type": 2, "Thickness": 0.1, "Stackable": False, "Stretch": True},
            },
            "LuaScript": "", "LuaScriptState": "", "XmlUI": "",
        }

        # On-top display: a single-image token showing the front face only.
        display_token = {
            "GUID": generate_guid(f"{team_name}:tiledisplay:{name}"),
            "Name": "Custom_Token",
            "Transform": {
                "posX": 0.0, "posY": 0.0, "posZ": 0.0,
                "rotX": 0.0, "rotY": 270.0, "rotZ": 0.0,
                "scaleX": 0.2899108, "scaleY": 9.999986, "scaleZ": 0.2899103,
            },
            "Nickname": label,
            "Description": "",
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
            "Tags": ["KTUIToken", "KTUITokenSimple"],
            "Locked": True, "Grid": True, "Snap": False, "IgnoreFoW": False,
            "MeasureMovement": False, "DragSelectable": True, "Autoraise": True,
            "Sticky": False, "Tooltip": False, "Hands": False,
            "CustomImage": {
                "ImageURL": front_url,
                "ImageSecondaryURL": "",
                "ImageScalar": 1.0,
                "WidthScale": 0.0,
                "CustomToken": {"Thickness": 0.1, "MergeDistancePixels": 10.0, "StandUp": False, "Stackable": False},
            },
            "LuaScript": "", "LuaScriptState": "", "XmlUI": "",
        }

        bag = {
            "GUID": generate_guid(f"{team_name}:tilebag:{name}"),
            "Name": "Custom_Model_Infinite_Bag",
            "Transform": {
                "posX": 0.0, "posY": 1.03, "posZ": 0.0,
                "rotX": 0.0, "rotY": 270.0, "rotZ": 0.0,
                "scaleX": 1.10072327, "scaleY": 0.1, "scaleZ": 1.10072136,
            },
            "Nickname": name,
            "Description": f"Infinite {name} tokens",
            "GMNotes": "",
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0, "a": 0.0},
            "Tags": [f"_{team_name}_tokens"],
            "Locked": False, "Grid": True, "Snap": True, "IgnoreFoW": False,
            "MeasureMovement": False, "DragSelectable": True, "Autoraise": True,
            "Sticky": True, "Tooltip": True, "GridProjection": False,
            "HideWhenFaceDown": False, "Hands": False,
            "MaterialIndex": -1, "MeshIndex": -1,
            "CustomMesh": {
                "MeshURL": mesh_url,
                "DiffuseURL": "", "NormalURL": "", "ColliderURL": "",
                "Convex": True, "MaterialIndex": 0, "TypeIndex": 7, "CastShadows": True,
            },
            "Bag": {"Order": 0},
            "ContainedObjects": [inner_tile],
            "ChildObjects": [display_token],
            "LuaScript": single_object_updater_script or "",
            "LuaScriptState": "", "XmlUI": "",
        }
        objs.append(bag)
        logger.info(f"  {team_name}: built double-sided tile token '{name}'")

    return objs


def load_token_bag(team_name: str, faction: str, sample_url: str, config_dir: Path, output_dir: Path, single_object_updater_script: str = "") -> tuple:
    """
    Generate token bag from output/{team}/tokens/ files.
    
    Returns:
        Tuple of (token bag object dict, token timestamp) or (None, None) if no tokens exist
    """
    tokens_dir = output_dir / team_name / 'tokens'
    
    if not tokens_dir.exists():
        return None, None
    
    # Find all token .obj files (excluding tokenbag folder)
    token_files = []
    for obj_file in tokens_dir.glob('*.obj'):
        png_file = obj_file.with_suffix('.png')
        if png_file.exists():
            token_files.append((obj_file.stem, obj_file, png_file))
    
    if not token_files:
        return None, None
    
    # Check for token bag mesh and icon
    tokenbag_dir = tokens_dir / 'tokenbag'
    bag_mesh_file = tokenbag_dir / f'{team_name}-token-bag.obj'
    bag_icon_file = tokenbag_dir / f'{team_name}-token-bag-icon.png'
    
    if not bag_mesh_file.exists() or not bag_icon_file.exists():
        logger.warning(f"Token bag mesh or icon not found for {team_name}")
        return None, None
    
    # Extract github base URL from sample card URL
    github_base = ""
    if sample_url and '/output/' in sample_url:
        github_base = sample_url.split('/output/')[0]

    if not github_base:
        logger.warning(f"Could not extract github base URL, using placeholder")
        github_base = "https://github.com/user/repo/raw/main"
    
    # Build a lookup of token name -> KTUI tags driven by the config `type`.
    # marker -> KTUIMarker, token -> KTUITokenSimple, custom -> config tags.
    token_tags_by_name = _build_token_tags_map(team_name, config_dir)
    # Optional per-token physical size (mm); default 20mm. Scales the dispensed
    # token (not the dispenser bag), e.g. Skytorch = 28mm.
    token_sizes_by_name = _build_token_sizes_map(team_name, config_dir)
    # Per-token stacking override. Operative tokens stack (x2/x3) by default; a
    # config `stackable: false` opts a token out.
    token_stackable_by_name = _build_token_stackable_map(team_name, config_dir)
    
    # Generate token objects (Custom_Model_Infinite_Bag, each containing a Custom_Token)
    token_objects = []
    for token_name, obj_path, png_path in sorted(token_files):
        display_name = token_name.replace(f'{team_name}-', '').replace('-', ' ').title()
        # Match tags by the SAME canonical slug used for the token filename and
        # for the config name in _build_token_tags_map (naming.slug), so punctuation
        # / accents can't split a config token from its generated asset.
        normalized_name = naming.slug(token_name.replace(f'{team_name}-', ''))
        token_tags = list(token_tags_by_name.get(normalized_name, ["KTUIToken", "KTUITokenSimple"]))
        # Tokens don't stack by default (avoids a permanent x1 badge); a token opts
        # IN with config `stackable: true`. Drive it both ways the KTUI mod understands:
        # the CustomToken.Stackable flag AND the KTUIStackable tag.
        is_stackable = token_stackable_by_name.get(normalized_name, False)
        if is_stackable and "KTUIStackable" not in token_tags:
            token_tags.append("KTUIStackable")
        # Per-token size (mm) -> DISPENSED Custom_Token scale. The dispenser bag
        # and its on-bag preview stay at the standard size, so only the token you
        # pull out is larger (e.g. Skytorch 28mm, Burn 40mm).
        token_scale = _token_scale(token_sizes_by_name.get(normalized_name))
        
        mesh_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/tokens/{obj_path.name}", obj_path)
        diffuse_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/tokens/{png_path.name}", png_path)
        
        inner_token = {
            "GUID": generate_guid(f"{team_name}:customtoken:{token_name}"),
            "Name": "Custom_Token",
            "Transform": {
                "posX": 0.0,
                "posY": 1.63,
                "posZ": 0.0,
                "rotX": 0.0,
                "rotY": 0.0,
                "rotZ": 0.0,
                "scaleX": token_scale,
                "scaleY": 1.0,
                "scaleZ": token_scale
            },
            "Nickname": display_name,
            "Description": display_name,
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
            "Tags": list(token_tags),
            "Locked": False,
            "Grid": True,
            "Snap": False,
            "Autoraise": True,
            "Sticky": False,
            "Tooltip": False,
            "Hands": False,
            "CustomImage": {
                "ImageURL": diffuse_url,
                "ImageSecondaryURL": "",
                "ImageScalar": 1.0,
                "WidthScale": 0.0,
                "CustomToken": {
                    "Thickness": 0.1,
                    "MergeDistancePixels": 6.0,
                    "StandUp": False,
                    "Stackable": is_stackable
                }
            },
            "LuaScript": "",
            "LuaScriptState": "",
            "XmlUI": ""
        }
        
        display_token = {
            "GUID": generate_guid(f"{team_name}:displaytoken:{token_name}"),
            "Name": "Custom_Token",
            "Transform": {
                "posX": 0.0, "posY": 0.0, "posZ": 0.0,
                "rotX": 0.0, "rotY": 0.0, "rotZ": 0.0,
                "scaleX": _TOKEN_BASE_SCALE, "scaleY": 1.0, "scaleZ": _TOKEN_BASE_SCALE
            },
            "Nickname": display_name,
            "Description": display_name,
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
            "Tags": list(token_tags),
            "Locked": True,
            "Grid": True,
            "Snap": False,
            "Autoraise": True,
            "Sticky": False,
            "Tooltip": False,
            "Hands": False,
            "CustomImage": {
                "ImageURL": diffuse_url,
                "ImageSecondaryURL": "",
                "ImageScalar": 1.0,
                "WidthScale": 0.0,
                "CustomToken": {
                    "Thickness": 0.1,
                    "MergeDistancePixels": 6.0,
                    "StandUp": False,
                    "Stackable": is_stackable
                }
            },
            "LuaScript": "",
            "LuaScriptState": "",
            "XmlUI": ""
        }

        token_obj = {
            "GUID": generate_guid(f"{team_name}:token:{token_name}"),
            "Name": "Custom_Model_Infinite_Bag",
            "Transform": {
                "posX": 0.0,
                "posY": 1.03,
                "posZ": 0.0,
                "rotX": 0.0,
                "rotY": 270.0,
                "rotZ": 0.0,
                "scaleX": 1.8351557,
                "scaleY": 0.1,
                "scaleZ": 1.7720486
            },
            "Nickname": display_name,
            "Description": f"Infinite {display_name} tokens",
            "GMNotes": "",
            "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0, "a": 0.0},
            "Tags": [f"_{team_name}_tokens"],
            "Locked": False,
            "Grid": True,
            "Snap": True,
            "Autoraise": True,
            "Sticky": True,
            "Tooltip": True,
            "Hands": False,
            "CustomMesh": {
                "MeshURL": mesh_url,
                "DiffuseURL": "",
                "NormalURL": "",
                "ColliderURL": "",
                "Convex": True,
                "MaterialIndex": 0,
                "TypeIndex": 7,
                "CastShadows": True
            },
            "Bag": {"Order": 0},
            "ContainedObjects": [inner_token],
            "ChildObjects": [display_token],
            "LuaScript": single_object_updater_script,
            "LuaScriptState": "",
            "XmlUI": ""
        }
        token_objects.append(token_obj)
    
    # Append config-driven double-sided tile tokens (front/back textures), e.g.
    # the Hernkyn Yaegirs Minefield markers. These are not file-extracted; they are
    # built directly from team-config `type: tile` entries + committed textures.
    token_objects.extend(
        _build_tile_token_objects(team_name, config_dir, output_dir, github_base, single_object_updater_script)
    )

    # Clear stale per-token JSONs so tokens removed/renamed since the last run
    # (e.g. an excluded token) don't linger as orphaned files. Regeneration below
    # rewrites the current set authoritatively.
    indiv_tokens_dir = output_dir / team_name / 'tts_objects' / 'tokens'
    if indiv_tokens_dir.exists():
        for stale in indiv_tokens_dir.glob('*.json'):
            try:
                stale.unlink()
            except Exception:
                pass

    # Save individual token JSONs
    for idx, token_obj in enumerate(token_objects, start=1):
        save_individual_token_json(token_obj, team_name, idx, output_dir)
    
    # Build token bag mesh and icon URLs
    bag_mesh_url = _stable_asset_url(
        team_name, f"{github_base}/output/{team_name}/tokens/tokenbag/{bag_mesh_file.name}", bag_mesh_file)
    bag_icon_url = _stable_asset_url(
        team_name, f"{github_base}/output/{team_name}/tokens/tokenbag/{bag_icon_file.name}", bag_icon_file)
    
    # Create token bag
    token_timestamp = datetime.now(timezone.utc).isoformat()
    
    # Load token bag Lua script
    lua_script_path = config_dir / 'defaults' / 'tts-token' / 'token-bag-script.lua'
    lua_script = ""
    if lua_script_path.exists():
        with open(lua_script_path, 'r', encoding='utf-8') as f:
            lua_script = f.read()
    
    canonical_name = team_name.replace('-', ' ').title()

    token_bag = {
        "GUID": generate_guid(f"{team_name}:tokenbag"),
        "Name": "Custom_Model_Bag",
        "Transform": {
            "posX": 0.0,
            "posY": 1.01,
            "posZ": 0.0,
            "rotX": 0.0,
            "rotY": 270.0,
            "rotZ": 0.0,
            "scaleX": 1.47,
            "scaleY": 0.1,
            "scaleZ": 1.47
        },
        "Nickname": f"{canonical_name} tokens",
        "Description": "If errors pop up, just wait for few sec and try again",
        "GMNotes": f"_{team_name}_tokens",
        "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0, "a": 0.0},
        "Tags": [f"_{team_name}", "KTCardsTokenBag"],
        "Locked": False,
        "Grid": True,
        "Snap": True,
        "Autoraise": True,
        "Sticky": True,
        "Tooltip": True,
        "Hands": False,
        "Number": 0,
        "CustomMesh": {
            "MeshURL": bag_mesh_url,
            "DiffuseURL": "",
            "NormalURL": "",
            "ColliderURL": bag_mesh_url,
            "Convex": True,
            "MaterialIndex": 0,
            "TypeIndex": 6,
            "CastShadows": True
        },
        "Bag": {"Order": 0},
        "LuaScript": lua_script,
        "LuaScriptState": json.dumps({"ml": _build_token_memory_list(token_objects), "rr": 270, "lastUpdate": token_timestamp}),
        "XmlUI": "",
        "ChildObjects": [
            {
                "GUID": generate_guid(f"{team_name}:tokenbag:icon"),
                "Name": "Custom_Tile",
                "Transform": {
                    "posX": 0.0, "posY": -0.5, "posZ": 0.0,
                    "rotX": 0.0, "rotY": 270.0, "rotZ": 0.0,
                    "scaleX": 0.5, "scaleY": 10.0, "scaleZ": 0.5
                },
                "Nickname": "",
                "Description": "",
                "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
                "Locked": False,
                "Grid": True,
                "Snap": True,
                "Autoraise": True,
                "Sticky": True,
                "Tooltip": True,
                "Hands": False,
                "CustomImage": {
                    "ImageURL": bag_icon_url,
                    "ImageSecondaryURL": bag_icon_url,
                    "ImageScalar": 1.0,
                    "WidthScale": 0.0,
                    "CustomTile": {
                        "Type": 0,
                        "Thickness": 0.1,
                        "Stackable": False,
                        "Stretch": True
                    }
                }
            }
        ],
        "ContainedObjects": token_objects
    }
    
    write_token_bag_object(team_name, token_bag, output_dir)
    logger.info(f"Generated token bag for {team_name} with {len(token_objects)} tokens from output")
    return token_bag, token_timestamp


def write_token_bag_object(team_name: str, token_bag: dict, output_dir: Path) -> Path:
    target = output_dir / team_name / "tts_objects" / f"{team_name}-token-bag.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    # Written before the team box mirrors MeshURL -> ColliderURL, so mirror here.
    token_bag = json.loads(json.dumps(token_bag))
    _mirror_collider_urls(token_bag)
    contents = (json.dumps({"ObjectStates": [token_bag]}, indent=2) + "\n").encode("utf-8")
    if not target.exists() or target.read_bytes() != contents:
        target.write_bytes(contents)
    return target


def _mirror_collider_urls(obj) -> None:
    if isinstance(obj, dict):
        for key, value in obj.items():
            if key == "MeshURL" and isinstance(value, str) and value:
                obj["ColliderURL"] = value
            else:
                _mirror_collider_urls(value)
    elif isinstance(obj, list):
        for item in obj:
            _mirror_collider_urls(item)


def load_dice_objects(team_name: str, sample_url: Optional[str], output_dir: Path, repo_branch: str = URL_BRANCH) -> list:
    """
    Create TTS Custom_Dice objects for a team (team, light, dark variants).
    Saves individual JSON files to output/{team}/tts_objects/dice/ and returns
    the list of objects to be included in the main box.
    """
    dice_dir = output_dir / team_name / "dice"
    if not dice_dir.exists():
        return []

    github_base = ""
    if sample_url:
        if "/output/" in sample_url:
            github_base = sample_url.split("/output/")[0]
    if not github_base:
        github_base = f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{repo_branch}"

    team_tag = f"_{team_name.replace('-', '_').title().replace('_', ' ')}"
    display = team_name.replace("-", " ").title()

    variants = [
        ("team",  f"{team_name}-dice-team.jpg",  f"{display} Dice"),
        ("light", f"{team_name}-dice-light.jpg", f"{display} Light Dice"),
        ("dark",  f"{team_name}-dice-dark.jpg",  f"{display} Dark Dice"),
    ]

    dice_objects = []
    out_dir = output_dir / team_name / "tts_objects" / "dice"
    out_dir.mkdir(parents=True, exist_ok=True)

    for variant, filename, nickname in variants:
        texture_file = dice_dir / filename
        if not texture_file.exists():
            continue

        texture_url = _stable_asset_url(
            team_name, f"{github_base}/output/{team_name}/dice/{filename}", texture_file)

        dice_obj = create_custom_dice(nickname, texture_url, team_tag, variant)
        dice_objects.append(dice_obj)

        # Save individual dice JSON
        out_name = f"{team_name}-dice.json" if variant == "team" else f"{team_name}-{variant}-dice.json"
        with open(out_dir / out_name, "w", encoding="utf-8") as f:
            json.dump({"ObjectStates": [dice_obj]}, f, indent=2)

    if dice_objects:
        logger.info(f"  Added {len(dice_objects)} dice for {team_name}")
    return dice_objects


def rebuild_kill_team_card_boxes_example(output_dir: Path) -> tuple[int, Optional[Path]]:
    """Refresh manager bag contents with latest generated team boxes.

    Source template is loaded from dev/examples (or existing generated output
    if present), while the generated artifact is written to
    output/_generic-tts-objects/Kill Team Card Boxes.json.
    Only `ContainedObjects` is rewritten. Manager bag Lua script, buttons,
    description, and other top-level settings remain unchanged.
    """
    manager_template_path = PROJECT_ROOT / "dev" / "examples" / "Kill Team Card Boxes.json"
    manager_output_dir = output_dir / "_generic-tts-objects"
    manager_output_dir.mkdir(parents=True, exist_ok=True)
    manager_output_path = manager_output_dir / "Kill Team Card Boxes.json"

    # Prefer the dev/examples template; fall back to the previously generated
    # manager bag so the top-level bag settings/skeleton are preserved even when
    # the template isn't checked out. Only ContainedObjects + Lua are rewritten.
    wrapped_existing = manager_output_dir / "Kill Team Card Boxes (saved object).json"
    source_path = manager_template_path
    if not source_path.exists():
        if wrapped_existing.exists():
            source_path = wrapped_existing        # save-file wrapper (has ObjectStates)
        elif manager_output_path.exists():
            source_path = manager_output_path      # bare bag object
    if not source_path.exists():
        logger.warning(f"Manager bag template file not found: {manager_template_path}")
        return 0, None

    try:
        with open(source_path, 'r', encoding='utf-8') as f:
            manager_data = json.load(f)
    except Exception as e:
        logger.warning(f"Could not read manager bag file: {e}")
        return 0, None

    object_states = manager_data.get("ObjectStates") or []
    if object_states and isinstance(object_states[0], dict):
        manager_obj = object_states[0]                      # save-file wrapper form
    elif isinstance(manager_data, dict) and manager_data.get("Name") == "Custom_Model_Bag":
        manager_obj = manager_data                          # bare bag object form
    else:
        logger.warning("Manager bag JSON has no valid ObjectStates[0] or bare bag object")
        return 0, None
    # Build manager bag contents from scratch each run to avoid stale nested state.
    manager_obj["ContainedObjects"] = []

    # Keep manager bag script synced with defaults so UI changes are always propagated.
    manager_script = load_display_table_manager_script(PROJECT_ROOT / "config")
    if manager_script:
        manager_obj["LuaScript"] = manager_script

    # Ship without a saved layout: the manager bag's LuaScriptState is just the
    # per-team `positions` map, which goes stale whenever the team set changes
    # (a new team would inherit an old team's saved slot). Clearing it makes a
    # freshly spawned bag lay every team out on a clean grid.
    manager_obj["LuaScriptState"] = ""

    team_box_objects = []
    for team_tts_dir in sorted(output_dir.glob("*/tts_objects")):
        # Use the bare {Team}.json clean box (skip urls/metadata json files).
        clean_candidates = sorted(
            p for p in team_tts_dir.glob("*.json")
            if "urls" not in p.name.lower()
        )
        if not clean_candidates:
            continue
        box_file = clean_candidates[0]
        try:
            with open(box_file, 'r', encoding='utf-8') as f:
                team_obj = json.load(f)
            if not isinstance(team_obj, dict) or team_obj.get("Name") != "Custom_Model_Bag":
                continue
        except Exception as e:
            logger.warning(f"Could not read clean team box for manager bag ({box_file}): {e}")
            continue

        team_box_objects.append(team_obj)

    team_box_objects.sort(key=lambda obj: obj.get("Nickname", ""))
    manager_obj["ContainedObjects"] = team_box_objects

    try:
        with open(manager_output_path, 'w', encoding='utf-8') as f:
            json.dump(manager_obj, f, indent=2, ensure_ascii=False)
    except Exception as e:
        logger.warning(f"Could not write manager bag file: {e}")
        return 0, None

    logger.info(f"Updated manager bag contents: {len(team_box_objects)} teams -> {manager_output_path}")

    # Also write a save-file-wrapped copy of the manager bag so users can drop
    # it into TTS via Game -> Save & Load -> Saved Objects. The bare file
    # (Kill Team Card Boxes.json) is what the manager Lua self-update flow
    # downloads at runtime via spawnObjectJSON.
    wrapped_path = manager_output_dir / "Kill Team Card Boxes (saved object).json"
    wrapped_obj = {
        "SaveName": "Kill Team Card Boxes",
        "Date": "", "VersionNumber": "", "GameMode": "", "GameType": "",
        "GameComplexity": "", "Tags": [], "Gravity": 0.5, "PlayArea": 0.5,
        "Table": "", "Sky": "", "Note": "", "Rules": "", "XmlUI": "",
        "CustomUIAssets": [], "LuaScript": "", "LuaScriptState": "",
        "ObjectStates": [manager_obj],
        "TabStates": {}, "Lighting": {}, "Hands": {}, "ComponentTags": {},
        "Turns": {}, "Grid": {}, "CameraStates": [], "DecalPallet": [],
        "VectorLines": [],
    }
    try:
        with open(wrapped_path, "w", encoding="utf-8") as f:
            json.dump(wrapped_obj, f, indent=2, ensure_ascii=False)
        logger.info(f"Wrote manager bag (saved object): {wrapped_path}")
    except Exception as e:
        logger.warning(f"Could not write wrapped manager bag: {e}")

    return len(team_box_objects), manager_output_path


def embed_datacard_stats(bag_obj: dict, team_name: str, output_dir: Path, config_dir: Path, single_object_updater_script: str = "") -> bool:
    """
    Embed operative stats into datacards within the TTS bag object.
    Returns True if stats were embedded, False if skipped.
    """
    # Load team data
    team_data_path = output_dir / team_name / "data" / f"{team_name}-team-data.json"
    if not team_data_path.exists():
        logger.debug(f"  No team data found for {team_name}, skipping stat embedding")
        return False
    
    logger.debug(f"  Loading team data from {team_data_path}")
    with open(team_data_path, 'r', encoding='utf-8') as f:
        team_data = json.load(f)
    
    # Load weapon rules
    weapon_rules_path = config_dir / "weapon_rules.json"
    with open(weapon_rules_path, 'r', encoding='utf-8') as f:
        weapon_rules = json.load(f)
    
    # Load team config
    team_config_path = config_dir / "team-config.yaml"
    with open(team_config_path, 'r', encoding='utf-8') as f:
        team_config = yaml.safe_load(f)
    
    # Operative weapon-selection groups are produced by content_analysis and carried
    # through team-data (operatives_selection[0].selection), keyed by datacard name.
    roster_selection: dict = {}
    roster_exclusive_sets: dict = {}
    op_sel = team_data.get('operatives_selection') or []
    if op_sel and isinstance(op_sel, list):
        roster_selection = op_sel[0].get('selection', {}) or {}
    if roster_selection:
        logger.debug(f"  Loaded selection for {sum(1 for v in roster_selection.values() if v)} operatives")

    # Load datacard Lua script
    lua_script_path = config_dir / "defaults" / "tts-script" / "datacard-load-stats.lua"
    datacard_lua_script = read_lua(lua_script_path)

    # The model script and movement tools a card stamps are NOT embedded: cards
    # download them from scripts/card-tools on first use (embedded they were
    # ~150 KB per card and a full table went over the Workshop upload limit).
    card_tools_prefix = f'KT_CARD_TOOLS_URL = "{shared_tools.CARD_TOOLS_URL}"\n\n'

    # Find all datacard objects in the bag
    datacards = _find_datacards(bag_obj)
    if not datacards:
        logger.debug(f"  No datacards found in TTS object for {team_name}")
        return False
    
    logger.info(f"  Embedding stats for {len(datacards)} datacards")
    
    patched = 0
    for card in datacards:
        nickname = card.get("Nickname", "")
        
        # Match card to operative
        operative = _match_card_to_operative(nickname, team_name, team_data)
        if not operative:
            logger.debug(f"    No match for card '{nickname}'")
            continue
        
        # Look up selection groups for this operative (keyed by UPPERCASE name in roster)
        op_name_upper = operative.get('name', '').upper()
        selection_groups = roster_selection.get(op_name_upper) or []
        op_exclusive_sets = roster_exclusive_sets.get(op_name_upper) if roster_exclusive_sets else None

        # Build GMNotes
        try:
            gm_notes_data = _build_gm_notes(operative, team_data, weapon_rules,
                                             selection_groups=selection_groups,
                                             exclusive_sets=op_exclusive_sets)
            # Strip isolated '&' from all text (weapon names, loadout labels, rules,
            # etc.) so no downstream XML UI (loadout panel, KTUI extender weapon list)
            # can break on an unescaped ampersand. Keeps the '&&' icon markers intact.
            gm_notes_data = _sanitize_ampersands(gm_notes_data)
            gm_notes_json = json.dumps(gm_notes_data, separators=(",", ":"), ensure_ascii=False)
            
            # Get faction rule code if applicable
            faction_rule_code = _get_faction_rule_code(team_name, team_data, operative, team_config)
            # Team features (KT_BURN, KT_SKILL_AT_ARMS) only on cards whose operative needs them.
            weapon_rules_text = " ".join(
                str((w.get('stats') or {}).get('WR') or '') for w in gm_notes_data.get('weapons') or []
                if isinstance(w, dict))
            feature_matches = card_feature_matches(weapon_rules_text, gm_notes_data.get('keywords'))
            features_code = compose_model_features(config_dir, feature_matches) if feature_matches else ""
            lua_script = (card_tools_prefix + datacard_lua_script
                          + ("\n\n" + features_code if features_code else "")
                          + "\n\n" + faction_rule_code + "\n\n" + (single_object_updater_script or ""))
            
            # Set GMNotes and Lua script
            card["GMNotes"] = gm_notes_json
            card["LuaScript"] = lua_script
            
            patched += 1
            logger.debug(f"    Embedded stats for '{nickname}'")
        except Exception as e:
            logger.error(f"    Error embedding stats for '{nickname}': {e}")
            import traceback
            logger.error(traceback.format_exc())
            continue
    
    # Update bag timestamp
    _update_bag_timestamp(bag_obj)
    
    logger.info(f"  Embedded stats for {patched}/{len(datacards)} datacards")
    return True


def _find_datacards(tts_data: dict) -> list:
    """Find all datacard objects in TTS JSON."""
    datacards = []
    
    def recurse(obj):
        if isinstance(obj, dict):
            nickname = obj.get("Nickname", "")
            
            if ("CardID" in obj or "CustomDeck" in obj) and nickname:
                excluded_patterns = [
                    "Datacards", "Equipment", "Strategy Ploys", "Firefight Ploys",
                    "OPERATIVE SELECTION", "TOKEN GUIDE", "SKILL AT ARMS", "Faction Rules"
                ]
                
                is_excluded = any(pattern in nickname for pattern in excluded_patterns)
                if not is_excluded:
                    datacards.append(obj)
            
            for key, value in obj.items():
                if key not in ["CustomDeck", "CustomImage"]:
                    recurse(value)
        elif isinstance(obj, list):
            for item in obj:
                recurse(item)
    
    recurse(tts_data)
    return datacards


# The shared tools are published in output/_generic-tts-objects on every branch,
# with links to the branch they were generated on (url_branch: main on main, acc
# elsewhere). Players' tables read main, the ACC test objects read acc; main only
# changes by promoting acc (tools/promote.py), never by generating on main.
def _write_if_changed(target: Path, contents: bytes) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    if not target.exists() or target.read_bytes() != contents:
        target.write_bytes(contents)


def write_command_node_loader(config_dir: Path, root: Path) -> Path:
    target = root / "_generic-tts-objects" / "command-node-loader.lua"
    _write_if_changed(target, compose_command_node_loader(config_dir).encode("utf-8"))
    return target


def write_ktui_model_scripts(config_dir: Path, root: Path) -> Path:
    """The scripts the first (non-updating) extender board downloads. Kept so
    boards saved before the static manifest keep working."""
    target = root / "_generic-tts-objects" / "ktui-model-scripts.json"
    _write_if_changed(target, (json.dumps(compose_model_scripts_bundle(config_dir), ensure_ascii=False, indent=1)
                               + "\n").encode("utf-8"))
    return target


def write_ktui_extender_static(config_dir: Path, root: Path, branch: str = URL_BRANCH) -> Path:
    """Publish the self-updating extender board's manifest, logic and model scripts,
    the self-updating command node's and team spawner's manifest + logic, the
    KT Move / KT Targeting nodes' manifests + logic (their icons / meshes linked
    on `branch`'s published folder), the card tools and the assets they link to."""
    files = {root / EXTENDER_STATIC_DIR / name: text
             for name, text in compose_extender_static(config_dir).items()}
    files.update({root / tts_saved_objects.NODE_STATIC_DIR / name: text
                  for name, text in tts_saved_objects.compose_command_node_static(config_dir).items()})
    files.update({root / tts_saved_objects.SPAWNER_STATIC_DIR / name: text
                  for name, text in tts_saved_objects.compose_spawner_static(config_dir).items()})
    base_url = shared_tools.published_url(branch)
    for role in shared_tools.NODE_ROLES:
        files.update({root / shared_tools.node_static_dir(role) / name: text
                      for name, text in shared_tools.compose_node_static(config_dir, role, base_url).items()})
    files.update({root / shared_tools.CARD_TOOLS_STATIC_DIR / name: text
                  for name, text in shared_tools.compose_card_tools(config_dir).items()})
    for relative, source in shared_tools.published_assets(config_dir).items():
        _write_if_changed(root / relative, source.read_bytes())
    for target, text in files.items():
        _write_if_changed(target, text.encode("utf-8"))
    return root / EXTENDER_STATIC_DIR


def write_generic_saved_objects(config_dir: Path, output_dir: Path, branch: str = URL_BRANCH,
                                target_dir: Optional[Path] = None) -> list[Path]:
    """Saved objects for the shared tools: our KT UI Extender board, the
    Command Node, the Kill Team Spawner and the KT Move / KT Targeting nodes,
    pointing at `branch`'s published folder. Written to output_dir/_generic-tts-objects
    unless target_dir is given. Same file names on every branch; on a branch other
    than main the objects are named "... (acc)" in game (promote strips that)."""
    target_dir = target_dir or output_dir / "_generic-tts-objects"
    target_dir.mkdir(parents=True, exist_ok=True)
    written = []
    saves = [(tts_saved_objects.EXTENDER_FILE, tts_saved_objects.build_extender_save(config_dir, branch)),
             (tts_saved_objects.COMMAND_NODE_FILE, tts_saved_objects.build_command_node_save(config_dir, branch)),
             (tts_saved_objects.SPAWNER_FILE, tts_saved_objects.build_spawner_save(config_dir, branch))]
    saves += [(tts_saved_objects.SHARED_NODE_FILES[role],
               tts_saved_objects.build_shared_node_save(config_dir, branch, role))
              for role in shared_tools.NODE_ROLES]
    for name, save in saves:
        target = target_dir / name
        _write_if_changed(target, tts_saved_objects.dump_save(save).encode("utf-8"))
        written.append(target)
    return written


def _match_card_to_operative(nickname: str, team: str, team_data: dict) -> Optional[dict]:
    """Match a card nickname to an operative in team_data.

    Both sides are compared via :func:`naming.slug`, the SAME normalization that
    produces the card-image filename / card Nickname. This keeps matching stable
    across punctuation and accents (curly apostrophes, periods, ô/â): the card
    Nickname ``xv26-shasvre`` matches the team-data operative ``XV26 SHAS'VRE``.
    """
    nickname_slug = naming.slug(nickname)
    team_slug = naming.slug(team)
    
    # Strip -card1, -card2, etc. suffix for multi-page operatives (e.g. Necron leaders)
    nickname_base = re.sub(r'-card\d+$', '', nickname_slug)
    
    datacards = team_data.get('datacards', [])
    for operative in datacards:
        op_slug = naming.slug(operative.get('name', ''))
        
        if op_slug == nickname_slug or op_slug == nickname_base:
            return operative
        
        if team_slug and op_slug.startswith(team_slug + '-'):
            op_type = op_slug[len(team_slug) + 1:]
            if op_type == nickname_slug or op_type == nickname_base:
                return operative
    
    return None


# ─── Weapon type ───

_UNICODE_NORMALIZE_MAP = {
    "\u2019": "'", "\u2018": "'",
    "\u201c": '"', "\u201d": '"',
    "\u2010": "-", "\u2011": "-", "\u2012": "-", "\u2013": "-", "\u2014": "-",
    "\u2033": '"', "\u2032": "'",
    "\u00e2": "a", "\u00f4": "o",
}


def _normalize_text(s: str) -> str:
    """Strip control characters and normalize Unicode to ASCII equivalents."""
    s = re.sub(r"[\x07\x08]", "", s)
    for uchar, replacement in _UNICODE_NORMALIZE_MAP.items():
        s = s.replace(uchar, replacement)
    return s.strip()


def _weapon_type(weapon: dict, operative: dict) -> str:
    """Ranged or melee, read from the weapon's row icon by content_analysis."""
    kind = weapon.get('type')
    if kind not in ('ranged', 'melee'):
        raise ValueError(f"No weapon type for {operative.get('name')}: {weapon.get('name')} "
                         "(content_analysis reads it from the row icon; re-run it)")
    return kind


def _match_weapon_rules(special_rules: str, all_rules: dict) -> dict:
    if not special_rules:
        return {}
    matched = {}
    for rule_name, desc in all_rules.items():
        base = rule_name.replace(' x', '').replace(' x+', '')
        if re.search(re.escape(base), special_rules, re.IGNORECASE):
            matched[rule_name] = desc
    return matched


def _derive_exclusive_sets(op_name: str, selection_text: str, num_groups: int):
    """Detect a mutually-exclusive loadout split from the operative-selection text.

    Pattern (per operative): the operative offers a first loadout section, then an
    "Or ..." divider, then a second section; picking from one section excludes the
    other. GW phrases both the header and the divider inconsistently:

      Header (section 1 grouping):
        * "... with one option from EACH of the following:"  -> every marker is its
          OWN group (N markers = N groups).
        * "... with one of the following options:"           -> all markers are ONE
          group (a single "choose one" list).
      Divider:
        * "Or the following option:"                (Angels of Death, Murderwings)
        * "Or one option from each of the following:" (Death Korps, Blades of Khaine,
          Hunter Clade)

    Because a marker is not always a group, we count GROUPS (respecting the header
    mode), not raw markers, to place the boundary. Returns
    [[set1 group indices], [set2 group indices]] (0-based), or None when the
    operative has no such split (so nothing changes for it).
    """
    if not selection_text or num_groups < 2:
        return None
    up = (op_name or "").strip().upper()
    if not up:
        return None
    lines = selection_text.split("\n")

    def marker_stripped(s: str) -> str:
        # Drop leading list markers / numbers / arrows (•, ○, ↘, digits, spaces).
        return re.sub(r"^[^A-Za-z]+", "", s).upper()

    # Find this operative's header line (startswith avoids matching a longer name
    # that merely contains this one, e.g. "INTERCESSOR SERGEANT" in "ASSAULT ...").
    start = None
    for i, ln in enumerate(lines):
        if marker_stripped(ln.strip()).startswith(up):
            start = i
            break
    if start is None:
        return None

    option_markers = ("\u2022", "\u25cb", "\u25ef")  # • ○ ◯

    def is_divider(low: str) -> bool:
        return (low.startswith("or ") and "following" in low) or "or the following option" in low

    # Read the (possibly line-wrapped) header phrase for section 1 to learn its
    # grouping mode: "one option from each" -> each marker is its own group;
    # "one of the following options" (no "each") -> all markers are one group.
    header = lines[start].strip()
    k = start + 1
    while k < len(lines) and (k - start) <= 4:
        s = lines[k].strip()
        if not s:
            k += 1
            continue
        if s.startswith(option_markers) or is_divider(s.lower()):
            break
        header += " " + s
        hlow = header.lower()
        if "following" in hlow and ("option" in hlow or header.rstrip().endswith(":")):
            break
        k += 1
    hlow = header.lower()
    each_mode = ("each of the following" in hlow or "one option from each" in hlow
                 or ("with the following" in hlow and "one of the following" not in hlow))

    # Walk section 1's markers until the "Or" divider, counting GROUPS.
    markers_before = 0
    found_divider = False
    for ln in lines[start + 1:]:
        s = ln.strip()
        low = s.lower()
        if s.startswith("---") or "continues on other side" in low:
            break
        if is_divider(low):
            found_divider = True
            break
        # A later operative's own option list has begun -> stop (only after we've
        # started counting this operative's options, so the header's own
        # "one option from each" continuation line doesn't trip it).
        if markers_before > 0 and ("one option from" in low or "one of the following" in low):
            break
        if s.startswith(option_markers):
            markers_before += 1
    if not found_divider or markers_before <= 0:
        return None
    # each_mode: one group per marker. Otherwise the whole "choose one" list is
    # a single group.
    groups_before = markers_before if each_mode else 1
    if groups_before <= 0 or groups_before >= num_groups:
        return None
    return [list(range(0, groups_before)), list(range(groups_before, num_groups))]


# Rule text (vs lore/flavour prose) reliably starts with one of these game-rules
# sentence openers or a cost/PSYCHIC token, or repeats the rule name (action cards).
# Used to drop the leading lore paragraph from EXODITE upgrade text only.
_EXODITE_RULE_START_RE = re.compile(
    r"^(When\b|Whenever\b|Once\b|At the (end|start)\b|Each (friendly|EXODITE)\b"
    r"|An EXODITE\b|This operative\b|MOUNTED\b|If you\b|If it\b|If this\b"
    r"|\d+\s*AP\b|PSYCHIC\b)"
)


def _strip_exodite_lore(body_lines: list, rule_name: str) -> list:
    """Drop a leading flavour/lore paragraph from an EXODITE upgrade's body, returning
    from the first line that reads as game-rules text (or a repeat of the rule name).
    Fail-safe: if no rule opener is found, returns the body unchanged."""
    name_norm = re.sub(r"[^a-z0-9]", "", (rule_name or "").lower())
    for idx, ln in enumerate(body_lines):
        s = ln.strip()
        if not s:
            continue
        if name_norm and re.sub(r"[^a-z0-9]", "", s.lower()) == name_norm:
            return body_lines[idx:]
        if _EXODITE_RULE_START_RE.match(s):
            return body_lines[idx:]
    return body_lines


def _build_selection_for_gmnotes(selection_groups: list, weapons: list, exclusive_sets: dict = None) -> Optional[dict]:
    """
    Convert string-based selection groups to index-based format for GMNotes.

    An option label may combine several weapons with ';' or ' and ' (all
    required) and offer a sub-choice with ' or ' inside one of those parts
    (e.g. "Bolt pistol or relic laspistol; chainsword"). Each ' or ' sub-choice
    is expanded via a cartesian product so every resulting option loads exactly
    one concrete weapon combination (radio-selectable), instead of loading both
    sides of the ' or ' at once.

    A PDF footnote superscript sometimes leaks onto the end of a weapon name as a
    1-2 digit number stuck to a letter (e.g. "improvised blade2", "bayonet1");
    these are stripped so the label reads cleanly and the weapon still matches.

    TODO (non-essential edge case): a few loadout options list defensive WARGEAR
    that is an ability, not a weapon (e.g. Dire Avenger Exarch "shimmershield",
    Sanctifier Missionary "holy relic"). These already load as passive abilities
    on every apply, so they are effectively always-on; here they simply map to
    weapons=[] (no weapon added). Ideally the ability would be applied only when
    its loadout option is chosen, and the ability-name component stripped from
    the label. Only ~2 operatives are affected, so this is deferred.
    """
    if not selection_groups or not weapons:
        return None
    weapon_names_lower = [(w.get('plain_name') or w.get('name', '')).lower() for w in weapons]

    def _strip_footnotes(s: str) -> str:
        # Drop a footnote digit glued to the end of a weapon name, i.e. one that
        # sits right before a separator (; ,), an ' and '/' or ' join, or the end.
        return re.sub(r'(?<=[A-Za-z])\d{1,2}(?=\s*(?:[;,]|$)|\s+(?:and|or)\s+)', '', s)

    def _match(label: str) -> List[int]:
        low = label.strip().lower()
        if not low:
            return []
        return [i for i, wname in enumerate(weapon_names_lower) if wname.startswith(low)]

    all_matched = set()
    result_groups = []
    for group in selection_groups:
        group_options = []
        for raw_label in group:
            option_label = _strip_footnotes(raw_label)
            # Required parts (all loaded); each part may carry an ' or ' sub-choice.
            parts = [p.strip() for p in re.split(r'\s*;\s*|\s+and\s+', option_label) if p.strip()]
            part_alts = [[(alt.strip(), _match(alt)) for alt in re.split(r'\s+or\s+', part)]
                         for part in parts]
            combos = list(itertools.product(*part_alts)) if part_alts else []
            for combo in combos:
                idxs = set()
                for _, m in combo:
                    idxs.update(m)
                all_matched.update(idxs)
                label = option_label if len(combos) == 1 else "; ".join(c[0] for c in combo)
                group_options.append({'label': label, 'weapons': sorted(idxs)})
        result_groups.append(group_options)
    fixed = [i for i in range(len(weapons)) if i not in all_matched]
    result: dict = {'groups': result_groups, 'fixed': fixed}
    if exclusive_sets:
        result['exclusive_sets'] = exclusive_sets
    return result


def _sanitize_ampersands(obj):
    """Recursively replace an ISOLATED '&' with 'and' in every string of a data
    structure (dict/list/str), leaving the KTUI range-icon markers ('1&&', '2&&',
    '3&&', '6&&') untouched.

    A literal '&' is invalid in TTS XML UI unless escaped, and any consumer that
    forgets to escape it (the loadout panel, the KTUI extender's weapon list, etc.)
    fails to build its UI. Rather than depend on every consumer escaping, we strip
    the '&' from the source data so the rendered text is always XML-safe (e.g.
    "Tzaangor blade & shield" -> "Tzaangor blade and shield"). The '&&' markers use
    a doubled '&', so the (?<!&)&(?!&) rule never touches them.
    """
    if isinstance(obj, str):
        return re.sub(r"(?<!&)&(?!&)", "and", obj)
    if isinstance(obj, list):
        return [_sanitize_ampersands(v) for v in obj]
    if isinstance(obj, dict):
        return {k: _sanitize_ampersands(v) for k, v in obj.items()}
    return obj


def _build_gm_notes(operative: dict, team_data: dict, weapon_rules: dict,
                    selection_groups: list = None, exclusive_sets: dict = None) -> dict:
    """Build GMNotes JSON structure with operative stats."""
    def parse_move(s: str) -> int:
        m = re.search(r"(\d+)", str(s))
        return int(m.group(1)) if m else 6

    def parse_save(s: str) -> int:
        m = re.search(r"(\d+)", str(s))
        return int(m.group(1)) if m else 5

    stats = dict(operative['stats']) if 'stats' in operative else {
        'APL': operative.get('apl', 2),
        'Move': parse_move(operative.get('movement', '6')),
        'Save': parse_save(operative.get('save', '5+')),
        'Wounds': operative.get('wounds', 1)
    }

    # base_size is extracted by content_analysis (e.g. 28 for a 28mm base).
    base_size = operative.get('base_size')
    if base_size is not None and 'stats' not in operative:
        stats['Base'] = base_size

    keywords = ['Operative'] + [_normalize_text(k) for k in operative.get('keywords', [])]

    weapons = []
    weapon_rules_found = {}
    for weapon in operative.get('weapons', []):
        weapon_name = weapon.get('name', '')
        special_rules = weapon.get('special_rules', '')
        kind = _weapon_type(weapon, operative)
        prefix = '[F4641D]M[-]' if kind == 'melee' else '[1E87FF]R[-]'
        full_name = f'{prefix} {weapon_name}'
        weapons.append({
            'name': full_name,
            'plain_name': weapon_name,
            'stats': dict(weapon['stats']) if 'stats' in weapon else {
                'ATK': weapon.get('attacks', ''),
                'HIT': weapon.get('hit', ''),
                'DMG': weapon.get('damage', ''),
                'WR': special_rules
            }
        })
        matched_rules = weapon['weapon_rules'] if 'weapon_rules' in weapon else _match_weapon_rules(special_rules, weapon_rules)
        weapon_rules_found.update(matched_rules)

    abilities = copy.deepcopy(operative.get('abilities', []))
    for ability in operative.get('passive_abilities', []) if 'abilities' not in operative else []:
        name = _normalize_text(ability.get('name', ''))
        text = _normalize_text(ability.get('description', ''))
        if name:
            abilities.append({'name': name, 'text': text})

    actions = copy.deepcopy(operative.get('actions', []))
    for action in operative.get('unique_actions', []) if 'actions' not in operative else []:
        name = _normalize_text(action.get('name', ''))
        text = _normalize_text(action.get('description', ''))
        if name:
            actions.append({'name': name, 'text': text})

    description_lines = [
        f"[D36B3E][[84E680]APL[-] [ffffff]{stats['APL']}[-]] [[84E680]MOVE[-] [ffffff]{stats['Move']}\"[-]]",
        f"[[84E680]SAVE[-] [ffffff]{stats['Save']}+[-]] [[84E680]WOUNDS[-] [ffffff]{stats['Wounds']}[-]][-]"
    ]

    if keywords:
        description_lines.append('[C5C5C5]' + ', '.join(keywords) + '[-]')

    description_lines.append('[31B32B]Weapons[-]')
    for w in weapons:
        description_lines.append(w['name'])
        w_stats = w['stats']
        description_lines.append(
            f"[84E680]ATK[-] {w_stats['ATK']} [84E680]HIT[-] {w_stats['HIT']} [84E680]DMG[-] {w_stats['DMG']}"
        )
        if w_stats['WR']:
            description_lines.append(f"[84E680]WR[-]: {w_stats['WR']}")
        description_lines.append('')

    if abilities:
        description_lines.append('---')
        description_lines.append('[31B32B]Abilities[-]')
        for ab in abilities:
            description_lines.append(f"- [EF8450]{ab['name']}[-]")

    if actions:
        description_lines.append('---')
        description_lines.append('[31B32B]Unique Actions[-]')
        for act in actions:
            description_lines.append(f"- [EF8450]{act['name']}[-]")

    description = '\n'.join(description_lines)

    result = {
        'name': operative.get('name', ''),
        'stats': stats,
        'keywords': keywords,
        'weapons': weapons,
        'abilities': abilities,
        'actions': actions,
        'weapon_rules': weapon_rules_found,
        'description': description
    }

    if 'selection' in operative:
        result['selection'] = copy.deepcopy(operative['selection'])
    elif selection_groups:
        # When no explicit exclusive sets were supplied, derive them from the
        # operative-selection text ("... one option from each ... Or the following
        # option ..."). Only operatives with that "Or" split get exclusive sets;
        # everything else is unchanged.
        if not exclusive_sets:
            osel = team_data.get('operatives_selection') or []
            sel_text = osel[0].get('text', '') if osel else ''
            exclusive_sets = _derive_exclusive_sets(operative.get('name', ''), sel_text, len(selection_groups))
        indexed = _build_selection_for_gmnotes(selection_groups, weapons, exclusive_sets)
        if indexed:
            result['selection'] = indexed

    # Faction-rule upgrades: mounted operatives (CLANBLADE / LEYSTALKER /
    # STONESINGER, etc.) choose N of the "<ARCHETYPE> UPGRADE" faction-rule cards.
    # We match by the operative's archetype keyword against each faction rule's
    # line 2 ("<ARCH> UPGRADE"); line 3 is the upgrade name, the rest is its text.
    upgrade_arches = ("CLANBLADE", "LEYSTALKER", "STONESINGER")
    op_kw_upper = [str(k).upper() for k in operative.get('keywords', [])]
    arch = next((k for k in op_kw_upper if k in upgrade_arches), None)
    if 'upgrades' in operative:
        result['upgrades'] = copy.deepcopy(operative['upgrades'])
    elif arch and not team_data.get('model_data_version'):
        options = []
        for fr in team_data.get('faction_rules', []) or []:
            text = fr.get('text', '') or ''
            lines = [ln.strip() for ln in text.split('\n') if ln.strip()]
            if len(lines) >= 3 and lines[1].upper() == f"{arch} UPGRADE":
                # Drop the leading lore/flavour paragraph (EXODITE upgrades only):
                # keep from where the actual rule text starts.
                body = _strip_exodite_lore(lines[3:], lines[2])
                options.append({
                    'name': lines[2],
                    'text': _normalize_text('\n'.join(body).strip()),
                })
        if len(options) >= 2:
            result['upgrades'] = {'select': 2, 'options': options}

    return result


def _build_select1_lua(rule_name: str, lua_options: str) -> str:
    """Generate Lua for single-choice faction rule (select: 1)."""
    return f'''

-- ===== FACTION RULE: {rule_name.upper()} =====

FACTION_RULE_NAME = "{rule_name}"
FACTION_RULE_OPTIONS = {lua_options}

local frPendingModel = nil
local frPendingPlayerColor = nil
local frSelection = 1

function buildFactionRulePanel()
    local rows = ""

    for i, opt in ipairs(FACTION_RULE_OPTIONS) do
        local isOn = (i == frSelection) and "true" or "false"
        local label = opt.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        rows = rows .. string.format(
            '<Toggle id="fr_%d" isOn="%s" '
            .. 'onValueChanged="onFrToggle" '
            .. 'fontSize="10" textColor="#FFFFFF" colors="#444444|#666666|#333333|#222222" '
            .. 'toggleWidth="16" toggleHeight="16">%s</Toggle>\\n',
            i, isOn, label
        )
    end

    local optionCount = #FACTION_RULE_OPTIONS
    local panelHeight = 70 + optionCount * 22

    return string.format([[
<Panel id="frPanel" active="true"
       width="240" height="%d"
       color="rgba(0,0,0,0.92)"
       padding="6 6 6 6"
       position="0 0 -50"
       rotation="0 0 180"
       allowDragging="true">
  <VerticalLayout spacing="2" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="12" fontStyle="Bold" color="#FF9900"
          alignment="MiddleCenter" preferredHeight="22">]] .. FACTION_RULE_NAME .. [[</Text>
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    %s
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    <HorizontalLayout spacing="4" preferredHeight="24">
      <Button id="frApply" onClick="onFrApply"
              fontSize="10" fontStyle="Bold"
              colors="#2E7D32|#388E3C|#1B5E20|#555555"
              textColor="#FFFFFF">Apply</Button>
      <Button id="frCancel" onClick="onFrCancel"
              fontSize="10"
              colors="#C62828|#D32F2F|#B71C1C|#555555"
              textColor="#FFFFFF">Cancel</Button>
    </HorizontalLayout>
  </VerticalLayout>
</Panel>
]], panelHeight, rows)
end

function onFrToggle(player, value, id)
    local idx = tonumber(id:match("fr_(%d+)"))
    if not idx then return end
    if value == "True" then
        frSelection = idx
        for i = 1, #FACTION_RULE_OPTIONS do
            if i ~= idx then
                self.UI.setAttribute("fr_" .. i, "isOn", "false")
            end
        end
    else
        if frSelection == idx then
            self.UI.setAttribute(id, "isOn", "true")
        end
    end
end

function onFrApply(player, value, id)
    self.UI.setXml("")

    if not frPendingModel then
        broadcastToColor("No model pending.", frPendingPlayerColor or player.color, Color.Red)
        return
    end

    local model = frPendingModel
    local pc = frPendingPlayerColor or player.color

    local msRaw = model.script_state or "{{}}"
    local ok, ms = pcall(function() return JSON.decode(msRaw) end)
    if not ok or not ms then ms = {{}} end
    ms.info = ms.info or {{}}
    ms.info.abilities = ms.info.abilities or {{}}

    local kept = {{}}
    for _, ab in ipairs(ms.info.abilities) do
        local isFactionRule = false
        for _, opt in ipairs(FACTION_RULE_OPTIONS) do
            if ab.name == opt.name or ab.name == opt.name .. " (Primary)" or ab.name == opt.name .. " (Secondary)" then
                isFactionRule = true
                break
            end
        end
        if not isFactionRule then
            table.insert(kept, ab)
        end
    end

    local selected = FACTION_RULE_OPTIONS[frSelection]
    table.insert(kept, {{name = selected.name .. " (Primary)", text = selected.text}})

    ms.info.abilities = kept

    local descLines = {{}}
    local oldDesc = model.getDescription() or ""
    local inFactionSection = false
    for line in oldDesc:gmatch("([^\\n]*)\\n?") do
        if line:find("^%[31B32B%]" .. FACTION_RULE_NAME) then
            inFactionSection = true
        elseif inFactionSection and (line:find("^%[31B32B%]") or line:find("^%-%-%-")) then
            inFactionSection = false
            table.insert(descLines, line)
        elseif not inFactionSection then
            table.insert(descLines, line)
        end
    end

    table.insert(descLines, "---")
    table.insert(descLines, "[31B32B]" .. FACTION_RULE_NAME .. "[-]")
    table.insert(descLines, "- [EF8450]" .. selected.name .. " (Primary)[-]")

    model.setDescription(table.concat(descLines, "\\n"))
    model.script_state = JSON.encode(ms)
    Wait.frames(function() model.reload() end, 5)

    broadcastToColor(string.format("%s applied: %s (Primary)",
        FACTION_RULE_NAME, selected.name), pc, Color.Green)

    frPendingModel = nil
    frPendingPlayerColor = nil
    -- Advance the "Load everything" chain (no-op unless it is active).
    if loadEverythingActive and type(afterFactionRuleLoaded) == "function" then
        afterFactionRuleLoaded(pc)
    end
end

function onFrCancel(player, value, id)
    self.UI.setXml("")
    broadcastToColor(FACTION_RULE_NAME .. " selection cancelled.", frPendingPlayerColor or player.color, Color.White)
    frPendingModel = nil
    frPendingPlayerColor = nil
    if type(cancelLoadEverything) == "function" then cancelLoadEverything() end
end

function applyFactionRule(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end

    frPendingModel = model
    frPendingPlayerColor = playerColor
    frSelection = 1
    self.UI.setXml(buildFactionRulePanel())
    broadcastToColor("Select " .. FACTION_RULE_NAME .. ", then click Apply.", playerColor, Color.Yellow)
end

local frBaseOnLoad = onLoad
function onLoad()
    if frBaseOnLoad then frBaseOnLoad() end
    self.addContextMenuItem("{rule_name}", applyFactionRule)
end

-- ===== END FACTION RULE =====
'''


def _build_select2_lua(rule_name: str, lua_options: str) -> str:
    """Generate Lua for dual-choice faction rule (select: 2, primary + secondary)."""
    return f'''

-- ===== FACTION RULE: {rule_name.upper()} =====

FACTION_RULE_NAME = "{rule_name}"
FACTION_RULE_OPTIONS = {lua_options}

local frPendingModel = nil
local frPendingPlayerColor = nil
local frPrimarySelection = 1
local frSecondarySelection = 2

function buildFactionRulePanel()
    local rows = ""

    rows = rows .. '<Text fontSize="11" fontStyle="Bold" color="#FF6600" '
        .. 'preferredHeight="20" alignment="MiddleLeft">Primary:</Text>\\n'
    for i, opt in ipairs(FACTION_RULE_OPTIONS) do
        local isOn = (i == frPrimarySelection) and "true" or "false"
        local label = opt.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        rows = rows .. string.format(
            '<Toggle id="fr_p_%d" isOn="%s" '
            .. 'onValueChanged="onFrPrimaryToggle" '
            .. 'fontSize="10" textColor="#FFFFFF" colors="#444444|#666666|#333333|#222222" '
            .. 'toggleWidth="16" toggleHeight="16">%s</Toggle>\\n',
            i, isOn, label
        )
    end

    rows = rows .. '<Image color="rgba(255,255,255,0.3)" preferredHeight="1" />\\n'

    rows = rows .. '<Text fontSize="11" fontStyle="Bold" color="#FF6600" '
        .. 'preferredHeight="20" alignment="MiddleLeft">Secondary:</Text>\\n'
    for i, opt in ipairs(FACTION_RULE_OPTIONS) do
        local isOn = (i == frSecondarySelection) and "true" or "false"
        local label = opt.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        rows = rows .. string.format(
            '<Toggle id="fr_s_%d" isOn="%s" '
            .. 'onValueChanged="onFrSecondaryToggle" '
            .. 'fontSize="10" textColor="#FFFFFF" colors="#444444|#666666|#333333|#222222" '
            .. 'toggleWidth="16" toggleHeight="16">%s</Toggle>\\n',
            i, isOn, label
        )
    end

    local optionCount = #FACTION_RULE_OPTIONS
    local panelHeight = 80 + optionCount * 22 * 2 + 40

    return string.format([[
<Panel id="frPanel" active="true"
       width="240" height="%d"
       color="rgba(0,0,0,0.92)"
       padding="6 6 6 6"
       position="0 0 -50"
       rotation="0 0 180"
       allowDragging="true">
  <VerticalLayout spacing="2" childForceExpandWidth="true" childForceExpandHeight="false">
    <Text fontSize="12" fontStyle="Bold" color="#FF9900"
          alignment="MiddleCenter" preferredHeight="22">]] .. FACTION_RULE_NAME .. [[</Text>
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    %s
    <Image color="rgba(255,255,255,0.15)" preferredHeight="1" />
    <HorizontalLayout spacing="4" preferredHeight="24">
      <Button id="frApply" onClick="onFrApply"
              fontSize="10" fontStyle="Bold"
              colors="#2E7D32|#388E3C|#1B5E20|#555555"
              textColor="#FFFFFF">Apply</Button>
      <Button id="frCancel" onClick="onFrCancel"
              fontSize="10"
              colors="#C62828|#D32F2F|#B71C1C|#555555"
              textColor="#FFFFFF">Cancel</Button>
    </HorizontalLayout>
  </VerticalLayout>
</Panel>
]], panelHeight, rows)
end

function onFrPrimaryToggle(player, value, id)
    local idx = tonumber(id:match("fr_p_(%d+)"))
    if not idx then return end
    if value == "True" then
        frPrimarySelection = idx
        for i = 1, #FACTION_RULE_OPTIONS do
            if i ~= idx then
                self.UI.setAttribute("fr_p_" .. i, "isOn", "false")
            end
        end
    else
        if frPrimarySelection == idx then
            self.UI.setAttribute(id, "isOn", "true")
        end
    end
end

function onFrSecondaryToggle(player, value, id)
    local idx = tonumber(id:match("fr_s_(%d+)"))
    if not idx then return end
    if value == "True" then
        frSecondarySelection = idx
        for i = 1, #FACTION_RULE_OPTIONS do
            if i ~= idx then
                self.UI.setAttribute("fr_s_" .. i, "isOn", "false")
            end
        end
    else
        if frSecondarySelection == idx then
            self.UI.setAttribute(id, "isOn", "true")
        end
    end
end

function onFrApply(player, value, id)
    self.UI.setXml("")

    if not frPendingModel then
        broadcastToColor("No model pending.", frPendingPlayerColor or player.color, Color.Red)
        return
    end

    if frPrimarySelection == frSecondarySelection then
        broadcastToColor("Primary and secondary must be different.", frPendingPlayerColor or player.color, Color.Orange)
        self.UI.setXml(buildFactionRulePanel())
        return
    end

    local model = frPendingModel
    local pc = frPendingPlayerColor or player.color

    local msRaw = model.script_state or "{{}}"
    local ok, ms = pcall(function() return JSON.decode(msRaw) end)
    if not ok or not ms then ms = {{}} end
    ms.info = ms.info or {{}}
    ms.info.abilities = ms.info.abilities or {{}}

    local kept = {{}}
    for _, ab in ipairs(ms.info.abilities) do
        local isFactionRule = false
        for _, opt in ipairs(FACTION_RULE_OPTIONS) do
            if ab.name == opt.name or ab.name == opt.name .. " (Primary)" or ab.name == opt.name .. " (Secondary)" then
                isFactionRule = true
                break
            end
        end
        if not isFactionRule then
            table.insert(kept, ab)
        end
    end

    local primary = FACTION_RULE_OPTIONS[frPrimarySelection]
    local secondary = FACTION_RULE_OPTIONS[frSecondarySelection]

    table.insert(kept, {{name = primary.name .. " (Primary)", text = primary.text}})
    table.insert(kept, {{name = secondary.name .. " (Secondary)", text = secondary.text}})

    ms.info.abilities = kept

    local descLines = {{}}
    local oldDesc = model.getDescription() or ""
    local inFactionSection = false
    for line in oldDesc:gmatch("([^\\n]*)\\n?") do
        if line:find("^%[31B32B%]" .. FACTION_RULE_NAME) then
            inFactionSection = true
        elseif inFactionSection and (line:find("^%[31B32B%]") or line:find("^%-%-%-")) then
            inFactionSection = false
            table.insert(descLines, line)
        elseif not inFactionSection then
            table.insert(descLines, line)
        end
    end

    table.insert(descLines, "---")
    table.insert(descLines, "[31B32B]" .. FACTION_RULE_NAME .. "[-]")
    table.insert(descLines, "- [EF8450]" .. primary.name .. " (Primary)[-]")
    table.insert(descLines, "- [EF8450]" .. secondary.name .. " (Secondary)[-]")

    model.setDescription(table.concat(descLines, "\\n"))
    model.script_state = JSON.encode(ms)
    Wait.frames(function() model.reload() end, 5)

    broadcastToColor(string.format("%s applied: %s (Primary) + %s (Secondary)",
        FACTION_RULE_NAME, primary.name, secondary.name), pc, Color.Green)

    frPendingModel = nil
    frPendingPlayerColor = nil
    -- Advance the "Load everything" chain (no-op unless it is active).
    if loadEverythingActive and type(afterFactionRuleLoaded) == "function" then
        afterFactionRuleLoaded(pc)
    end
end

function onFrCancel(player, value, id)
    self.UI.setXml("")
    broadcastToColor(FACTION_RULE_NAME .. " selection cancelled.", frPendingPlayerColor or player.color, Color.White)
    frPendingModel = nil
    frPendingPlayerColor = nil
    if type(cancelLoadEverything) == "function" then cancelLoadEverything() end
end

function applyFactionRule(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end

    frPendingModel = model
    frPendingPlayerColor = playerColor
    frPrimarySelection = 1
    frSecondarySelection = 2
    self.UI.setXml(buildFactionRulePanel())
    broadcastToColor("Select primary and secondary " .. FACTION_RULE_NAME .. ", then click Apply.", playerColor, Color.Yellow)
end

local frBaseOnLoad = onLoad
function onLoad()
    if frBaseOnLoad then frBaseOnLoad() end
    self.addContextMenuItem("{rule_name}", applyFactionRule)
end

-- ===== END FACTION RULE =====
'''


_COUNTER_BLOCK_LUA = r'''-- START <<TAG>> --
-- <<NAME>> counter: its image cycles through its states (right-click up,
-- left-click down). Adds its panel and images through the extender's KT_UI_PARTS.
function <<GETTER>>()
  if not state or not state.<<KEY>> then return "<<DEFAULT_ASSET>>" end
  local v = state.<<KEY>>.current or <<DEFAULT_VALUE>>
  local assets = <<ASSETS_TABLE>>
  return assets[v] or "<<DEFAULT_ASSET>>"
end

function <<CHANGE>>(player, value, id)
  if not state.<<KEY>> then return end
  local current = state.<<KEY>>.current or <<DEFAULT_VALUE>>
  local maxv = state.<<KEY>>.max or <<MAX_VAL>>
  local minv = state.<<KEY>>.min or <<MIN_VAL>><<TP_CAP>>
  if value == "-1" then
    if current > minv then current = current - 1 end
  elseif value == "-2" then
    if current < maxv then current = current + 1 end
  end
  state.<<KEY>>.current = current
  if refreshUI then refreshUI() end
  local labels = <<LABELS>>
  -- The HUD, never the chat: a counter is clicked often.
  if ktHud then ktHud(player.color, {type = <<NAME_STR>>, text = labels[current] or "?", seconds = 3}) end
end<<TP_CODE>>

if KT_UI_PARTS then
  table.insert(KT_UI_PARTS, {
    assets = {
<<ASSET_LINES>>
    },
    xml = function(xml)
      local panel = '<Panel color="#80808000" outline="#FFFF00" outlineSize="3 3" width="45" height="45" offsetXY="<<OFFSET>> -10">'
        .. '<Image id="<<IMAGE_ID>>" image="' .. <<GETTER>>() .. '" preserveAspect="true" rectAlignment="MiddleCenter" onClick="<<CHANGE>>" /></Panel>'
      return (xml:gsub('<HorizontalLayout spacing="3" width="[^"]*" height="30"', function(layout)
        return panel .. "\n    " .. layout
      end, 1))
    end,
  })
end
-- END <<TAG>> --'''

# Added to a counter block with `turning_point`: the counter follows the turning
# point on the base table's scoreboard (339b7f getCurrentRound: the highest
# turning point with initiative entered, 0 before the game starts). Once per
# turning point -- on Ready Operatives (KTUI_ReadyOperative), on a UI refresh, or
# by a check every 3 s (the scoreboard tells no model when the turn changes) --
# the value becomes the turning point (+1 with a bonus keyword), up to max.
# Manual changes go up to turning point + 1. No scoreboard: manual only.
_COUNTER_TP_LUA = r'''

function <<FOLLOW>>_tp()
  local board = getObjectFromGUID("339b7f")
  if board == nil then return nil end
  local ok, round = pcall(function() return board.call("getCurrentRound") end)
  if not ok or type(round) ~= "number" then return nil end
  return math.max(1, round)
end

function <<FOLLOW>>_cap()
  local tp = <<FOLLOW>>_tp()
  return tp and tp + 1
end

function <<FOLLOW>>()
  local counter = state and state.<<KEY>>
  if not counter then return false end
  local tp = <<FOLLOW>>_tp()
  if not tp or counter.tp == tp then return false end
  local bonus = 0
  for _, keyword in ipairs((state.info or {}).categories or {}) do
    if (<<BONUS_SET>>)[tostring(keyword):upper()] then bonus = 1 end
  end
  counter.tp = tp
  counter.current = math.min(counter.max or <<MAX_VAL>>, tp + bonus)
  return true
end

local <<FOLLOW>>_ready = KTUI_ReadyOperative
function KTUI_ReadyOperative(...)
  local changed = <<FOLLOW>>()
  local result = <<FOLLOW>>_ready and <<FOLLOW>>_ready(...)
  if changed and refreshUI then refreshUI() end
  return result
end

local <<FOLLOW>>_refresh = refreshUI
function refreshUI(...)
  <<FOLLOW>>()
  if <<FOLLOW>>_refresh then return <<FOLLOW>>_refresh(...) end
end

-- The turning point changes on the scoreboard, which tells no model: check it
-- every few seconds (one call to the scoreboard; the UI only on a change).
Wait.time(function()
  if <<FOLLOW>>() and refreshUI then refreshUI() end
end, 3, -1)'''


# Lua shared by the counter installers (cards + command node): replace a tagged
# block, and clean up counters older builds wrote INTO the extender script.
_COUNTER_HELPERS_LUA = r'''
-- A tagged block runs from its "-- START NAME" line to its "-- END NAME" line.
function ocFindMarker(s, marker, from)
    local i = from or 1
    while true do
        local a, b = s:find(marker, i, true)
        if not a then return nil end
        local c = s:sub(b + 1, b + 1)
        if c == "" or c == " " or c == "\n" or c == "\r" then return a, b end
        i = b + 1
    end
end

function ocRemoveBlock(s, name)
    while true do
        local a = ocFindMarker(s, "-- START " .. name)
        if not a then return s end
        local _, e = ocFindMarker(s, "-- END " .. name, a)
        if not e then return s:sub(1, a - 1) end
        local nl = s:find("\n", e, true)
        s = s:sub(1, a - 1) .. (nl and s:sub(nl + 1) or "")
    end
end

-- Older builds wrote counters into the extender script: a <Panel> around the
-- counter image, asset lines and helper functions between markers.
function ocStrip(s, a, b)
    while true do
        local i = s:find(a, 1, true)
        if not i then break end
        local j = s:find(b, i, true)
        if not j then return s:sub(1, i - 1) end
        s = s:sub(1, i - 1) .. s:sub(j + #b)
    end
    return s
end

function ocStripPanelById(s, id)
    while true do
        local idpos = s:find(id, 1, true)
        if not idpos then break end
        local ps, from = nil, 1
        while true do
            local p = s:find("<Panel", from, true)
            if not p or p > idpos then break end
            ps, from = p, p + 1
        end
        local pe = s:find("</Panel>", idpos, true)
        if not ps or not pe then break end
        s = s:sub(1, ps - 1) .. s:sub(pe + 8)
    end
    return s
end

function ocStripLines(s, sub)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not line:find(sub, 1, true) then out[#out + 1] = line end
    end
    return table.concat(out, "\n")
end

function ocAppendBlock(s, block)
    return (s:gsub("%s+$", "")) .. "\n\n" .. block .. "\n"
end
'''


_OPERATIVE_COUNTER_LUA_TEMPLATE = r'''

-- ===== OPERATIVE COUNTER: <<NAME_UPPER>> =====

OC_NAME = "<<NAME>>"
OC_INIT_VALUE = <<INIT_VALUE>>
OC_MIN_VAL = <<MIN_VAL>>
OC_MAX_VAL = <<MAX_VAL>>
OC_BLOCK_NAME = "<<TAG>>"
OC_BLOCK = <<BLOCK>>
<<HELPERS>>
function addOperativeCounterToModel(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end

    local modelLua = model.getLuaScript() or ""
    if modelLua == "" then
        broadcastToColor("Model has no Lua script (not a KTUI model?).", playerColor, Color.Red)
        return
    end
    if not modelLua:find("KT_UI_PARTS", 1, true) then
        broadcastToColor("Use Load stats first: this model's script is too old for counters.", playerColor, Color.Orange)
        return
    end

    local existed = ocFindMarker(modelLua, "-- START " .. OC_BLOCK_NAME) ~= nil
        or modelLua:find('id="ktcnid-status-operative-counter"', 1, true) ~= nil

    -- Replace this counter's block, after removing a copy an older build wrote
    -- into the extender script.
    modelLua = ocRemoveBlock(modelLua, OC_BLOCK_NAME)
    modelLua = ocStripPanelById(modelLua, 'id="ktcnid-status-operative-counter"')
    modelLua = ocStripLines(modelLua, 'name="oc_asset_')
    modelLua = ocStrip(modelLua, "--OC1_HELP:START", "--OC1_HELP:END")
    modelLua = ocAppendBlock(modelLua, OC_BLOCK)

    local modelState = model.script_state or "{}"
    local ok, mState = pcall(function() return JSON.decode(modelState) end)
    if not ok or not mState then mState = {} end
    local prev = mState.operative_counter
    local cur = (prev and prev.current) or OC_INIT_VALUE
    if cur < OC_MIN_VAL then cur = OC_MIN_VAL end
    if cur > OC_MAX_VAL then cur = OC_MAX_VAL end
    mState.operative_counter = { name = OC_NAME, current = cur, min = OC_MIN_VAL, max = OC_MAX_VAL }
    model.script_state = JSON.encode(mState)

    local written, why = writeModelScript(model, modelLua)
    if not written then
        broadcastToColor(why, playerColor, Color.Orange)
        return
    end
    Wait.frames(function() model.reload() end, 10)

    if existed then
        broadcastToColor("Updated " .. OC_NAME .. " counter.", playerColor, Color.Green)
    else
        broadcastToColor("Added " .. OC_NAME .. " counter to model!", playerColor, Color.Green)
    end
end

local ocBaseOnLoad = onLoad
function onLoad()
    if ocBaseOnLoad then ocBaseOnLoad() end
    self.addContextMenuItem("Add " .. OC_NAME, addOperativeCounterToModel)
end

-- ===== END OPERATIVE COUNTER =====
'''


def _lua_long(text: str) -> str:
    eq = "="
    while f"]{eq}]" in text:
        eq += "="
    return f"[{eq}[\n{text}]{eq}]"


def _counter_block(*, name: str, slug: str, single: bool, states: list, min_val: int, max_val: int,
                   default_val: int, asset_base: str, offset_x, turning_point: Optional[dict] = None) -> str:
    # One operative counter as a tagged block (KT_COUNTER_<SLUG>): its getter /
    # click handler and its panel + images, added through the extender's
    # KT_UI_PARTS. The single (operative_counter) and multi
    # (operative_counter_<slug>) forms keep their state keys and ids.
    # turning_point ({bonus_keywords: [...]}) makes the counter follow the turning
    # point on the base table's scoreboard (see _COUNTER_TP_LUA).
    def lua_str(s: str) -> str:
        return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'

    def asset_name(v: int) -> str:
        return f"oc_asset_{v}" if single else f"oc_{slug}_asset_{v}"

    suffix = "" if single else f"_{slug}"
    values = [int(s["value"]) for s in states]
    default_val = default_val if default_val in values else values[0]
    tp_cap = tp_code = ""
    if turning_point is not None:
        follow = f"ktCounterFollowTp{suffix}"
        bonus = "{" + ", ".join(f"[{lua_str(str(k).upper())}]=true"
                                for k in turning_point.get("bonus_keywords") or []) + "}"
        tp_cap = (f"\n  local tpCap = {follow}_cap()\n"
                  "  if tpCap and tpCap < maxv then maxv = tpCap end")
        tp_code = _COUNTER_TP_LUA.replace("<<FOLLOW>>", follow).replace("<<BONUS_SET>>", bonus)
    replacements = {
        "<<TP_CAP>>": tp_cap,
        "<<TP_CODE>>": tp_code,
        "<<TAG>>": f"KT_COUNTER_{slug.upper()}",
        "<<NAME>>": name,
        "<<KEY>>": f"operative_counter{suffix}",
        "<<GETTER>>": f"getOperativeCounterImage{suffix}",
        "<<CHANGE>>": f"change_operative_counter{suffix}",
        "<<IMAGE_ID>>": "ktcnid-status-operative-counter" if single else f"ktcnid-status-oc-{slug}",
        "<<DEFAULT_ASSET>>": asset_name(default_val),
        "<<DEFAULT_VALUE>>": str(default_val),
        "<<MIN_VAL>>": str(min_val),
        "<<MAX_VAL>>": str(max_val),
        "<<ASSETS_TABLE>>": "{" + ", ".join(f'[{v}]="{asset_name(v)}"' for v in values) + "}",
        "<<LABELS>>": "{" + ", ".join(f'[{int(s["value"])}]={lua_str(s.get("label", ""))}' for s in states) + "}",
        "<<NAME_STR>>": lua_str(name),
        "<<OFFSET>>": str(offset_x),
        "<<ASSET_LINES>>": "\n".join(
            f'      {{name="{asset_name(int(s["value"]))}", url=[=[{asset_base}/{s.get("token", "")}]=]}},'
            for s in states),
    }
    block = _COUNTER_BLOCK_LUA
    for key, value in replacements.items():
        block = block.replace(key, value)
    return block


def _operative_matches_counter(operative: dict, applies) -> bool:
    if applies in (None, "all", True):
        return True
    if isinstance(applies, str):
        applies = [applies]
    if not isinstance(applies, list):
        return False
    op_kw = {kw.upper() for kw in operative.get('keywords', [])}
    return any(kw.upper() in op_kw for kw in applies)


def _apply_generated_counter_states(cfg: dict) -> dict:
    """If ``cfg`` is a generated counter (a ``generate`` block, no explicit
    ``states``), return a copy with synthesized states pointing at the counters
    subfolder; otherwise return ``cfg`` unchanged. The images themselves are
    produced by extract_tokens."""
    from ..utils.counter_tokens import generated_counter_states
    states = generated_counter_states(cfg)
    if states is None:
        return cfg
    out = dict(cfg)
    out['states'] = states
    return out


def _build_operative_counter_lua(team: str, counter_cfg: dict, url_branch: str) -> str:
    """Generate Lua that adds a left/right-click cycling image counter to a model
    placed on the card, as the tagged block KT_COUNTER_<SLUG>."""
    name = str(counter_cfg.get('name', 'Counter'))
    min_val = int(counter_cfg.get('min', 0))
    max_val = int(counter_cfg.get('max', 1))
    raw_states = counter_cfg.get('states') or []
    states = sorted(raw_states, key=lambda s: int(s.get('value', 0)))
    if not states:
        return ""
    default_value = int(states[0]["value"])
    block = _counter_block(
        name=name, slug=_oc_slug(name), single=True, states=states, min_val=min_val, max_val=max_val,
        default_val=default_value, offset_x=0, turning_point=counter_cfg.get('turning_point'),
        asset_base=f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{url_branch}/output/{team}/tokens",
    )
    return (
        _OPERATIVE_COUNTER_LUA_TEMPLATE
        .replace("<<NAME_UPPER>>", name.upper())
        .replace("<<NAME>>", name)
        .replace("<<INIT_VALUE>>", str(default_value))
        .replace("<<MIN_VAL>>", str(min_val))
        .replace("<<MAX_VAL>>", str(max_val))
        .replace("<<TAG>>", f"KT_COUNTER_{_oc_slug(name).upper()}")
        .replace("<<HELPERS>>", _COUNTER_HELPERS_LUA)
        .replace("<<BLOCK>>", _lua_long(block))
    )


def _oc_slug(name: str) -> str:
    """Stable identifier suffix for a counter (unique Lua names / panel ids)."""
    s = re.sub(r'[^a-z0-9]+', '_', str(name).lower()).strip('_')
    return s or 'counter'


_MULTI_COUNTER_WRAPPER = r'''

-- ===== OPERATIVE COUNTERS =====

MOC_MENU_LABEL = "<<MENU_LABEL>>"
<<HELPERS>>
function addOperativeCountersToModel(playerColor)
    local model = findModelOnCard()
    if model == nil then
        broadcastToColor("Place a KTUIMini model on this card first.", playerColor, Color.Orange)
        return
    end
    local modelLua = model.getLuaScript() or ""
    if modelLua == "" then
        broadcastToColor("Model has no Lua script (not a KTUI model?).", playerColor, Color.Red)
        return
    end
    if not modelLua:find("KT_UI_PARTS", 1, true) then
        broadcastToColor("Use Load stats first: this model's script is too old for counters.", playerColor, Color.Orange)
        return
    end
    local modelState = model.script_state or "{}"
    local okS, mState = pcall(function() return JSON.decode(modelState) end)
    if not okS or not mState then mState = {} end
    local added = {}
    local updated = false

<<LOCAL_DEFS>>
<<INJECT_BLOCKS>>
    if #added == 0 then
        broadcastToColor("No counters to apply for this operative.", playerColor, Color.White)
        return
    end
    model.script_state = JSON.encode(mState)
    local written, why = writeModelScript(model, modelLua)
    if not written then
        broadcastToColor(why, playerColor, Color.Orange)
        return
    end
    Wait.frames(function() model.reload() end, 10)
    local verb = updated and "Updated: " or "Added: "
    broadcastToColor(verb .. table.concat(added, ", "), playerColor, Color.Green)
end

local mocBaseOnLoad = onLoad
function onLoad()
    if mocBaseOnLoad then mocBaseOnLoad() end
    self.addContextMenuItem(MOC_MENU_LABEL, addOperativeCountersToModel)
end

-- ===== END OPERATIVE COUNTERS =====
'''


def _counter_asset_base(team: str, url_branch: str, cfg: dict) -> str:
    """Asset base URL for a counter's token images.

    GENERATED counters (a ``generate`` block) reference images that only exist on
    the current feature branch until the PR lands on main; ``KT_COUNTER_ASSET_BRANCH``
    can point just those URLs at a testing branch. Hand-authored counter tokens
    (already published on main) always use ``url_branch``. Defaults to ``url_branch``
    so normal runs are unaffected.
    """
    branch = url_branch
    if cfg.get('generate'):
        branch = os.environ.get("KT_COUNTER_ASSET_BRANCH", url_branch)
    return f"https://raw.githubusercontent.com/Wen-Qualtu/kt-datacards/{branch}/output/{team}/tokens"


def _build_operative_counters_lua(team: str, counters: list, url_branch: str, menu_label: str,
                                filter_keywords: bool = False) -> str:
    """Generate Lua adding one or more left/right-click cycling image counters to
    the model on the card, exposed via a single context-menu item. Each counter
    is its own tagged block (KT_COUNTER_<SLUG>) with unique state key / handlers /
    panel id / assets, so several coexist. Panels are auto-positioned side by
    side (a single counter ends up centred). Right-click = up, left = down.
    """
    def lua_str(s: str) -> str:
        return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'

    prepared = []
    for cfg in counters:
        raw_states = cfg.get('states') or []
        if not raw_states:
            continue
        states = sorted(raw_states, key=lambda s: int(s.get('value', 0)))
        prepared.append((cfg, states))

    n = len(prepared)
    if n == 0:
        return ""

    local_defs = []
    inject_blocks = []
    if filter_keywords:
        local_defs.append("    local counterCount, counterPosition = 0, 0\n")
        for cfg, _ in prepared:
            slug = _oc_slug(str(cfg.get('name', 'Counter')))
            applies = cfg.get('applies_to', 'all')
            if applies in (None, 'all', True):
                condition = "true"
            else:
                keywords = [applies] if isinstance(applies, str) else (applies or [])
                conditions = [f"keyword:upper() == {lua_str(str(keyword).upper())}" for keyword in keywords]
                condition = " or ".join(conditions) or "false"
            local_defs.append(f"    local counterEnabled_{slug} = {str(condition == 'true').lower()}\n"
                              "    for _, keyword in ipairs((mState.info or {}).categories or {}) do\n"
                              f"        if {condition} then counterEnabled_{slug} = true end\n"
                              "    end\n"
                              f"    if counterEnabled_{slug} then counterCount = counterCount + 1 end\n")
    for i, (cfg, states) in enumerate(prepared):
        name = str(cfg.get('name', 'Counter'))
        slug = _oc_slug(name)
        tag = f"KT_COUNTER_{slug.upper()}"
        min_val = int(cfg.get('min', int(states[0]['value'])))
        max_val = int(cfg.get('max', int(states[-1]['value'])))
        init_val = int(cfg.get('init', int(states[0]['value'])))
        offx = round((i - (n - 1) / 2) * 50)
        block = _counter_block(
            name=name, slug=slug, single=False, states=states, min_val=min_val, max_val=max_val,
            default_val=init_val, offset_x=offx, asset_base=_counter_asset_base(team, url_branch, cfg),
            turning_point=cfg.get('turning_point'),
        )
        local_defs.append(f"    local block_{slug} = {_lua_long(block)}\n")
        inject_blocks.append(
            f'    -- {name}: replace its block (and a copy an older build wrote into the script).\n'
            f'    if mState.operative_counter_{slug} ~= nil or ocFindMarker(modelLua, "-- START {tag}")\n'
            f'        or modelLua:find(\'id="ktcnid-status-oc-{slug}"\', 1, true) then updated = true end\n'
            f'    modelLua = ocRemoveBlock(modelLua, "{tag}")\n'
            f'    modelLua = ocStripPanelById(modelLua, \'id="ktcnid-status-oc-{slug}"\')\n'
            f'    modelLua = ocStripLines(modelLua, \'name="oc_{slug}_asset_\')\n'
            f'    modelLua = ocStrip(modelLua, "--OC_HELP:{slug}:START", "--OC_HELP:{slug}:END")\n'
            f'    modelLua = ocAppendBlock(modelLua, block_{slug})\n'
            f'    do\n'
            f'        local prev = mState.operative_counter_{slug}\n'
            f'        local cur = (prev and prev.current) or {init_val}\n'
            f'        if cur < {min_val} then cur = {min_val} end\n'
            f'        if cur > {max_val} then cur = {max_val} end\n'
            f'        mState.operative_counter_{slug} = {{name={lua_str(name)}, current=cur, min={min_val}, max={max_val}}}\n'
            f'    end\n'
            f'    table.insert(added, {lua_str(name)})\n'
        )

    if filter_keywords:
        inject_blocks = [
            f"    if counterEnabled_{_oc_slug(str(cfg.get('name', 'Counter')))} then\n"
            f"        block_{_oc_slug(str(cfg.get('name', 'Counter')))} = "
            f"block_{_oc_slug(str(cfg.get('name', 'Counter')))}:gsub('offsetXY=\"[^\"]+\"', "
            "'offsetXY=\"' .. tostring((counterPosition - (counterCount - 1) / 2) * 50) .. ' -10\"', 1)\n"
            "        counterPosition = counterPosition + 1\n" + block + "    end\n"
            for (cfg, _), block in zip(prepared, inject_blocks)
        ]
    return (
        _MULTI_COUNTER_WRAPPER
        .replace("<<MENU_LABEL>>", str(menu_label).replace('\\', '\\\\').replace('"', '\\"'))
        .replace("<<HELPERS>>", _COUNTER_HELPERS_LUA)
        .replace("<<LOCAL_DEFS>>", "\n".join(local_defs))
        .replace("<<INJECT_BLOCKS>>", "\n".join(inject_blocks))
    )


def _get_faction_rule_code(team: str, team_data: dict, operative: dict, team_config: dict) -> str:
    """Generate faction rule Lua code if applicable, using inline Lua builders."""
    team_info = team_config.get('teams', {}).get(team, {})

    # Multiple operative counters (list) take precedence: filter to those that
    # apply to this operative and inject them via a single menu item.
    counters_cfg = team_info.get('operative_counters')
    if counters_cfg:
        applicable = [
            _apply_generated_counter_states(c) for c in counters_cfg
            if _operative_matches_counter(operative, c.get('applies_to', 'all'))
        ]
        if applicable:
            menu_label = team_info.get('operative_counters_menu', 'Add Counters')
            counters_lua = _build_operative_counters_lua(team, applicable, URL_BRANCH, menu_label)
            if counters_lua:
                return counters_lua

    # Single operative counter takes precedence over standard faction_rule popup UI
    counter_cfg = team_info.get('operative_counter')
    if counter_cfg and _operative_matches_counter(operative, counter_cfg.get('operatives', 'all')):
        counter_lua = _build_operative_counter_lua(team, counter_cfg, URL_BRANCH)
        if counter_lua:
            return counter_lua

    rule_cfg = team_info.get('faction_rule')
    if not rule_cfg:
        return ""

    faction_rules = team_data.get('faction_rules', [])
    if not faction_rules:
        return ""

    # Check applies_to keyword filter
    applies_to = rule_cfg.get('applies_to')
    if applies_to:
        op_keywords = [kw.upper() for kw in operative.get('keywords', [])]
        if not any(kw.upper() in op_keywords for kw in applies_to):
            return ""

    # Optional explicit options override from team-config.
    options_override = rule_cfg.get('options')
    if options_override:
        rule_name = rule_cfg.get('name', 'Faction Rule')
        options = options_override

        # Build lookup of extracted option text by normalized name, so config
        # options inherit text from the PDF extraction (step 3) without
        # requiring rule text to be hand-maintained in YAML.
        extracted_text_by_name: dict[str, str] = {}
        for r in faction_rules:
            for o in (r.get('options') or []):
                key = (o.get('name') or '').strip().lower()
                txt = (o.get('text') or '').strip()
                if key and txt and key not in extracted_text_by_name:
                    extracted_text_by_name[key] = txt

        lua_options = "{\n"
        for opt in options:
            opt_name = opt.get('name', '')
            text = opt.get('text') or extracted_text_by_name.get(opt_name.strip().lower(), '')
            # `rule`: the option's rule on the card (a Mark of Chaos's god -> its rule).
            linked = opt.get('rule')
            if not text and linked and extracted_text_by_name.get(linked.strip().lower()):
                text = f"{linked}: {extracted_text_by_name[linked.strip().lower()]}"
            name_esc = opt_name.replace('"', '\\"')
            text_esc = text.replace('\\', '\\\\').replace('"', '\\"').replace("'", "\\'").replace('\n', '\\n')
            lua_options += f'    {{name = "{name_esc}", text = "{text_esc}"}},\n'
        lua_options += "}"

        select_count = rule_cfg.get('select', 2)
        operative_select_count = rule_cfg.get('operative_select_count')
        if operative_select_count:
            op_keywords = [kw.upper() for kw in operative.get('keywords', [])]
            for kw in op_keywords:
                if kw.upper() in operative_select_count:
                    select_count = operative_select_count[kw.upper()]
                    break

        if select_count == 1:
            return _build_select1_lua(rule_name, lua_options)
        return _build_select2_lua(rule_name, lua_options)

    # Find the rule entry with options
    rule_entry = next((r for r in faction_rules if r.get('options')), None)
    if not rule_entry:
        return ""

    # Use canonical rule name from team-config (proper casing), fall back to extracted name
    rule_name = rule_cfg.get('name', rule_entry['name'])
    options = rule_entry['options']

    # Build Lua table literal for options
    lua_options = "{\n"
    for opt in options:
        name_esc = opt.get('name', '').replace('"', '\\"')
        text_esc = opt.get('text', '').replace('\\', '\\\\').replace('"', '\\"').replace("'", "\\'").replace('\n', '\\n')
        lua_options += f'    {{name = "{name_esc}", text = "{text_esc}"}},\n'
    lua_options += "}"

    # Determine select count (support per-operative overrides)
    select_count = rule_cfg.get('select', 2)
    operative_select_count = rule_cfg.get('operative_select_count')
    if operative_select_count:
        op_keywords = [kw.upper() for kw in operative.get('keywords', [])]
        for kw in op_keywords:
            if kw.upper() in operative_select_count:
                select_count = operative_select_count[kw.upper()]
                break

    if select_count == 1:
        return _build_select1_lua(rule_name, lua_options)
    else:
        return _build_select2_lua(rule_name, lua_options)


def _update_bag_timestamp(tts_data: dict) -> None:
    """Update lastCardUpdate in the top-level bag's LuaScriptState."""
    obj = tts_data.get("ObjectStates", [{}])[0]
    lss = obj.get("LuaScriptState", "")
    try:
        state = json.loads(lss) if lss else {}
    except (json.JSONDecodeError, TypeError):
        state = {}
    
    # Use UTC to stay consistent with box.modified (file mtime in UTC) in
    # team-urls.json, so the in-game up-to-date comparison isn't skewed by the
    # generating machine's local timezone. Stamped a few seconds ahead: the box
    # file is written AFTER this, and its mtime crossing into the next second
    # made the box look newer than the bag (TTS update loop).
    stamp = datetime.now(timezone.utc) + timedelta(seconds=5)
    state["lastCardUpdate"] = stamp.strftime("%Y-%m-%dT%H:%M:%S")
    obj["LuaScriptState"] = json.dumps(state)


def save_individual_card_json(card_obj: dict, team_name: str, card_type: str, card_index: int, output_dir: Path) -> tuple:
    """
    Save individual card JSON to tts_objects/cards/{card_type}/.
    
    Args:
        card_obj: Single card TTS object
        team_name: Team slug
        card_type: Card type (datacards, equipment, etc.)
        card_index: Card index for filename (fallback)
        output_dir: output directory
    
    Returns:
        (file_path, modification_timestamp)
    """
    import os
    
    # Create card type subdirectory
    card_type_dir = output_dir / team_name / 'tts_objects' / 'cards' / card_type
    card_type_dir.mkdir(parents=True, exist_ok=True)
    
    # Use card nickname for filename, fallback to index
    card_nickname = card_obj.get('Nickname', f'card-{card_index:03d}')
    # Sanitize filename (lowercase, replace spaces with hyphens)
    safe_name = card_nickname.lower().replace(' ', '-').replace('/', '-').replace('\\', '-')
    filename = f"{safe_name}.json"
    file_path = card_type_dir / filename
    
    # Save JSON
    with open(file_path, 'w', encoding='utf-8') as f:
        json.dump(card_obj, f, indent=2)
    
    # Get modification time
    file_mtime = os.path.getmtime(file_path)
    timestamp = datetime.fromtimestamp(file_mtime).strftime('%Y-%m-%dT%H:%M:%S')
    
    return file_path, timestamp


def _prune_stale_individual_card_jsons(cards_root: Path, expected_paths: set[Path]) -> list[Path]:
    expected = {path.resolve() for path in expected_paths}
    if not cards_root.exists():
        return []
    stale = [path for path in cards_root.rglob("*.json") if path.resolve() not in expected]
    for path in stale:
        path.unlink()
    return stale


def save_individual_token_json(token_obj: dict, team_name: str, token_index: int, output_dir: Path) -> tuple:
    """
    Save individual token JSON to tts_objects/tokens/.
    
    Args:
        token_obj: Single token TTS object
        team_name: Team slug
        token_index: Token index for filename (fallback)
        output_dir: output directory
    
    Returns:
        (file_path, modification_timestamp)
    """
    import os
    
    # Create tokens subdirectory
    tokens_dir = output_dir / team_name / 'tts_objects' / 'tokens'
    tokens_dir.mkdir(parents=True, exist_ok=True)
    
    # Use token nickname for filename, fallback to index
    token_nickname = token_obj.get('Nickname', f'token-{token_index:03d}')
    # Sanitize filename (lowercase, replace spaces with hyphens)
    safe_name = token_nickname.lower().replace(' ', '-').replace('/', '-').replace('\\', '-')
    filename = f"{safe_name}.json"
    file_path = tokens_dir / filename
    
    # Save JSON
    with open(file_path, 'w', encoding='utf-8') as f:
        json.dump(token_obj, f, indent=2)
    
    # Get modification time
    file_mtime = os.path.getmtime(file_path)
    timestamp = datetime.fromtimestamp(file_mtime).strftime('%Y-%m-%dT%H:%M:%S')
    
    return file_path, timestamp


def generate_team_tts_object(team_name: str, cards: list, lua_script: str, box_description: str, single_object_updater_script: str, texture_url: str,
                            mesh_url: str, config_dir: Path, output_dir: Path, repo_branch: str = URL_BRANCH):
    """Generate TTS object for a single team"""
    # Extract faction from first card's URL
    faction = None
    if cards:
        first_url = cards[0].get('url', '')
        if '/output/' in first_url:
            parts = first_url.split('/output/')[1].split('/')
            if len(parts) > 0:
                faction = parts[0]
    
    # Group cards by type
    cards_by_type = defaultdict(list)
    for card in cards:
        cards_by_type[card['type']].append(card)
    
    # Extract markertoken cards from faction-rules
    if 'faction-rules' in cards_by_type:
        markertoken_cards = [c for c in cards_by_type['faction-rules'] if 'markertoken' in c['name'].lower()]
        faction_rules_cards = [c for c in cards_by_type['faction-rules'] if 'markertoken' not in c['name'].lower()]
        
        if markertoken_cards:
            cards_by_type['markertokens'] = markertoken_cards
        cards_by_type['faction-rules'] = faction_rules_cards
    
    # Build contained objects
    contained_objects = []
    deck_id_counter = 1000
    type_order = ['operative-selection', 'faction-rules', 'token-guide', 'markertokens', 'datacards', 'equipment', 'firefight-ploys', 'strategy-ploys']
    
    # Add token bag if tokens exist for this team
    sample_url = cards[0]['url'] if cards else None
    token_bag, token_timestamp = load_token_bag(team_name, faction, sample_url, config_dir, output_dir, single_object_updater_script)
    if token_bag:
        contained_objects.append(token_bag)
        logger.info(f"Added token bag for {team_name}")

    for dice_obj in load_dice_objects(team_name, sample_url, output_dir, repo_branch):
        contained_objects.append(dice_obj)

    written_card_jsons = set()
    card_scripts = _card_scripts(team_name, config_dir)
    for card_type in type_order:
        if card_type not in cards_by_type:
            continue
        
        type_cards = cards_by_type[card_type]
        
        # Group cards by base name (without _front/_back suffix)
        card_groups = defaultdict(lambda: {'front': None, 'back': None})
        
        for card in type_cards:
            name = card['name']
            url = card['url']
            
            if name.endswith('_front'):
                base_name = name[:-6]
                card_groups[base_name]['front'] = url
            elif name.endswith('_back'):
                base_name = name[:-5]
                card_groups[base_name]['back'] = url
        
        # Prepare cards data
        type_cards_data = []
        for card_name, urls in sorted(card_groups.items()):
            front_url = urls['front']
            back_url = urls['back'] or front_url
            
            if not front_url:
                continue
            
            type_cards_data.append({
                'name': card_name,
                'front': front_url,
                'back': back_url
            })
        
        # Create deck or single card
        team_tag = f"_{team_name.replace('-', '_').title().replace('_', ' ')}"
        
        if len(type_cards_data) == 1:
            card_data = type_cards_data[0]
            
            # Transform card name to match production format
            card_name = card_data['name']
            if card_type == 'operative-selection':
                card_name = f"{team_name}-operatives"
            elif card_type == 'token-guide':
                card_name = f"{team_name}-markertoken-guide"
            
            card_obj = create_single_card(
                card_name,
                card_data['front'],
                card_data['back'],
                team_tag,
                str(deck_id_counter),
                card_type,
                single_object_updater_script,
            )
            _add_card_scripts(card_obj, card_scripts)
            
            # Save individual card JSON
            card_json, _ = save_individual_card_json(card_obj, team_name, card_type, 1, output_dir)
            written_card_jsons.add(card_json)
            
            contained_objects.append(card_obj)
            deck_id_counter += 1
        elif len(type_cards_data) > 1:
            type_nickname = card_type.replace('-', ' ').title()
            deck_obj = create_deck(type_nickname, team_tag, type_cards_data, deck_id_counter, card_type, single_object_updater_script)
            _add_card_scripts(deck_obj, card_scripts)
            
            # Save individual card JSONs from deck
            for idx, card_obj in enumerate(deck_obj['ContainedObjects'], start=1):
                card_json, _ = save_individual_card_json(card_obj, team_name, card_type, idx, output_dir)
                written_card_jsons.add(card_json)
            
            contained_objects.append(deck_obj)
            deck_id_counter += len(type_cards_data)

    stale_card_jsons = _prune_stale_individual_card_jsons(
        output_dir / team_name / 'tts_objects' / 'cards', written_card_jsons
    )
    if stale_card_jsons:
        logger.info(f"  Removed {len(stale_card_jsons)} stale individual card JSONs for {team_name}")
    
    # Create the bag
    team_display_name = team_name.replace('-', ' ').title()
    team_tag = f"_{team_name.replace('-', '_').title().replace('_', ' ')}"
    
    # Get output file path
    team_output_dir = output_dir / team_name / 'tts_objects'
    team_output_dir.mkdir(parents=True, exist_ok=True)
    # Single output: bare {Team}.json (clean Custom_Model_Bag).
    clean_file = team_output_dir / f"{team_display_name}.json"
    
    # Create bag with placeholder timestamp
    import os
    placeholder_timestamp = "2000-01-01T00:00:00"
    placeholder_token_timestamp = ""
    
    bag_obj = create_bag(
        team_display_name,
        team_tag,
        contained_objects,
        lua_script,
        texture_url,
        mesh_url,
        faction,
        placeholder_timestamp,
        placeholder_token_timestamp,
        box_description,
        repo_branch,
    )
    
    # Initial write to establish file mtime (used as the canonical timestamp
    # baked into LuaScriptState below). Only writes the clean file — wrapper
    # is regenerated on the final pass. Capture the prior generation's bytes
    # first so write_team_box_files can byte-stably preserve unchanged content.
    clean_prior_bytes: bytes | None = None
    clean_prior_mtime: float | None = None
    if clean_file.exists():
        try:
            clean_prior_bytes = clean_file.read_bytes()
            clean_prior_mtime = clean_file.stat().st_mtime
        except OSError:
            clean_prior_bytes = None
    with open(clean_file, 'w', encoding='utf-8') as f:
        json.dump(_bare_from_wrapper(bag_obj), f, indent=2)

    # Get actual file timestamp
    file_mtime = os.path.getmtime(clean_file)
    actual_timestamp = datetime.fromtimestamp(file_mtime).strftime('%Y-%m-%dT%H:%M:%S')

    # Mirror MeshURL → ColliderURL (URLs already have correct per-file ?v= timestamps)
    def mirror_collider_urls(obj):
        if isinstance(obj, dict):
            for key, value in obj.items():
                if key == 'MeshURL' and isinstance(value, str) and value:
                    obj['ColliderURL'] = value
                else:
                    mirror_collider_urls(value)
        elif isinstance(obj, list):
            for item in obj:
                mirror_collider_urls(item)

    mirror_collider_urls(bag_obj)

    # Recreate bag with actual timestamp
    bag_obj = create_bag(
        team_display_name,
        team_tag,
        contained_objects,
        lua_script,
        texture_url,
        mesh_url,
        faction,
        actual_timestamp,
        token_timestamp or "",
        box_description,
        repo_branch,
    )

    # Apply collider mirroring again
    mirror_collider_urls(bag_obj)
    
    # Embed datacard stats (optional - skips if no team data)
    embed_datacard_stats(bag_obj, team_name, output_dir, config_dir, single_object_updater_script)
    
    # Write final version: clean bare box.
    write_team_box_files(
        bag_obj, team_output_dir, team_display_name,
        clean_prior_bytes=clean_prior_bytes, clean_prior_mtime=clean_prior_mtime,
    )


def generate_all_tts_objects(urls_data: list, config_dir: Path, output_dir: Path, team_filter: list = None, repo_branch: str = URL_BRANCH) -> int:
    """Generate TTS objects for all teams"""
    # Load Lua script
    lua_script = load_lua_script(config_dir)
    single_object_updater_script = load_single_object_updater_script(config_dir)
    box_description = load_box_description(config_dir)
    
    # Group cards by team and separate box assets
    teams = defaultdict(list)
    team_textures = {}
    team_meshes = {}
    
    for card in urls_data:
        team_key = card['team']
        if card['type'] == 'tts':
            if 'card-box-texture' in card['name']:
                team_textures[team_key] = card['url']
            elif 'card-box' in card['name'] and '.obj' in card['url']:
                team_meshes[team_key] = card['url']
        else:
            teams[team_key].append(card)
    
    # Generate TTS object for each team
    count = 0
    skipped = 0
    
    for team_name, cards in teams.items():
        # Skip if team filter is active and this team is not in the filter
        if team_filter and team_name not in team_filter:
            logger.debug(f"Skipping {team_name} (not in team filter)")
            skipped += 1
            continue
            
        logger.info(f"Generating TTS object for {team_name}")
        texture_url = team_textures.get(team_name)
        mesh_url = team_meshes.get(team_name)
        
        generate_team_tts_object(team_name, cards, lua_script, box_description, single_object_updater_script, texture_url, mesh_url, config_dir, output_dir, repo_branch)
        count += 1
    
    if skipped > 0:
        logger.info(f"Skipped {skipped} team(s) (no changes or filtered out)")
    
    return count
