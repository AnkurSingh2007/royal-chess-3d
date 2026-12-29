"""Synthetic negative cases for the release gate; no credentials or device needed."""
import hashlib
import importlib.util
from pathlib import Path
import struct
import tempfile
import unittest
from unittest.mock import patch
import zipfile

spec = importlib.util.spec_from_file_location(
    "gate", Path(__file__).resolve().parent.parent / "tools/android_release_gate.py")
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


def elf(align=16384, machine=183, interpreter=True):
    data = bytearray(512)
    data[:7] = b"\x7fELF\x02\x01\x01"
    struct.pack_into("<HHIQQQIHHH", data, 16, 3, machine, 1, 0x100, 64, 0, 0, 64, 56, 2)
    struct.pack_into("<IIQQQQQQ", data, 64, 1, 5, 0, 0, 0, 512, 512, align)
    name = b"/system/bin/linker64\x00" if interpreter else b"/not/linker\x00"
    struct.pack_into("<IIQQQQQQ", data, 120, 3, 4, 0x110, 0x110, 0, len(name), len(name), 1)
    data[0x110:0x110+len(name)] = name
    return bytes(data)


class GateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.engine = elf()
        self.hash_patch = patch.object(gate, "ENGINE_SHA256", hashlib.sha256(self.engine).hexdigest())
        self.hash_patch.start()
        self.addCleanup(self.hash_patch.stop)
        self.addCleanup(self.tmp.cleanup)

    def archive(self, suffix=".aab", *, missing=False, wrong=False, other=None, bad_godot=False):
        path = self.root / ("fake" + suffix)
        prefix = "base/lib/" if suffix == ".aab" else "lib/"
        with zipfile.ZipFile(path, "w") as z:
            if not missing:
                z.writestr(prefix + "arm64-v8a/libstockfish.so", b"bad" if wrong else self.engine)
            z.writestr(prefix + "arm64-v8a/libgodot_android.so", elf(4096) if bad_godot else elf())
            if other:
                z.writestr(other, elf())
        return path

    def test_reviewed_elf(self):
        self.assertEqual(gate.verify_engine(self.engine, "fixture"), [16384])

    def test_arch_alignment_and_interpreter(self):
        for data in [elf(4096), elf(machine=62), elf(interpreter=False), self.engine[:80]]:
            with self.subTest(data=data[:20]), self.assertRaises(ValueError):
                gate.inspect_elf(data, "fixture", executable=True)

    def test_archive_shapes(self):
        for suffix in [".aab", ".apk"]:
            gate.audit(self.archive(suffix))

    def test_reject_omitted_modified_or_other_abi(self):
        for kwargs in [{"missing": True}, {"wrong": True},
                       {"other": "base/lib/x86_64/libfoo.so"},
                       {"other": "feature/lib/arm64-v8a/libfoo.so"},
                       {"bad_godot": True}]:
            with self.subTest(kwargs=kwargs), self.assertRaises(ValueError):
                gate.audit(self.archive(**kwargs))

    def test_missing_engine_prevents_export(self):
        output = self.root / "candidate.aab"
        with patch.object(gate.subprocess, "run") as run:
            with self.assertRaises(ValueError):
                gate.export(self.root, "godot", "QA", output)
            run.assert_not_called()
        self.assertFalse(output.exists())

    def test_valid_artifact_promoted_and_never_overwritten(self):
        staged = self.root / gate.ENGINE
        staged.parent.mkdir(parents=True)
        staged.write_bytes(self.engine)
        output = self.root / "candidate.aab"
        fixture = self.archive()
        def fake_export(args, **kwargs):
            Path(args[-1]).write_bytes(fixture.read_bytes())
        with patch.object(gate.subprocess, "run", side_effect=fake_export) as run:
            gate.export(self.root, "godot", "QA", output)
            self.assertEqual(output.read_bytes(), fixture.read_bytes())
            with self.assertRaises(ValueError):
                gate.export(self.root, "godot", "QA", output)
            run.assert_called_once()
        self.assertEqual(list(self.root.glob(".royal-export-*")), [])

    def test_bad_artifact_not_promoted(self):
        staged = self.root / gate.ENGINE
        staged.parent.mkdir(parents=True)
        staged.write_bytes(self.engine)
        output = self.root / "candidate.aab"
        def bad_export(args, **kwargs):
            with zipfile.ZipFile(args[-1], "w") as z:
                z.writestr("base/manifest/AndroidManifest.xml", b"fixture")
        with patch.object(gate.subprocess, "run", side_effect=bad_export):
            with self.assertRaises(ValueError):
                gate.export(self.root, "godot", "QA", output)
        self.assertFalse(output.exists())
        self.assertEqual(list(self.root.glob(".royal-export-*")), [])


if __name__ == "__main__":
    unittest.main()
