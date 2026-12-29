"""Exercise a disposable copy of the signed provider. No production data is written."""

import json
import os
import sqlite3
import tempfile
from pathlib import Path

import resident

cfg = json.loads(
    (Path.home() / ".config/mncs-terminal-trust/provider.json").read_bytes()
)
target = str(Path("devices/grants/tty5.json").resolve())
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    db = sqlite3.connect(str(root / "checkpoint.sqlite"))
    src = sqlite3.connect(Path(cfg["database"]).as_uri() + "?mode=ro", uri=True)
    src.backup(db)
    db.close()
    src.close()
    cfg["database"] = str(root / "checkpoint.sqlite")
    replica = root / "replica.json"
    valid = Path(cfg["peers"]["replica-a"]["endpoint"]).read_bytes()
    cfg["peers"]["replica-a"]["endpoint"] = str(replica)
    config = root / "provider.json"
    config.write_text(json.dumps(cfg))
    os.environ["MNCS_RELATIONS_CONFIG"] = str(config)
    for mode in ["fresh", "altered", "restored"]:
        data = json.loads(valid)
        if mode == "altered":
            data["signature"] = "00" * 64
        replica.write_text(json.dumps(data))
        result = resident.evaluate(target)["evaluation"]
        print(mode, result["verdict"])
        assert (result["verdict"] == "allow") == (mode != "altered")
    try:
        resident.evaluate(str(Path("devices/grants/tty4.json").resolve()))
    except ValueError:
        print("out-of-scope descriptor refused")
    else:
        raise AssertionError()
    resident.store.close()
