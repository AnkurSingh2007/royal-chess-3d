#!/usr/bin/env python3
"""Fail-closed Android engine preflight and artifact audit (stdlib only).

Not a substitute for bundletool, signing, manifest or handset acceptance.
Use the export command rather than a raw production Godot export. It publishes
nothing and leaves no candidate at the requested output on a failed check.
"""
import argparse
import hashlib
from pathlib import Path
import struct
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parent.parent
ENGINE = Path("native/android/arm64-v8a/libstockfish.so")
ENGINE_SHA256 = "45d54ddacae41a91a7a673fd32623d9873eb76fc3117dda29459edb3b3dd844c"
PAGE = 16384


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inspect_elf(data, label, executable=False):
    require(len(data) >= 64 and data[:7] == b"\x7fELF\x02\x01\x01",
            f"{label}: expected little-endian ELF64")
    typ, machine, version, entry, phoff, _, _, ehsize, phsize, count = struct.unpack_from(
        "<HHIQQQIHHH", data, 16)
    require(typ == 3 and machine == 183 and version == 1 and ehsize == 64,
            f"{label}: expected AArch64 ET_DYN")
    require(phsize == 56 and 0 < count < 256 and phoff >= 64
            and phoff + phsize * count <= len(data), f"{label}: invalid program header table")
    loads, interpreter, executable_entry = [], False, False
    for idx in range(count):
        typ, flags, offset, addr, _, filesz, memsz, align = struct.unpack_from(
            "<IIQQQQQQ", data, phoff + idx * phsize)
        if typ == 1:
            require(align >= PAGE and align & (align - 1) == 0 and
                    (addr - offset) % align == 0, f"{label}: PT_LOAD not 16 KiB aligned")
            require(filesz <= memsz and offset + filesz <= len(data),
                    f"{label}: truncated PT_LOAD")
            loads.append(align)
            if flags & 1 and addr <= entry < addr + filesz:
                executable_entry = True
        if typ == 3:
            require(offset + filesz <= len(data), f"{label}: truncated PT_INTERP")
            interpreter = data[offset:offset + filesz] == b"/system/bin/linker64\x00"
    require(loads, f"{label}: no PT_LOAD entries")
    if executable:
        require(interpreter and entry and executable_entry,
                f"{label}: expected Android executable entry point and linker")
    return loads


def verify_engine(data, label):
    digest = hashlib.sha256(data).hexdigest()
    require(digest == ENGINE_SHA256, f"{label}: Stockfish SHA-256 mismatch ({digest})")
    return inspect_elf(data, label, executable=True)


def preflight(root):
    path = root / ENGINE
    require(path.is_file(), f"Missing reviewed engine: {ENGINE}")
    print("Reviewed staged Stockfish PT_LOAD alignments:", verify_engine(path.read_bytes(), str(ENGINE)))


def audit(path):
    require(path.suffix in (".apk", ".aab"), "Expected an APK or AAB")
    prefix = "base/lib/" if path.suffix == ".aab" else "lib/"
    expected = prefix + "arm64-v8a/libstockfish.so"
    with zipfile.ZipFile(path) as archive:
        files = [x for x in archive.infolist() if not x.is_dir()]
        names = [x.filename for x in files]
        require(len(names) == len(set(names)), "Duplicate ZIP entries")
        require(archive.testzip() is None, "ZIP CRC failure")
        require(expected in names, f"Required engine missing: {expected}")
        require([n for n in names if n.endswith("/libstockfish.so")] == [expected],
                "Unexpected additional engine entry")
        native = [n for n in names if n.endswith(".so") and (
            n.startswith("lib/") if path.suffix == ".apk" else "/lib/" in n)]
        require(prefix + "arm64-v8a/libgodot_android.so" in native, "Godot native library missing")
        require(all(n.startswith(prefix + "arm64-v8a/") for n in native), "Unexpected ABI")
        for n in native:
            data = archive.read(n)
            alignments = verify_engine(data, n) if n == expected else inspect_elf(data, n)
            print(f"{n}: PT_LOAD alignments {alignments}")
    print(f"ENGINE_ARTIFACT_GATE_PASS {path.name}; manifest, bundletool, signing and device acceptance separate")


def export(root, godot, preset, output):
    require(output.suffix == ".aab", "Production gate expects an AAB")
    require(not output.exists(), "Refusing to replace an existing artifact")
    preflight(root)
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".royal-export-", dir=output.parent) as temporary:
        candidate = Path(temporary) / "candidate.aab"
        subprocess.run([godot, "--headless", "--path", str(root),
                        "--export-release", preset, str(candidate)], check=True)
        audit(candidate)
        # Do not overwrite output even if another build produced it meanwhile.
        import os
        os.link(candidate, output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("preflight")
    verify = commands.add_parser("verify")
    verify.add_argument("artifact", type=Path)
    build = commands.add_parser("export")
    build.add_argument("--godot", default="godot")
    build.add_argument("--preset", required=True)
    build.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        if args.command == "preflight":
            preflight(ROOT)
        elif args.command == "verify":
            audit(args.artifact.resolve())
        else:
            export(ROOT, args.godot, args.preset, args.output.resolve())
    except (ValueError, OSError, zipfile.BadZipFile, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"ENGINE_ARTIFACT_GATE_REJECTED: {exc}\n")


if __name__ == "__main__":
    main()
