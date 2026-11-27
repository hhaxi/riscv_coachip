import importlib.util
import tempfile
import unittest
from pathlib import Path

from docx import Document
from docx.oxml import OxmlElement


MODULE_PATH = Path(r"E:\riscv_final\tools\final_report_audit.py")


def load_module():
    if not MODULE_PATH.exists():
        raise AssertionError(f"audit module missing: {MODULE_PATH}")
    spec = importlib.util.spec_from_file_location("final_report_audit", MODULE_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class FinalReportAuditTests(unittest.TestCase):
    def setUp(self):
        self.audit = load_module()

    def make_docx(self, paragraphs):
        temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(temp_dir.cleanup)
        path = Path(temp_dir.name) / "sample.docx"
        doc = Document()
        for text, style in paragraphs:
            doc.add_paragraph(text, style=style)
        doc.save(path)
        return path

    def make_chapter_docx(self, body_style="Normal", table_value="575"):
        temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(temp_dir.cleanup)
        path = Path(temp_dir.name) / f"chapter-{body_style}-{table_value}.docx"
        doc = Document()
        doc.add_paragraph("性能章节", style="Heading 1")
        doc.add_paragraph("CPU 性能数据", style=body_style)
        table = doc.add_table(rows=1, cols=1)
        table.cell(0, 0).text = table_value
        doc.add_paragraph("下一章节", style="Heading 1")
        doc.save(path)
        return path

    def make_caption_chapter_docx(self, use_seq_field):
        temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(temp_dir.cleanup)
        path = Path(temp_dir.name) / f"caption-field-{use_seq_field}.docx"
        doc = Document()
        doc.add_paragraph("性能章节", style="Heading 1")
        caption = doc.add_paragraph(style="Caption")
        caption.add_run("图 ")
        if use_seq_field:
            begin = OxmlElement("w:fldChar")
            begin.set("{http://schemas.openxmlformats.org/wordprocessingml/2006/main}fldCharType", "begin")
            caption.add_run()._r.append(begin)
            instruction = OxmlElement("w:instrText")
            instruction.text = " SEQ Figure "
            caption.add_run()._r.append(instruction)
            separate = OxmlElement("w:fldChar")
            separate.set("{http://schemas.openxmlformats.org/wordprocessingml/2006/main}fldCharType", "separate")
            caption.add_run()._r.append(separate)
            caption.add_run("7-1")
            end = OxmlElement("w:fldChar")
            end.set("{http://schemas.openxmlformats.org/wordprocessingml/2006/main}fldCharType", "end")
            caption.add_run()._r.append(end)
        else:
            caption.add_run("7-1")
        caption.add_run(" 性能对比")
        doc.add_paragraph("下一章节", style="Heading 1")
        doc.save(path)
        return path

    def test_flags_long_heading_and_stale_signal(self):
        path = self.make_docx(
            [
                ("A" * 81, "Heading 3"),
                ("控制逻辑仍使用 jalr_id_stall。", "Normal"),
            ]
        )
        result = self.audit.audit_docx(path)
        codes = {item["code"] for item in result["issues"]}
        self.assertIn("long_heading", codes)
        self.assertIn("stale_term", codes)

    def test_flags_exact_duplicate_body_paragraphs(self):
        text = (
            "这是一段用于验证完全重复正文检测的长段落，长度足以进入报告审计范围。"
            "审计器应当把完全相同的两个正文段落报告出来，避免新旧方案同时保留。"
        )
        path = self.make_docx([(text, "Normal"), (text, "Normal")])
        result = self.audit.audit_docx(path)
        self.assertTrue(any(item["code"] == "exact_duplicate" for item in result["issues"]))

    def test_flags_figure_caption_using_normal_style(self):
        path = self.make_docx([("图3-2 当前控制流程", "Normal")])
        result = self.audit.audit_docx(path)
        self.assertTrue(any(item["code"] == "caption_style" for item in result["issues"]))

    def test_detects_required_fpga_terms(self):
        path = self.make_docx([("FPGA 贪吃蛇系统级验证", "Heading 1")])
        result = self.audit.audit_docx(path, require_fpga=True)
        self.assertTrue(any(item["code"] == "missing_fpga_term" for item in result["issues"]))

    def test_duplicate_heading_check_only_blocks_top_level_chapters(self):
        path = self.make_docx(
            [
                ("模块功能概述", "Heading 4"),
                ("模块功能概述", "Heading 4"),
                ("总结与展望", "Heading 1"),
                ("总结与展望", "Heading 1"),
            ]
        )
        result = self.audit.audit_docx(path)
        duplicates = [item for item in result["issues"] if item["code"] == "duplicate_heading"]
        self.assertEqual([item["heading"] for item in duplicates], ["总结与展望"])

    def test_similar_code_excerpts_are_not_reported_as_duplicate_prose(self):
        path = self.make_docx(
            [
                ("`ExtSel_SIGNED: imm_out={imm_in[11]?20'hfffff:20'h00000,imm_in[11:0]};", "Normal"),
                ("imm_out={imm_in[11]?20'hfffff:20'h00000,imm_in[11:0]}; // sign extension", "Normal"),
            ]
        )
        result = self.audit.audit_docx(path)
        self.assertFalse(any(item["code"] == "near_duplicate" for item in result["issues"]))

    def test_chapter_snapshot_ignores_style_but_includes_table_values(self):
        normal = self.make_chapter_docx(body_style="Normal", table_value="575")
        quote = self.make_chapter_docx(body_style="Quote", table_value="575")
        changed = self.make_chapter_docx(body_style="Normal", table_value="999")
        normal_hash = self.audit.chapter_snapshot(normal, "性能章节", "下一章节")["sha256"]
        quote_hash = self.audit.chapter_snapshot(quote, "性能章节", "下一章节")["sha256"]
        changed_hash = self.audit.chapter_snapshot(changed, "性能章节", "下一章节")["sha256"]
        self.assertEqual(normal_hash, quote_hash)
        self.assertNotEqual(normal_hash, changed_hash)

    def test_chapter_snapshot_ignores_hidden_field_instructions(self):
        field_caption = self.make_caption_chapter_docx(use_seq_field=True)
        plain_caption = self.make_caption_chapter_docx(use_seq_field=False)
        field_hash = self.audit.chapter_snapshot(field_caption, "性能章节", "下一章节")["sha256"]
        plain_hash = self.audit.chapter_snapshot(plain_caption, "性能章节", "下一章节")["sha256"]
        self.assertEqual(field_hash, plain_hash)

    def test_chapter_snapshot_ignores_empty_layout_paragraphs(self):
        compact_path = self.make_chapter_docx(body_style="Normal", table_value="575")
        temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(temp_dir.cleanup)
        spaced_path = Path(temp_dir.name) / "chapter-with-empty-paragraph.docx"
        doc = Document()
        doc.add_paragraph("性能章节", style="Heading 1")
        doc.add_paragraph("CPU 性能数据")
        table = doc.add_table(rows=1, cols=1)
        table.cell(0, 0).text = "575"
        doc.add_paragraph("")
        doc.add_paragraph("下一章节", style="Heading 1")
        doc.save(spaced_path)
        compact_hash = self.audit.chapter_snapshot(compact_path, "性能章节", "下一章节")["sha256"]
        spaced_hash = self.audit.chapter_snapshot(spaced_path, "性能章节", "下一章节")["sha256"]
        self.assertEqual(compact_hash, spaced_hash)


if __name__ == "__main__":
    unittest.main()
