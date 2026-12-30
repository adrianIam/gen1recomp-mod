"""Run from the engine checkout. Only synthetic slots under a temporary directory."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LUA = os.environ.get("LUA", "lua5.3")


def scenario(kind, first, step, cut, restart=1):
    with tempfile.TemporaryDirectory(prefix="pokequiz-") as directory:
        Path(directory, "disposable").write_bytes(b"Pokequiz fixtures")
        runs = [("repeat", 0)] if step == 0 else [("cut", 75), ("resume", 0)]
        for mode, expected in runs:
            command = [LUA, ROOT / "tests/lan_native.lua", ROOT, directory, mode,
                       kind, str(first), str(step), cut, str(restart)]
            run = subprocess.run(command, env=dict(os.environ, POKEPORT_DATA_DIR="tests/fixture_data"),
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30)
            if run.returncode != expected:
                raise RuntimeError(f"{mode} {kind} {first=} {step=} {cut=} {restart=} returned {run.returncode}\n"
                                   + run.stdout.decode(errors="replace")[-1800:])


if __name__ == "__main__":
    scenario("prize", 1, 0, "none")
    print("Repeat wins, replay, mismatched terms and cash-free disconnect passed", flush=True)
    total = 0
    for kind in ("prize", "trade", "friendly"):
        for first in (1, 2):
            for step in range(1, 7):
                for cut in ("backup", "stage", "removed", "main", "written", "after"):
                    for restart in (1, 2):
                        scenario(kind, first, step, cut, restart)
                        total += 1
        print(f"{kind} passed 144 native save interruptions", flush=True)
        for cut in ("stage", "main"):
            scenario(kind, 1, 8, cut)
            total += 1
    for kind, cut in [("prize", "moves"), ("prize", "levelup"), ("trade", "trade")]:
        scenario(kind, 1, 7, cut)
        total += 1
    print(f"{total} process restarts passed on disposable slots, including pending native prompts")
