"""ROM-free opcode/branch/diagnostic and failed-trial deployment regressions."""
import json
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import capacity
import project


class CapacityTests(unittest.TestCase):
    def test_encounter_payload_and_hazard_instruction_boundaries_are_guarded(self):
        from encounter_tuning import validate_image
        root=Path(__file__).resolve().parents[1]
        main=(root/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        sub=(root/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes()
        symbols=capacity.addresses()
        validate_image(main,sub,symbols)
        for address in (0x2bd9,0x2be1,0x2c7c,0x4852,0x4855,0x490f,0x4911,0x4a9e):
            damaged=bytearray(main);damaged[address]^=1
            with self.subTest(address=hex(address)),self.assertRaisesRegex(ValueError,'Encounter'):
                validate_image(damaged,sub,symbols)
        damaged=bytearray(sub);damaged[0x1d84]^=1
        with self.assertRaisesRegex(ValueError,'payload'):
            validate_image(main,damaged,symbols)

    def test_adaptive_policy_and_added_output_origin_are_guarded(self):
        root=Path(__file__).resolve().parents[1]
        m=json.loads((root/'src/gyruss-nova/asm/manifest.json').read_text())
        main=(root/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        sub=bytearray((root/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes())
        feature=m['features']['capacity_trial_v1'];stars=m['features']['adaptive_combat_stars_v1']
        capacity.validate(main,sub,feature,stars)
        bad=dict(stars,maximum_positions=8)
        with self.assertRaisesRegex(ValueError,'adaptive-star'):
            capacity.validate(main,sub,feature,bad)
        # Wrong offset is caught independently of the physical diagnostic sum.
        sub[0x1ac6]=0x48
        with tempfile.TemporaryDirectory() as directory,patch.object(capacity,'ASM',Path(directory)):
            capacity.balance_sub(sub)
            values=bytes(int(v,16)for v in re.findall(r'\$([0-9A-F]{2})(?=[,\s])',(Path(directory)/'checksum.asm').read_text()))
            sub[0x1f54:0x1ff0]=values
            for address,value in zip(capacity.EXTRA_CHECKSUM_ADDRESSES,capacity.extra_checksum_values(),strict=True):
                sub[address-0xe000]=value
            with self.assertRaisesRegex(ValueError,'exactly at shared0180'):
                capacity.validate(main,sub,feature,stars)

    def test_opcodes_encrypt_at_fetch_addresses_but_operands_stay_raw(self):
        # Independent hardware XOR truth table. Both prefix bytes are fetches.
        masks = {0: 0x22, 2: 0x82, 8: 0x28, 10: 0x88}
        for origin in range(0xf800, 0xf810):
            p = capacity.Program(origin)
            p.emit('10 8e', 'f8 0a')  # LDY immediate: operand values remain raw.
            p.emit('bd', 'fa b0')     # JSR extended.
            self.assertEqual(p.rows[0][1], bytes([
                0x10 ^ masks[origin & 10],
                0x8e ^ masks[(origin+1) & 10], 0xf8, 0x0a]))
            self.assertEqual(p.rows[1][1], bytes([
                0xbd ^ masks[(origin+4) & 10], 0xfa, 0xb0]))

    def test_relative_branch_fixups_and_capacity_are_bounded(self):
        p = capacity.Program(0xfa00)
        p.label('loop')
        p.emit('12')
        p.branch('26', 'loop', 'BNE loop')
        self.assertIn('$FD ; $FA01', p.source(0xfa10))
        with self.assertRaises(AssertionError):
            p.source(0xfa02)
        p.labels['loop'] = 0xfb00
        with self.assertRaises(AssertionError):
            p.source(0xfb00)

    def test_diagnostic_balance_only_changes_declared_padding(self):
        image = bytearray((i * 73 + 19) & 255 for i in range(8192))
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory)
            with patch.object(capacity, 'ASM', target):
                self.assertTrue(capacity.balance_sub(image))
                values = bytes(int(v, 16) for v in re.findall(
                    r'\$([0-9A-F]{2})(?=[,\s])', (target / 'checksum.asm').read_text()))
                self.assertEqual(len(values), 156)
                balanced = image[:0x1f54] + values + image[0x1ff0:]
                allowed=set(range(0x1f54,0x1ff0))
                for address,value in zip(capacity.EXTRA_CHECKSUM_ADDRESSES,capacity.extra_checksum_values(),strict=True):
                    balanced[address-0xe000]=value
                    allowed.add(address-0xe000)
                self.assertEqual(len(allowed),257)
                self.assertEqual(len(balanced),8192)
                self.assertEqual(sum(balanced)&65535,0xfee8)
                self.assertTrue(all(image[i]==v or i in allowed for i,v in enumerate(balanced)))
                self.assertFalse(capacity.balance_sub(balanced))

    def test_insufficient_padding_fails_without_emitting_a_compensation(self):
        with tempfile.TemporaryDirectory() as directory,patch.object(capacity,'ASM',Path(directory)):
            with patch.object(capacity,'CHECKSUM_RANGES',((0xff54,0xfff0),)):
                with self.assertRaisesRegex(ValueError,'257 distinct'):
                    capacity.balance_sub(bytes(8192))
            self.assertFalse((Path(directory)/'checksum.asm').exists())
            self.assertFalse((Path(directory)/'checksum-extra.asm').exists())

    def test_failed_trial_cannot_touch_installed_files(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            (output / 'verification.json').write_text(json.dumps({
                'capacity_trial': {'deployment_allowed': False}}))
            # Even configuration/destination lookup must remain unreachable.
            with patch.object(project, 'config', side_effect=AssertionError('installation touched')):
                with self.assertRaisesRegex(ValueError, 'frame budget'):
                    project.deploy(output / 'missing.7z', output)


if __name__ == '__main__':
    unittest.main()
