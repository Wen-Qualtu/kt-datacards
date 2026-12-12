# Tasks

## 1. MOUNTED target detection

- [ ] 1.1 Read the target's keywords at target pick in `ktui-target-cone.lua`; MOUNTED rule on only with EXODITE DRAGON MASTER + MOUNTED; verify Lua tests for a rider (on), a Drakolithe (off) and a MOUNTED shooter at a normal target (off)

## 2. Filtered cover and obscured

- [ ] 2.1 Track per piece which fan rays crossed it with a qualifying stretch (Heavy, measured top ≥ 2" above the floor); verify a Lua test that a 1.5" Heavy rubble and a Light barricade never qualify
- [ ] 2.2 Give cover / obscured for MOUNTED targets only from pieces qualified on every ray (plus the normal 1" / >1"-from-both / within-2" conditions); verify Lua tests for "partly behind a 3" wall" (no cover), "fully behind it" (Heavy cover), "3" ruin in the middle" (Obscured) and "within 2"" (all cover ignored)
- [ ] 2.3 Leave non-MOUNTED targets unchanged; verify the existing targeting tests in `tests/test_command_node.py` / `tests/test_shared_tools.py` pass unchanged

## 3. Reporting

- [ ] 3.1 HUD note "MOUNTED: only wholly intervening Heavy 2"+ terrain" when the rule is active; key 4 lists ignored pieces with "Light" / "under 2" tall" / "not wholly intervening" and the measured height; verify a Lua test on `explainTerrain` output
- [ ] 3.2 Document the MOUNTED rule in the targeting notes of `.github/copilot-instructions.md` and the cone header comment; verify the text matches the specs

## 4. Build and TTS check

- [ ] 4.1 Rebuild the Targeting node only: `python -m tools.build_generic_objects`; verify `git diff --stat` touches no team boxes
- [ ] 4.2 TTS on the acc table with the "(acc)" KT Targeting Node: target an Exodite rider behind a barricade (no cover), partly / fully behind a tall wall (no cover / Heavy cover), behind a tall ruin mid-way (Obscured), and a Drakolithe in the same spots (normal results); verify HUD and key 4 match the specs

## Workflow follow-up

- PR into acc; the owner tests in TTS, then promotes acc to main (draft PR).
- Archive the change after the promotion.
