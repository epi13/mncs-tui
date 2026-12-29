"""Per-desktop Environment authority worker. No cached decisions or evidence."""

import json
import os
import socket
import struct
import sys
import time
from pathlib import Path

from mncs_env.session_store import open_store
from mncs_env.sessions import Session

state = Path.home() / ".local/share/mncs-environment"
sid = os.environ["MNCS_DESKTOP_SESSION"]
actor = os.environ["MNCS_DESKTOP_CONSUMER"]
claim = os.environ["MNCS_TERMINAL_CLAIM"]
root = Path.cwd()
targets = {
    str(root / p) for p in ("applications/launcher.json", "devices/grants/tty5.json")
}
directory = Path(sys.argv[1]) if __name__ == "__main__" else None
store = None


def evaluate(target):
    global store
    if time.time() >= int(os.environ["MNCS_DESKTOP_EXPIRES"]):
        raise ValueError("expired operator session")
    if target not in targets or str(Path(target).resolve(strict=True)) != target:
        raise ValueError("target")
    # Compare fresh verified Store heads, including changes outside this process.
    current = open_store(state, "store", session_id=sid, defer_mutation=True)
    generation = current.generation()
    if store is None or store.generation() != generation:
        if store is not None:
            store.close()
        store = current
    else:
        current.close()
    s = Session.open(state_dir=state, session_id=sid, store=store)
    context = s.effective_authority()
    if context["subject"] != actor or not s.snapshot.get("authenticated_principal_id"):
        raise ValueError("session identity")
    matches = [
        h
        for h in context["claim_holders"].get("mncs-tui", [])
        if h.get("claim_id") == claim and h.get("session_id") == sid
    ]
    if (
        len(matches) != 1
        or str(Path(target).relative_to(root)) not in matches[0]["scope"]["paths"]
    ):
        raise ValueError("unclaimed resource")
    decision = s.check(action="execute", target=target, scope=matches[0]["scope"])
    if (
        decision.get("verdict") == "allow"
        and decision.get("relations", {}).get("revision")
        != os.environ["MNCS_DESKTOP_REVISION"]
    ):
        raise ValueError("revision changed")
    # A refusal may itself append an audit event. Never turn it into an allow.
    if decision.get("verdict") != "allow":
        return {"evaluation": decision, "context": context, "scope_claim_id": claim}
    final = open_store(state, "store", session_id=sid, defer_mutation=True)
    try:
        if final.generation() != generation:
            raise ValueError("concurrent Store change")
    finally:
        final.close()
    return {"evaluation": decision, "context": context, "scope_claim_id": claim}


def main():
    path = directory / "authority.sock"
    parent = os.getppid()
    with socket.socket(socket.AF_UNIX) as server:
        server.bind(str(path))
        server.listen(4)
        server.settimeout(2)
        # Charge cold index construction to startup, before opening a terminal.
        if (
            evaluate(str(root / "devices/grants/tty5.json"))["evaluation"]["verdict"]
            != "allow"
        ):
            raise ValueError("terminal authority unavailable")
        (directory / "ready").touch()
        while os.getppid() == parent and time.time() < int(
            os.environ["MNCS_DESKTOP_EXPIRES"]
        ):
            try:
                client, _ = server.accept()
            except TimeoutError:
                continue
            with client:
                client.settimeout(3)
                try:
                    _, uid, _ = struct.unpack(
                        "3i",
                        client.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12),
                    )
                    if uid != os.getuid():
                        continue
                    request = json.loads(client.makefile("rb").readline(4096))
                    response = evaluate(request)
                    client.sendall(json.dumps(response).encode())
                except (ValueError, OSError, RuntimeError, KeyError, TypeError) as error:
                    print(
                        "Authority unavailable",
                        type(error).__name__,
                        str(error)[:120],
                        file=sys.stderr,
                        flush=True,
                    )


if __name__ == "__main__":
    try:
        main()
    finally:
        if store is not None:
            store.close()
