import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import hex_to_rv32elf as h2e


class HexToRv32ElfTests(unittest.TestCase):
    def test_hex_words_become_little_endian_program_bytes(self):
        program = h2e.parse_hex_text(
            """
07b06b93 // ori x23, x0, 123
@00000003
00000013
"""
        )

        self.assertEqual(program[0:4], bytes.fromhex("936bb007"))
        self.assertEqual(program[4:12], bytes.fromhex("1300000013000000"))
        self.assertEqual(program[12:16], bytes.fromhex("13000000"))

    def test_padding_keeps_spike_running_on_nops_after_hex_program(self):
        program = h2e.parse_hex_text("07b06b93\n", pad_words=4)

        self.assertEqual(len(program), 16)
        self.assertEqual(program[0:4], bytes.fromhex("936bb007"))
        self.assertEqual(program[4:16], bytes.fromhex("130000001300000013000000"))

    def test_builds_rv32_elf_header_and_load_segment(self):
        elf = h2e.build_elf32(bytes.fromhex("936bb007"), entry=0)

        self.assertEqual(elf[0:4], b"\x7fELF")
        self.assertEqual(elf[4], 1)
        self.assertEqual(elf[5], 1)
        self.assertEqual(struct.unpack_from("<H", elf, 18)[0], 243)
        self.assertEqual(struct.unpack_from("<I", elf, 24)[0], 0)
        self.assertEqual(struct.unpack_from("<I", elf, 76)[0], h2e.PF_R | h2e.PF_W | h2e.PF_X)
        self.assertEqual(elf[0x100:0x104], bytes.fromhex("936bb007"))

    def test_builds_section_headers_accepted_by_spike_loader(self):
        elf = h2e.build_elf32(bytes.fromhex("936bb007"), entry=0x80000000, vaddr=0x80000000)

        shoff = struct.unpack_from("<I", elf, 32)[0]
        shentsize = struct.unpack_from("<H", elf, 46)[0]
        shnum = struct.unpack_from("<H", elf, 48)[0]
        shstrndx = struct.unpack_from("<H", elf, 50)[0]

        self.assertEqual(shentsize, 40)
        self.assertGreaterEqual(shnum, 3)
        self.assertLess(shstrndx, shnum)
        self.assertEqual(elf[shoff + shstrndx * shentsize + 4:shoff + shstrndx * shentsize + 8],
                         struct.pack("<I", h2e.SHT_STRTAB))


if __name__ == "__main__":
    unittest.main()
