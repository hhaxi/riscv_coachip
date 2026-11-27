import pathlib
import subprocess
import sys
import unittest


ROOT = pathlib.Path(__file__).resolve().parents[3]
TOOLS = ROOT / "tools" / "tiny_lang_compiler"
sys.path.insert(0, str(TOOLS))

import tinycc  # noqa: E402


class TinyCompilerTests(unittest.TestCase):
    def compile(self, source):
        return tinycc.compile_source(source)

    def test_assignment_expression_and_hex_encoding(self):
        program = """
        a = 8;
        b = 12;
        c = a + b;
        d = c ^ b;
        halt;
        """

        result = self.compile(program)

        self.assertIn("addi x5, x0, 8", result.asm)
        self.assertIn("addi x6, x0, 12", result.asm)
        self.assertIn("add x7, x5, x6", result.asm)
        self.assertIn("xor x8, x7, x6", result.asm)
        self.assertEqual(result.hex_words[-1], "0000006f")

    def test_control_flow_emits_labels_and_branches(self):
        program = """
        a = 0;
        b = 3;
        while a != b {
          a = a + 1;
        }
        if a == b {
          c = 7;
        } else {
          c = 9;
        }
        halt;
        """

        result = self.compile(program)

        self.assertIn(".Lwhile_0:", result.asm)
        self.assertIn("beq x5, x6, .Lwend_1", result.asm)
        self.assertIn("bne x5, x6, .Lelse_2", result.asm)
        self.assertIn("jal x0, .Lifend_3", result.asm)

    def test_load_store_helpers(self):
        program = """
        value = 123;
        store(2000, value);
        copy = load(2000);
        halt;
        """

        result = self.compile(program)

        self.assertIn("sw x5, 2000(x0)", result.asm)
        self.assertIn("lw x6, 2000(x0)", result.asm)

    def test_rejects_too_many_variables(self):
        program = "\n".join(f"v{i} = {i};" for i in range(25))

        with self.assertRaisesRegex(tinycc.CompileError, "too many variables"):
            self.compile(program)

    def test_cli_prints_hex_to_stdout(self):
        src = TOOLS / "examples" / "basic.tiny"

        proc = subprocess.run(
            [sys.executable, str(TOOLS / "tinycc.py"), str(src)],
            check=True,
            cwd=ROOT,
            text=True,
            capture_output=True,
        )

        self.assertTrue(proc.stdout.strip().endswith("0000006f"))
        self.assertIn("00228313", proc.stdout)


if __name__ == "__main__":
    unittest.main()
