"""Compile the fixed desktop call surface with the Gen-10 native backend."""

import json
import subprocess
import sys
from pathlib import Path

import gen9
import mncs_c11_backend as c11

out = Path(sys.argv[1])
src = Path("applications/desktop_core.mncs").read_bytes()
vm = Path("../mncs-vm/target/release/mncs-vm").resolve()
schema = {}


def preference(source):
    # Only a pure zero-input entry, with exactly seven unsigned outputs.
    target = "mncs:0.2:function:desktop.preference::compose"
    path = out / "preference.json"
    gen9.build(
        [("desktop.mncs", Path(source).read_bytes())], target, gen9.GEN10_SEED, vm, path
    )
    emitter = c11.C11Emitter(c11.decode_dag_ssa_module(json.loads(path.read_bytes())))
    entry = emitter.fn_by_id[target]
    if entry["inputs"] or len(entry["outputs"]) != 1:
        raise ValueError("preference signature")
    ty = entry["outputs"][0]["ty"]["sequence"]
    if ty != {
        "bound": {"exact": {"I": 7}},
        "element": {"integer": {"bits": {"I": 64}, "signed": False}},
    }:
        raise ValueError("preference type")
    code = emitter.emit_runtime_binary(target, strict_input=True)
    prog = out / "compose"
    subprocess.run(
        ["cc", "-std=c11", "-x", "c", "-", "-o", prog, "-lm"],
        input=code.encode(),
        check=True,
    )
    (out / "empty").write_bytes(b"")
    command = [
        "bwrap",
        "--unshare-all",
        "--die-with-parent",
        "--clearenv",
        "--ro-bind",
        "/usr",
        "/usr",
        "--symlink",
        "usr/lib64",
        "/lib64",
        "--symlink",
        "usr/lib",
        "/lib",
        "--ro-bind",
        prog,
        "/compose",
        "--ro-bind",
        out / "empty",
        "/empty",
        "/compose",
        "/empty",
    ]
    result = json.loads(subprocess.check_output(command, timeout=3))
    if result["status"] != "ok":
        raise ValueError("preference refused")
    print(json.dumps(result["value"]))


if len(sys.argv) == 3:
    preference(sys.argv[2])
    sys.exit(0)
names = ["initial", "interact", "propose", "key_event", "terminal_bytes", "anchor", "paint", "terminal_descriptor", "toolbar", "scene", "application_event", "next_job"]
for name in names:
    target = "mncs:0.2:function:tui.desktop_core::" + name
    path = out / (name + ".json")
    gen9.build([("desktop_core.mncs", src)], target, gen9.GEN10_SEED, vm, path)
    e = c11.C11Emitter(c11.decode_dag_ssa_module(json.loads(path.read_bytes())))
    code = e.emit_runtime_binary(target, strict_input=True)
    entry = e.fn_by_id[target]

    def shape(t, e=e):
        if "record" in t:
            return {
                "record": t["record"]["name"],
                "fields": [[k, shape(v)] for k, v in e.record_fields[e.c_type(t)]],
            }
        if "sequence" in t:
            s = t["sequence"]
            k, v = next(iter(s["bound"].items()))
            return {
                "sequence": shape(s["element"]),
                "limit": v["I"],
                "exact": k == "exact",
            }
        if "integer" in t:
            assert t["integer"] == {"bits": {"I": 64}, "signed": False}
            return "integer"
        if t == "bool" or "boolean" in t:
            return "boolean"
        if "byte" in t:
            return "byte"
        raise ValueError(t)

    schema[name] = [
        [shape(x["ty"]) for x in entry["inputs"]],
        shape(entry["outputs"][0]["ty"]),
    ]
    prefix, driver = code.split("int main(int argc, char **argv) {")
    body = driver.split("    mncs_rb rb = ", 1)[1].split("    free(raw);", 1)[0]
    if "fflush" in body or "fopen" in body or "freopen" in body:
        raise ValueError(name)
    # The generated command-line trap exits the process. In a linked
    # terminal a trap must return to the caller to restore the device.
    if prefix.count("exit(42);") != 1:
        raise ValueError("unknown C11 trap ABI")
    prefix = "#include <setjmp.h>\nstatic jmp_buf fault;\n" + prefix
    start = prefix.index("static void mncs_trap(")
    end = prefix.index("}", prefix.index("exit(42);", start))
    prefix = (
        prefix[:start]
        + "static void mncs_trap(const char *msg) { (void)msg; longjmp(fault,1); "
        + prefix[end:]
    )
    adapter = """
#include "driver.h"
int ns_NAME(unsigned char *raw, size_t fsz, char *out, size_t capacity) {
    size_t used=0;
    if(setjmp(fault)) {used=0; goto cleanup;}
    mncs_rb rb = BODY
cleanup:
    while (mncs_arena_head) {
        mncs_arena_chunk *old=mncs_arena_head;
        mncs_arena_head=old->next;
        free(old);
    }
    return used ? (int)used : -1;
}
""".replace("NAME", name).replace("BODY", body)
    (out / (name + ".c")).write_text(prefix + adapter)
    print(name, flush=True)
(out / "schema.json").write_text(json.dumps(schema))
(out / "dispatch.rs").write_text(
    'extern "C" {\n'
    + "".join(
        f"fn ns_{n}(input:*mut u8,len:usize,out:*mut u8,cap:usize)->i32;\n"
        for n in names
    )
    + "}\nfn invoke(name:&str,b:&mut [u8],o:&mut [u8])->i32{unsafe{match name{\n"
    + "".join(
        f'"{n}"=>ns_{n}(b.as_mut_ptr(),b.len(),o.as_mut_ptr(),o.len()),\n'
        for n in names
    )
    + "_=>-1}}}\n"
)
