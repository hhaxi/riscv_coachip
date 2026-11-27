import importlib.util
import tempfile
import unittest
from pathlib import Path

from docx import Document
from docx.enum.text import WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches


MODULE_PATH = Path(r"E:\riscv_final\tools\finalize_report.py")
SAMPLE_IMAGE = Path(r"E:\riscv_final\report_assets\sram_load_use_current.png")


def load_module():
    if not MODULE_PATH.exists():
        raise AssertionError(f"finalizer module missing: {MODULE_PATH}")
    spec = importlib.util.spec_from_file_location("finalize_report", MODULE_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class FinalizeReportUtilityTests(unittest.TestCase):
    def setUp(self):
        self.finalizer = load_module()

    def test_find_unique_paragraph_rejects_ambiguous_match(self):
        doc = Document()
        doc.add_paragraph("重复标题", style="Heading 2")
        doc.add_paragraph("重复标题", style="Heading 2")
        with self.assertRaisesRegex(ValueError, "expected one paragraph"):
            self.finalizer.find_unique_paragraph(doc, "重复标题", "Heading 2")

    def test_delete_between_headings_preserves_boundaries(self):
        doc = Document()
        doc.add_paragraph("第八章", style="Heading 1")
        doc.add_paragraph("旧正文一")
        doc.add_paragraph("旧正文二")
        doc.add_paragraph("第九章", style="Heading 1")
        self.finalizer.delete_between(doc, "第八章", "第九章")
        self.assertEqual([p.text for p in doc.paragraphs], ["第八章", "第九章"])

    def test_table_pagination_repeats_header_and_prevents_split(self):
        doc = Document()
        table = doc.add_table(rows=2, cols=2)
        self.finalizer.set_table_pagination(table)
        first_row_properties = table.rows[0]._tr.get_or_add_trPr()
        self.assertIsNotNone(first_row_properties.find(qn("w:tblHeader")))
        for row in table.rows:
            self.assertIsNotNone(row._tr.get_or_add_trPr().find(qn("w:cantSplit")))

    def test_format_existing_table_uses_single_line_spacing(self):
        doc = Document()
        table = doc.add_table(rows=2, cols=1)
        table.cell(0, 0).text = "表头"
        table.cell(1, 0).text = "两行\n内容"
        self.finalizer.format_existing_table(table)
        for row in table.rows:
            for cell in row.cells:
                for paragraph in cell.paragraphs:
                    self.assertEqual(paragraph.paragraph_format.line_spacing, 1.0)

    def test_caption_normalization_uses_caption_style(self):
        doc = Document()
        paragraph = doc.add_paragraph("图3-2 当前流程")
        self.finalizer.normalize_caption_paragraph(paragraph)
        self.assertEqual(paragraph.style.name, "Caption")

    def test_replace_paragraph_text_preserving_pictures_keeps_inline_drawing(self):
        doc = Document()
        paragraph = doc.add_paragraph()
        run = paragraph.add_run("旧说明")
        run.add_picture(str(SAMPLE_IMAGE), width=Inches(1.0))
        self.finalizer.replace_paragraph_text_preserving_pictures(paragraph, "新说明")
        self.assertEqual(paragraph.text, "新说明")
        self.assertEqual(len(paragraph._p.xpath(".//w:drawing")), 1)

    def test_ensure_picture_before_caption_inserts_missing_figure(self):
        doc = Document()
        caption = doc.add_paragraph("图2-1 架构图")
        self.finalizer.ensure_picture_before_caption(
            doc, "图2-1 架构图", SAMPLE_IMAGE, width_inches=1.0
        )
        previous = caption._p.getprevious()
        self.assertIsNotNone(previous)
        self.assertEqual(len(previous.xpath(".//w:drawing")), 1)

    def test_normalize_heading_page_break_replaces_manual_break_with_heading_break(self):
        doc = Document()
        previous_text = doc.add_paragraph("上一章正文")
        break_paragraph = doc.add_paragraph()
        break_paragraph.add_run().add_break(WD_BREAK.PAGE)
        doc.add_paragraph()
        heading = doc.add_paragraph("下一章", style="Heading 1")
        heading.paragraph_format.page_break_before = True
        self.finalizer.normalize_heading_page_break(heading)
        self.assertIs(heading.paragraph_format.page_break_before, True)
        self.assertIs(heading._p.getprevious(), previous_text._p)
        self.assertIsNone(break_paragraph._p.getparent())

    def test_set_uniform_table_shading_removes_paragraph_color_band(self):
        doc = Document()
        table = doc.add_table(rows=1, cols=1)
        paragraph = table.cell(0, 0).paragraphs[0]
        paragraph.add_run("说明")
        shading = OxmlElement("w:shd")
        shading.set(qn("w:fill"), "FFFFFF")
        paragraph._p.get_or_add_pPr().append(shading)
        self.finalizer.set_uniform_table_shading(table, "E7E6E6")
        cell_shading = table.cell(0, 0)._tc.get_or_add_tcPr().find(qn("w:shd"))
        self.assertEqual(cell_shading.get(qn("w:fill")), "E7E6E6")
        self.assertIsNone(paragraph._p.get_or_add_pPr().find(qn("w:shd")))

    def test_replace_unique_code_table_replaces_duplicate_excerpt(self):
        doc = Document()
        table = doc.add_table(rows=1, cols=1)
        table.cell(0, 0).text = "always@(*) begin\nalways @(*) begin\ncase (ALUOp)"
        self.finalizer.replace_unique_code_table(
            doc, "case (ALUOp)", "always @(*) begin\ncase (ALUOp)\nend"
        )
        self.assertEqual(
            table.cell(0, 0).text,
            "always @(*) begin\ncase (ALUOp)\nend",
        )

    def test_set_paragraph_shading_updates_callout_fill(self):
        doc = Document()
        paragraph = doc.add_paragraph("两行说明")
        shading = OxmlElement("w:shd")
        shading.set(qn("w:val"), "clear")
        shading.set(qn("w:color"), "auto")
        shading.set(qn("w:fill"), "E8E8E8")
        shading.set(qn("w:themeFill"), "background2")
        shading.set(qn("w:themeFillTint"), "80")
        shading.set(qn("w:themeFillShade"), "20")
        paragraph._p.get_or_add_pPr().append(shading)
        self.finalizer.set_paragraph_shading(paragraph, "FFFFFF")
        updated = paragraph._p.get_or_add_pPr().find(qn("w:shd"))
        self.assertEqual(updated.get(qn("w:val")), "clear")
        self.assertEqual(updated.get(qn("w:color")), "auto")
        self.assertEqual(updated.get(qn("w:fill")), "FFFFFF")
        self.assertIsNone(updated.get(qn("w:themeFill")))
        self.assertIsNone(updated.get(qn("w:themeFillTint")))
        self.assertIsNone(updated.get(qn("w:themeFillShade")))

    def test_keep_paragraph_group_keeps_members_together_and_chained(self):
        doc = Document()
        first = doc.add_paragraph("标题")
        second = doc.add_paragraph("第一段")
        last = doc.add_paragraph("第二段")
        self.finalizer.keep_paragraph_group([first, second, last])
        self.assertTrue(first.paragraph_format.keep_together)
        self.assertTrue(second.paragraph_format.keep_together)
        self.assertTrue(last.paragraph_format.keep_together)
        self.assertTrue(first.paragraph_format.keep_with_next)
        self.assertTrue(second.paragraph_format.keep_with_next)
        self.assertIsNone(last.paragraph_format.keep_with_next)

    def test_keep_table_row_with_next_marks_every_cell_paragraph(self):
        doc = Document()
        table = doc.add_table(rows=2, cols=2)
        table.cell(0, 0).text = "U_RF"
        table.cell(0, 1).text = "1024"
        table.cell(1, 0).text = "合计"
        table.cell(1, 1).text = "2078"
        self.finalizer.keep_table_row_with_next(table.rows[0])
        for cell in table.rows[0].cells:
            for paragraph in cell.paragraphs:
                self.assertTrue(paragraph.paragraph_format.keep_together)
                self.assertTrue(paragraph.paragraph_format.keep_with_next)

    def test_find_unique_paragraph_before_disambiguates_repeated_code_line(self):
        doc = Document()
        doc.add_paragraph("always@(*)begin")
        doc.add_paragraph("case (ExtSel)")
        expected = doc.add_paragraph("always@(*)begin")
        doc.add_paragraph("case (ALUOp)")
        found = self.finalizer.find_unique_paragraph_before(
            doc, "always@(*)begin", "case (ALUOp)"
        )
        self.assertIs(found._p, expected._p)


if __name__ == "__main__":
    unittest.main()
