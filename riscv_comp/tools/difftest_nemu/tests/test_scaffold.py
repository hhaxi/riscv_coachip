import pathlib
import unittest


ROOT = pathlib.Path(__file__).resolve().parents[3]
NEMU_DIR = ROOT / "tools" / "difftest_nemu"


class NemuDifftestScaffoldTests(unittest.TestCase):
    def read(self, name):
        return (NEMU_DIR / name).read_text(encoding="utf-8")

    def test_run_script_uses_verilator_public_flat_rw(self):
        script = self.read("run_nemu_difftest.sh")

        self.assertIn("--public-flat-rw", script)
        self.assertIn("sim_main.cpp", script)
        self.assertIn("hex/spike_compatible.hex", script)
        self.assertIn("ROOT_DIR", script)
        self.assertIn("\"${ROOT_DIR}/tools/difftest_nemu/nemu_ref.cpp\"", script)

    def test_cpp_harness_loads_nemu_shared_object(self):
        harness = self.read("nemu_ref.cpp") + self.read("sim_main.cpp")

        self.assertIn("dlopen", harness)
        self.assertIn("libreadline", harness)
        self.assertIn("libhistory", harness)
        self.assertIn("rtl_difftest_exec", harness)
        self.assertIn("rtl_difftest_regcpy", harness)
        self.assertIn("rtl_difftest_memcpy", harness)

    def test_readme_documents_required_nemu_so(self):
        readme = self.read("README.md")

        self.assertIn("NEMU_SO", readme)
        self.assertIn("Verilator", readme)
        self.assertIn("lockstep", readme)

    def test_install_script_clones_and_builds_nemu_so(self):
        script = self.read("install_nemu_wsl.sh")

        self.assertIn("NJU-ProjectN/nemu.git", script)
        self.assertIn("/mnt/*", script)
        self.assertIn("${HOME}/riscv_tools/nemu", script)
        self.assertIn("NEMU_SKIP_FETCH", script)
        self.assertIn("continuing with the existing local checkout", script)
        self.assertIn("CONFIG_ISA_riscv32=y", script)
        self.assertIn("CONFIG_TARGET_SHARE=y", script)
        self.assertIn("patch_nemu_rv32_subset.py", script)
        self.assertIn("RTL_DIFFTEST_RV32_SUBSET_BEGIN", script)
        self.assertIn("NEMU_FORCE_REBUILD", script)
        self.assertIn("make SHARE=1 -B", script)
        self.assertIn("rtl_ref.c", script)
        self.assertIn("rtl_difftest_exec", script)
        self.assertIn("#include <isa.h>", script)
        self.assertIn("extern CPU_state cpu", script)
        self.assertIn("riscv32", script)
        self.assertIn("run_nemu_difftest.sh", script)

    def test_nemu_subset_patch_covers_cpu_instruction_set(self):
        patcher = self.read("patch_nemu_rv32_subset.py")

        for inst in [
            "add",
            "sub",
            "and",
            "or",
            "xor",
            "sll",
            "srl",
            "sra",
            "addi",
            "ori",
            "lw",
            "sw",
            "beq",
            "bne",
            "jal",
            "jalr",
        ]:
            self.assertIn(f", {inst}", patcher)

        self.assertIn("RTL_DIFFTEST_RV32_SUBSET_BEGIN", patcher)
        self.assertIn("INSTPAT", patcher)
        self.assertIn("remove_existing_subset", patcher)
        self.assertIn("find_invalid_instpat_index", patcher)
        self.assertIn(r"INV\(s->pc\)", patcher)
        self.assertIn("TYPE_R", patcher)
        self.assertIn("TYPE_B", patcher)
        self.assertIn("TYPE_J", patcher)
        self.assertIn("#define immB()", patcher)
        self.assertIn("#define immJ()", patcher)
        self.assertIn("CONFIG_ISA_riscv32=y", patcher)

    def test_harness_normalizes_mapped_address_writebacks(self):
        harness = self.read("sim_main.cpp")

        self.assertIn("normalize_mapped_value", harness)
        self.assertIn("image.bytes.size()", harness)

    def test_npc_uses_explicit_32bit_signed_offsets(self):
        npc = (ROOT / "rtl" / "NPC.v").read_text(encoding="utf-8")

        self.assertIn("id_offset13_ext", npc)
        self.assertIn("{{19{Offset12[12]}}, Offset12, 1'b0}", npc)
        self.assertIn("{{19{idex_Offset[11]}}, idex_Offset, 1'b0}", npc)


if __name__ == "__main__":
    unittest.main()
