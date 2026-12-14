"""Stage the WebAssembly application for any static HTTPS server."""

import gzip, sys, shutil, pathlib

root = pathlib.Path(__file__).resolve().parents[1]
src, dst = map(pathlib.Path, sys.argv[1:3])
dst.mkdir(exist_ok=True, parents=True)
shutil.copyfile(root / "LICENSE", dst / "LICENSE.txt")
shutil.copyfile(root / "THIRD_PARTY.md", dst / "THIRD_PARTY.md")
for p in (root / "web").glob("*"):
    if p.is_file():
        shutil.copyfile(p, dst / p.name)
for f in ["Stratum.js", "qtloader.js"]:
    shutil.copyfile(src / f, dst / f)
wasm = (src / "Stratum.wasm").read_bytes()
blob = gzip.compress(wasm, compresslevel=6, mtime=0)
assert len(blob) < 25 * 1024 * 1024 and gzip.decompress(blob) == wasm
(dst / "stratum.bin").write_bytes(blob)
for p in (root / "docs").glob("*.webp"):
    shutil.copyfile(p, dst / p.name)
print("Wasm:", len(wasm), "compressed:", len(blob))
