import fs from "node:fs/promises";
import { FileBlob, PresentationFile } from "@oai/artifact-tool";

const [starterPptx, finalPptx, starterLayoutPath, finalLayoutPath] = process.argv.slice(2);
if (!starterPptx || !finalPptx || !starterLayoutPath || !finalLayoutPath) {
  throw new Error("Usage: node qa_fpga_system_diagram_refresh.mjs <starter.pptx> <final.pptx> <starter.layout.json> <final.layout.json>");
}

const REQUIRED_NAMES = [
  "board-inputs", "por-key-sync", "video-clock-gen-mmcm", "reset-hdmi-enable",
  "domain-cpu-50mhz", "domain-cdc-bridge", "domain-pixel-25mhz", "domain-serial-125mhz",
  "riscv-cpu-blackbox", "instruction-memory", "dm-mmio-decoder", "timer-lfsr",
  "tile-pending-status", "board-key-led", "score-register", "tile-write-cdc", "score-2ff",
  "square-2ff-frame", "video-timing-640x480", "tile-ram-renderer", "digit-renderer",
  "square-renderer", "rgb-priority-compositor", "tmds-encoders-x3", "tmds-serializers-x4",
  "hdmi-output", "verification-loop", "edge-tile-request-1", "edge-cdc-status-feedback-1",
  "edge-tile-cdc-to-ram-1", "edge-score-2ff-to-digit-1", "edge-square-sync-to-render-1",
  "edge-rgb-to-tmds-1", "edge-tmds-to-serial-1",
];

const REQUIRED_TEXT = [
  "sys_clk=50 MHz", "key_n", "led_n", "hdmi_oen=0", "16周期 POR", "MMCM",
  "POR完成且 locked", "五级流水线", "RV32I", "IM / 程序存储", "DM + MMIO 地址译码",
  "640×480", "req/ack toggle", "addr/value hold until ack", "pixel_we one cycle",
  "cpu_busy = request outstanding", "status = cdc_busy || pending", "不暂停流水线",
  "数字计分", "> 方块覆盖", "> Tile 图层", "编码 ×3", "串行化 ×4",
];

const FORBIDDEN_TEXT = ["暂停CPU流水线", "CPU pipeline backpressure"];
const CONTAINERS = new Set([
  "domain-cpu-50mhz", "domain-cdc-bridge", "domain-pixel-25mhz", "domain-serial-125mhz",
]);

function parseNdjson(text) {
  return text.split(/\r?\n/).filter(Boolean).map((line) => JSON.parse(line));
}

function bboxKey(bbox) {
  return bbox.map((value) => Number(value).toFixed(1)).join(",");
}

function overlapRatio(a, b) {
  const [ax, ay, aw, ah] = a;
  const [bx, by, bw, bh] = b;
  const iw = Math.max(0, Math.min(ax + aw, bx + bw) - Math.max(ax, bx));
  const ih = Math.max(0, Math.min(ay + ah, by + bh) - Math.max(ay, by));
  const area = iw * ih;
  if (!area) return 0;
  return area / Math.min(Math.max(aw * ah, 0.01), Math.max(bw * bh, 0.01));
}

async function inspectPptx(path) {
  const presentation = await PresentationFile.importPptx(await FileBlob.load(path));
  const result = await presentation.inspect({ kind: "slide,textbox,shape,image,table,chart", maxChars: 120000 });
  return { presentation, records: parseNdjson(result.ndjson) };
}

const [{ records: starterRecords }, { records: finalRecords }] = await Promise.all([
  inspectPptx(starterPptx),
  inspectPptx(finalPptx),
]);
const starterLayout = JSON.parse(await fs.readFile(starterLayoutPath, "utf8"));
const finalLayout = JSON.parse(await fs.readFile(finalLayoutPath, "utf8"));
const issues = [];

const finalSlides = finalRecords.filter((record) => record.kind === "slide");
if (finalSlides.length !== 1) issues.push(`Expected one slide; got ${finalSlides.length}`);
if (finalSlides[0]?.title !== "FPGA软硬件协同验证架构") issues.push(`Unexpected title: ${finalSlides[0]?.title}`);

const { width, height } = finalLayout.slide.frame;
if (width !== 1280 || height !== 720) issues.push(`Unexpected slide frame ${width}x${height}`);

const finalNames = new Set(finalLayout.elements.map((element) => element.name));
for (const name of REQUIRED_NAMES) if (!finalNames.has(name)) issues.push(`Missing object: ${name}`);

const allText = finalLayout.elements.map((element) => element.text || "").join("\n");
for (const text of REQUIRED_TEXT) if (!allText.includes(text)) issues.push(`Missing text: ${text}`);
for (const text of FORBIDDEN_TEXT) if (allText.includes(text)) issues.push(`Forbidden text: ${text}`);

const starterImageBboxes = new Set(starterRecords.filter((record) => record.kind === "image" && record.bbox).map((record) => bboxKey(record.bbox)));
for (const image of finalRecords.filter((record) => record.kind === "image")) {
  if (!image.bbox || !starterImageBboxes.has(bboxKey(image.bbox))) issues.push(`Unexpected image: ${image.name || image.id}`);
}
if (finalRecords.some((record) => record.kind === "chart" || record.kind === "table")) issues.push("Charts/tables are not permitted");

for (const element of finalLayout.elements) {
  if (!element.bbox || element.kind === "image") continue;
  const [x, y, w, h] = element.bbox;
  if (x < -0.5 || y < -0.5 || x + w > width + 0.5 || y + h > height + 0.5) issues.push(`Overflow: ${element.name}`);
  const scale = element.resolvedTextStyle?.autoFitScale;
  if (scale !== undefined && scale < 0.85) issues.push(`Excessive text shrink ${scale}: ${element.name}`);
  const font = element.resolvedFontSize;
  if (element.text && font !== undefined && font < 12 && element.name !== "组合 33") issues.push(`Font below 12pt (${font}): ${element.name}`);
}

const textElements = finalLayout.elements.filter((element) =>
  element.bbox && element.text && element.geometry !== "line" && element.kind !== "image" && !CONTAINERS.has(element.name)
);
for (let a = 0; a < textElements.length; a += 1) {
  for (let b = a + 1; b < textElements.length; b += 1) {
    const ratio = overlapRatio(textElements[a].bbox, textElements[b].bbox);
    if (ratio > 0.08) issues.push(`Text-object overlap ${ratio.toFixed(2)}: ${textElements[a].name} <> ${textElements[b].name}`);
  }
}

const report = {
  status: issues.length ? "fail" : "pass",
  slideCount: finalSlides.length,
  frame: `${width}x${height}`,
  inheritedImageAllowlistSize: starterImageBboxes.size,
  finalImageCount: finalRecords.filter((record) => record.kind === "image").length,
  issueCount: issues.length,
  issues,
};
console.log(JSON.stringify(report, null, 2));
if (issues.length) process.exitCode = 1;
