#!/usr/bin/env bash
# The native path must compile with no VM checkout and reject policy substitution.
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=devices:../mncs-compiler/tools
python3 - <<'PY'
from pathlib import Path
from tempfile import TemporaryDirectory
from emit import compile_entry
target = "mncs:0.2:function:mncs.vm.descriptor.v1::authorize"
source = Path("devices/descriptor.mncs").read_bytes()
with TemporaryDirectory() as folder:
    output = Path(folder) / "gate.json"
    try:
        compile_entry("descriptor.mncs", source + b" ", target, output)
    except ValueError as exc:
        assert str(exc) == "descriptor policy mismatch"
    else:
        raise AssertionError("accepted altered gate")
    assert not output.exists()
    emitter = compile_entry("descriptor.mncs", source, target, output)
    assert emitter.emit_embedded_entry(target, require_arena_free=True)
    assert output.read_bytes() == Path("target/devices/descriptor.json").read_bytes()
print("PASS pinned descriptor, substitution refusal and repeatable native emission")
PY
if grep -E 'gen9\.build\(|mncs-vm/target|git .*mncs-vm' bin/mncs-build-devices devices/{compile,emit}.py; then
  exit 1
fi
