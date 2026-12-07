"""Write config/weapon_rule_types.json: which weapon types (ranged / melee) each
weapon rule appears on in the official team data.

The rulebook doesn't limit weapon rules to a type, but in practice some only
appear on one (Brutal and Shock: melee; Blast, Torrent, Silent: ranged). The
Command Node's custom-team builder shows only the rules used on the weapon's
type. Re-run after adding teams:

    python -m tools.build_weapon_rule_types
"""
from __future__ import annotations

import json
import re
from pathlib import Path

from pipeline.steps import extract_stats

ROOT = Path(__file__).resolve().parents[1]
RULES = ROOT / "config" / "weapon_rules.json"
OUTPUT = ROOT / "config" / "weapon_rule_types.json"


def rule_types(rules: dict, team_files: list[Path]) -> dict[str, list[str]]:
    patterns = {
        name: re.compile(r'^(\d+"\s*)?' + re.escape(re.sub(r" x\+?$", "", name).lower()) + r"\b")
        for name in rules
    }
    seen: dict[str, set[str]] = {name: set() for name in rules}
    for path in team_files:
        team = extract_stats.prepare_team_data(json.loads(path.read_text(encoding="utf-8")), rules)
        for card in team.get("datacards", []):
            for weapon in card.get("weapons", []):
                if weapon.get("type") not in ("ranged", "melee"):
                    continue
                for part in ((weapon.get("stats") or {}).get("WR") or "").split(","):
                    for name, pattern in patterns.items():
                        if pattern.match(part.strip().lower()):
                            seen[name].add(weapon["type"])
    # A rule never seen in the data stays available for both.
    return {name: sorted(types) or ["melee", "ranged"] for name, types in sorted(seen.items())}


def main() -> None:
    rules = json.loads(RULES.read_text(encoding="utf-8"))
    files = sorted((ROOT / "output").glob("*/data/*-team-data.json"))
    OUTPUT.write_text(json.dumps(rule_types(rules, files), indent=1) + "\n", encoding="utf-8")
    print(f"Wrote {OUTPUT.relative_to(ROOT)} from {len(files)} teams")


if __name__ == "__main__":
    main()
