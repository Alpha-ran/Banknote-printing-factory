"""Check the actual archive before sharing a Mac test build."""
from hashlib import sha256
from pathlib import Path
import plistlib
import struct
import sys
import shutil
import subprocess
import tempfile
from zipfile import ZipFile

ARM64 = 0x0100000C


def architectures(data):
    if data[:4] in (b"\xcf\xfa\xed\xfe", b"\xce\xfa\xed\xfe"):
        return {struct.unpack_from("<I", data, 4)[0]}
    magic, count = struct.unpack_from(">II", data)
    size = {0xCAFEBABE: 20, 0xCAFEBABF: 32}.get(magic)
    if not size or not 1 <= count <= 16:
        raise ValueError("Unsupported Mach-O header")
    return {struct.unpack_from(">I", data, 8 + size * i)[0] for i in range(count)}


def check(path, engine):
    with ZipFile(path) as bundle:
        if bundle.testzip() is not None:
            raise ValueError("Corrupt ZIP")
        candidates = [n for n in bundle.namelist() if n.endswith(".app/Contents/Info.plist")]
        if len(candidates) != 1:
            raise ValueError("Expected one app bundle")
        plist = candidates[0]
        root = plist.removesuffix("Info.plist")
        metadata = plistlib.loads(bundle.read(plist))
        for key in ("CFBundleVersion", "CFBundleShortVersionString"):
            if metadata.get(key) != "0.4.1":
                raise ValueError(f"Wrong {key}: {metadata.get(key)}")
        exe = root + "MacOS/" + metadata["CFBundleExecutable"]
        if not ((bundle.getinfo(exe).external_attr >> 16) & 0o111):
            raise ValueError("App executable has no Unix execute bit")
        if ARM64 not in architectures(bundle.read(exe)):
            raise ValueError("Missing arm64 executable")
        packs = [n for n in bundle.namelist() if n.startswith(root + "Resources/")
                 and n.endswith(".pck") and bundle.getinfo(n).file_size > 0]
        if len(packs) != 1:
            raise ValueError("Expected one game pack")
        executable = shutil.which(engine)
        if not executable:
            raise ValueError("Missing Godot editor")
        # Isolate the pack from the checkout. A missing opening.json must fail here.
        with tempfile.TemporaryDirectory() as temp:
            pack = Path(temp) / "game.pck"
            pack.write_bytes(bundle.read(packs[0]))
            result = subprocess.run(
                [str(Path(executable).resolve()), "--headless", "--main-pack", str(pack),
                 "--quit-after", "30", "--", "--check-pack"],
                cwd=temp, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
            print(result.stdout)
            if (result.returncode or "ERROR:" in result.stdout
                    or "SOI17_PACK_OK 0.4.1-dev" not in result.stdout):
                raise ValueError("Pack failed its isolated startup check")
    print("Verified ZIP, app layout, execution mode, arm64 header and isolated Godot pack startup")
    print(sha256(path.read_bytes()).hexdigest(), path.name)


if __name__ == "__main__":
    check(Path(sys.argv[1]), sys.argv[2] if len(sys.argv)>2 else "godot")
