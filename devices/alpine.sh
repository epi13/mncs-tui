#!/usr/bin/env bash
# Rebuild all Linux device adapters for an Alpine aarch64 sysroot.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
[[ $# == 3 ]] || { echo 'usage: devices/alpine.sh SYSROOT EMPTY_SCRATCH NEW_PACKAGE' >&2; exit 2; }
root=$(realpath -e "$1")
scratch=$(realpath -e "$2")
package=$(realpath -m "$3")
[[ -z $(ls -A "$scratch") && -f $root/lib/ld-musl-aarch64.so.1 && ! -e $package ]]
gen=$scratch/generated
mkdir "$gen" "$scratch/src"
export PYTHONPATH=devices:../mncs-compiler/tools PYTHONDONTWRITEBYTECODE=1
python3 devices/compile.py "$gen"
python3 - "$gen" <<'PY'
import sys
from pathlib import Path
from emit import compile_entry, compile_display
out = Path(sys.argv[1])
compile_display(out)
for name, path, entry in [
    ("descriptor", Path("devices/descriptor.mncs"), "mncs.vm.descriptor.v1::authorize"),
    ("render", Path("applications/raster.mncs"), "tui.raster::pixel"),
]:
    target = "mncs:0.2:function:" + entry
    emitter = compile_entry(path.name, path.read_bytes(), target, out / (name + ".json"))
    (out / (name + ".c")).write_text(emitter.emit_embedded_entry(target, require_arena_free=True))
PY
cp devices/{gate.c,driver.h} "$gen/"
cc=(clang --target=aarch64-linux-musl --sysroot="$root" -O2 -fPIC -I"$gen")
for name in $(jq -r 'keys[]' "$gen/schema.json") gate; do
  "${cc[@]}" -c "$gen/$name.c" -o "$gen/$name.o"
done
ar rcs "$gen/libdesktop.a" "$gen"/*.o
d=$root/usr/lib
for name in screen pixels; do
  flags=()
  if [[ $name == screen ]]; then flags+=(-lSDL2); fi
  "${cc[@]}" -fuse-ld=lld -nostdlib -pie "$d/Scrt1.o" "$d/crti.o" "devices/$name.c" devices/display.c \
    "${flags[@]}" -lc -lm "$d/crtn.o" -o "$gen/$name"
done
cat >"$scratch/link" <<'LINK'
#!/bin/bash
set -eu
root=$ALPINE_ROOT
d=$root/usr/lib
args=()
for a;do
 case "$a" in
 -lgcc_s|-lgcc|-lutil|-lrt|-lpthread|-lm|-ldl|-lc|-lunwind|-nodefaultlibs|-m64|*/crt*.o|*/Scrt1.o) ;;
 *) args+=("$a");;
 esac
done
exec clang --target=aarch64-linux-musl --sysroot="$root" -fuse-ld=lld -nostdlib -pie "$d/Scrt1.o" "$d/crti.o" "${args[@]}" "$d"/{libgcc_s.so.1,libc.so,crtn.o}
LINK
chmod 700 "$scratch/link"
cp devices/native.rs "$scratch/src/"
cp devices/terminal.rs "$scratch/src/main.rs"
sed -n '/^\[package\]$/,/^TOML$/ { /^TOML$/!p; }' bin/mncs-build-devices >"$scratch/Cargo.toml"
digest=$(sha256sum applications/desktop_core.mncs)
export MNCS_DEVICE_ID=sha256:${digest%% *} MNCS_DEVICE_OUT=$gen ALPINE_ROOT=$root
export CARGO_TARGET_DIR=$scratch/target RUSTC_BOOTSTRAP=1
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=$scratch/link
export RUSTFLAGS="-C target-feature=-crt-static -C link-self-contained=no -C linker-flavor=gcc"
cargo rustc --manifest-path "$scratch/Cargo.toml" -j3 -Z build-std=std,panic_abort \
  --target aarch64-unknown-linux-musl --release --offline -- -L "$gen" -l static=desktop
bin/mncs-desktop-pack --with-devices "$package"
cd "$package/mncs-tui"
cp "$CARGO_TARGET_DIR/aarch64-unknown-linux-musl/release/mncs-terminal" target/devices/terminal
cp "$gen"/{screen,pixels} target/devices/
for file in target/devices/{terminal,screen,pixels}; do
  readelf -l "$file" | grep -F '/lib/ld-musl-aarch64.so.1'
done
sha256sum bin/* .mncs/project.json README.md artifacts/* target/devices/* >SHA256SUMS
