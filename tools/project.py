"""Gyruss source builds, immutable-input bootstrap and exact-package MAME tests.

Adapted from MsPacIsBack's tools/project.py. CPU/graphics validation is source
only. Sound inputs are used only during local packaging. Nova assembles a tempo change for gyrussk.1a.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TREES = ("originals", "gyruss-nova")
# Physical files and CPU/region origins, from pinned MAME 0.256 gyruss.cpp.
CHIPS = [
    ("gyrussk.1", "maincpu", 0x0000, 0x2000),
    ("gyrussk.2", "maincpu", 0x2000, 0x2000),
    ("gyrussk.3", "maincpu", 0x4000, 0x2000),
    ("gyrussk.9", "sub", 0xe000, 0x2000),
    ("gyrussk.4", "tiles", 0x0000, 0x2000),
    ("gyrussk.6", "sprites", 0x0000, 0x2000),
    ("gyrussk.5", "sprites", 0x2000, 0x2000),
    ("gyrussk.8", "sprites", 0x4000, 0x2000),
    ("gyrussk.7", "sprites", 0x6000, 0x2000),
    ("gyrussk.pr3", "proms", 0x0000, 0x20),
    ("gyrussk.pr1", "proms", 0x0020, 0x100),
    ("gyrussk.pr2", "proms", 0x0120, 0x100),
]
SOUND = [("gyrussk.1a", 0x2000), ("gyrussk.2a", 0x2000), ("gyrussk.3a", 0x1000)]
REGION_SIZES = {"maincpu": 0x8000, "sub": 0x10000, "tiles": 0x2000,
                "sprites": 0x8000, "proms": 0x220}
# Additional native checks reached during game/state transitions. Expected
# values come from the program's arithmetic/branches, never catalog ROM hashes.
INTEGRITY_REGIONS = [
    (0x06e0, 0x100, 0x40, "4CCA"), # Mars renderer adds C0+sum to total lives.
    (0x40a0, 0x100, 0x1b, "057F"),
    (0x37a8, 0x100, 0x3f, "01C6"), (0x3900, 0xf0, 0x1e, "01E1"),
    (0x4bc7, 0x100, 0xc8, "13AC"), (0x0560, 0x100, 0x9e, "1B77"),
    (0x0bc0, 0x100, 0x31, "258E"), (0x1550, 0x100, 0x8c, "2E2C"),
    (0x1c58, 0x100, 0xad, "3513"), (0x0071, 0x100, 0x09, "410D"),
    (0x0d50, 13, 0x40, "4C6D"),
    (0x4c09, 0x100, 0xfe, "4404"), # State-derived attract return after demo/initials.
]
# These two sums protect the copyright record and its on-screen guard.
# Text changes may update SUB's expected byte, while every instruction,
# iteration count, source address and failure branch must remain intact.
COPYRIGHT_SUM_ROUTINES = {
    "01C6": (0x01c6, bytes.fromhex("060021a837af862310fcd63fc20000c9")),
    "01E1": (0x01e1, bytes.fromhex("06f0210039af862310fcd61ec2ab0fc9")),
}
FULL_STARTUP_ROUTINE = bytes.fromhex("2100003a00008623087cfe603006083200c018f208d600c2cc4f")
STARTUP_XOR_ROUTINE = bytes.fromhex("2100010600afae2310fcd6a9c26600")
ATTRACT_XOR_ROUTINE = bytes.fromhex("068021783797ae2310fcc610c24518c9")
ATTRACT_SUM_ROUTINE = bytes.fromhex("216005af47862310fcc662c20000c9")
COPYRIGHT_STATE_ROUTINE = bytes.fromhex("215e05af0680962310fcc69f322c94c9")
ROUND_SUM_ROUTINE = bytes.fromhex("1100050100801a814f1310fad6c9c20000c9")
NOVA_ROUND_SUM_ROUTINE = bytes.fromhex("210005af0640862c862c10fad6c9c20000c9")
TITLE_BLOCK_XOR_ROUTINE = bytes.fromhex("01020021000597ae2310fc0d20f9c6d3c2ff07")
TITLE_DRAW_SUM_ROUTINE = bytes.fromhex("21a04006003e00862310fcc6e5c27648")
MARS_LIFE_SUM_ROUTINE = bytes.fromhex("21e00606003ec0862310fc473a009680320096")


def now():
    return datetime.now(timezone.utc).isoformat()


def write(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(value if isinstance(value, str) else json.dumps(value, indent=2)+"\n", encoding="utf-8")


def config():
    return json.loads((ROOT/"project.json").read_text(encoding="utf-8-sig"))


def resolve(value):
    path = Path(value)
    return path if path.is_absolute() else ROOT/path


def sha(data):
    return hashlib.sha256(data).hexdigest()


def remove_output(path):
    if path.exists():
        path.chmod(path.stat().st_mode | stat.S_IWRITE)
        path.unlink()


def source_digest(asm):
    digest = hashlib.sha256()
    for path in sorted(asm.rglob("*")):
        if path.is_file() and path.suffix in (".asm", ".json"):
            digest.update(path.relative_to(asm).as_posix().encode()+b"\0"+path.read_bytes()+b"\0")
    if asm.parent.name == 'gyruss-nova':
        from bonus_wins import WORKBOOK
        digest.update(WORKBOOK.name.encode()+b'\0'+WORKBOOK.read_bytes()+b'\0')
        workbook=ROOT/'GyrussNova-Tuning.xlsx'
        if not workbook.is_file():
            raise ValueError('Tuning workbook missing: '+str(workbook))
        digest.update(b'GyrussNova-Tuning.xlsx\0'+workbook.read_bytes()+b'\0')
    return digest.hexdigest()


def tool_digest():
    digest = hashlib.sha256()
    paths = [ROOT/"tools/project.py", ROOT/"project.json", ROOT/"tests/mame-smoke.lua",
             ROOT/"tools/analysis-labels.tsv", ROOT/"tools/Project.ps1"]
    paths += sorted((ROOT/"tools/ghidra_scripts").glob("*.java"))
    paths += sorted((ROOT/"tools").glob("analysis-labels-*.tsv"))
    paths += [ROOT/"tools/capacity.py",ROOT/"tools/encounter_tuning.py",ROOT/"tools/tuning_workbook.py",ROOT/"requirements.txt"]
    paths += [ROOT/"tools/Initialize-Ghidra.ps1", ROOT/"tools/entry_formations.py", ROOT/"tools/entry_geometry.py", ROOT/"tools/analyze_formation_paths.py", ROOT/"tools/generate_warning_art.py", ROOT/"tools/progression.py", ROOT/"tools/survival.py", ROOT/"tools/title_logo.py", ROOT/"tools/progressive_bonus.py", ROOT/"tools/score_width.py"]
    paths += [ROOT/"tools/bonus_wins.py", ROOT/"tools/lives.py", ROOT/"tools/movement.py"]
    paths += [ROOT/"tools/formation_indicator_guide.py", ROOT/"tools/export_graphics.py"]
    for path in paths:
        if path.is_file():
            digest.update(path.relative_to(ROOT).as_posix().encode()+b"\0"+path.read_bytes()+b"\0")
    return digest.hexdigest()


def konami_opcode(value, address):
    """Opcode fetch ONLY; operands and data must not be transformed."""
    return value ^ {0: 0x22, 2: 0x82, 8: 0x28, 10: 0x88}[address & 0xa]


def inventory():
    return [{"name": name, "region": region, "origin": origin, "size": size,
             "encoding": "physical", "source": ("chips/" if region in ("maincpu", "sub") else "graphics/")+name.replace(".", "_")+".asm"}
            for name, region, origin, size in CHIPS]


def bootstrap(args):
    asm = ROOT/"src/originals/asm"
    if (asm/"manifest.json").exists():
        raise ValueError("Canonical source already exists; bootstrap refuses to overwrite it")
    inputs = resolve(config()["rom_inputs"])
    items = inventory()
    # Read all gameplay/graphics inputs before creating any source. Never read sound.
    imported = {item["name"]: (inputs/item["name"]).read_bytes() for item in items}
    for item in items:
        if len(imported[item["name"]]) != item["size"]:
            raise ValueError("Wrong supplied chip size: "+item["name"])
    for item in items:
        name, origin, size = item["name"], item["origin"], item["size"]
        data = imported[name]
        lines = [f"; Konami Gyruss (1983): physical chip {name}; region {item['region']}.",
                 f"; Mapped origin ${origin:04X}; exact capacity {size} bytes.",
                 "; Initial byte reconstruction, not a fully analyzed program.",
                 "; Build with SjASMPlus. No supplied binary is read during assembly."]
        if item["region"] == "sub":
            lines += ["; Konami-1: these are ENCODED physical bytes, including raw operands.",
                      "; Ghidra selectively decrypts opcode fetches in its analysis copy only.",
                      "; SjASMPlus emits DB storage; it cannot assemble 6809 mnemonics."]
        elif item["region"] not in ("maincpu", "sub"):
            lines += ["; Graphics/PROM storage, not executable Z80 instructions."]
        lines += [f"    ORG ${origin:04X}", f"CHIP_{name.replace('.', '_').upper()}_START:"]
        for offset in range(0, size, 16):
            if item["region"] == "maincpu" and origin+offset == 0:
                lines += ["; Z80 reset entry; follow startup and interrupt setup before modifying.", "RESET:"]
            lines += ["    DB "+",".join(f"${b:02X}" for b in data[offset:offset+16])+f" ; ${origin+offset:04X}"]
        lines += [f"    ASSERT $ == ${origin+size:04X}"]
        write(asm/item["source"], "\n".join(lines)+"\n")
    # Guards come from the imported source, not original-ROM hashes at build time.
    # Preserve the whole initial startup/NMI region until its checks are traced.
    guards = [{"chip": "gyrussk.1", "offset": 0, "bytes": imported["gyrussk.1"][:0x100].hex(),
               "reason": "Initial reset/NMI/startup preservation; checksum algorithm not yet traced"},
              {"chip": "gyrussk.9", "offset": 0x1ff0, "bytes": imported["gyrussk.9"][-16:].hex(),
               "reason": "Native 6809 vectors; operands/data are not opcode-decrypted"}]
    write(asm/"manifest.json", {"format": 1, "driver": "gyruss", "target": "Konami 1983 parent",
          "status": "initial byte reconstruction; gameplay and graphics only", "chips": items,
          "startup_guards": guards, "native_startup_bytes": imported["gyrussk.1"][0x04ea:0x0519].hex(),
          "startup_integrity": "Main startup sum0F10-100F=B3 enforced; native routine and vectors preserved. Secondary diagnostic paths require further review."})
    write(ROOT/"build/input-inventory.json", {"created_utc": now(), "files": [
        {"name": item["name"], "size": item["size"]} for item in items], "sound_imported": False})
    print("Imported four gameplay CPU chips and eight graphics/PROM chips. Sound was not imported.")


def check_layout(manifest):
    if manifest.get("driver") != "gyruss" or manifest.get("format") != 1:
        raise ValueError("Unreviewed target or manifest format")
    items = manifest["chips"]
    if len(items) != len(CHIPS) or {x["name"] for x in items} != {x[0] for x in CHIPS}:
        raise ValueError("Missing, duplicate or unknown physical chip")
    expected = {x["name"]: x for x in inventory()}
    for item in items:
        for key in ("region", "origin", "size", "encoding", "source"):
            if item.get(key) != expected[item["name"]][key]:
                raise ValueError(f"Unreviewed chip {key}: {item['name']}")
    regions = {}
    for item in items:
        occupied = regions.setdefault(item["region"], set())
        addresses = set(range(item["origin"], item["origin"]+item["size"]))
        if occupied & addresses or max(addresses) >= REGION_SIZES[item["region"]]:
            raise ValueError("Overlapping or out-of-range region")
        occupied.update(addresses)
    guards = manifest.get("startup_guards", [])
    expected_guards = ([("gyrussk.1",0,0x4f),("gyrussk.1",0x60,0xa0),("gyrussk.9",0x1ff0,16)]
        if "queued_formation_warning_v1" in manifest.get("features",{}) else [("gyrussk.1",0,0x100),("gyrussk.9",0x1ff0,16)])
    if [(x["chip"],x["offset"],len(bytes.fromhex(x["bytes"])))for x in guards] != expected_guards:
        raise ValueError("Missing native startup/vector guards")
    if len(bytes.fromhex(manifest.get("native_startup_bytes", ""))) != 0x2f:
        raise ValueError("Missing native startup routine guard")


def check_source_layout(path, origin):
    origins = []
    for line in path.read_text(encoding="utf-8").splitlines():
        code = line.split(";", 1)[0].strip()
        match = re.fullmatch(r"ORG\s+\$([0-9a-f]+)", code, re.I)
        if match:
            origins.append(int(match[1], 16))
        elif re.fullmatch(r'INCLUDE "\.\./(?:warnings|progression|scoring|capacity|encounter|ending|continue)/[a-z-]+\.asm"', code):
            include=(path.parent/code.split('"')[1]).resolve()
            if include.parent not in [(path.parent.parent/d).resolve() for d in ('warnings','progression','scoring','capacity','encounter','ending','continue')]:
                raise ValueError('Warning source include escaped its assembly directory')
            check_source_layout(include, None)
        elif path.parent.name == 'ending' and path.name in ('time.asm','guide.asm','guide-bonus.asm') and code in ('DISP $A600','DISP $A1C8','DISP $A3C8','ENT'):
            pass  # $EC20..$EFFF in chip 9, shared only during results or attract.
        elif path.name=='payload.asm' and path.parent.name=='capacity' and code in ('DISP $9A00','DISP $9B68','DISP $9EB0','ENT'):
            pass # Explicit512-byte on-board bootstrap allocation, validated separately.
        elif (path.parts[-2:] in (('chips','gyrussk_1.asm'), ('encounter','fast-launch.asm'),
                                  ('encounter','runtime.asm')) and code in ('IF TUNE_SPLIT_AIM','ELSE','ENDIF')):
            pass  # Reviewed aim selector. Both branches still undergo the source checks.
        elif path.parts[-2:] == ('encounter','fast-launch.asm') and code == 'IF TUNE_SPLIT_SPEED':
            pass  # Alternate speed sampler in the same 3CD6..3D01 region.
        elif path.parts[-2:] == ('progression','runtime.asm') and code in ('IF PROG_SPLIT_FIRE','ELSE','ENDIF'):
            pass  # Both firing gates occupy A660..A67F.
        elif path.name=='runtime.asm' and path.parent.name=='progression' and code in ('DISP $A600','ENT'):
            pass # Existing shared bootstrap staging, retained resident after page3.
        elif path.name=='runtime.asm' and path.parent.name=='encounter' and code in ('DISP $A720','DISP $9680','ENT'):
            pass # Reviewed physical DATA FD84..FF53; shared208/private256 bytes.
        elif re.search(r"\b(ORG|DISP|ENT|PHASE|DEPHASE|DEVICE|INCBIN|OUTPUT|SAVEBIN|INCLUDE|INCLUA|LUA|ENDLUA|SHELL|MACRO|ENDM|REPT|DUP|IF|IFDEF|IFNDEF|ELSE|ENDIF|END)\b", code, re.I):
            raise ValueError(f"Unreviewed layout or external-input directive in {path.name}: {code}")
    expected_origins=([0xfd84]if path.name=='runtime.asm'and path.parent.name=='encounter'else []if origin is None else [origin])
    if origins != expected_origins:
        raise ValueError(f"Unreviewed ORG layout in {path.name}: {origins}")


def check_enemy_fire(main, feature, capacity=False):
    """Assumptions supporting the in-place Nova firing implementation."""
    if feature != {"eligible_opportunities_percent": 125, "cone_width_percent": 125,
                   "bullet_speed_percent": [100, 133], "new_rom_or_ram_bytes": 0, "pool_slots": 8}:
        raise ValueError("Unreviewed enemy fire feature configuration")
    speeds = [int.from_bytes(main[a:a+2], "little") for a in range(0x4474, 0x4498, 2)]
    if any(not 0xfe00 <= speed <= 0xfe67 for speed in speeds):
        raise ValueError("Enemy speed sampler requires native FE00..FE67 stage velocities")
    records = bytes.fromhex("0e6e1e1a6a380696030300004600000e6e1e1a6a38069603037001460000")
    if main[0x2c37:0x2c55] != records:
        raise ValueError("Embedded firing parameter records moved or changed")
    from progression import slot_limits
    if main[0x2195:0x2199] != bytes.fromhex("dd213093") or main[0x21a4:0x21a6] != bytes((6,slot_limits()[1] if capacity else 8)):
        raise ValueError("Enemy bullet updater disagrees with configured slots")
    if main[0x5faf] != 0x3a or main[0x5fb1:0x5fb4] != bytes.fromhex("003e5a"):
        raise ValueError("Checksum compensation must remain a discarded low-ROM read followed by LD A,5A")
    # The compact population cap is equivalent only while the native slot
    # parameter stays <=8. Check all19 progression/difficulty rows, not one wave.
    for a in range(0x41df, 0x41df+19*4, 2):
        pointer = int.from_bytes(main[a:a+2], "little")
        if not 0 <= pointer <= len(main)-15 or main[pointer+6] > 8:
            raise ValueError("Native firing parameter exceeds eight-slot allocator assumption")
    return ["Enemy fire: embedded native parameter records retained; configured capacity enforced by workbook validation and compiled scans" if capacity else "Enemy fire v1: native 8 slots; no extra ROM/RAM; embedded parameter records retained",
            "Enemy speed sampler: all 18 native velocities within FE00..FE67; discarded-read compensation confined to ROM0000..00FF"]


def structural(chips, manifest):
    checks = []
    for name, region, origin, size in CHIPS:
        if len(chips[name]) != size:
            raise ValueError(f"Wrong assembled size for {name}")
        checks.append(f"{name}: {size} bytes, {region} {origin:04X}-{origin+size-1:04X}, physical order")
    for guard in manifest["startup_guards"]:
        expected = bytes.fromhex(guard["bytes"])
        if chips[guard["chip"]][guard["offset"]:guard["offset"]+len(expected)] != expected:
            raise ValueError("Native startup/vector guard changed: "+guard["reason"])
    main = b"".join(chips[name] for name in ("gyrussk.1", "gyrussk.2", "gyrussk.3"))
    if 'eight_character_scores_v1' in manifest.get('features',{}):
        from score_width import validate
        checks += validate(main,manifest['features']['eight_character_scores_v1'])
    bonus = manifest.get('features', {}).get('progressive_formation_bonus_v1')
    if bonus is not None:
        if bonus != {'minimum':1000,'step':500,'maximum':5000,'state_address':0x961e,
                     'per_player':True,'reset_on_death':True,'carry_across_waves':True,
                     'chance_stage_address':0x9609,'chance_stages_per_step':4,
                     'sprite_code_bytes':[0x56,0x57,0x81,0x95]}:
            raise ValueError('Unreviewed progressive formation bonus allocation')
        from capacity import addresses
        stage_tail = '21a40bc3db0d0078' if addresses()['TUNE_SPLIT_AIM'] else 'c3db0d0000000078'
        if (main[0xdcc:0xdf3] != bytes.fromhex('cc5d162e0b347efe18381b360018173a1e96b73a0996f0e603f6f0c932319e'+stage_tail)
                or main[0x165d:0x1662] != bytes.fromhex('2e1ecbfec9')
                or main[0x5a93:0x5a9c] != bytes.fromhex('3a1e96b7f83a0996c9')):
            raise ValueError('Bonus stage must saturate through the player stage-byte rollover')
        # State 18 counts out the final chance result. Only the result exit
        # dispatches to the three-trip check, before the normal advance.
        if (main[0x854:0x858]!=bytes.fromhex('980c913b')
                or main[0xd6b:0xd6e]!=bytes.fromhex('c3713b')
                or main[0x3b71:0x3b80]!=bytes.fromhex('3a0996fe47c2ba0d3a6996a7caba0d')
                or main[0x429a:0x429f]!=bytes.fromhex('fe48cad601')
                or main[0x3d58:0x3d5a]!=bytes.fromhex('fe49')
                or main[0x3ee0:0x3ee9]!=bytes.fromhex('fcbf886a8383f5739e')
                or main[0x4e41:0x4e44]!=bytes.fromhex('c3bc3e')
                or main[0x15ec:0x15ef]!=bytes.fromhex('cd913c')):
            raise ValueError('Three-trip results, HUD or rank dispatch changed')
        # The guarded startup vector still reads the branch displacement
        # at 0991 to enable NMI. The other three values are now literals.
        if main[0x991] != 1:
            raise ValueError('NMI enable byte at 0991 must remain 01')
        for pc, expected in ((0x2b62, '3e0100862777'),
                             (0x5c7c, '3e0100c35b5c'), (0x5cf8, '3e0900c34a5c')):
            if main[pc:pc+6] != bytes.fromhex(expected):
                raise ValueError(f'Chance hit increment or sound command changed at {pc:04X}')
        # These three selectors used to read bytes of the stage increment code.
        if main[0x4e27:0x4e30] != bytes.fromhex('3e1d00cde4073a0996'):
            raise ValueError('HUD command 5 must use STAGE before drawing its number')
        if any(main[pc:pc+6] != bytes((0x3e, command, 0, 0xc3, 0x4a, 0x5c))
               for pc, command in ((0x5d10, 0x0a), (0x5d2d, 0x1e))):
            raise ValueError('Stage rollover must not change sound commands 0A and 1E')
        if main[0x0917:0x091a] != bytes.fromhex('cd4a5a') or main[0x5a4a:0x5a50] != bytes.fromhex('329e91c3a72a'):
            raise ValueError('Formation bonus death reset must precede native player save')
        if main[0x2a8d:0x2aaf] != bytes.fromhex('215d9334211e967ee67ffe08300134182c2b2c2d2e2f56578195211e967ee68077c9'):
            raise ValueError('Per-player formation bonus progression/reset changed')
        if main[0x2abd:0x2adf] != bytes.fromhex('cd935a0f0fe63ffe0838023e0847219e2acffd7701783c47110604ff10fdc32c2b00'):
            raise ValueError('Formation bonus queue or cumulative chance award mapping changed')
        if main[0x413d:0x416d] != bytes.fromhex('000000500000000100000200000300000400000500000600000700000800000900001000001500002000002500003000'):
            raise ValueError('Native BCD award table must remain unchanged')
        from progressive_bonus import validate as validate_bonus_art
        checks += validate_bonus_art(chips)
        checks.append('Formation bonus:1000..5000 by500, regular per life at961E; chance per planet from9609 across lives and loops; native935D and BCD awards retained')
    if "enemy_firepower_v1" in manifest.get("features", {}):
        checks += check_enemy_fire(main, manifest["features"]["enemy_firepower_v1"], 'capacity_trial_v1' in manifest['features'])
    if 'capacity_trial_v1' in manifest.get('features',{}):
        if manifest['features'].get('independent_asteroid_v1')!={'record': 40480, 'view': 40592, 'native_formation_slots': 10, 'private_center_slots': 2, 'ordinary_mover_max': 12, 'population_gate': False, 'formation_gate': False, 'native_stage_enable': True, 'chance_veto': True}:
            raise ValueError('Unreviewed dedicated asteroid pool/eligibility policy')
    if "loop_progression_v1" in manifest.get("features", {}):
        if manifest['features']['loop_progression_v1'] != {'config':'progression.json','boards_per_loop':24,'stage_counter_bits':8,'cache_address':0x9b2d}:
            raise ValueError('Unreviewed loop progression allocation')
        from progression import validate_image
        checks += validate_image(main)
        from progression import validate_motion_clock
        checks += validate_motion_clock(main,manifest['features'].get('geometry_preserving_motion_v1'))
        from progression import count_code, movement_policy, fast_independent, fast_chance
        from movement import validate_movement
        policy=movement_policy()
        checks += validate_movement(main, policy=='native', policy=='formation')
        sub=chips['gyrussk.9']
        clock='dd7e0521479e4690d0af37c900' if fast_independent() else '43434747434743474747474747'
        if sub[0x1ca3:0x1cb0]!=bytes.fromhex(clock):
            raise ValueError('Independent movement timer or state clock table changed')
        if policy=='formation':
            tick=('c5cdc826c1c3cda63aae91a7ca164f3a439ec39849' if fast_chance()
                  else '2a409e7ca7c07dc3b62b000000003a409e320094c9')
            if sub[0x1c4b:0x1c60]!=bytes.fromhex(tick):
                raise ValueError('Shared fire gate changed')
            flight=bytes.fromhex(
                'c2f60bdd7e0afe01dae027c24025dd7e07a7200dcdef26dd7e0a3dc2dc26'
                'dd7e0721439e963812dd770746053aae91a7c29849cd1d4fc3e926'
                'dd3507cd164fc3d526000000')
            if fast_chance():
                flight=bytes.fromhex(
                    'c2f60bdd7e0afe01dae027c2402521439e46dd7e07a7200fc5cdef26c1dd7e0a3dc2dc26'
                    'dd7e07903811dd7707053aae91a7c26d31cd1d4fc3e926dd3507c5cd164fc110cd')
            if sub[0x1cbb:0x1d00]!=flight:
                raise ValueError('Formation dispatch or turn boundary changed')
        elif policy=='native':
            native=bytes.fromhex('af32419ec3ec0b')+bytes(6)
            # Compare instructions to the reconstructed canonical source build.
            original=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
            native+=original[0x4f37:0x4f6f]
            if chips['gyrussk.9'][0x1cbb:0x1d00]!=native:
                raise ValueError('Native movement build must use canonical double-add arithmetic')
        else:
            raise ValueError('Unknown movement dispatch')
        if chips['gyrussk.9'][0x1c80:0x1ca3]!=bytes.fromhex(
                '4f8647e60f77780f0f0f0fe60323772346f579fe1020053a00943d47f18077237023c9'):
            raise ValueError('Movement clocks must retain frame phase and the next accumulator')
        from progression import validate_spacing
        checks += validate_spacing(main,manifest['features'].get('formation_launch_spacing_v1'))
    spread = manifest.get("features", {}).get("enemy_spread_v3")
    if spread is not None:
        if spread != {"target": "current_player_angle", "phase_lane_offsets": [-21, 0, 21, 0], "angle_units_per_turn": 256}:
            raise ValueError("Unreviewed coordinated spread configuration")
        checks.append("Historical spread-v3 metadata retained; format4 encounter controls supersede fixed aim lanes and speed cap" if 'capacity_trial_v1' in manifest['features'] else "Enemy spread v3: current player anchor; phase lanes -21/0/+21/0 angular units;100..133percent inward speed; no additional allocations")
    spinner = manifest.get("features", {}).get("random_spinner_circles_v1")
    if spinner is not None:
        if spinner != {"opening_groups": 2, "four_orbs_from_appearance": 4,
                       "angle_units_per_turn": 256, "minimum_gap_units": 64,
                       "life_counter": 0x900f, "actor_slots": [0x9060,0x9070,0x9080,0x9090]}:
            raise ValueError("Unreviewed random spinner configuration")
        if main[0x0910:0x0917] != bytes.fromhex("afcdd24a32fda7") or main[0x4ad2:0x4ada] != bytes.fromhex("320e93320f90c900"):
            raise ValueError("Spinner life reset must preserve native power-up clear")
        orb_busy_scan='0605c3d09b' if 'capacity_trial_v1' in manifest['features'] else '0605c3e232'
        if main[0x3500:0x3509] != bytes.fromhex("3a05968103320596c9") or main[0x32d2:0x32d7] != bytes.fromhex(orb_busy_scan):
            raise ValueError("Native spinner population increment/player-shot constant changed")
        if main[0x2b04:0x2b22] != bytes.fromhex('218e927e34fe0338023e02210e9386868721222bcffd7701235e1604180a'):
            raise ValueError('Four-orb awards must clamp to native hit3 before the unchanged five-row table')
        if main[0x22c9:0x22d2] != bytes.fromhex('af32f0923c320e93c9'):
            raise ValueError('Orb award index requires the native normalized0/1 power-up setter')
        checks.append("Spinner progression: original3/original3/random3/random4; existing9060..9090 reserved; five ordinary pending attack slots; reset900F/930E on death; borrowed3504=03 retained")
    orb_spread=manifest.get('features',{}).get('spread_orb_awards_v1')
    if orb_spread is not None:
        if orb_spread != {'opening_groups_unchanged':2,'minimum':1500,'step':500,'maximum':3000,
                          'power_independent':True,'counter_address':0x928e,
                          'retired_pointer_rows':[4,5,8,9,16,17]}:
            raise ValueError('Unreviewed spread-orb award allocation')
        for address,expected in ((0x0410,'cdd251'),(0x2a5f,'caf12a'),(0x2a64,'ca9251'),(0x3551,'cdd251'),
             (0x2aeb,'c345510000003a0f90fe03d29a511e063e2afd770116041828'),
             (0x51d2,'3a0b964fe603fe03792802e6fcc3424f'),
             (0x5172,'fe0438023e033cc3ca2a321096c35250'),
             (0x5192,'3a0f90fe03da042b218e927e34c37251')):
            if main[address:address+len(bytes.fromhex(expected))]!=bytes.fromhex(expected):
                raise ValueError(f'Spread-orb award/formation-row guard changed at{address:04X}')
        checks.append('Spread orbs:1500/2000/2500/3000 per-group kill order, both powers; native opening awards; six redundant formation pointer rows retired, all live pointers preserved')
    guaranteed = manifest.get("features", {}).get("guaranteed_spinner_spawn_v1")
    if guaranteed is not None:
        if guaranteed != {"regular_waves_only": True, "maximum_existing_population": 17,
                          "required_groups": 1, "new_rom_or_ram_bytes": 0}:
            raise ValueError("Unreviewed guaranteed orb configuration")
        request = bytes.fromhex("2101963aae91b62e0eb6c02e1dcb76c03a0596fe12d03e01324e92c9")
        pending = bytes.fromhex("2105963a4e92b6c900")
        if main[0x091a:0x0923] != bytes.fromhex("2d7ee68037cd4a16f5") or main[0x164a:0x164c] != bytes.fromhex("1f77"):
            raise ValueError("Per-player death flags must saturate at C0 before the life debit")
        if main[0x2305:0x232a] != request+pending:
            raise ValueError("Guaranteed orb scheduling/pending-wave guard changed")
        if main[0x09b1:0x09b4] != bytes.fromhex("cd2123") or main[0x3257:0x3263] != bytes.fromhex("3a4e92a7c281343a0596a7c8"):
            raise ValueError("Zero-enemy orb allocation or wave-completion call changed")
        checks.append("Guaranteed orbs on regular waves through the first respawn, 0..17 enemies, pending requests block completion")
    challenge = manifest.get("features", {}).get("combat_challenge_v4")
    if challenge is not None:
        from bonus_wins import validate
        checks.append(validate(main, chips["gyrussk.9"]))
        if challenge != {"entry_spacing_percent": "loop_profile", "movement_speed_percent": "loop_profile",
                         "announcement_frames": 120, "result_music_frames": 255,
                         "hit_costs_life": False, "native_actor_slots": 10, "native_bullet_slots": 8,
                         "new_rom_or_ram_bytes": 0, "score_countdown": False, "planet_travel_restored": True, "enemy_fire": False, "static_bonus_breakdown": True}:
            raise ValueError("Unreviewed chance stage configuration")
        if main[0xbaf:0xbb9] != bytes.fromhex("ff1e1eff1e1aff78186a"):
            raise ValueError("Static bonus100x breakdown helper changed")
        if main[0xbe9:0xbec] != bytes.fromhex("c3a01e"):
            raise ValueError("Independent regular/chance launch spacing hook changed")
        if (main[0xc2a:0xc34] != bytes.fromhex("cd430e32ae913d326594") or
                main[0xd03:0xd0b] != bytes.fromhex("21659435c0c3420d")):
            raise ValueError("Challenge must award once and hold the result for 255 frames")
        if (main[0xc34:0xc70] != bytes.fromhex('1118014a3a7e91fe40381ccd241fcd935afe18380604fe3038010478324e93119286cdde50180f47cdaf0b7811b285cdea05111b01ffcd885cc30156')
                or main[0xd10:0xd42] != bytes.fromhex('21409dc3db4e214e937ea7280d35af327e91110e0442ff10fdc9217e91ed674f463600110b0478a7c4260d79a7c83c5fffc9')):
            raise ValueError('Perfect bonus must display and pay 10000/20000/30000 once')
        if main[0xcb6:0xcf7] != bytes.fromhex("3a009447e607c0780f0f0fe60321f30ccf212e8311dbff0e140605772c10fc190d20f6c92d87064847faf53983a7b1f56d834847483948ee8b3783679e0101000f"):
            raise ValueError("Native credit flash/text/borrowed constants must remain intact")
        if main[0x5c82:0x5c88] != bytes.fromhex("3ac809c34a5c") or main[0x9c8] != 0x35:
            raise ValueError("Borrowed sound command35 changed")
        if main[0xc1c:0xc23] != bytes.fromhex("cdfc0bc0c32a0c") or main[0xbfc:0xc04] != bytes.fromhex("2105963a0196b6c9"):
            raise ValueError("Challenge must finish all pending groups without collision processing")
        if main[0x2bfc:0x2c08] != bytes.fromhex("3aae91a7c03a1e9147fd7e00"):
            raise ValueError("Bonus enemy fire must be vetoed; regular radius unchanged")
        if main[0x4f11:0x4f16] != bytes.fromhex("3e01c37053") or main[0xe69:0xe6f] != bytes.fromhex("cd5251cd9e5d"):
            raise ValueError("Challenge motion hook or native travel music sequence changed")
        if (main[0x5f50:0x5f53]!=bytes.fromhex("cd0b0d") or
                main[0xd0b:0xd10]!=bytes.fromhex("3e2bc39c5c") or
                main[0x5c9a:0x5ca6]!=bytes.fromhex("3e05f53effcd5b5cf1c33f5c") or
                main[0xc7c:0xc7f]!=bytes.fromhex("cd9a5c")):
            raise ValueError("Opening and later warp sound routes changed")
        from capacity import addresses
        split = addresses()['TUNE_SPLIT_AIM']
        wait = 0xb9a - 4*split
        if main[0xb71:wait] != (bytes.fromhex("cd0438cd684bcdf23acd3f4f0f0fe607c6205f1601ff")
                               + bytes(5-4*split) + bytes.fromhex("cdce5dcd861b3efb323b94c30b08")):
            raise ValueError("Native planet-approach initialization changed")
        if main[wait:wait+14] != bytes.fromhex("cd3138cdd81ba7c0cd9b0cc3700c") or (not split and main[wait+14:0xbaf] != bytes(7)):
            raise ValueError("Double-speed travel or arrival-triggered caption erase changed")
        if (main[0xd97:0xda2]!=bytes.fromhex("cd3138cdd81ba7c0cd2e17") or
                main[0x1bc3:0x1be0]!=bytes.fromhex("cb1ccb1dcb2ccb1dcb2ccb1d0604cb2ccb1d10fac9cde01bb7c8c3e01b")):
            raise ValueError("Ship travel must stop on the first terminal tick")
        if main[0xc9b:0xca0] != bytes.fromhex("112003ffc9") or main[0xbb9:0xbbc] != bytes.fromhex("c3a00c") or main[0xbe7:0xbe9] != bytes((0x18, (wait-3-0xbe9) & 255)):
            raise ValueError("Planet caption or post-travel banner state changed")
        checks.append("Chance stage v4:independent loop-selected launch spacing and movement clocks; double-speed planet travel then120-frame announcement; static100x kill-count breakdown; no bonus enemy fire; immediate 100 per hit or 10000/20000/30000 perfect; full double-speed 255-frame score tune; ten actors/eight bullets; no new allocations")
    formations = manifest.get("features", {}).get("three_warp_formations_v1")
    if formations is not None:
        if formations != {"combat_waves_per_planet":3,"first_stage_warps":3,"regular_phase_transforms":["identity","left_right","top_bottom"],"chance_phase":3,"stage_cycle_length":24,"new_ram_bytes":0,"physical_rom_expansion":0}:
            raise ValueError("Unreviewed three-wave formation configuration")
        if main[0xdf2:0xdfa] != bytes.fromhex("7800e603fe03286f"):
            raise ValueError("Chance must follow three regular waves")
        if main[0x4f37:0x4f48] != bytes.fromhex("cddb4ec3f64e00003a0b96d601d03e17c9"):
            raise ValueError("Fixed2x vector or shifted native stage adapter changed")
        if main[0x25ac:0x25b0]+main[0x25b1:0x25b9] != bytes.fromhex("3a099606e603878721cf25df"):
            raise ValueError("Caption colors must use raw stage phases0/1/2 within three native rows")
        if main[0x089a:0x08b3] != bytes.fromhex("3a0996a7cab65d00e603f7bc5dc25dc85db65d3a0b96c3a108"):
            raise ValueError("Only the first stage may introduce the standard three-warp track")
        for address in (0x0b7a,0x38c9,0x38d6,0x4b68,0x4d27):
            if main[address:address+3] != bytes.fromhex("cd3f4f"):
                raise ValueError(f"Unadapted original cycle reader at{address:04X}")
        if main[0x3179:0x317c]!=bytes.fromhex('c34c52') or main[0x51fc:0x51ff]!=bytes.fromhex('cd3f4f'):
            raise ValueError('Chance renderer must retain the normalized native stage adapter')
        if not orb_spread and main[0x3551:0x3554]!=bytes.fromhex('cd3f4f'):
            raise ValueError('Unadapted native formation row selector')
        for stage in ([] if orb_spread else range(24)):
            if stage%4==2:continue
            base=0 if stage in (23,0,1)else ((stage+1)//4)*4-1
            if main[0x5152+stage*8:0x515a+stage*8] != main[0x5152+base*8:0x515a+base*8]:
                raise ValueError("Three regular waves must share their planet's base formation")
        checks.append("Three warps per planet from opening Neptune; phase0 normal,1 left/right,2 top/bottom,3 chance; original stage adapters, same actor pools and physical capacities")
    life_counter = manifest.get("features", {}).get("life_counter_v1")
    if life_counter:
        from lives import validate
        checks += validate(main,life_counter)
    independent = manifest.get("features", {}).get("independent_formation_groups_v1")
    if independent is not None:
        from capacity import addresses
        link=addresses()
        expected={'policy_key':'random_formations','policy_cache_bit':7,
                  'queued_catalog_id':0x9b2f,'actor_vector_offset':4,
                  'regular_pool':[0,4,8,9,12,13,16,18,20,21],
                  'chance_pool':list(range(24,48)),
                  'regular_count':9,'chance_count':10,'survival_count':6}
        if independent!=expected or main[0x1602:0x160e]!=bytes([0,0,4,4]+expected['regular_pool'][2:]):
            raise ValueError('Independent formation pools/allocation changed')
        native_dispatch = policy=='native'
        guards={0x3f2:'dd7704c35404',0x160e:'3aae91e601c609c9',
                0x4f16:'3aae91a720f5'+('' if native_dispatch else '47')+'2a77947ca77d200addcb0a56c2765fdd7e04',
                (0x4f2e if native_dispatch else 0x4f2f):'21b937d7ebc3'+('c8a600' if native_dispatch else '413c'),
                0x5f76:'3a0b96cdd614c3'+('2e4f' if native_dispatch else '2f4f'),
                0x5409:'08cc5802f60108c9',0x53a9:'cdd202',0x2d2:'2a0c9bcb7cc0cd765623220c9bc9',
                0x4fa8:'cdd2022bc3'+link['TUNE_RELEASE_BATCH'].to_bytes(2,'little').hex(),
                0x3581:'cd'+link['TUNE_ACTOR_VECTOR'].to_bytes(2,'little').hex()}
        for address,raw in guards.items():
            if main[address:address+len(bytes.fromhex(raw))]!=bytes.fromhex(raw):
                raise ValueError(f'Independent formation hook changed at{address:04X}')
        checks.append('Distinct planets: four of six per attempt, optional mixed chance groups exclude regular Earth; queued ID/pointer reused at release; nine regular/ten chance/six survival entries; per-actor source vector retained; original pools/chips')
    entrances = manifest.get("features", {}).get("random_formation_entrances_v1")
    if entrances is not None:
        if entrances != {"regular_and_chance": True, "rotation_units": 256,
                         "random_angular_reversal": True, "warning_frames": 242,
                         "state_range": [0x9b00,0x9b30], "tile_codes": entrances["tile_codes"],
                         "additional_actors": 0, "physical_rom_expansion": 0}:
            raise ValueError("Unreviewed entrance/warning allocation")
        for address, expected in ((0x355e,"cdff2700" if "survival_wave_v1" in manifest.get("features",{}) else "cd200300"),(0x3581,"cd"+link["TUNE_ACTOR_VECTOR"].to_bytes(2,"little").hex() if independent else "cd5404"),
                                  (0x358c,"cd7404"),(0x359a,"cda61e"),
                                  (0x5c1f,"c33611"),(0x57e9,"cd7104"),(0x367a,"cdf553"),
                                  (0x5f4,"c3a153"),(0x26be,"3a0090"),(0x3658,"cd115400"),(0x0376,"220c9b00")):
            if main[address:address+len(bytes.fromhex(expected))] != bytes.fromhex(expected):
                raise ValueError(f"Entrance hook changed at{address:04X}")
        if "survival_wave_v1" not in manifest.get("features",{}) and main[0x35a8:0x35b3] != bytes.fromhex("d9dd7e0987c6606f26377e"):
            raise ValueError("Native coordinate lookup page-bound assumption changed")
        for row in ([2,3,6,7,10,11,14,15,18,19,22,23] if orb_spread else range(24)):
            counts=[main[0x5300+main[int.from_bytes(main[0x5152+row*8+i*2:0x5154+row*8+i*2],'little')]] for i in range(4)]
            if any(n>10 for n in counts) or sum(counts)!=(40 if row%4==2 else 36):
                raise ValueError("Native IDs/ten-slot formation capacity exceeded")
        if main[0x4f6f] != 0:
            raise ValueError("Native zero borrowed for group transform changed")
        # Sample all five ports, stage the player, then copy and signal A702.
        # Both counted loops and the strided tail retain the same output ranges.
        if main[0x244:0x263] != bytes.fromhex("3a00a787f6a0572100985d01f000cdf120c33304c5d5e5cdd759e1d1c1c900"):
            raise ValueError("Alternating bank selection or 240-byte transfer changed")
        if main[0x263:0x26f]+main[0x16a:0x170]!=bytes.fromhex("2c2c7e2d2de63ffe08c36a017ec01fc61dc9"):
            raise ValueError("Only player shots may receive the muzzle offset")
        if main[0x433:0x454]+main[0x1fa7:0x1faf]!=bytes.fromhex(
                "14592100997efe2d3805fe37dc6302121c2ceda0eda0eda07dfe1820e804c3a71f0e20cdf120c3a904"):
            raise ValueError("Six player views and 33 remaining sprite bytes must be transferred")
        if main[0x201d:0x204a]!=bytes.fromhex(
                "141aa7c2511fcb592809cbd31acb93a7c2511f6b790f0fb3f680eb3632eb2c1c0deda0eda0eda0ea3720c3531f"):
            raise ValueError("Launch must use free display records and publish after the complete copy")
        suffix = bytes.fromhex("eda03e07"+"2c2c1c1ceda0eda0"+"3d20f52c2c1c1c1829")
        if main[0x4a9:0x4be]!=suffix or main[0x4e7:0x4ea]!=bytes.fromhex("c3bb9a"):
            raise ValueError("Strided sprite transfer or expanded tail changed")
        if main[0x4be:0x4e7]!=bytes.fromhex("2a2b942c7de603c07cfe11280dd605fe03d0b72005cd2c12a7c0cd57183a00a787eea2573a009037c9"):
            raise ValueError("Early player state gates changed")
        if main[0x119:0x122]!=bytes.fromhex("3e003201a7af3202a7") or main[0x2563:0x256d]!=bytes.fromhex("c0210098011000c3f120"):
            raise ValueError("Live ship must refresh only the four ship pieces in the display bank")
        if main[0x14f:0x164]!=bytes.fromhex("cdbe043c1e00dc6325cd301fcd44022100012201a7"):
            raise ValueError("Player must be staged before sprite copy and buffer release")
        if main[0x136]!=7 or main[0x5cac:0x5caf]!=bytes.fromhex("3a3601"):
            raise ValueError("Enemy fire sound must still read command 07")
        for site, size in ((0x2561,12),(0x2e16,6),(0x08bf,6),(0x0c0d,6)):
            if main[site:site+2]!=bytes((0x18,size-2)):
                raise ValueError("Late player update must be skipped")
        from entry_formations import flags
        sub=chips['gyrussk.9']
        if main[0x5422:0x5427] != bytes.fromhex('ed44e03dc9') or main[0x3db:0x3de] != bytes.fromhex('cdb452') or main[0x53d0:0x53d9] != bytes.fromhex('211a9b7eee0177c900'):
            raise ValueError('Both emanation cells must lie inside the actual crossing sprite')
        if (main[0x5250:0x5260] != bytes.fromhex('2a049bcb1cd2d0567de606c35f550045')
                or main[0x555f:0x556b] != bytes.fromhex('cd9e54fd7e00ba3fd8c35f52')
                or main[0x549e:0x54ac] != bytes.fromhex('1113bbc81110cbcb7dc0110fd0c9')
                or sub[186]!=19
                or sub[207]!=15
                or any(sub[r]!=16 for r in range(199,203))):
            raise ValueError('Center gates require 15px for Mars and Low Curl, 16px for High Curl and 19px for paired streams')
        if main[0x570e:0x574e]!=bytes(sub[0x601+2*i]for i in range(64)):
            raise ValueError('Warning projection must use the native source-built radius/trig data')
        catalog_document=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
        catalog=catalog_document['formations']
        if len(catalog)!=48 or [f['id']for f in catalog]!=list(range(48)):
            raise ValueError("Expected48 regular/chance formation definitions")
        if any(f['paired']and not f['inner']and (len(f['records'])+1)//2!=5 for f in catalog):
            raise ValueError('Paired forecast phase-source mapping requires second stream actor5')
        if main[0x574e:0x577e]!=bytes(flags(f)for f in catalog):
            raise ValueError("Warning type/direction metadata differs from formation catalog")
        from entry_formations import ROTATION_BINS
        if any(f['entry_rotation_bins']!=list(ROTATION_BINS)for f in catalog):
            raise ValueError('Every regular/chance formation needs sixteen evenly spaced rotations')
        if catalog_document.get('entry_bins_per_formation')!=16 or main[0x154c]!=0x1f or main[0x154f]!=0x29:
            raise ValueError('Entrance bins must preserve borrowed native constants')
        if main[0x5318:0x531d]!=bytes.fromhex('e6f0c37b02'):
            raise ValueError('Entrance selector must use bits4..7, independently of direction bit0')
        if main[0x5666:0x566b]!=bytes.fromhex('21f803cfc9'):
            raise ValueError('Warning profiles must use unchanged native geometry')
        if main[0x3346:0x3349]!=bytes.fromhex('c3164f'):
            raise ValueError('Forecast must use native geometric steps')
        from formation_model import transform
        # The catalog retains stable source IDs. Descriptors follow source
        # order in the five fixed banks, including aliases shared across rows.
        sources=sorted({f['storage_address'] for f in catalog})
        locations=[base+7*j for base,count in ((0x2154,4),(0x526f,8),(0x5466,8),(0x5536,4),(0x556e,4)) for j in range(count)]
        descriptors=dict(zip(sources,locations,strict=True))
        for f in catalog:
            if f['storage_rotation']&31 or not isinstance(f['storage_reverse'],bool):
                raise ValueError('Packed storage transforms require32-unit rotations and boolean reversal')
            p=descriptors[f['storage_address']]
            records=unpack_batch(main,p)
            if transform(records,rotation=f['storage_rotation'],reverse=f['storage_reverse'])!=[tuple(r)for r in f['records']]:
                raise ValueError(f"Formation storage alias changed geometry: {f['id']}")
            row=((f['id']%24//4)*4+(2 if f['chance']else 23))%24
            for phase in ([row]if f['chance'] or orb_spread else [row,(row+1)%24,(row+2)%24]):
                slot=0x5152+phase*8+(f['batch']-1)*2
                if int.from_bytes(main[slot:slot+2],'little')!=p:
                    raise ValueError('Formation pointer does not reference its proved storage alias')
            planet=f['id']%24//4;speed_row=max(0,planet*4-1)
            base=0x5092 if f['chance'] else int.from_bytes(main[0x37b9+2*speed_row:0x37bb+2*speed_row],'little')
            from survival import vector
            movement=vector(main,base)
            r=f['records'][0][1]&127
            route=int.from_bytes(main[0x577e+2*r:0x5780+2*r],'little')
            first_radial=first_angular=None
            for segment in range(256):
                heading=main[route+2*segment]
                if heading>=254:break
                q=(heading+4)&255;offset=(q>>2)&0x3e
                angular=int.from_bytes(movement[offset:offset+2],'little',signed=True)
                radial_address=base+offset+(48 if q<64 else -16)
                radial=int.from_bytes(movement[radial_address-base:radial_address-base+2],'little',signed=True)
                if first_radial is None:first_radial=radial
                if angular:first_angular=angular;break
            if first_radial is None or first_angular is None or f['inner']!=(first_radial<0) or f['low_route_clockwise']!=(first_angular>0):
                raise ValueError('Warning origin/direction metadata disagrees with native route vectors')
        for selection in range(8):
            slot=0x36ba+selection*3
            table=int.from_bytes(main[slot:slot+2],'little');row=main[slot+2]
            if row not in (1,3,7,12,15):raise ValueError('Unreviewed native secondary vector selector')
            for batch in range(4):
                f=catalog[((row+1)&0xfc)+batch]
                if int.from_bytes(main[table+batch*2:table+batch*2+2],'little')!=descriptors[f['storage_address']]:
                    raise ValueError('Secondary selector bypasses its proved storage alias')
        if main[0x3345]!=0xc9 or main[0x4ab2]!=0xc9 or main[0x4ab3:0x4abb]!=bytes.fromhex('6465656666676767'):
            raise ValueError('Native boundaries/appearance data beside retired launch records changed')
        if main[0x2ff9:0x2fff]!=bytes.fromhex('e60ecfc3252f'):
            raise ValueError('Native1116/1126 appearance lookup must remain bounded to16 bytes')
        from entry_formations import arrows, encode_glyph, profile
        # Low Curl selects the trailing symbol by its packed route profile.
        if [f['id'] for f in catalog if profile(f) == 0x3a] != [13,15]:
            raise ValueError('Both Low Curl variants must exclusively own profile 3A')
        owned=catalog_document['owned_codes']
        codes=[f['glyph_code']for f in catalog]+catalog_document['arrow_codes']
        bases=catalog_document['arrow_codes'][:16]
        if len(owned)!=len(set(owned)) or len(owned)!=56 or not set(codes)<=set(owned) or any(not 0<=c<256 for c in owned):
            raise ValueError("Warning glyph codes exceed the reviewed56-code allocation")
        if catalog_document['arrow_codes']!=bases+[c+1 for c in bases] or len(set(catalog_document['arrow_codes']))!=32 or catalog_document['arrow_directions']!=16:
            raise ValueError("Measured16-bearing curve layout changed")
        if not set(main[0x3398:0x345c])<=set(catalog_document['title_codes']) or set(codes)&set(catalog_document['title_codes']):
            raise ValueError("Warning allocation overlaps native title/blank glyphs")
        if 'combined_title_logo_v1' in manifest.get('features',{}):
            if manifest['features']['combined_title_logo_v1']!={'source':'title-logo.json','width':224,'height':56,'native_cells':196,'additional_cells':0,'graphics_chip':'gyrussk.4'}:
                raise ValueError('Unreviewed combined title allocation')
            from title_logo import validate_image
            checks+=validate_image(chips)
        elif sorted(set(main[0x3398:0x345c])|{0x83})!=catalog_document['title_codes']:
            raise ValueError('Native title map changed without an explicit title feature')
        if entrances['tile_codes']!=[256+c for c in owned] or any(main[0x3f8+((f["id"]>>1)&~1)+(f["id"]&1)]!=profile(f,formation_speed_percent=125)for f in catalog) or main[0x5525:0x5535]!=bytes(bases):
            raise ValueError("Runtime glyph map differs from reviewed allocation")
        for f in catalog:
            base_profile=profile(f,formation_speed_percent=125)
            for entry in (100,125,150):
                for bonus in (100,125,150,175):
                    adjusted=base_profile
                    if adjusted!=profile(f,formation_speed_percent=entry,bonus_speed_percent=bonus):
                        raise ValueError('Runtime arrow calibration differs from source speed metadata')
        from generate_warning_art import icon_banks
        regular, bonus = icon_banks(catalog)
        if [(f['id'],bool(profile(f)&128)) for f in catalog if f['inner'] and profile(f)&2] != [(12,True),(13,False),(14,True),(15,False)]:
            raise ValueError('Early exit marker must select only both Jupiter combat shapes')
        for f in catalog:
            if f['inner']:
                single = bool(profile(f) & 6)
                if single == f['paired'] or (single and bool(profile(f) & 128) != (f['id'] in (12,14))):
                    raise ValueError('Inner icon bits must distinguish paired streams, High Curl and other singles')
        if main[0x1540:0x154c]!=bytes(regular) or main[0x1550:0x155c]!=bytes(bonus):
            raise ValueError('Combat or bonus warning table differs from source')
        for f in catalog:
            layout = flags(f) if f['id'] < 40 else flags(f) & ~5  # 046B clears start-row bits
            slot = (profile(f) & 7) + (layout & 4)
            bank = 0x1550 if f['chance'] else 0x1540
            if main[bank+slot] != f['glyph_code']:
                raise ValueError(f'Wrong indicator for queued formation {f["id"]}')
        if (main[0x3b8:0x3d4] != bytes.fromhex('dd21109b2a049b7ce602c6024732039b7ce60467cdb354214015cf4f')
                or main[0x54b3:0x54be] != bytes.fromhex('7de60784cd3845d8c610c9')
                or main[0x4538:0x4540] != bytes.fromhex('5f3a2f9bfe187bc9')):
            raise ValueError('Queued formation indicator lookup changed')
        if any(f['arrow_offset']%8 or not (-128<=f['arrow_offset']<128 and f['arrow_offset']!=0) or f['arrow_window_frames']!=16 or f['arrow_max_error_degrees']>30 for f in catalog):
            raise ValueError('Unvalidated per-formation outgoing path profile')
        if main[0x3530:0x353d]!=bytes.fromhex('212e907ea7c2ca3535dd211090') or main[0x1136:0x1146]!=bytes.fromhex('cd4f00cd5255cd5a56c3800200000000'):
            raise ValueError('Native release timing / real-frame warning tick hook changed')
        if catalog_document['warning_frames']!=242 or main[0x48c:0x48f]!=bytes.fromhex('c3e90b'):
            raise ValueError('Warnings must preserve maximum lifetime metadata and independent member spacing')
        if manifest['features'].get('queued_formation_warning_v1')!={'lookahead_groups':1,'additional_launch_wait_frames':0,'schedule':'penultimate_appearance_max242_video_frames_240_updates_native_release','rapid_clear_minimum':False,'reserved_catalog_address':0x9b2f,'queue_flag_address':0x9b02,'vector_padding_code':[0x4f,0x60]}:
            raise ValueError('Unreviewed queued warning allocation')
        if main[0x4f:0x5e]!=bytes.fromhex('3a039b210e9bb6c0cde502d0c36f02'):
            raise ValueError('Queue must require idle warning storage and a valid native sequence state')
        if main[0x26cc:0x26cf]!=bytes.fromhex('c36104') or main[0x2a84:0x2a87]!=bytes.fromhex('cdfe55'):
            raise ValueError('Forward warning clock must follow native appearances and last-enemy bonus')
        if main[0x461:0x471]!=bytes.fromhex('c3e51e32fe9132989ec9cb80cb9079c9'):
            raise ValueError('Appearance/count trampoline must preserve native route and cohort ownership')
        if main[0x5552:0x555f]!=bytes.fromhex('3a039ba7c8212c9b35c0c3ef56'):
            raise ValueError('Visible-warning lifetime must erase artwork without forgetting the queued formation')
        schedule=bytes.fromhex('dde53a029ba7cce756dde121989e7ea7280135c3ef26')
        schedule+=bytes.fromhex(count_code(policy))
        schedule+=bytes.fromhex('3ef0322c9bc3bb4a3a0094e6080e3ec80cc900')
        if main[0x1ee5:0x1f19]!=schedule or main[0x55fe:0x5607]!=bytes.fromhex('c3865dcd925dc30b08'):
            raise ValueError('Penultimate-appearance schedule or native clear-bonus sound hook changed')
        if main[0x53d9:0x53f5] != bytes.fromhex('dd7500dd7401dd77047edd7702cb947edd7703cbd4110500dd19c900'):
            raise ValueError('Warning cell save must preserve the icon, count and tile address')
        if main[0x3ea:0x3f2]!=bytes.fromhex('3e02320e9bc3061f'):
            raise ValueError('A published cue must arm its lifetime once and retain published-state2 after expiry')
        for code,pixels in zip(codes,[f['glyph']for f in catalog]+arrows()):
            if chips['gyrussk.4'][(code+256)*16:(code+257)*16]!=encode_glyph(pixels):
                raise ValueError("Warning artwork differs from source formation catalog")
        if catalog_document.get('outer_warning_gate') != {'radius_parameter':40,'radius_pixels':111,'marker_radius_pixels':108,'overshoot_parameter_end':45,'reference':'native ship collision orbit5921'} or sub[40]!=111:
            raise ValueError('Outer warning must use the native ship orbit')
        if main[0x56d0:0x56de] != bytes.fromhex('fd7e00d628fe053fd81e6cc35f52'):
            raise ValueError('Outer forecast must wait for the actual inward orbit crossing')
        for address, expected in ((0x280,'3a039ba7cae15647cde502d2de56'),
                                  (0x28e,'3a0094e6080e2120020e2f21109b'),(0x48f,'f5af32029b32039b320e9bf13200c0c9'),
                                  (0x565a,'cde502d2e756c39e55'),
                                  (0x559e,'cdab9ad0c3b80300'),
                                  (0x56de,'cde756214395c3225c'),
                                  (0x56e7,'f5cdef56f1c38f043a039ba7c8470e00c39902')):
            if main[address:address+len(bytes.fromhex(expected))] != bytes.fromhex(expected):
                raise ValueError(f'Warning cleanup/drain/reset contract changed at{address:04X}')
        if any(type(f.get('direction_reference_clockwise')) is not bool for f in catalog):
            raise ValueError('Retain formation direction reference separately from warning arrow bearing')
        from entry_formations import BONUS_STARTS, rotation_for_sample
        if main[0x39d:0x3a5] != bytes(x << 3 for x in BONUS_STARTS):
            raise ValueError('Bonus start table differs from the screened rotations')
        for index, f in enumerate(catalog):
            selected = {rotation_for_sample(index, value) for value in range(256)}
            if sorted(selected) != f.get('allowed_rotations', f['entry_rotation_bins']):
                raise ValueError(f'Incorrect allowed rotations for formation {index}')
        if independent:
            # Two source variants (bit 1) always describe the same bonus shape.
            # DRAW_PLANET uses contiguous four-record blocks in both halves.
            planets = [catalog[i]['planet'] for i in range(0,24,4)]
            if len(set(planets)) != 6 or any(catalog[i]['planet'] != planets[(i % 24)//4] for i in range(48)):
                raise ValueError('Formation draws require six matching planet blocks in each half')
            regular = [catalog[i]['formation_type'] for i in independent['regular_pool']]
            bonus = [catalog[i]['formation_type'] for i in independent['chance_pool']]
            if (len(set(regular)) != 10 or len(set(bonus)) != 12
                    or any(shape != bonus[i ^ 2] for i, shape in enumerate(bonus))):
                raise ValueError('Formation draws require ten distinct regular shapes and twelve paired bonus shapes')
            if main[0xe8d:0xe90] != bytes.fromhex('cdd341') or main[0x32a:0x32e] != bytes.fromhex('3a0b9657'):
                raise ValueError('Bonus profile or ordered formation phase missing')
        direction_code = bytes.fromhex('477bfe28300b7ae6433d79c078070707c979e60380e60f219b03cfa9e638a94fc36b04000000')
        if main[0x422b:0x4251] != direction_code:
            raise ValueError('Queued rotation and direction selector changed')
        checks.append('Formation direction: ordered two-warps CCW, all randomized groups use the direction sample; queued transform shared by warnings and release')
        checks.append("Random entrances: sixteen rotations except eight screened rotations for bonus patterns 40..47; independent reversal; bounded foreground gate forecast and speed-calibrated16-bearing arrows;48 mapped RAM bytes; no launch delays or added actors/chips")
    # Reset0000 -> 04EA: B=0 iterates 256 bytes, 0F10..100F, then
    # SUB B3 / JP NZ,3785. This is Gyruss's native test, not Pac-Man's sums.
    if main[0x04ea:0x0519] != bytes.fromhex(manifest["native_startup_bytes"]):
        raise ValueError("Native startup checksum routine changed")
    if sum(main[0x0f10:0x1010]) & 255 != 0xb3:
        raise ValueError("Native startup 0F10-100F checksum must equal B3")
    if main[0x057f:0x057f+len(TITLE_DRAW_SUM_ROUTINE)] != TITLE_DRAW_SUM_ROUTINE:
        raise ValueError('Native title-draw sum loop/ADD E5/JP NZ4876 changed')
    if main[0x4cca:0x4cca+len(MARS_LIFE_SUM_ROUTINE)] != MARS_LIFE_SUM_ROUTINE:
        raise ValueError("Native Mars life-counter sum routine4CCA changed")
    for origin, size, expected, caller in INTEGRITY_REGIONS:
        if caller in COPYRIGHT_SUM_ROUTINES:
            site, template = COPYRIGHT_SUM_ROUTINES[caller]
            expected = main[site+11]
            guarded = bytearray(template)
            guarded[11] = expected
            if main[site:site+len(guarded)] != guarded:
                raise ValueError(f"Native copyright checksum routine/failure branch changed at {caller}")
        if caller == "2E2C" and "queued_formation_warning_v1" in manifest.get("features",{}):
            expected = main[0x2e37]
            protected=bytearray.fromhex("2150150600af862310fcd68cc20000")
            protected[11]=expected
            if main[0x2e2c:0x2e3b]!=protected:
                raise ValueError("Native1550-region additive loop/failure branch changed")
        if caller == "1B77":
            guarded = bytearray(ATTRACT_SUM_ROUTINE)
            guarded[10] = main[0x1b81]
            if main[0x1b77:0x1b77+len(guarded)] != guarded:
                raise ValueError("Native attract additive test/failure branch changed")
            expected = (-main[0x1b81]) & 255
        if sum(main[origin:origin+size]) & 255 != expected:
            raise ValueError(f"Native checksum at {caller}: {origin:04X}+{size} must sum to {expected:02X}")
        checks.append(f"Native {caller} checksum: {origin:04X}-{origin+size-1:04X} sum={expected:02X}")
    round_sum = NOVA_ROUND_SUM_ROUTINE if 'random_formation_entrances_v1' in manifest.get('features', {}) else ROUND_SUM_ROUTINE
    if main[0x0da8:0x0dba] != round_sum:
        raise ValueError("Native round-end checksum routine/failure branch changed")
    if sum(main[0x0500:0x0580]) & 255 != 0xc9:
        raise ValueError("Native round-end checksum0500-057F must equalC9")
    if main[0x1ff3:0x2008]!=bytes.fromhex('2156150e803a2b9486230d20fbc694322c94c30b08'):
        raise ValueError('Native resume sum-derived state routine changed')
    if sum(main[0x1556:0x15d6])&255!=0x6c:
        raise ValueError('Native resume sum1556-15D5 must equal6C before state advance')
    checks.append('Native1FF3 sum1556-15D5=6C; state=(mode+sum+94)&FF then native080B; routine unchanged')
    guarded=bytearray.fromhex('060021ed2d97ae2310fcc640c29201')
    guarded[11]=main[0x4067]
    if main[0x405c:0x406b]!=guarded:
        raise ValueError('Native2DED-region XOR loop/failure path changed')
    xor=0
    for value in main[0x2ded:0x2eed]:xor^=value
    if (xor+main[0x4067])&255:
        raise ValueError('Native XOR2DED-2EEC plus4067 must equal00')
    checks.append(f'Native405C XOR2DED-2EEC={xor:02X} plus expected4067={main[0x4067]:02X}; loop and JP NZ0192 retained')
    if main[0x24cd:0x24cd+len(TITLE_BLOCK_XOR_ROUTINE)] != TITLE_BLOCK_XOR_ROUTINE:
        raise ValueError("Native title-block XOR routine/failure branch changed")
    xor = 0
    for value in main[0x0500:0x0700]: xor ^= value
    if xor != 0x2d:
        raise ValueError("Native title-block XOR0500-06FF must equal2D")
    checks += ["Native 0DA8 round-end sum0500-057F =C9; conditional reset retained",
               "Native 24CD title-block XOR0500-06FF =2D; conditional failure branch retained"]
    guarded = bytearray(ATTRACT_XOR_ROUTINE)
    guarded[11] = main[0x057a]
    if main[0x056f:0x056f+len(guarded)] != guarded:
        raise ValueError("Native attract XOR test/failure branch changed")
    xor = 0
    for value in main[0x3778:0x37f8]: xor ^= value
    if (xor+main[0x057a]) & 255:
        raise ValueError("Native attract XOR3778-37F7 plus057A must equal00")
    state_site = 0x4569
    guarded = bytearray(COPYRIGHT_STATE_ROUTINE)
    if "queued_formation_warning_v1" in manifest.get("features", {}):
        # Same 128 operands on one page, two subtractions per iteration.
        state_site = 0x4567
        if main[0x454f:state_site] != bytes.fromhex("2a06903a009407077d30017cfd77033af824fd7700cda345"):
            raise ValueError("Asteroid angle, radius or launch draw changed")
        guarded = bytearray.fromhex("215e05af0640962c962c10fac69f322c94c9")
    guarded[0x4574-state_site] = main[0x4574]
    if main[state_site:state_site+len(guarded)] != guarded:
        raise ValueError("Native sum-derived state routine changed")
    if (-sum(main[0x055e:0x05de])+main[0x4574]) & 255 != 7:
        raise ValueError("Native copyright-dependent state calculation must produce07")
    checks += ["Native attract XOR3778-37F7 + operand057A =00; failure branch retained",
               f"Native state at {state_site:04X}: -sum055E-05DD + operand4574 =07; state transition retained"]
    if main[0x4c15:0x4c15+len(STARTUP_XOR_ROUTINE)] != STARTUP_XOR_ROUTINE:
        raise ValueError("Native startup XOR loop/failure branch changed")
    xor = 0
    for value in main[0x0100:0x0200]:
        xor ^= value
    if xor != 0xa9:
        raise ValueError("Native startup XOR of0100-01FF must equalA9")
    checks.append("Native 4C15 startup: XOR0100-01FF =A9; conditional failure branch retained")
    # Spinner initialization overlaps a delayed XOR check. Its native failure
    # branch must remain intact;3504 is also borrowed as the player-shot count.
    if main[0x46d4:0x46e3] != bytes.fromhex("060021a33497ae2310fcc613c2ea04"):
        raise ValueError("Native spinner-region XOR routine/failure branch changed")
    xor = 0
    for value in main[0x34a3:0x35a3]: xor ^= value
    if xor != 0xed or main[0x3504] != 3:
        raise ValueError("Spinner-region XOR34A3-35A2 must equalED; borrowed player-shot count3504 must remain03")
    state = bytearray.fromhex("0e002183463a2b9496230d20fbd60e322b94")
    state[14] = main[0x4288]
    if main[0x427a:0x428c] != state or (sum(main[0x4683:0x4783])+main[0x4288]) & 255:
        raise ValueError("Native spinner-region sum-derived state427A changed")
    checks += ["Native46D4: XOR34A3-35A2=ED; reset branch retained; player-shot constant3504=03",
               "Native427A: sum4683-4782 + operand4288 =00; dispatch state preserved"]
    # 4FB8 seeds A with ROM[0000], then adds every byte0000..5FFF,
    # including0000 again. SUB00 / JP NZ,4FCC must remain enabled.
    if main[0x4fb5:0x4fcf] != FULL_STARTUP_ROUTINE:
        raise ValueError("Native full-program startup checksum loop/failure branch changed")
    if (main[0]+sum(main)) & 255:
        raise ValueError("Native full-program startup checksum must equal00 (ROM[0000] + sum0000-5FFF)")
    checks.append("Native 4FB5 full-program startup: ROM[0000] + sum0000-5FFF =00; failure loop4FCC retained")
    vectors = {}
    sub = chips["gyrussk.9"]
    for address in range(0xfff2, 0x10000, 2):
        target = int.from_bytes(sub[address-0xe000:address-0xe000+2], "big")
        if not 0xe000 <= target <= 0xffff:
            raise ValueError(f"6809 vector {address:04X} points outside ROM: {target:04X}")
        vectors[f"{address:04X}"] = f"{target:04X}"
    checks += ["Native reset/NMI/startup bytes and 6809 vectors retained",
               "Native 04EA startup: 8-bit sum of 0F10-100F = B3; SUB B3 / JP NZ,3785 retained",
               "Other service/secondary-CPU integrity paths still require review before behavior changes"]
    if 'survival_wave_v1' in manifest.get('features',{}):
        from survival import validate
        checks+=validate(main,manifest['features']['survival_wave_v1'])
    if 'capacity_trial_v1' in manifest.get('features',{}):
        from capacity import validate
        checks+=validate(main,chips['gyrussk.9'],manifest['features']['capacity_trial_v1'],manifest['features'].get('adaptive_combat_stars_v1'))
    return checks, vectors


def run7(arguments, output, name):
    result = subprocess.run([str(resolve(config()["seven_zip"])), *map(str, arguments)],
                            text=True, capture_output=True, timeout=120)
    write(output/(name+".log"), result.stdout+result.stderr)
    if result.returncode != 0:
        raise ValueError(f"7-Zip failed ({name}); see build log")
    return result.stdout


def archive_entries(archive, output, name):
    listing = run7(["l", "-slt", archive], output, name)
    result = {}
    for block in listing.split("----------", 1)[1].strip().split("\n\n"):
        fields = dict(line.split(" = ", 1) for line in block.splitlines() if " = " in line)
        if "Path" not in fields:
            continue
        path = fields["Path"].replace("\\", "/")
        if path in result or PurePosixPath(path).is_absolute() or any(p in ("", ".", "..") for p in path.split("/")) or ":" in path:
            raise ValueError("Unsafe or duplicate archive path: "+path)
        result[path] = {"size": int(fields["Size"]), "directory": "D" in fields.get("Attributes", "")}
    if not result:
        raise ValueError("Empty archive")
    return result


def verify_members(before, after, replacements):
    if before.keys() != after.keys():
        raise ValueError("Archive members or directory structure changed")
    for name, original in before.items():
        expected = replacements.get(name, original)
        if after[name] != expected:
            raise ValueError("Unexpected archive member bytes: "+name)
    if not replacements.keys() <= before.keys():
        raise ValueError("Replacement absent from original archive")


# The variation assembles only the changed sound instructions. The remaining
# bytes come from the immutable local sound member during packaging, never CI.
SOUND_SPANS = (
    (0x0050, bytes.fromhex('fe2bd0')),
    (0x0164, b''.join(bytes((0xdd,0x21,lo,0x60,0xcd,0x81,0x02))
                      for lo in range(8,0x74,12)) + bytes.fromhex('c3fd00')),
    (0x01bf, bytes.fromhex('21b80b')),
    (0x039c, bytes.fromhex('210001')),
    (0x0470, bytes.fromhex('eda0eda0') + b''.join(
        bytes((0x1e,lo,0xed,0xa0,0xed,0xa0)) for lo in range(0x16,0x6b,12))),
    (0x0c0a, bytes.fromhex('0606')),
    (0x0c2a, bytes.fromhex('a00a')),
    (0x0dbe, bytes.fromhex('0108031f0500c1a0806005086a')),
)


def assemble_sound(assembler, asm, output):
    source = asm/'sound/tempo.asm'
    binary = output/'sound-tempo.bin'
    cmd = [str(assembler), '--nologo', '--syntax=abf', '--raw='+str(binary),
           '--lst='+str(output/'sound-tempo.lst'), str(source)]
    process = subprocess.run(cmd, cwd=asm, capture_output=True, text=True, timeout=60)
    write(output/'sound-tempo.log', process.stdout+process.stderr)
    if process.returncode:
        raise ValueError('Sound assembly failed: '+process.stdout+process.stderr)
    data = binary.read_bytes()
    if len(data) != sum(len(orig) for _,orig in SOUND_SPANS):
        raise ValueError('Unexpected sound patch size')
    return data


def apply_sound_tempo(original, data):
    result = bytearray(original)
    pos = end = 0
    for offset, expected in SOUND_SPANS:
        if offset < end or original[offset:offset+len(expected)] != expected:
            raise ValueError(f'Unexpected sound code at {offset:04X}')
        end = offset + len(expected)
        result[offset:end] = data[pos:pos+len(expected)]
        pos += len(expected)
    if pos != len(data) or len(result) != len(original) or len(original) != 0x2000:
        raise ValueError('Invalid sound chip layout')
    return bytes(result)


def package(chips, output, sound_tempo=None):
    template = resolve(config()["deployment"]["template"])
    before = archive_entries(template, output, "template-members")
    for name, size in SOUND:
        if before.get(name) != {"size": size, "directory": False}:
            raise ValueError("Missing sound input: "+name)
    template_hash = sha(template.read_bytes())
    archive = output/"mame-roms/gyruss.zip"
    archive.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="gyruss-package-", dir=output) as temp:
        temp = Path(temp)
        original, updated = temp/"original", temp/"updated"
        run7(["x", "-y", "-o"+str(original), template], output, "template-extract")
        members = {name: None if item["directory"] else (original/name).read_bytes() for name, item in before.items()}
        if sound_tempo is not None:
            chips = dict(chips)
            chips['gyrussk.1a'] = apply_sound_tempo(members['gyrussk.1a'], sound_tempo)
        for name, data in chips.items():
            if before.get(name) != {"size": len(data), "directory": False}:
                raise ValueError("Invalid replacement location: "+name)
        stage = temp/"stage"
        shutil.copytree(original, stage)
        for name, data in chips.items():
            (stage/name).chmod((stage/name).stat().st_mode | stat.S_IWRITE)
            (stage/name).write_bytes(data)
        # Recompress every member, including the original directories. The
        # supplied archive has a non-member trailing block that 7-Zip cannot
        # update in place. Verify every path and unchanged byte after creation.
        result = subprocess.run([str(resolve(config()["seven_zip"])), "a", "-tzip", "-mx=9", str(archive), "*"],
                                cwd=stage, text=True, capture_output=True, timeout=120)
        write(output/"archive-update.log", result.stdout+result.stderr)
        if result.returncode:
            raise ValueError("Archive update failed")
        after = archive_entries(archive, output, "package-members")
        if before != after:
            raise ValueError("Archive paths, directories or sizes changed")
        run7(["x", "-y", "-o"+str(updated), archive], output, "package-extract")
        actual = {name: None if item["directory"] else (updated/name).read_bytes() for name, item in after.items()}
        verify_members(members, actual, chips)
    if sha(template.read_bytes()) != template_hash:
        raise ValueError("Immutable archive changed during packaging")
    report = {"status": "passed", "archive": str(archive), "archive_sha256": sha(archive.read_bytes()),
              "template_sha256": template_hash, "original_structure_preserved": True,
              "files": sum(not x["directory"] for x in before.values()),
              "directories": sum(x["directory"] for x in before.values()),
              "replacements": sorted(chips), "unchanged_sound": [name for name,_ in SOUND if name not in chips],
              "members": before, "loose_files_required": False}
    write(output/"package.json", report)
    return archive, report


def current_build(tree, require_package=False):
    output = ROOT/"src"/tree/"build"
    report = json.loads((output/"verification.json").read_text())
    if report.get("status") != "passed" or source_digest(ROOT/"src"/tree/"asm") != report["source_sha256"] or report["tools_sha256"] != tool_digest():
        raise ValueError("Build is missing, failed, or stale; rebuild first")
    for name, digest in report["chips_sha256"].items():
        if sha((output/"chips"/name).read_bytes()) != digest:
            raise ValueError("Built chip changed: "+name)
    if require_package:
        if not report.get("packaged") or Path(report["archive"]) != output/"mame-roms/gyruss.zip":
            raise ValueError("Expected a complete gyruss.zip build")
        assert_no_conflicts(output/"mame-roms")
        if sha(Path(report["archive"]).read_bytes()) != report["archive_sha256"]:
            raise ValueError("Complete validated archive missing or changed; rebuild first")
    return output, report


def rolling(data):
    value = 0
    for byte in data:
        value = (value*33+byte) % 2147483647
    return value


def smoke(args, archive_path=None, report_name="mame-smoke"):
    output, verification = current_build(args.tree, require_package=True)
    archive = Path(archive_path or verification["archive"])
    if sha(archive.read_bytes()) != verification["archive_sha256"]:
        raise ValueError("Test archive differs from validated build")
    # An isolated rompath containing just the exact complete archive avoids CRC
    # fallback to a conflicting archive, loose directory or another installed set.
    runtime = output/report_name
    runtime.mkdir(parents=True, exist_ok=True)
    isolated = runtime/"roms"
    isolated.mkdir(exist_ok=True)
    tested = isolated/"gyruss.zip"
    remove_output(tested)
    assert_no_conflicts(isolated)
    shutil.copy2(archive, tested)
    result_path = output/(report_name+".json")
    result_path.unlink(missing_ok=True)
    evidence = runtime/"smoke-result.json"
    evidence.unlink(missing_ok=True)
    command = [str(resolve(config()["mame"])), "gyruss", "-noreadconfig", "-rompath", str(isolated),
               "-window", "-video", "none", "-sound", "none", "-nothrottle", "-skip_gameinfo",
               "-seconds_to_run", "25", "-autoboot_delay", "0", "-autoboot_script", str(ROOT/"tests/mame-smoke.lua"),
               "-cfg_directory", str(runtime/"cfg"), "-nvram_directory", str(runtime/"nvram"),
               "-snapshot_directory", str(runtime/"snap"), "-state_directory", str(runtime/"sta")]
    try:
        process = subprocess.run(command, cwd=runtime, text=True, capture_output=True, timeout=120)
        write(runtime/"mame.log", process.stdout+process.stderr)
        if process.returncode or not evidence.exists():
            raise ValueError("MAME produced no successful scripted evidence; inspect "+str(runtime/"mame.log"))
        result = json.loads(evidence.read_text())
        for name, region, origin, size in CHIPS:
            data = (output/"chips"/name).read_bytes()
            result["checks"]["loaded_"+name] = result["loaded_chips"].get(name) == rolling(data)
        result["passed"] = all(result["checks"].values())
        result.update(created_utc=now(), archive_sha256=verification["archive_sha256"], source_sha256=verification["source_sha256"],
                      tools_sha256=verification["tools_sha256"], script_sha256=sha((ROOT/"tests/mame-smoke.lua").read_bytes()),
                      tested_archive=str(archive), mame=config()["mame"],
                      limits="Loaded gameplay/graphics chips, CPU execution, input-port pulses and changing RAM/video only; audio disabled. No complete rules or hardware timing validation.")
        if sha(tested.read_bytes()) != verification["archive_sha256"] or sha(archive.read_bytes()) != verification["archive_sha256"]:
            raise ValueError("Archive changed during MAME testing")
        write(result_path, result)
        if not result["passed"]:
            raise ValueError("Scripted smoke check failed: "+str(result["checks"]))
    except Exception as error:
        if not result_path.exists():
            write(result_path, {"passed": False, "error": str(error), "created_utc": now()})
        raise
    print(f"PASS {args.tree}: exact complete archive passed the reported MAME smoke checks")
    return result


def assert_no_conflicts(directory):
    conflicts = [directory/name for name in ("gyruss.7z", "gyruss") if (directory/name).exists()]
    if conflicts:
        raise ValueError("Conflicting installed set would make loading ambiguous: "+", ".join(map(str, conflicts)))


def deploy(archive, output):
    require_capacity_release(output)
    settings = config()["deployment"]
    target = resolve(settings["rom_directory"]).resolve()
    target.mkdir(parents=True, exist_ok=True)
    assert_no_conflicts(target)
    destination = target/"gyruss.zip"
    template = resolve(settings["template"]).resolve()
    if destination.resolve() == template:
        raise ValueError("Deployment must not overwrite immutable input")
    # Verify the new file on the destination volume before a single rename.
    # A failed copy or rename leaves the installed set in place.
    digest = sha(archive.read_bytes())
    with tempfile.TemporaryDirectory(dir=target, prefix=".nova-install-") as staging:
        temporary = Path(staging)/"gyruss.zip"
        shutil.copyfile(archive, temporary)
        if sha(temporary.read_bytes()) != digest:
            raise ValueError("Deployment copy verification failed")
        old_mode = destination.stat().st_mode if destination.exists() else None
        readonly = old_mode is not None and not (old_mode & stat.S_IWRITE)
        if readonly:
            destination.chmod(old_mode | stat.S_IWRITE)
        try:
            os.replace(temporary, destination)
        except OSError:
            if readonly:
                destination.chmod(old_mode)
            raise
    if sha(destination.read_bytes()) != digest:
        raise ValueError("Installed archive verification failed")
    report = {"status": "passed", "created_utc": now(), "archive": str(destination),
              "archive_sha256": digest, "backup": None}
    write(output/"deployment.json", report)
    return report


def require_capacity_release(output):
    """Reject the known timing-failing trial before touching installed files."""
    report = json.loads((output / 'verification.json').read_text())
    trial = report.get('capacity_trial')
    if trial and not trial.get('deployment_allowed', False):
        raise ValueError('13-mover/10-bullet capacity trial is experimental and failed '
                         'the original-hardware frame budget; deployment/release blocked. '
                         'Use -SkipDeployment for local experiments. See docs/CAPACITY_TRIAL.md.')


def check_nova_aim(output):
    """Use the just-assembled CPU images before packaging or publishing a pass."""
    suites = ("test_entry_formations", "test_hovering_projection")
    result = subprocess.run([sys.executable, "-m", "unittest", "-v", *suites],
                            cwd=ROOT/"tests", capture_output=True, text=True, timeout=120)
    log = output/"aim-regressions.log"
    write(log, result.stdout + result.stderr)
    if result.returncode:
        raise ValueError(f"Formation or parked-shot regression. See {log}\n{result.stderr[-1800:]}")
    print("PASS Nova formation arrows and parked-shot coverage")


def build(args):
    asm = ROOT/"src"/args.tree/"asm"
    output = ROOT/"src"/args.tree/"build"
    output.mkdir(parents=True, exist_ok=True)
    archive = output/"mame-roms/gyruss.zip"
    remove_output(archive)
    # Retire only generated sets from the former output format. Supplied
    # inputs, installed archives and historical backups are never removed.
    for legacy in ("mame-roms", "mame-smoke/roms", "mame-installed/roms"):
        remove_output(output/legacy/"gyruss.7z")
    for name in ("mame-smoke.json", "mame-installed.json", "package.json", "deployment.json", "copyright-test.json", "gameplay-test.json", "enemy-fire-test.json", "firepower-gameplay.json", "bullet-travel-test.json"):
        (output/name).unlink(missing_ok=True)
    report_path = output/"verification.json"
    write(report_path, {"status": "running", "tree": args.tree, "created_utc": now()})
    try:
        manifest = json.loads((asm/"manifest.json").read_text(encoding="utf-8-sig"))
        check_layout(manifest)
        if args.tree == 'gyruss-nova':
            from progression import generate
            from entry_formations import write_entrance_tables
            generate()
            write_entrance_tables(asm, json.loads((asm/'formation-catalog.json').read_text())['formations'])
            if 'capacity_trial_v1' in manifest.get('features',{}):
                from capacity import generate as generate_capacity
                generate_capacity()
                from bonus_wins import generate as generate_bonus_wins
                generate_bonus_wins()
            if 'combined_title_logo_v1' in manifest.get('features',{}):
                from title_logo import generate as generate_title
                generate_title()
        assembler = resolve(args.assembler or config()["assembler"])
        if not assembler.is_file():
            raise ValueError("Assembler missing; run tools/Get-Sjasmplus.ps1")
        for assembly_pass in range(2):
            chips = {}
            for item in manifest["chips"]:
                source = asm/item["source"]
                check_source_layout(source, item["origin"])
                binary = output/"chips"/item["name"]
                binary.parent.mkdir(parents=True, exist_ok=True)
                binary.unlink(missing_ok=True)
                command = [str(assembler), "--nologo", "--syntax=abf", "--raw="+str(binary),
                           "--lst="+str(output/(item["name"]+".lst")), "--sym="+str(output/(item["name"]+".sym")), str(source)]
                process = subprocess.run(command, cwd=asm, capture_output=True, text=True, timeout=60)
                write(output/(item["name"]+".assembly.log"), process.stdout+process.stderr)
                if process.returncode:
                    raise ValueError("Assembly failed for "+item["name"]+": "+process.stdout+process.stderr)
                chips[item["name"]] = binary.read_bytes()
                if len(chips[item["name"]]) != item["size"]:
                    raise ValueError("Assembly output size changed for "+item["name"])
            if args.tree != 'gyruss-nova':
                break
            from progression import balance_source
            if not balance_source(chips):
                break
            if assembly_pass:
                raise ValueError('Source checksum compensation failed to converge')
        checks, vectors = structural(chips, manifest)
        sound_tempo = None
        if args.tree == 'gyruss-nova':
            sound_tempo = assemble_sound(assembler, asm, output)
            checks.append('Sound Z80 travel and results tempo spans assembled for gyrussk.1a')
        main = b"".join(chips[name] for name in ("gyrussk.1", "gyrussk.2", "gyrussk.3"))
        (output/"cpu-main.bin").write_bytes(main)
        (output/"cpu-sub-physical.bin").write_bytes(chips["gyrussk.9"])
        report = {"status": "passed", "tree": args.tree, "driver": "gyruss", "created_utc": now(),
                  "source_sha256": source_digest(asm), "tools_sha256": tool_digest(),
                  "assembler_sha256": sha(assembler.read_bytes()), "checks": checks, "sub_vectors": vectors,
                  "chips_sha256": {name: sha(data) for name, data in chips.items()},
                  "source_only_validation": True, "packaged": False, "emulator_validated": False,
                  "startup_integrity": manifest["startup_integrity"]}
        report["physical_capacity"] = {"main_cpu_bytes": 24576, "konami1_bytes": 8192,
            "graphics_bytes": 40960, "prom_bytes": 544, "extra_chips": 0,
            "allocation_status": "All populated chip capacities covered; no spare ROM/RAM/art allocation established"}
        if "random_formation_entrances_v1" in manifest.get("features", {}):
            report["physical_capacity"]["allocation_status"] = "Reviewed entrance-warning allocations; exact chip sizes and native actor/projectile pools retained"
            report["entrance_warning_allocations"] = {
                "main_private_ram": {"start": 0x9b00, "end_exclusive": 0x9b30, "bytes": 48},
                "tile_codes": manifest["features"]["random_formation_entrances_v1"]["tile_codes"],
                "tile_bytes": 896, "reserved_title_and_blank_codes": 145,
                "dead_launch_data_spans": [[0x5399,0x5409],[0x570e,0x577e]]+[
                    [f['source_address'],f['source_address']+1+3*len(f['records'])]
                    for f in json.loads((asm/'formation-catalog.json').read_text())['formations']
                    if f['storage_id']!=f['id']],
                "origin_geometry": "Sixteen evenly spaced bins/type; outer inward111px orbit crossing; inner outward 15/16/19px crossings; complete two-cell badge within224x256 visible field; native radius/trig and retained fractions preserved",
                "forecast_execution": "Bounded main foreground work; mapped scratch actor9B24-9B2E; no extra actors",
                "chance_frame_phase": "Fixed virtual alternating reference; live native9400 clock unchanged; see the separate entry-bin proof for all clock phases and retained fractions",
                "warning_release": "One queued entrance; regular forward clock and early chance previews overlap active cohorts; native launch timing is never gated",
                "background_ownership": "Capture all cells before any write; stagger overlapping sources into separate rows so both outgoing arrows remain visible",
                "secondary_storage_aliases": "All32 selectors retain native geometry/waits;256 phase/cocktail fixtures",
                "native_output_copy_bytes": 312, "additional_copy_t_states": 529,
                "additional_actors": 0, "additional_projectiles": 0,
                "evidence": "docs/RANDOM_FORMATION_ENTRANCES.md; focused static/live allocation tests; physical timing review remains required"}
        if 'capacity_trial_v1' in manifest.get('features', {}):
            report['physical_capacity']['allocation_status'] = 'Experimental mapped-RAM expansion; known frame-budget failures; not hardware-ready'
            from progression import slot_limits
            movers,bullets=slot_limits()
            from progression import movement_policy, fast_independent, fast_chance
            policy=movement_policy()
            report['capacity_trial'] = dict(manifest['features']['capacity_trial_v1'],
                actor_dispatch=policy, single_pass_independent=fast_independent(),
                single_pass_chance=fast_chance(),
                combined_entry_steps=policy!='native',
                ordinary_movers=movers, moving_slots=movers+1, enemy_bullet_slots=bullets,
                copied_bytes=312+24+4*bullets,
                deployment_allowed=False, hardware_timing_status='failed',
                evidence='docs/CAPACITY_TRIAL.md', extra_movers=movers-9, extra_enemy_bullets=max(0,bullets-8),
                native_sprite_copy_bytes=312, appended_sprite_copy_bytes=24+4*bullets,
                source_bootstrap_bytes=1232, clocks_and_populated_chips_unchanged=True)
            report['entrance_warning_allocations']['capacity_override'] = 'See capacity_trial: see ordinary_movers, enemy_bullet_slots and copied_bytes'
        if args.tree == "gyruss-nova":
            check_nova_aim(output)
            checks.append("Nova formation arrows and moving-ring shot coverage passed on assembled images")
            from formation_indicator_guide import publish_guide
            guide = publish_guide(output, main, chips["gyrussk.9"], chips["gyrussk.4"])
            report["formation_guide"] = guide.relative_to(ROOT).as_posix()
            print(f"Formation guide: {guide}")
        write(output/"structural-verification.json", report)
        write(report_path, report)
        if not args.skip_packaging:
            archive, package_report = package(chips, output, sound_tempo)
            report.update(packaged=True, archive=str(archive), archive_sha256=package_report["archive_sha256"], package=package_report)
            write(report_path, report)
            if not getattr(args, 'skip_package_checks', False):
                smoke(args)
                report["emulator_validated"] = True
            else:
                report['package_checks_skipped'] = True
            write(report_path, report)
            if args.tree == config()["deployment"]["tree"] and not getattr(args, "skip_deployment", False):
                deploy(archive, output)
        print(f"PASS {args.tree}: 4 gameplay CPU chips + 8 graphics/PROM chips; "+
              ("source-only, no ROM inputs or MAME" if args.skip_packaging else "complete archive packaged; MAME package checks skipped" if getattr(args,'skip_package_checks',False) else "complete archive tested"))
    except Exception as error:
        remove_output(archive)
        write(report_path, {"status": "failed", "created_utc": now(), "tree": args.tree, "error": str(error), "packaged": False})
        raise


def fork(args):
    source = ROOT/"src/originals"
    target = ROOT/"src/gyruss-nova"
    if (target/"asm/manifest.json").exists():
        raise ValueError("Variation already exists; refusing to overwrite it")
    output, verification = current_build("originals", require_package=True)
    evidence = json.loads((output/"mame-smoke.json").read_text())
    analysis = json.loads((output/"ghidra-analysis.json").read_text(encoding="utf-8-sig"))
    if not evidence["passed"] or evidence["source_sha256"] != verification["source_sha256"] or evidence["archive_sha256"] != verification["archive_sha256"]:
        raise ValueError("Canonical exact-package MAME smoke required before fork")
    if analysis["status"] != "passed" or analysis["source_sha256"] != verification["source_sha256"]:
        raise ValueError("Canonical Ghidra import required before fork")
    for path in (source/"asm").rglob("*"):
        if path.is_file() and path.suffix in (".asm", ".json"):
            destination = target/"asm"/path.relative_to(source/"asm")
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, destination)
    for name in ("HARDWARE_MAP.md", "GAME_RULE_TRACES.md"):
        shutil.copy2(source/name, target/name)
    # The canonical project is closed by analyzeHeadless before this copy.
    for path in (source/"ghidra").iterdir():
        if path.suffix in (".gpr", ".rep"):
            destination = target/"ghidra"/path.name
            if destination.exists():
                raise ValueError("Existing variation Ghidra project: "+str(destination))
            if path.is_dir():
                shutil.copytree(path, destination)
            else:
                shutil.copy2(path, destination)
    write(target/"BASELINE.json", {"created_utc": now(), "tree": "originals", "source_sha256": verification["source_sha256"],
          "structural_verification": verification, "mame_smoke": evidence, "ghidra": analysis, "behavior_changes": []})
    print("Forked Gyruss Nova from the source-built, Ghidra-imported, MAME-smoke-checked canonical baseline.")


def installed(args):
    directory = resolve(config()["deployment"]["rom_directory"])
    assert_no_conflicts(directory)
    smoke(args, archive_path=directory/"gyruss.zip", report_name="mame-installed")


def release(args):
    output, report = current_build(args.tree, require_package=True)
    require_capacity_release(output)
    evidence = json.loads((output/"mame-smoke.json").read_text())
    if not evidence["passed"] or evidence["archive_sha256"] != report["archive_sha256"] or evidence["source_sha256"] != report["source_sha256"]:
        raise ValueError("Current exact-package MAME smoke required for release")
    destination = ROOT/"releases"/args.date
    destination.mkdir(parents=True, exist_ok=True)
    for name, region, origin, size in CHIPS:
        data = (output/"chips"/name).read_bytes()
        if len(data) != size or sha(data) != report["chips_sha256"][name]:
            raise ValueError("Release chip changed")
        path = destination/f"gyruss-nova-{name}-{args.date}.bin"
        if path.exists() and path.read_bytes() != data:
            raise ValueError("Existing dated release differs; select a new date")
        path.write_bytes(data)
    print("Exported 12 source-built physical gameplay/graphics/PROM images; no sound or complete archive.")


def unpack_batch(main, ptr):
    """Expand one Nova launch descriptor for independent catalog checks."""
    template, step, a, r, b, s, delay = main[ptr:ptr+7]
    pos = 0x5300 + template
    count = main[pos]
    if not (0x5329 <= pos and 8 <= count <= 10 and pos <= 0x5356 and (pos-0x5329)%5 == 0):
        raise ValueError(f"Invalid launch template at {ptr:04X}")
    half = (count + 1) // 2
    records = []
    offsets = []
    for start, size in ((pos+1, half), (pos+3, count-half)):
        if size == 5:
            offsets.append(0x6d)
        for pair in main[start:start+2]:
            offsets.extend(0x6d + 2*n for n in (pair & 15, pair >> 4))
    for i, offset in enumerate(offsets):
        if offset not in range(0x6d, 0x85, 2):
            raise ValueError(f"Invalid launch delta at {ptr:04X}")
        da, dr = main[0x1600+offset:0x1602+offset]
        if i == half:
            a, r = b, s
        tick = 1+i*step if i < half else delay+(i-half)*step
        records.append(((a+da)&255, (r+dr)&255, tick))
    return records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("bootstrap").set_defaults(function=bootstrap)
    commands.add_parser("fork").set_defaults(function=fork)
    build_parser = commands.add_parser("build")
    build_parser.add_argument("--tree", choices=TREES, default="originals")
    build_parser.add_argument("--skip-packaging", action="store_true")
    build_parser.add_argument("--skip-deployment", action="store_true", help="Build/package/test locally without replacing the installed archive")
    build_parser.add_argument("--skip-package-checks", action="store_true", help="Package without the MAME package smoke test; retain assembly/native-integrity and archive-member verification")
    build_parser.add_argument("--assembler")
    build_parser.set_defaults(function=build)
    for name, function in (("smoke", smoke), ("installed", installed)):
        command = commands.add_parser(name)
        command.add_argument("--tree", choices=TREES, default="gyruss-nova")
        command.set_defaults(function=function)
    command = commands.add_parser("release")
    command.add_argument("--tree", choices=TREES, default="gyruss-nova")
    command.add_argument("--date", required=True, type=lambda value: value if re.fullmatch(r"\d{8}", value) else parser.error("date must be YYYYMMDD"))
    command.set_defaults(function=release)
    args = parser.parse_args()
    try:
        args.function(args)
    except Exception as error:
        print("FAIL: "+str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
