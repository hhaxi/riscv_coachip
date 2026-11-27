import pathlib
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import spike_trace_compare as stc


class SpikeTraceCompareTests(unittest.TestCase):
    def write_tmp(self, text):
        handle = tempfile.NamedTemporaryFile("w", delete=False, encoding="utf-8")
        with handle:
            handle.write(text)
        return pathlib.Path(handle.name)

    def test_parses_spike_instruction_and_commit_lines(self):
        path = self.write_tmp(
            """
core   0: 0x00000000 (0x07b06b93) ori s7, zero, 123
core   0: 3 0x00000000 (0x07b06b93) x23 0x0000007b
core   0: 0x00000004 (0x67806c13) ori s8, zero, 1656
core   0: 3 0x00000004 (0x67806c13) x24 0x00000678
"""
        )

        commits = list(stc.read_spike_commits(path))

        self.assertEqual(len(commits), 2)
        self.assertEqual(commits[0].pc, 0x0)
        self.assertEqual(commits[0].inst, 0x07B06B93)
        self.assertTrue(commits[0].rf_wen)
        self.assertEqual(commits[0].rf_waddr, 23)
        self.assertEqual(commits[0].rf_wdata, 0x7B)
        self.assertEqual(commits[1].rf_waddr, 24)
        self.assertEqual(commits[1].rf_wdata, 0x678)

    def test_compares_matching_rtl_and_spike_traces(self):
        rtl = self.write_tmp(
            """
# cycle pc inst rf_wen rf_waddr rf_wdata
4 00000000 07b06b93 1 17 0000007b
5 00000004 67806c13 1 18 00000678
6 00000008 00806093 1 01 00000008
"""
        )
        spike = self.write_tmp(
            """
core   0: 0x00000000 (0x07b06b93) ori s7, zero, 123
core   0: 3 0x00000000 (0x07b06b93) x23 0x0000007b
core   0: 0x00000004 (0x67806c13) ori s8, zero, 1656
core   0: 3 0x00000004 (0x67806c13) x24 0x00000678
core   0: 0x00000008 (0x00806093) ori ra, zero, 8
core   0: 3 0x00000008 (0x00806093) x1 0x00000008
"""
        )

        result = stc.compare_traces(rtl, spike)

        self.assertTrue(result.ok)
        self.assertEqual(result.compared, 3)

    def test_reports_writeback_mismatch(self):
        rtl = self.write_tmp("4 00000000 07b06b93 1 17 0000007c\n")
        spike = self.write_tmp(
            """
core   0: 0x00000000 (0x07b06b93) ori s7, zero, 123
core   0: 3 0x00000000 (0x07b06b93) x23 0x0000007b
"""
        )

        result = stc.compare_traces(rtl, spike)

        self.assertFalse(result.ok)
        self.assertIn("writeback mismatch", result.message)

    def test_counts_rtl_commits_for_auto_compare_limit(self):
        rtl = self.write_tmp(
            """
# cycle pc inst rf_wen rf_waddr rf_wdata
4 00000000 07b06b93 1 17 0000007b
5 00000004 67806c13 1 18 00000678
"""
        )

        self.assertEqual(stc.count_rtl_commits(rtl), 2)

    def test_compares_traces_with_spike_pc_base_offset(self):
        rtl = self.write_tmp("4 00000000 07b06b93 1 17 0000007b\n")
        spike = self.write_tmp(
            """
core   0: 0x80000000 (0x07b06b93) ori s7, zero, 123
core   0: 3 0x80000000 (0x07b06b93) x23 0x0000007b
"""
        )

        result = stc.compare_traces(rtl, spike, spike_pc_base=0x80000000)

        self.assertTrue(result.ok)
        self.assertEqual(result.compared, 1)

    def test_normalizes_jal_link_writeback_with_spike_pc_base_offset(self):
        rtl = self.write_tmp("4 00000000 008000ef 1 01 00000004\n")
        spike = self.write_tmp(
            """
core   0: 0x80000000 (0x008000ef) jal ra, pc + 8
core   0: 3 0x80000000 (0x008000ef) x1 0x80000004
"""
        )

        result = stc.compare_traces(rtl, spike, spike_pc_base=0x80000000)

        self.assertTrue(result.ok)
        self.assertEqual(result.compared, 1)

    def test_skips_spike_reset_rom_before_program_base(self):
        rtl = self.write_tmp("4 00000000 07b06b93 1 17 0000007b\n")
        spike = self.write_tmp(
            """
core   0: 0x00001000 (0x00000297) auipc t0, 0x0
core   0: 3 0x00001000 (0x00000297) x5 0x00001000
core   0: 0x00001004 (0x02028593) addi a1, t0, 32
core   0: 3 0x00001004 (0x02028593) x11 0x00001020
core   0: 0x80000000 (0x07b06b93) ori s7, zero, 123
core   0: 3 0x80000000 (0x07b06b93) x23 0x0000007b
"""
        )

        result = stc.compare_traces(
            rtl,
            spike,
            spike_pc_base=0x80000000,
            skip_spike_before_pc_base=True,
        )

        self.assertTrue(result.ok)
        self.assertEqual(result.compared, 1)


if __name__ == "__main__":
    unittest.main()
