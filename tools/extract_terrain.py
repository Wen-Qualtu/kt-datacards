"""Extract every DISTINCT terrain piece of the KT24 base table into dev/terrain/.

DEV tool for the terrain rework (TTS 2.0 multipart objects): get one copy of
each unique piece so it can be split (doors, vantage floors, ramparts ...),
re-worded consistently and re-tagged, then handed back to the table owner to
replace every piece once.

It:
  1. Reads the base table mod save (default: the TTS Workshop cache copy of
     3573927734, else dev/3573927734.json; or pass a path).
  2. Walks the terrain bags (killzones, multiplayer map builders, equipment)
     and collects every Custom_Model, including attached children and states.
  3. Groups them by MESH CONTENT (sha1 of the OBJ; the same file is often
     uploaded under several URLs), so each piece appears once.
  4. Copies mesh / collider / textures from the TTS cache (downloads what is
     missing) to dev/terrain/pieces/<id>-<slug>/ (gitignored: third-party
     assets, reproducible).
  5. Writes dev/terrain/catalog.json + dev/terrain/index.md: per piece the
     instance count, killzones/maps, every name / description / GM notes /
     tag variant, OBJ part groups (o/g) and a PROPOSED name, description and
     GM-notes tag line to edit.

Usage:
    python -m tools.extract_terrain [path/to/mod.json] [--no-download]
"""
from __future__ import annotations

import collections
import hashlib
import json
import os
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = ROOT / "dev" / "terrain"
PIECES = OUT / "pieces"
SOURCE_ID = "3573927734"  # Steam Workshop: KT24 Base table The Killzone Mod
TTS_DIR = Path(os.path.expanduser("~")) / "Documents" / "My Games" / "Tabletop Simulator" / "Mods"

# Top-level bags whose contents are terrain.
TERRAIN_ROOTS = {
    "Hidden bag Open Killzones": "open",
    "Hidden bag Close Quarters Killzones": "close-quarters",
    "_Multiplayer Mode": "multiplayer",
    "Equipment Blue": "equipment",
    "Equipment Red": "equipment",
}

# Terrain keywords recognised in names / descriptions (-> proposed GM tags).
# Order matters for the proposed slug only; matching is case-insensitive.
KEYWORDS = [
    ("heavy", r"\bheavy\b"),
    ("light", r"\blight\b(?! barricade)"),
    ("vantage", r"\bvantage\b"),
    ("accessible", r"\baccessible\b"),
    ("insignificant", r"\binsignificant\b"),
    ("exposed", r"\bexposed\b"),
    ("obscuring", r"\bobscuring\b"),
    ("wall", r"\bwall\b"),
    ("door", r"\bdoors?\b"),
    ("hatchway", r"\bhatch(way)?\b"),
    ("breach", r"\bbreach"),
    ("gantry", r"\bgantry|gantries\b"),
    ("condenser", r"\bcondenser\b"),
    ("thermometric", r"\bthermometric\b"),
    ("barricade", r"\bbarricade\b"),
    ("razor-wire", r"\brazor ?wire\b"),
    ("ladder", r"\bladders?\b"),
    ("teleport", r"\bteleport"),
    ("fire-step", r"\bfire ?step\b"),
    ("hazardous", r"\bhazardous\b"),
    ("aided", r"\baided\b"),
    ("rampart", r"\brampart"),
    ("pillar", r"\bpillar"),
    ("stronghold", r"\bstronghold\b"),
    ("ruin", r"\bruins?\b"),
]


def default_mod() -> Path:
    cached = TTS_DIR / "Workshop" / f"{SOURCE_ID}.json"
    return cached if cached.exists() else ROOT / "dev" / f"{SOURCE_ID}.json"


def cache_name(url: str) -> str:
    """TTS cache file name: the URL with everything but letters/digits removed."""
    return re.sub(r"[^A-Za-z0-9]", "", url)


def url_variants(url: str) -> list[str]:
    """The URL plus its alternative Steam CDN hosts (TTS rewrites old hosts)."""
    out = [url]
    m = re.match(r"https?://[^/]*steamusercontent[^/]*/(ugc/.*)", url)
    if m:
        for host in ("steamusercontent-a.akamaihd.net", "cloud-3.steamusercontent.com"):
            out.append(f"https://{host}/{m.group(1)}")
    return out


def find_cached(url: str, kind: str) -> Path | None:
    dirs = {"model": ("Models", "Models Raw"), "image": ("Images", "Images Raw")}[kind]
    for u in url_variants(url):
        name = cache_name(u)
        for d in dirs:
            for p in (TTS_DIR / d).glob(name + ".*"):
                if p.is_file() and p.stat().st_size:
                    return p
    return None


def download(url: str, dest_stem: Path, kind: str) -> Path | None:
    import requests  # lazy: only needed for cache misses

    try:
        r = requests.get(url, timeout=60)
        r.raise_for_status()
    except Exception as e:  # noqa: BLE001 -- report and carry on
        print(f"    ! download failed: {url} ({e})")
        return None
    data = r.content
    if kind == "model":
        ext = ".obj"
    elif data[:8] == b"\x89PNG\r\n\x1a\n":
        ext = ".png"
    else:
        ext = ".jpg"
    p = dest_stem.with_suffix(ext)
    p.write_bytes(data)
    return p


def sha1_file(p: Path) -> str:
    return hashlib.sha1(p.read_bytes()).hexdigest().upper()


def obj_stats(p: Path) -> dict:
    """Vertex / face counts, bounds and the o/g part groups of an OBJ."""
    verts = faces = 0
    lo, hi = [float("inf")] * 3, [float("-inf")] * 3
    groups: collections.Counter = collections.Counter()
    current = None
    with p.open(encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("v "):
                verts += 1
                xyz = line.split()[1:4]
                try:
                    for i, v in enumerate(map(float, xyz)):
                        lo[i], hi[i] = min(lo[i], v), max(hi[i], v)
                except ValueError:
                    pass
            elif line.startswith("f "):
                faces += 1
                if current is not None:
                    groups[current] += 1
            elif line.startswith(("o ", "g ")):
                current = line[2:].strip() or "(unnamed)"
                groups.setdefault(current, 0)
    return {
        "vertices": verts,
        "faces": faces,
        "bounds_min": [round(v, 3) for v in lo] if verts else None,
        "bounds_max": [round(v, 3) for v in hi] if verts else None,
        "groups": {k: v for k, v in groups.items() if v},
    }


def iter_terrain(save: dict):
    """Yield (root category, container path, object, attached-to nickname)."""
    def walk(n, cat, path, parent):
        if not isinstance(n, dict):
            return
        name = n.get("Nickname") or n.get("Name") or ""
        mesh = (n.get("CustomMesh") or {}).get("MeshURL")
        if n.get("Name") == "Custom_Model" and mesh:
            yield cat, path, n, parent
        for child in n.get("ContainedObjects") or []:
            yield from walk(child, cat, path + [name], None)
        for child in n.get("ChildObjects") or []:
            yield from walk(child, cat, path, name or n.get("GUID"))
        for st in (n.get("States") or {}).values():
            yield from walk(st, cat, path, parent)

    for top in save.get("ObjectStates") or []:
        cat = TERRAIN_ROOTS.get(top.get("Nickname") or "")
        if cat:
            yield from walk(top, cat, [], None)


def keywords(text: str) -> list[str]:
    low = text.lower()
    return [k for k, rx in KEYWORDS if re.search(rx, low)]


def slugify(s: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    return s[:40].strip("-") or "unnamed"


def killzone_of(path: list[str]) -> str:
    """The killzone bag (path[1]; path[0] is the top-level terrain bag)."""
    kz = path[1] if len(path) > 1 else (path[0] if path else "(table)")
    return re.sub(r"^Killzone |\s*Killzone$", "", kz).strip() or kz


def kind_of(cats, tags, names, obj: dict | None, scales, maps) -> str:
    """Rough role so non-terrain (markers, barriers, mats) can be told apart."""
    if "Barrier" in tags:
        return "barrier"
    if "KT_Objective" in tags:
        return "objective"
    if obj and obj.get("bounds_min"):
        sx = (obj["bounds_max"][0] - obj["bounds_min"][0]) * max(scales)
        sz = (obj["bounds_max"][2] - obj["bounds_min"][2]) * max(scales)
        if min(sx, sz) >= 20:
            return "board"
    if "equipment" in cats or all("equipment" in m.lower() for m in maps):
        return "equipment"
    return "terrain"


def first_line(s: str) -> str:
    return (s or "").strip().splitlines()[0].strip() if (s or "").strip() else ""


def main(argv: list[str]) -> int:
    args = [a for a in argv if not a.startswith("--")]
    allow_download = "--no-download" not in argv
    mod_path = Path(args[0]) if args else default_mod()
    if not mod_path.exists():
        print(f"ERROR: mod save not found: {mod_path}")
        return 2
    print(f"Reading {mod_path} ({mod_path.stat().st_size / 1_048_576:.1f} MB) ...")
    save = json.loads(mod_path.read_text(encoding="utf-8"))

    instances = list(iter_terrain(save))
    print(f"{len(instances)} terrain objects, "
          f"{len({o['CustomMesh']['MeshURL'] for _, _, o, _ in instances})} mesh URLs")

    if PIECES.exists():
        shutil.rmtree(PIECES)  # generated: start clean so renamed pieces leave no stale folders
    PIECES.mkdir(parents=True)
    tmp = PIECES / "_cache"
    tmp.mkdir(exist_ok=True)

    resolved: dict[str, Path | None] = {}
    misses: list[str] = []

    def resolve(url: str, kind: str) -> Path | None:
        if not url:
            return None
        if url not in resolved:
            p = find_cached(url, kind)
            if p is None and allow_download:
                p = download(url, tmp / hashlib.sha1(url.encode()).hexdigest(), kind)
            if p is None:
                misses.append(url)
            resolved[url] = p
        return resolved[url]

    # Group instances by mesh content (fall back to the URL when unavailable).
    by_piece: dict[str, list] = collections.defaultdict(list)
    piece_mesh_file: dict[str, Path | None] = {}
    for inst in instances:
        url = inst[2]["CustomMesh"]["MeshURL"]
        p = resolve(url, "model")
        key = sha1_file(p) if p else "URL:" + url
        by_piece[key].append(inst)
        piece_mesh_file.setdefault(key, p)

    catalog = []
    order = sorted(by_piece.items(), key=lambda kv: (killzone_of(kv[1][0][1]), -len(kv[1])))
    for idx, (key, insts) in enumerate(order, 1):
        names = collections.Counter(o.get("Nickname") or "" for _, _, o, _ in insts)
        descs = collections.Counter((o.get("Description") or "").strip() for _, _, o, _ in insts)
        notes = collections.Counter((o.get("GMNotes") or "").strip() for _, _, o, _ in insts)
        tags = collections.Counter(t for _, _, o, _ in insts for t in (o.get("Tags") or []))
        killzones = collections.Counter(killzone_of(p) for _, p, _, _ in insts)
        maps = collections.Counter(" / ".join(p[1:]) for _, p, _, _ in insts)
        cats = collections.Counter(c for c, _, _, _ in insts)
        attached = collections.Counter(par for _, _, _, par in insts if par)
        scales = collections.Counter(
            round(o["Transform"].get("scaleX", 1.0), 3) for _, _, o, _ in insts)
        meshes = collections.Counter(o["CustomMesh"]["MeshURL"] for _, _, o, _ in insts)
        colliders = collections.Counter(o["CustomMesh"].get("ColliderURL") or "" for _, _, o, _ in insts)
        diffuses = collections.Counter(o["CustomMesh"].get("DiffuseURL") or "" for _, _, o, _ in insts)
        normals = collections.Counter(o["CustomMesh"].get("NormalURL") or "" for _, _, o, _ in insts)
        scripts = collections.Counter(
            hashlib.sha1(o["LuaScript"].encode()).hexdigest()[:10]
            for _, _, o, _ in insts if o.get("LuaScript"))
        types = collections.Counter(o["CustomMesh"].get("TypeIndex") for _, _, o, _ in insts)

        text = " ".join(list(names) + list(descs))
        kws = keywords(text)
        best_name = next((n for n, _ in names.most_common() if n), "")
        best_desc = next((d for d, _ in descs.most_common() if d), "")
        label = best_name or first_line(best_desc) or "unnamed"
        kz = killzones.most_common(1)[0][0]
        pid = f"{idx:03d}"
        slug = f"{pid}-{slugify(kz)}-{slugify(label)}"
        folder = PIECES / slug
        folder.mkdir(exist_ok=True)

        files = {}
        mfile = piece_mesh_file.get(key)
        if mfile:
            (folder / "mesh.obj").write_bytes(mfile.read_bytes())
            files["mesh"] = "mesh.obj"
        for i, (url, _) in enumerate(colliders.most_common()):
            if not url or url in meshes:
                continue
            p = resolve(url, "model")
            if p:
                name = "collider.obj" if i == 0 else f"collider-{i + 1}.obj"
                (folder / name).write_bytes(p.read_bytes())
                files.setdefault("colliders", []).append(name)
        for label_, counter in (("diffuse", diffuses), ("normal", normals)):
            for i, (url, _) in enumerate(counter.most_common()):
                p = resolve(url, "image") if url else None
                if p:
                    name = f"{label_}{'' if i == 0 else '-' + str(i + 1)}{p.suffix}"
                    (folder / name).write_bytes(p.read_bytes())
                    files.setdefault(label_, []).append(name)

        stats = obj_stats(mfile) if mfile else None
        entry = {
            "id": pid,
            "kind": kind_of(cats, tags, names, stats, list(scales) or [1.0], maps),
            "folder": f"pieces/{slug}",
            "mesh_sha1": None if key.startswith("URL:") else key,
            "instances": len(insts),
            "category": dict(cats),
            "killzones": dict(killzones.most_common()),
            "maps": dict(maps.most_common()),
            "attached_to": dict(attached.most_common()),
            "names": dict(names.most_common()),
            "descriptions": dict(descs.most_common()),
            "gm_notes": dict(notes.most_common()),
            "tags": dict(tags.most_common()),
            "scales": {str(k): v for k, v in scales.most_common()},
            "type_index": {str(k): v for k, v in types.most_common()},
            "scripts": dict(scripts.most_common()),
            "urls": {
                "mesh": dict(meshes.most_common()),
                "collider": dict(colliders.most_common()),
                "diffuse": dict(diffuses.most_common()),
                "normal": dict(normals.most_common()),
            },
            "files": files,
            "obj": stats,
            "proposed": {
                "name": best_name,
                "description": best_desc,
                "tags": ["KTUITerrain"],
                "gm_notes": "kt: " + ", ".join(kws) if kws else "kt:",
            },
        }
        (folder / "piece.json").write_text(json.dumps(entry, indent=2, ensure_ascii=False), encoding="utf-8")
        catalog.append(entry)

    for p in tmp.iterdir():
        p.unlink()
    tmp.rmdir()

    (OUT / "catalog.json").write_text(
        json.dumps({"source": f"Steam Workshop {SOURCE_ID}", "pieces": catalog},
                   indent=2, ensure_ascii=False), encoding="utf-8")
    write_index(catalog)

    print(f"\n{len(catalog)} distinct pieces -> {PIECES.relative_to(ROOT)}")
    multi = sum(1 for e in catalog if e["obj"] and len(e["obj"]["groups"]) > 1)
    print(f"{multi} pieces already have more than one OBJ part group (easy to split).")
    variants = sum(1 for e in catalog if len([d for d in e["descriptions"]]) > 1 or len(e["names"]) > 1)
    print(f"{variants} pieces have inconsistent names/descriptions across copies.")
    if misses:
        print(f"{len(set(misses))} asset(s) unavailable (not cached, download failed or disabled):")
        for u in sorted(set(misses))[:20]:
            print("   ", u)
    print(f"Catalog: {(OUT / 'catalog.json').relative_to(ROOT)}, {(OUT / 'index.md').relative_to(ROOT)}")
    return 0


def md(s: str) -> str:
    s = re.sub(r"\s*\r?\n\s*", " / ", s.strip())
    return s.replace("|", "\\|")


KIND_ORDER = ("terrain", "equipment", "board", "objective", "barrier")


def write_index(catalog: list[dict]) -> None:
    lines = [
        "# Terrain pieces (generated by `python -m tools.extract_terrain`)",
        "",
        "One row per distinct mesh, grouped by kind. `parts` = OBJ o/g groups with faces",
        "(more than 1 = already split in the file, easy to turn into sub-objects).",
        "Name / description show the most common variant; `variants` = distinct names / descriptions.",
        "Full details (every variant, maps, URLs, part names) are in each piece.json.",
    ]
    for kind in KIND_ORDER:
        rows = [e for e in catalog if e["kind"] == kind]
        if not rows:
            continue
        lines += ["", f"## {kind} ({len(rows)})", "",
                  "| id | killzone | copies | parts | name | description | variants | proposed GM notes |",
                  "|---|---|---|---|---|---|---|---|"]
        for e in rows:
            kz = next(iter(e["killzones"]))
            name = next(iter(e["names"]))
            desc = next(iter(e["descriptions"]))
            parts = len(e["obj"]["groups"]) if e["obj"] else "?"
            var = f"{len(e['names'])}n / {len(e['descriptions'])}d"
            lines.append(f"| [{e['id']}]({e['folder']}/piece.json) | {md(kz)} | {e['instances']} | {parts} "
                         f"| {md(name)} | {md(desc)[:90]} | {var} | {md(e['proposed']['gm_notes'])} |")
    (OUT / "index.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
