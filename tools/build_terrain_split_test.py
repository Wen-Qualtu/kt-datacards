"""Build a TTS 2.0 test save: terrain pieces split into named parts + a probe.

Question it answers: in the TTS 2.0 beta, can a script tell WHICH PART of a
multipart object a ray hit? It splits pieces whose OBJ already has named
sub-parts (see dev/terrain/index.md) into one OBJ per part and builds:

  A. compound  -- root part with the other parts attached (ChildObjects), the
                  form TTS uses for attached / Edit Object assemblies.
  B. separate  -- the same parts as separate locked objects (today's way).
  Probe        -- a token: "Probe" button / context item. It dumps, per
                  KTUITerrain object: name, GM notes, getAttachments(),
                  getChildren(), colliders in children, which (new) API
                  members exist, and every key a Physics.cast hit returns,
                  from a grid of down rays and side rays over each piece.

Every part gets the `KTUITerrain` tag, its own name and a `kt: ...` GM-notes
line. Meshes are LOCAL file URLs (only work on this PC; enough for testing).

Usage:
    python -m tools.build_terrain_split_test [--no-install]
Writes dev/terrain/split/ (part OBJs) and dev/terrain-split-test.json, and
copies the save to TTS "Saved Objects/Deployment/KT Terrain Split Test.json".
Run tools.extract_terrain first (it provides the piece meshes/textures).
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
PIECES = ROOT / "dev" / "terrain" / "pieces"
SPLIT = ROOT / "dev" / "terrain" / "split"
OUTPUT = ROOT / "dev" / "terrain-split-test.json"
SAVED_OBJECTS = (Path.home() / "Documents" / "My Games" / "Tabletop Simulator" / "Saves"
                 / "Saved Objects" / "Deployment")
PROBE_LUA = HERE / "terrain_split_probe.lua"
TAG = "KTUITerrain"

# Piece (mesh sha1 prefix) -> part rules: (regex on OBJ group, part name, GM notes).
# The first rule's part is the compound ROOT.
PIECES_TO_SPLIT = {
    "F38644A5": {  # Bheta-Decima tower
        "name": "Bheta-Decima Tower",
        "parts": [
            (r"Round_Platform", "Tower floor", "kt: floor, vantage"),
            (r"Cylinder-1", "Tower wall", "kt: wall, heavy"),
            (r"Rampart-(\d+)", "Tower rampart {0}", "kt: rampart, light"),
        ],
    },
    "": {  # Moroch bunker: matched by group names below (sha1 filled at runtime)
        "match_group": "bunkerB_Group",
        "name": "Moroch Bunker",
        "parts": [
            (r"^bunkerB", "Bunker roof", "kt: floor, vantage"),
            (r"^longwall", "Bunker long wall", "kt: wall, heavy"),
            (r"^shortwall", "Bunker short wall", "kt: wall, heavy"),
            (r"^corner", "Bunker corner", "kt: wall, heavy"),
            (r"^bar", "Bunker door bar", "kt: door, accessible"),
        ],
    },
}


def split_obj(path: Path) -> dict[str, str]:
    """Split an OBJ into {group: obj text}, each re-indexed to its own vertices."""
    v, vt, vn = [], [], []
    groups: dict[str, list[list[str]]] = {}
    current = "(default)"
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("v "):
            v.append(line)
        elif line.startswith("vt "):
            vt.append(line)
        elif line.startswith("vn "):
            vn.append(line)
        elif line.startswith(("o ", "g ")):
            current = line[2:].strip() or "(unnamed)"
        elif line.startswith("f "):
            groups.setdefault(current, []).append(line.split()[1:])

    out = {}
    for name, faces in groups.items():
        maps = ({}, {}, {})
        lists: tuple[list[str], list[str], list[str]] = ([], [], [])
        src = (v, vt, vn)
        fl = []
        for face in faces:
            verts = []
            for corner in face:
                idx = corner.split("/")
                new = []
                for k, s in enumerate(idx[:3]):
                    if not s:
                        new.append("")
                        continue
                    i = int(s)
                    i = i - 1 if i > 0 else len(src[k]) + i
                    if i not in maps[k]:
                        lists[k].append(src[k][i])
                        maps[k][i] = len(lists[k])
                    new.append(str(maps[k][i]))
                verts.append("/".join(new).rstrip("/"))
            fl.append("f " + " ".join(verts))
        out[name] = "\n".join([f"o {name}", *lists[0], *lists[1], *lists[2], *fl]) + "\n"
    return out


def find_piece(prefix: str, match_group: str | None) -> Path:
    for d in sorted(PIECES.iterdir()):
        pj = d / "piece.json"
        if not pj.exists():
            continue
        info = json.loads(pj.read_text(encoding="utf-8"))
        sha = info.get("mesh_sha1") or ""
        groups = (info.get("obj") or {}).get("groups") or {}
        if prefix and sha.startswith(prefix):
            return d
        if match_group and any(match_group in g for g in groups):
            return d
    raise SystemExit(f"piece {prefix or match_group} not found: run python -m tools.extract_terrain first")


def file_url(p: Path) -> str:
    return "file:///" + p.resolve().as_posix()


_guid = [0x7e5100]


def guid() -> str:
    _guid[0] += 1
    return f"{_guid[0]:06x}"


def model(name: str, notes: str, mesh: str, diffuse: str, pos, scale: float, type_index: int) -> dict:
    return {
        "GUID": guid(),
        "Name": "Custom_Model",
        "Transform": {"posX": pos[0], "posY": pos[1], "posZ": pos[2],
                      "rotX": 0.0, "rotY": 0.0, "rotZ": 0.0,
                      "scaleX": scale, "scaleY": scale, "scaleZ": scale},
        "Nickname": name,
        "Description": "",
        "GMNotes": notes,
        "Tags": [TAG],
        "ColorDiffuse": {"r": 1.0, "g": 1.0, "b": 1.0},
        "Locked": True,
        "Grid": False,
        "Snap": False,
        "Tooltip": True,
        "CustomMesh": {
            "MeshURL": mesh, "DiffuseURL": diffuse, "NormalURL": "", "ColliderURL": mesh,
            "Convex": False, "MaterialIndex": 3, "TypeIndex": type_index, "CastShadows": True,
            "CustomShader": {"SpecularColor": {"r": 1.0, "g": 1.0, "b": 1.0},
                             "SpecularIntensity": 0.0, "SpecularSharpness": 2.0, "FresnelStrength": 0.0},
        },
        "LuaScript": "",
        "LuaScriptState": "",
        "XmlUI": "",
    }


def build_piece(spec: dict, z: float) -> list[dict]:
    folder = find_piece(spec.get("sha") or "", spec.get("match_group"))
    info = json.loads((folder / "piece.json").read_text(encoding="utf-8"))
    scale = float(next(iter(info["scales"])))
    type_index = int(next(iter(info["type_index"])))
    diffuse = next(iter(folder.glob("diffuse.*")), None)
    diffuse_url = file_url(diffuse) if diffuse else ""

    out_dir = SPLIT / folder.name
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True)

    parts = []  # (name, notes, mesh url)
    groups = split_obj(folder / "mesh.obj")
    used = set()
    for rx, name_fmt, notes in spec["parts"]:
        for g, text in groups.items():
            m = re.search(rx, g)
            if not m or g in used:
                continue
            used.add(g)
            name = name_fmt.format(*m.groups())
            p = out_dir / (re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") + ".obj")
            p.write_text(text, encoding="utf-8")
            parts.append((name, notes, file_url(p)))
    for g, text in groups.items():
        if g not in used:  # unmatched groups still become (unnamed-role) parts
            p = out_dir / (re.sub(r"[^a-z0-9]+", "-", g.lower()).strip("-") + ".obj")
            p.write_text(text, encoding="utf-8")
            parts.append((g, "kt:", file_url(p)))
    print(f"  {spec['name']}: {folder.name} -> {len(parts)} parts in {out_dir.relative_to(ROOT)}")

    # A: compound (root + attached children; child transforms are local).
    root_name, root_notes, root_mesh = parts[0]
    root = model(f"{spec['name']} (compound) - {root_name}", root_notes, root_mesh, diffuse_url,
                 (-9.0, 1.0, z), scale, type_index)
    root["Description"] = "TEST: parts ATTACHED to this root (one compound object)."
    root["ChildObjects"] = [model(n, gm, mesh, diffuse_url, (0.0, 0.0, 0.0), 1.0, type_index)
                            for n, gm, mesh in parts[1:]]
    # B: separate objects at the same spot, offset in x.
    separate = []
    for n, gm, mesh in parts:
        o = model(f"{spec['name']} (separate) - {n}", gm, mesh, diffuse_url, (9.0, 1.0, z), scale, type_index)
        o["Description"] = "TEST: each part a SEPARATE object."
        separate.append(o)
    return [root, *separate]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--no-install", action="store_true", help="don't copy into TTS Saved Objects")
    args = parser.parse_args()

    objects = []
    for i, (sha, spec) in enumerate(PIECES_TO_SPLIT.items()):
        objects += build_piece({**spec, "sha": sha}, z=i * 12.0)

    probe = model("KT Terrain Split Probe", "", "", "", (0.0, 1.0, -8.0), 1.0, 0)
    probe.update({
        "Name": "Custom_Token",
        "Tags": [],
        "Locked": False,
        "Description": "Press Probe (or right-click > Probe parts). Results in chat and in Notes.",
        "ColorDiffuse": {"r": 0.2, "g": 0.6, "b": 1.0},
        "CustomImage": {"ImageURL": "", "ImageSecondaryURL": "", "ImageScalar": 1.0, "WidthScale": 0.0,
                        "CustomToken": {"Thickness": 0.2, "MergeDistancePixels": 15.0,
                                        "StandUp": False, "Stackable": False}},
        "LuaScript": PROBE_LUA.read_text(encoding="utf-8"),
    })
    del probe["CustomMesh"]
    objects.append(probe)

    save = {"SaveName": "KT Terrain Split Test", "GameMode": "", "Date": "", "Table": "", "Sky": "",
            "Note": "", "Rules": "", "XmlUI": "", "LuaScript": "", "LuaScriptState": "",
            "ObjectStates": objects, "TabStates": {}, "VersionNumber": ""}
    OUTPUT.write_text(json.dumps(save, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Created {OUTPUT.relative_to(ROOT)} ({len(objects)} top-level objects)")
    if not args.no_install and SAVED_OBJECTS.parent.exists():
        SAVED_OBJECTS.mkdir(exist_ok=True)
        dest = SAVED_OBJECTS / "KT Terrain Split Test.json"
        shutil.copyfile(OUTPUT, dest)
        print(f"Installed -> {dest}")


if __name__ == "__main__":
    main()
