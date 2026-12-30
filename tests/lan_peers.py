"""Relay only receipts between two isolated native save workers on loopback."""
from contextlib import ExitStack
import os
from pathlib import Path
import re
import socket
import subprocess
import tempfile
import time

from lan_native import ROOT, LUA


def run(kind, first, cancel):
    with ExitStack() as stack:
        relay = stack.enter_context(socket.socket(socket.AF_INET, socket.SOCK_DGRAM))
        relay.bind(("127.0.0.1", 0))
        relay.settimeout(2)
        roots = {}
        workers = {}
        addresses = {}
        states = {}
        dropped = set()
        replay = {}

        def launch(side, mode):
            cmd = [LUA, ROOT / "tests/lan_native.lua", ROOT, roots[side], "peer", kind,
                   str(side), str(int(cancel)), mode, str(relay.getsockname()[1])]
            worker = subprocess.Popen(cmd, env=dict(os.environ, POKEPORT_DATA_DIR="tests/fixture_data"),
                                      stdout=subprocess.DEVNULL)
            stack.callback(worker.wait)
            stack.callback(worker.kill)
            workers[side] = worker

        for side in (1, 2):
            roots[side] = Path(stack.enter_context(tempfile.TemporaryDirectory(prefix="pqr-")))
            (roots[side] / "disposable").write_bytes(b"Pokequiz fixtures")
            if cancel:
                launch(side, "prepare" if first == side else "absent")
            else:
                launch(side, "crash" if first == side else "prepare")

        restarted = False
        terminal = b"cancelled" if cancel else b"released"
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            packet, addr = relay.recvfrom(128)
            match = re.fullmatch(rb"PQR1 ([12]) ([a-f0-9]{16}) (absent|prepared|applied|released|cancelled)", packet)
            assert match and addr[0] == "127.0.0.1", packet
            side, phase = int(match[1]), match[3]
            other = 3 - side
            addresses[side] = addr
            states[side] = phase
            if states.get(other) == terminal and phase == terminal:
                for dest in addresses.values():
                    relay.sendto(b"check", dest)
                break
            # Never deliver the first writer's prepare. Crash it after it
            # applies, then verify its partner is still waiting on disk.
            if not cancel and not restarted:
                if side == first:
                    assert phase == b"prepared"
                    continue
                assert phase == b"prepared"
                if workers[first].poll() is not None:
                    assert workers[first].returncode == 75
                    del addresses[first]
                    launch(first, "reopen")
                    restarted = True
                    continue
            if other not in addresses:
                continue
            dest = addresses[other]
            if side not in dropped:
                dropped.add(side)
                relay.sendto(packet.replace(match[2], b"0" * 16), dest)
                continue
            # Deliver the current receipt, an older receipt, then a duplicate.
            relay.sendto(packet, dest)
            if side in replay:
                relay.sendto(replay[side], dest)
            relay.sendto(packet, dest)
            replay.setdefault(side, packet)
        else:
            raise RuntimeError(f"no convergence for {kind} {first=} {cancel=} {states=}")
        assert cancel or restarted
        for worker in workers.values():
            assert worker.wait(timeout=5) == 0


if __name__ == "__main__":
    for kind in ("prize", "trade", "friendly"):
        for first in (1, 2):
            for cancel in (False, True):
                run(kind, first, cancel)
    print("12 isolated two-process UDP cases passed for cancellation and one-sided application")
