"""Extend only an existing live, signed two-target Environment lease."""

import os
import time
from datetime import datetime
from pathlib import Path

import resident
from mncs_env.sessions import Session


def renew():
    session = Session.open(state_dir=resident.state, session_id=resident.sid)
    try:
        generation = session.store.generation()
        (held,) = session.store.read_latest_claims_for([resident.claim])
        scope = held["scope"]
        now = time.time()
        remaining = int(os.environ["MNCS_DESKTOP_EXPIRES"]) - now
        expires = datetime.fromisoformat(held["expires_at"]).timestamp()
        if not (
            held["status"] == "held"
            and held["session_id"] == resident.sid
            and held["consumer_id"] == resident.actor
            and held["repository"] == "mncs-tui"
            and scope["checkout"] == str(Path.cwd())
            and scope["branch"] == "main"
            and sorted(scope["paths"])
            == ["applications/launcher.json", "devices/grants/tty5.json"]
            and session.snapshot["lifecycle"] == "active"
            and expires > now
            and remaining > 0
        ):
            raise ValueError("lease unavailable")
        hours = min(168, int((remaining + 3599) // 3600))
        if expires - now > 3 * 86400 or hours * 3600 <= expires - now:
            print("lease current", held["expires_at"])
            return
        for target in sorted(resident.targets):
            result = resident.evaluate(target)["evaluation"]
            if (
                result.get("verdict") != "allow"
                or result.get("relations", {}).get("outcome") != "Proceed"
            ):
                raise ValueError("no current signed execution authority")
        if datetime.fromisoformat(held["expires_at"]).timestamp() <= time.time():
            raise ValueError("lease expired during verification")
        new = session.acquire_claim(
            "mncs-tui",
            scope=scope,
            ttl_hours=hours,
            reason="Maintain approved managed desktop lease",
            expected_store_generation=generation,
        )
        if new["claim_id"] != resident.claim or new["scope"] != scope:
            raise ValueError("unexpected lease identity")
        print("renewed", new["expires_at"])
    finally:
        session.store.close()
        if resident.store is not None:
            resident.store.close()


if __name__ == "__main__":
    renew()
