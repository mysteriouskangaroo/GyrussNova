"""Pure formation-record transforms; no emulator, ROM input, or build side effects.

X means left/right and Y means top/bottom, following this project's convention.
The native route's high bit reverses angular motion; lower bits select the path.
"""
import argparse
import json
from pathlib import Path

FLIPS = {"none": (False, False), "x": (True, False),
         "y": (False, True), "xy": (True, True)}


def transform(records, flip="none", *, rotation=0, reverse=False):
    """Return fresh (angle, route, launch_wait) records for a native formation.

    This transforms entry paths, not later autonomous attack/aim logic.
    Every field is a native byte. No random state or stage counter is read.
    """
    if flip not in FLIPS:
        raise ValueError("flip must be none, x, y, or xy")
    if type(rotation) is not int or not 0 <= rotation <= 255:
        raise ValueError("rotation must be an integer byte")
    if type(reverse) is not bool:
        raise ValueError("reverse must be a boolean")
    flip_x, flip_y = FLIPS[flip]
    result = []
    for record in records:
        if len(record) != 3 or any(type(v) is not int or not 0 <= v <= 255 for v in record):
            raise ValueError("each record must contain three integer bytes: angle, route, launch_wait")
        angle, route, wait = record
        if flip_x:
            angle = (128 - angle) & 255
        if flip_y:
            angle = (-angle) & 255
        if flip_x != flip_y:
            route ^= 128
        if reverse:
            angle = (-angle) & 255
            route ^= 128
        angle = (angle + rotation) & 255
        result.append((angle, route, wait))
    return result


def assembly(records):
    """Render one native count-prefixed batch for manual source integration."""
    if not 1 <= len(records) <= 255:
        raise ValueError("a native batch needs 1..255 records; physical actor limits still apply")
    checked = transform(records)
    lines = [f"    DB ${len(checked):02X} ; launch record count"]
    lines.extend("    DB " + ",".join(f"${v:02X}" for v in r) for r in checked)
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="JSON list of [angle, route, launch_wait] records")
    parser.add_argument("--flip", choices=tuple(FLIPS), default="none")
    parser.add_argument("--rotation", type=int, default=0, help="Rotation in 1/256 turns, after reflection")
    parser.add_argument("--reverse", action="store_true", help="Reverse angular travel, preserving radial travel")
    parser.add_argument("--format", choices=("json", "asm"), default="json")
    args = parser.parse_args()
    try:
        records = transform(json.loads(args.input.read_text()), args.flip,
                            rotation=args.rotation, reverse=args.reverse)
        print(assembly(records) if args.format == "asm" else json.dumps(records, indent=2), end="" if args.format == "asm" else "\n")
    except (ValueError, TypeError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
