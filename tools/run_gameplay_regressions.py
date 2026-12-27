"""Run Nova's local play regressions against one verified ZIP."""
import argparse
from pathlib import Path
import subprocess
import sys

from project import ROOT, current_build, sha, write


# Run the short timing and response checks first, even on a quick pass.
QUICK = (
    ("test_arrival_timing.py",),
    ("test_input_latency.py",),
    ("test_jupiter_aim.py",),
)
FULL = (
    ("test_input_latency.py", "--upper-loops"),
    ("test_entry_bins.py", "--nova-model"),
    ("test_entry_warning_origins.py",),
    ("test_random_formations.py",),
    ("test_warning_cleanup.py",),
    ("test_hovering_collision.py",),
    ("test_collision_motion.py",),
    ("test_asteroid_shots.py",),
    ("test_center_armor.py",),
    ("test_survival_start.py",),
    ("test_formation_warning_gameplay.py", "--walk", "--no-fire"),
    ("test_loop_timing.py",),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--quick", action="store_true",
                        help="Check arrivals, one-frame input and aimed Jupiter/Mars shots only")
    args = parser.parse_args()
    output, build = current_build("gyruss-nova", True)
    archive = Path(build["archive"])
    run = output / "gameplay-regressions" / ("quick" if args.quick else "full")
    run.mkdir(parents=True, exist_ok=True)
    tests = QUICK if args.quick else QUICK + FULL
    results = {}
    report = dict(source_sha256=build["source_sha256"], archive_sha256=build["archive_sha256"],
                  passed=False, results=results)
    summary = run / "report.json"
    write(summary, report)
    for script, *options in tests:
        name = " ".join((script, *options))
        log = run / (name.replace(" ", "-") + ".log")
        print(f"Running {script} {' '.join(options)}", flush=True)
        with log.open("w") as stream:
            proc = subprocess.run([sys.executable, ROOT / "tools" / script, *options],
                                  cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT)
        if sha(archive.read_bytes()) != build["archive_sha256"]:
            raise RuntimeError("The ZIP changed during testing. Run the suite again on a single build.")
        results[name] = proc.returncode == 0
        print("PASS" if results[name] else f"FAIL (see {log})", flush=True)
        write(summary, report)
    report["passed"] = all(results.values())
    write(summary, report)
    if not report["passed"]:
        sys.exit(f"Regression failures. See {summary}")


if __name__ == "__main__":
    main()
