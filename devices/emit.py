"""Build fixed Gen-10 C11 inputs directly. These are not VM admission receipts."""

import json
import subprocess
import tempfile
from pathlib import Path

import gen9
import mncs_c11_backend as c11

# Pinned Gen-10 stage 3 and mncs-vm f707b0853752e66c3020973c591611eb79584f71.
SEED = "2d5cafde157349630f77c4b1b6e13f4ffc6b091ce4c897bb43668b6bb4e37c6c"
GATE = "adbbe3de338008cd8b66ac5c0ad4fcd4613777c632a846b0005121203b30be97"


def compile_entry(filename, source, target, output):
    if filename == "descriptor.mncs" and gen9.digest(source) != GATE:
        raise ValueError("descriptor policy mismatch")
    receipt = json.loads(gen9.RECEIPT.read_bytes())
    proof = json.loads(gen9.GEN10.read_bytes())
    producer = receipt["builds"][2]["compiler"]
    first, second = proof["stages"]
    binary = gen9.GEN10_SEED.read_bytes()
    if not (
        receipt["passed"]
        and all(receipt["checks"].values())
        and proof["schema"] == "mncs.compiler.gen10-rebuild/1"
        and proof["parent_sha256"] == producer["elf_sha256"]
        and first == second
        and first["elf_sha256"] == gen9.digest(binary) == SEED
    ):
        raise ValueError("Gen-10 compiler identity mismatch")
    payload, closure = gen9.project_snapshot([(filename, source)], target)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        root = Path(tmp)
        compiler = root / "compiler"
        compiler.write_bytes(binary)
        compiler.chmod(0o500)
        (root / "input").write_bytes(payload)
        subprocess.run(
            [compiler, root / "input", root / "result"], check=True, timeout=180
        )
        wire = json.loads((root / "result").read_bytes(), object_hook=gen9.decode)[
            "value"
        ]
    artifact = gen9.package_native_vm_artifact(
        wire,
        source,
        allow_multi_module=True,
        closure_source_digests=closure,
        producer_identity=None,
        test_declaration=None,
        compiler_revision=proof["revision"],
        producer_entry=producer["entry_id"],
        ssa_producer_entry="mncs.compiler.project.v1::compile_project_target_with_context",
    )
    if not any(item["semantic"] == target for item in artifact["callables"]):
        raise ValueError("missing Gen-10 target")
    raw = gen9.artifact_bytes(artifact, sort_keys=True)
    emitter = c11.C11Emitter(c11.decode_dag_ssa_module(json.loads(raw)))
    if target not in emitter.fn_by_id:
        raise ValueError("missing native entry")
    with output.open("xb") as stream:
        stream.write(raw)
    return emitter


def compile_display(out):
    """Use Platform's pinned device ABI independently of its active branch."""
    revision = "ee78e324301c116e570fd6c53d67ddb2e1ce3454"
    source = subprocess.check_output([
        "git", "-C", "../mncs-platform", "show", revision + ":src/platform/linux_device.mncs"
    ])
    target = "mncs:0.2:function:mncs.platform.linux_device.v1::device"
    emitter = compile_entry("linux_device.mncs", source, target, out / "platform.json")
    (out / "platform.c").write_text(emitter.emit_embedded_entry(target, require_arena_free=True))
