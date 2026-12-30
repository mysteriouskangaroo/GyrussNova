"""ROM-free validation and deployment failure tests; synthetic or source inputs."""
import importlib.util
import json
from pathlib import Path
import shutil
from types import SimpleNamespace
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("project", ROOT/"tools/project.py")
project = importlib.util.module_from_spec(spec)
spec.loader.exec_module(project)


class ValidationTests(unittest.TestCase):
    def manifest(self):
        return json.loads((ROOT/"src/originals/asm/manifest.json").read_text())

    def test_missing_duplicate_unknown_chips_rejected(self):
        for change in (lambda m: m["chips"].pop(),
                       lambda m: m["chips"].append(m["chips"][0]),
                       lambda m: m["chips"][0].update(name="unknown")):
            m = self.manifest()
            change(m)
            with self.assertRaises(ValueError):
                project.check_layout(m)

    def test_chip_capacity_region_encoding_and_source_escape_rejected(self):
        for key, value in (("size", 16384), ("origin", 1), ("region", "sound"),
                           ("source", "../../../roms/gyruss/gyrussk.1"), ("encoding", "decoded")):
            m = self.manifest()
            m["chips"][0][key] = value
            with self.subTest(key=key), self.assertRaises(ValueError):
                project.check_layout(m)

    def test_missing_startup_guards_rejected(self):
        m = self.manifest()
        m["startup_guards"] = []
        with self.assertRaises(ValueError):
            project.check_layout(m)

    def test_nonmonotonic_or_binary_input_sources_rejected(self):
        for source in ("ORG $0000\nORG $0010\n", "ORG $0000\nINCBIN 'roms/input'\n",
                       "ORG $0000\nINCLUDE 'outside.asm'\n", "ORG $0000\nDISP $0100\n",
                       "ORG $0000\nLUA\nENDLUA\n"):
            with tempfile.TemporaryDirectory() as temp:
                p = Path(temp)/"chip.asm"
                p.write_text(source)
                with self.assertRaises(ValueError):
                    project.check_source_layout(p, 0)

    def test_konami_opcode_masks_and_inverse(self):
        # Independently specified hardware truth table, not ROM preimages.
        for address, mask in ((0xe000, 0x22), (0xe002, 0x82), (0xe008, 0x28), (0xe00a, 0x88)):
            self.assertEqual(project.konami_opcode(0, address), mask)
            for byte in range(256):
                self.assertEqual(project.konami_opcode(project.konami_opcode(byte, address), address), byte)

    def synthetic_chips(self):
        m = self.manifest()
        chips = {name: bytearray(size) for name, _, _, size in project.CHIPS}
        for guard in m["startup_guards"]:
            data = bytes.fromhex(guard["bytes"])
            chips[guard["chip"]][guard["offset"]:guard["offset"]+len(data)] = data
        chips["gyrussk.1"][0x4ea:0x519] = bytes.fromhex(m["native_startup_bytes"])
        chips["gyrussk.1"][0xf10] = 0xb3
        resume=bytes.fromhex('2156150e803a2b9486230d20fbc694322c94c30b08')
        chips["gyrussk.1"][0x1ff3:]=resume[:13]
        chips["gyrussk.2"][:8]=resume[13:]
        chips["gyrussk.1"][0x1556]=0x6c
        chips["gyrussk.3"][0xcca:0xcca+len(project.MARS_LIFE_SUM_ROUTINE)]=project.MARS_LIFE_SUM_ROUTINE
        chips['gyrussk.3'][0x5c:0x6b]=bytes.fromhex('060021ed2d97ae2310fcc640c29201')
        for site, template in project.COPYRIGHT_SUM_ROUTINES.values():
            chips["gyrussk.1"][site:site+len(template)] = template
        site = 0x4fb5-0x4000
        chips["gyrussk.3"][site:site+len(project.FULL_STARTUP_ROUTINE)] = project.FULL_STARTUP_ROUTINE
        site = 0x4c15-0x4000
        chips["gyrussk.3"][site:site+len(project.STARTUP_XOR_ROUTINE)] = project.STARTUP_XOR_ROUTINE
        for site, template in ((0x056f,project.ATTRACT_XOR_ROUTINE),(0x1b77,project.ATTRACT_SUM_ROUTINE),
                               (0x057f,project.TITLE_DRAW_SUM_ROUTINE),
                               (0x4569,project.COPYRIGHT_STATE_ROUTINE),(0x0da8,project.ROUND_SUM_ROUTINE),
                               (0x24cd,project.TITLE_BLOCK_XOR_ROUTINE)):
            chip = chips[("gyrussk.1","gyrussk.2","gyrussk.3")[site//8192]]
            chip[site%8192:site%8192+len(template)] = template
        chips["gyrussk.1"][0x057a] = 0  # Synthetic copyright XOR is zero.
        chips["gyrussk.1"][0x054f] = (chips["gyrussk.1"][0x054f]+0xc9-sum(chips["gyrussk.1"][0x0500:0x0580])) & 255
        # Other checks overlap guarded startup bytes; set each synthetic
        # region's unguarded final byte to satisfy its independent equation.
        for origin, size, expected, caller in project.INTEGRITY_REGIONS:
            def get(address):
                return chips[("gyrussk.1","gyrussk.2","gyrussk.3")[address//8192]][address%8192]
            address = origin+size-1
            chip = chips[("gyrussk.1","gyrussk.2","gyrussk.3")[address//8192]]
            chip[address%8192] = (chip[address%8192]+expected-sum(get(a) for a in range(origin,origin+size))) & 255
        xor=0
        for value in chips['gyrussk.2'][0xded:0xeed]:xor^=value
        chips['gyrussk.3'][0x67]=(-xor)&255
        xor = 0
        for value in chips["gyrussk.1"][0x0500:0x0700]: xor ^= value
        chips["gyrussk.1"][0x06ff] ^= xor ^ 0x2d
        xor = 0
        chips["gyrussk.3"][0x4574-0x4000] = (sum(chips["gyrussk.1"][0x055e:0x05de])+7) & 255
        chips["gyrussk.3"][0x6d4:0x6e3] = bytes.fromhex("060021a33497ae2310fcc613c2ea04")
        chips["gyrussk.3"][0x27a:0x28c] = bytes.fromhex("0e002183463a2b9496230d20fbd600322b94")
        chips["gyrussk.2"][0x1504] = 3
        chips["gyrussk.2"][0x14a3] = 0xed ^ 3
        chips["gyrussk.3"][0x288] = (-sum(chips["gyrussk.3"][0x683:0x783])) & 255
        for value in chips["gyrussk.1"][0x100:0x200]:
            xor ^= value
        chips["gyrussk.1"][0x1ff] ^= xor ^ 0xa9
        # The title XOR adjustment at06FF also lies in Mars's additive input.
        chips['gyrussk.1'][0x7db]=(chips['gyrussk.1'][0x7db]+0x40-sum(chips['gyrussk.1'][0x6e0:0x7e0]))&255
        whole_sum = chips["gyrussk.1"][0]+sum(sum(chips[name]) for name in ("gyrussk.1","gyrussk.2","gyrussk.3"))
        chips["gyrussk.3"][-1] = (chips["gyrussk.3"][-1]-whole_sum) & 255
        return chips, m

    def test_attract_return_state_sum_survives_full_checksum_balancing(self):
        chips,m=self.synthetic_chips()
        chips['gyrussk.3'][0xcf0]^=1
        total=chips['gyrussk.1'][0]+sum(sum(chips[name])for name in ('gyrussk.1','gyrussk.2','gyrussk.3'))
        chips['gyrussk.3'][-1]=(chips['gyrussk.3'][-1]-total)&255
        with self.assertRaisesRegex(ValueError,'4404'):
            project.structural(chips,m)

    def test_mars_lives_sum_survives_full_checksum_balancing(self):
        chips,m=self.synthetic_chips()
        project.structural(chips,m)
        chips['gyrussk.1'][0x7db]^=1
        total=chips['gyrussk.1'][0]+sum(sum(chips[name])for name in ('gyrussk.1','gyrussk.2','gyrussk.3'))
        chips['gyrussk.3'][-1]=(chips['gyrussk.3'][-1]-total)&255
        with self.assertRaisesRegex(ValueError,'4CCA'):
            project.structural(chips,m)

    def test_mars_lives_sum_routine_cannot_be_bypassed(self):
        chips,m=self.synthetic_chips()
        chips['gyrussk.3'][0xcda]=0
        with self.assertRaisesRegex(ValueError,'Mars life-counter sum routine'):
            project.structural(chips,m)

    def test_spinner_integrity_and_borrowed_shot_count_are_required(self):
        for chip, offset, message in (("gyrussk.2",0x14a3,"Spinner-region XOR"),
                                      ("gyrussk.2",0x1504,"borrowed player-shot count"),
                                      ("gyrussk.3",0x6e0,"XOR routine/failure branch"),
                                      ("gyrussk.3",0x288,"sum-derived state")):
            chips,m=self.synthetic_chips()
            chips[chip][offset] ^= 1
            total=chips["gyrussk.1"][0]+sum(sum(chips[name])for name in ("gyrussk.1","gyrussk.2","gyrussk.3"))
            chips["gyrussk.3"][-1]=(chips["gyrussk.3"][-1]-total)&255
            with self.subTest(offset=offset),self.assertRaisesRegex(ValueError,message):
                project.structural(chips,m)

    def test_resume_state_sum_cannot_change_with_balanced_larger_checksum(self):
        chips,m=self.synthetic_chips()
        chips['gyrussk.1'][0x1556]+=1
        chips['gyrussk.1'][0x1550]=255
        with self.assertRaisesRegex(ValueError,'resume sum1556-15D5'):
            project.structural(chips,m)

    def test_full_program_sum_and_failure_branch_enforced(self):
        chips, m = self.synthetic_chips()
        project.structural(chips, m)
        chips["gyrussk.3"][-1] ^= 1
        with self.assertRaisesRegex(ValueError, "full-program startup checksum must equal00"):
            project.structural(chips, m)
        chips["gyrussk.3"][-1] ^= 1
        chips["gyrussk.3"][0x4fcc-0x4000] = 0xc3
        with self.assertRaisesRegex(ValueError, "loop/failure branch changed"):
            project.structural(chips, m)

    def test_startup_xor_is_required_even_when_the_whole_sum_passes(self):
        chips, m = self.synthetic_chips()
        chips["gyrussk.1"][0x1ff] ^= 1
        total = chips["gyrussk.1"][0]+sum(sum(chips[name]) for name in ("gyrussk.1","gyrussk.2","gyrussk.3"))
        chips["gyrussk.3"][-1] = (chips["gyrussk.3"][-1]-total) & 255
        with self.assertRaisesRegex(ValueError, "startup XOR of0100-01FF must equalA9"):
            project.structural(chips, m)
    def test_copyright_expected_values_require_real_sum_and_intact_test(self):
        chips, m = self.synthetic_chips()
        chips["gyrussk.2"][0x37b3-0x2000] += 1
        chips["gyrussk.1"][0x1d1] += 1
        chips["gyrussk.1"][0x057a] = 0xff
        chips["gyrussk.1"][0x0550] += 1  # Retain the separate round-end sum.
        chips["gyrussk.1"][0x65f] = (chips["gyrussk.1"][0x65f]+1)&255
        xor = 0
        for value in chips["gyrussk.1"][0x0500:0x0700]: xor ^= value
        chips["gyrussk.1"][0x06ff] ^= xor ^ 0x2d
        chips["gyrussk.3"][0x4574-0x4000] = (sum(chips["gyrussk.1"][0x055e:0x05de])+7) & 255
        chips["gyrussk.1"][0x1ff] ^= 0x3f ^ 0x40
        chips['gyrussk.1'][0x7db]=(chips['gyrussk.1'][0x7db]+0x40-sum(chips['gyrussk.1'][0x6e0:0x7e0]))&255
        total = chips["gyrussk.1"][0]+sum(sum(chips[name]) for name in ("gyrussk.1","gyrussk.2","gyrussk.3"))
        chips["gyrussk.3"][-1] = (chips["gyrussk.3"][-1]-total) & 255
        project.structural(chips, m)
        chips["gyrussk.1"][0x1d2] = 0xc3
        with self.assertRaisesRegex(ValueError, "copyright checksum routine/failure branch changed"):
            project.structural(chips, m)

    def test_round_end_reset_check_cannot_be_hidden_by_balancing_other_checks(self):
        chips, m = self.synthetic_chips()
        chips["gyrussk.1"][0x0550] += 1
        chips["gyrussk.1"][0x06ff] ^= 1
        chips['gyrussk.1'][0x7db]=(chips['gyrussk.1'][0x7db]+0x40-sum(chips['gyrussk.1'][0x6e0:0x7e0]))&255
        total = chips["gyrussk.1"][0]+sum(sum(chips[name]) for name in ("gyrussk.1","gyrussk.2","gyrussk.3"))
        chips["gyrussk.3"][-1] = (chips["gyrussk.3"][-1]-total) & 255
        with self.assertRaisesRegex(ValueError, "round-end checksum0500-057F must equalC9"):
            project.structural(chips, m)
        chips, m = self.synthetic_chips()
        chips["gyrussk.1"][0x0db6] = 0xc3
        with self.assertRaisesRegex(ValueError, "round-end checksum routine/failure branch changed"):
            project.structural(chips, m)

    def test_native_checksum_and_failure_branch_enforced(self):
        chips, m = self.synthetic_chips()
        project.structural(chips, m)
        chips["gyrussk.1"][0xf10] ^= 1
        with self.assertRaisesRegex(ValueError, "checksum must equal B3"):
            project.structural(chips, m)
        chips["gyrussk.1"][0xf10] ^= 1
        chips["gyrussk.1"][0x513] = 0xc3  # Change JP NZ to unconditional JP.
        with self.assertRaisesRegex(ValueError, "routine changed"):
            project.structural(chips, m)

    def test_invalid_sub_vector_rejected(self):
        chips, m = self.synthetic_chips()
        chips["gyrussk.9"][-2:] = bytes([0, 0])
        # Adjust guard only to reach the independent vector-layout check.
        m["startup_guards"][-1]["bytes"] = bytes(chips["gyrussk.9"][-16:]).hex()
        with self.assertRaisesRegex(ValueError, "outside ROM"):
            project.structural(chips, m)

    def test_merged_archive_must_preserve_clones_folders_and_sound(self):
        before = {"gyrussk.1": b"old", "gyrussk.1a": b"sound", "venus": None, "venus/r1": b"clone"}
        after = {**before, "gyrussk.1": b"new"}
        project.verify_members(before, after, {"gyrussk.1": b"new"})
        for altered in ({k: v for k, v in after.items() if k != "venus"},
                        {**after, "gyrussk.1a": b"changed"}, {**after, "venus/r1": b"changed"},
                        {**after, "added": b"x"}):
            with self.assertRaises(ValueError):
                project.verify_members(before, altered, {"gyrussk.1": b"new"})

    def test_failed_build_invalidates_stale_package(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            output = root/"src/originals/build"
            (output/"mame-roms").mkdir(parents=True)
            archive = output/"mame-roms/gyruss.zip"
            archive.write_bytes(b"stale")
            legacy = archive.with_suffix(".7z")
            legacy.write_bytes(b"stale")
            with patch.object(project, "ROOT", root), self.assertRaises(FileNotFoundError):
                project.build(SimpleNamespace(tree="originals", skip_packaging=True, assembler=None))
            self.assertFalse(archive.exists())
            self.assertFalse(legacy.exists())
            self.assertEqual(json.loads((output/"verification.json").read_text())["status"], "failed")

    def test_deployment_replaces_only_verified_zip_without_backups(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            installed = root/"installed"
            installed.mkdir()
            (installed/"gyruss.zip").write_bytes(b"original")
            archive = root/"built.zip"
            archive.write_bytes(b"new")
            output = root/"build-output"
            output.mkdir()
            (output/"verification.json").write_text(json.dumps({"status": "passed"}))
            cfg = {"deployment": {"rom_directory": str(installed), "template": str(root/"immutable.7z")}}
            with patch.object(project, "ROOT", root), patch.object(project, "config", return_value=cfg):
                with patch.object(project.os, "replace", side_effect=PermissionError("forced")), self.assertRaises(PermissionError):
                    project.deploy(archive, output)
                self.assertEqual((installed/"gyruss.zip").read_bytes(), b"original")
                project.deploy(archive, output)
                archive.write_bytes(b"later")
                with patch.object(project.shutil, "copyfile", side_effect=lambda src, dst: dst.write_bytes(b"partial")):
                    with self.assertRaisesRegex(ValueError, "copy verification failed"):
                        project.deploy(archive, output)
                self.assertEqual((installed/"gyruss.zip").read_bytes(), b"new")
                self.assertIsNone(project.deploy(archive, output)["backup"])
            self.assertEqual(set(root.rglob("*.zip")), {archive, installed/"gyruss.zip"})
            self.assertEqual(list(installed.iterdir()), [installed/"gyruss.zip"])
            self.assertEqual((installed/"gyruss.zip").read_bytes(), b"later")

    def test_launcher_requires_zip_and_rejects_ambiguous_sets(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            output = root/"src/gyruss-nova/build"
            directory = output/"mame-roms"
            directory.mkdir(parents=True)
            archive = directory/"gyruss.zip"
            archive.write_bytes(b"candidate")
            report = dict(status="passed", source_sha256="src", tools_sha256="tools",
                          packaged=True, chips_sha256={}, archive=str(archive),
                          archive_sha256=project.sha(archive.read_bytes()))
            with patch.object(project, "ROOT", root), patch.object(project, "source_digest", return_value="src"), patch.object(project, "tool_digest", return_value="tools"):
                project.write(output/"verification.json",report)
                self.assertEqual(project.current_build("gyruss-nova", True)[0],output)
                legacy = directory/"gyruss.7z"
                legacy.write_bytes(archive.read_bytes())
                with self.assertRaisesRegex(ValueError,"Conflicting"):
                    project.current_build("gyruss-nova", True)
                project.write(output/"verification.json",dict(report, archive=str(legacy)))
                with self.assertRaisesRegex(ValueError,"gyruss.zip"):
                    project.current_build("gyruss-nova", True)

    def test_installed_conflicting_sets_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            (path/"gyruss.7z").write_bytes(b"conflict")
            with self.assertRaisesRegex(ValueError, "Conflicting"):
                project.assert_no_conflicts(path)

    def test_real_source_only_build_cannot_read_roms_or_call_local_flow(self):
        # Runs the actual assembler when installed locally, with filesystem
        # reads to roms/ prohibited. CI also supplies this exact assembler.
        assembler = project.resolve(project.config()["assembler"])
        if not assembler.is_file():
            self.skipTest("Install pinned SjASMPlus first")
        real_open = Path.open
        def guarded_open(path, *args, **kwargs):
            if "roms" in path.parts:
                raise AssertionError("Source-only build tried to access ROM inputs: "+str(path))
            return real_open(path, *args, **kwargs)
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            shutil.copytree(ROOT/"src/originals/asm", root/"src/originals/asm")
            (root/"tools").mkdir()
            shutil.copy2(ROOT/"tools/project.py", root/"tools/project.py")
            shutil.copy2(ROOT/"project.json", root/"project.json")
            args = SimpleNamespace(tree="originals", skip_packaging=True, assembler=str(assembler))
            with patch.object(project, "ROOT", root), patch.object(Path, "open", guarded_open), \
                 patch.object(project, "package", side_effect=AssertionError("packaging in CI")), \
                 patch.object(project, "smoke", side_effect=AssertionError("MAME in CI")), \
                 patch.object(project, "deploy", side_effect=AssertionError("deployment in CI")):
                project.build(args)
            report = json.loads((root/"src/originals/build/verification.json").read_text())
            self.assertEqual(report["status"], "passed")
            self.assertFalse(report["packaged"])
            self.assertEqual(len(report["chips_sha256"]), 12)


if __name__ == "__main__":
    unittest.main()
