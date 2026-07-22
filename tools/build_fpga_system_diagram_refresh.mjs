import fs from "node:fs/promises";
import { FileBlob, PresentationFile } from "@oai/artifact-tool";

const TMP = "C:/Users/11210/AppData/Local/Temp/codex-presentations/019f6af3-1c20-7040-9a9e-5bbb4fd2301e/fpga-system-diagram-refresh/tmp";
const STARTER = `${TMP}/template-starter.pptx`;
const FINAL = "E:/riscv_final/CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx";
const PREVIEW = `${TMP}/preview`;
const LAYOUT = `${TMP}/layout/final`;

const C = {
  navy: "#17324D",
  blue: "#2B5F88",
  blueSoft: "#EAF1F6",
  teal: "#2F6F73",
  tealSoft: "#E7F1F1",
  purple: "#665A7C",
  purpleSoft: "#EEEAF3",
  amber: "#A36B2C",
  amberSoft: "#F5EEE3",
  green: "#557A60",
  greenSoft: "#EAF2EC",
  slate: "#526779",
  muted: "#7E8E9B",
  pale: "#F4F7F9",
  border: "#AAB7C2",
  dark: "#1F2A33",
  white: "#FFFFFF",
  graySoft: "#F1F3F5",
  gray: "#8B969F",
};

function styleText(shape, size = 14, opts = {}) {
  shape.text.style = {
    fontSize: size,
    typeface: opts.typeface || "Microsoft YaHei",
    color: opts.color || C.dark,
    bold: opts.bold ?? false,
    alignment: opts.alignment || "center",
    verticalAlignment: opts.verticalAlignment || "middle",
    autoFit: "shrinkText",
    insets: opts.insets || { top: 3, right: 4, bottom: 3, left: 4 },
  };
  return shape;
}

function rect(slide, name, x, y, w, h, text, fill = C.white, stroke = C.border, size = 14, opts = {}) {
  const shape = slide.shapes.add({
    geometry: opts.geometry || (opts.rounded ? "roundRect" : "rect"),
    name,
    position: { left: x, top: y, width: w, height: h },
    fill,
    line: { style: opts.dashed ? "dashed" : "solid", fill: stroke, width: opts.lineWidth ?? 1.2 },
    borderRadius: opts.rounded ? "rounded-xl" : undefined,
  });
  if (text !== undefined) {
    shape.text = text;
    styleText(shape, size, opts);
  }
  return shape;
}

function textbox(slide, name, x, y, w, h, text, size = 12, opts = {}) {
  const shape = slide.shapes.add({
    geometry: "textbox",
    name,
    position: { left: x, top: y, width: w, height: h },
    fill: "none",
    line: { style: "solid", fill: "none", width: 0 },
  });
  shape.text = text;
  styleText(shape, size, opts);
  return shape;
}

function line(slide, name, x1, y1, x2, y2, opts = {}) {
  return slide.shapes.add({
    geometry: "line",
    name,
    position: {
      left: Math.min(x1, x2),
      top: Math.min(y1, y2),
      width: Math.max(Math.abs(x2 - x1), 0.1),
      height: Math.max(Math.abs(y2 - y1), 0.1),
    },
    fill: "none",
    line: { style: opts.dashed ? "dashed" : "solid", fill: opts.color || C.slate, width: opts.width || 1.5 },
    tail: opts.arrow ? { type: "triangle", width: "sm", length: "sm" } : undefined,
  });
}

function route(slide, name, points, opts = {}) {
  points.slice(0, -1).forEach((point, index) => {
    const next = points[index + 1];
    line(slide, `${name}-${index + 1}`, point[0], point[1], next[0], next[1], {
      ...opts,
      arrow: Boolean(opts.arrow) && index === points.length - 2,
    });
  });
}

function isNearly(value, target, tolerance = 1.5) {
  return Math.abs(Number(value) - target) <= tolerance;
}

async function writeBlob(path, blob) {
  await fs.writeFile(path, new Uint8Array(await blob.arrayBuffer()));
}

async function clearInheritedBody(presentation) {
  const inventory = await presentation.inspect({ kind: "textbox,shape,image", maxChars: 100000 });
  const records = inventory.ndjson.split(/\r?\n/).filter(Boolean).map((lineText) => JSON.parse(lineText));
  let titleRecord;
  for (const record of records.filter((entry) => entry.slide === 1 && entry.bbox)) {
    const [x, y, w, h] = record.bbox;
    const keepImage = record.kind === "image";
    const keepTitle = record.kind === "textbox" && isNearly(x, 359.07) && isNearly(y, 44.1) && w > 500;
    const keepUnderline = record.kind === "shape" && isNearly(y, 106.62) && h < 10 && w < 80;
    if (keepTitle) titleRecord = record;
    if (keepImage || keepTitle || keepUnderline) continue;
    presentation.resolve(record.id).delete();
  }
  if (!titleRecord) throw new Error("Inherited title not found");
  presentation.resolve(titleRecord.id).text = "FPGA软硬件协同验证架构";
}

function drawDiagram(slide) {
  // Domain frames first; connectors next; entities last.
  rect(slide, "domain-cpu-50mhz", 42, 220, 365, 360, undefined, "transparent", C.blue, 12, { rounded: true, lineWidth: 1.5 });
  rect(slide, "domain-cdc-bridge", 422, 220, 208, 360, undefined, "transparent", C.purple, 12, { rounded: true, dashed: true, lineWidth: 1.5 });
  rect(slide, "domain-pixel-25mhz", 645, 220, 430, 360, undefined, "transparent", C.teal, 12, { rounded: true, lineWidth: 1.5 });
  rect(slide, "domain-serial-125mhz", 1090, 220, 148, 360, undefined, "transparent", C.amber, 12, { rounded: true, lineWidth: 1.5 });

  // Top support paths.
  route(slide, "edge-board-to-por", [[235, 162], [270, 162]], { color: C.slate, width: 1.6, arrow: true });
  route(slide, "edge-board-to-mmcm", [[145, 190], [145, 205], [900, 205], [900, 190]], { color: C.teal, width: 1.3, arrow: true });
  route(slide, "edge-mmcm-to-reset", [[1015, 162], [1040, 162]], { color: C.amber, width: 1.5, arrow: true });
  route(slide, "edge-por-reset-cpu", [[372, 190], [372, 212], [395, 212], [395, 220]], { color: C.blue, width: 1.2, dashed: true, arrow: true });
  route(slide, "edge-reset-pixel", [[1132, 190], [1132, 204], [1025, 204], [1025, 220]], { color: C.amber, width: 1.2, dashed: true, arrow: true });
  route(slide, "edge-mmcm-pixel-clock", [[900, 190], [900, 212], [1045, 212], [1045, 220]], { color: C.teal, width: 1.2, dashed: true, arrow: true });
  route(slide, "edge-mmcm-tmds-clock", [[960, 190], [960, 212], [1230, 212], [1230, 350]], { color: C.amber, width: 1.2, dashed: true, arrow: true });

  // CPU-domain paths.
  route(slide, "edge-im-cpu", [[235, 278], [208, 278]], { color: C.teal, width: 1.6 });
  route(slide, "edge-cpu-mmio", [[208, 338], [235, 338]], { color: C.blue, width: 1.8, arrow: true });
  route(slide, "edge-key-led-mmio", [[208, 450], [222, 450], [222, 370], [235, 370]], { color: C.amber, width: 1.5, arrow: true });
  route(slide, "edge-mmio-timer-lfsr", [[310, 395], [310, 408]], { color: C.blue, width: 1.4, arrow: true });
  route(slide, "edge-mmio-tile-control", [[355, 395], [355, 480]], { color: C.purple, width: 1.6, arrow: true });
  route(slide, "edge-mmio-score", [[235, 360], [220, 360], [220, 535], [208, 535]], { color: C.green, width: 1.4, arrow: true });

  // CDC paths and status feedback.
  route(slide, "edge-tile-request", [[385, 520], [415, 520], [415, 325], [445, 325]], { color: C.purple, width: 1.9, arrow: true });
  route(slide, "edge-cdc-status-feedback", [[445, 365], [425, 365], [425, 550], [385, 550]], { color: C.purple, width: 1.3, dashed: true });
  route(slide, "edge-score-2ff", [[208, 535], [220, 535], [220, 575], [435, 575], [435, 435], [445, 435]], { color: C.green, width: 1.5, arrow: true });
  route(slide, "edge-square-sync", [[385, 382], [405, 382], [405, 535], [445, 535]], { color: C.gray, width: 1.2, dashed: true, arrow: true });

  // Pixel-domain and TMDS paths.
  route(slide, "edge-tile-cdc-to-ram", [[605, 325], [635, 325], [635, 380], [665, 380]], { color: C.purple, width: 1.9, arrow: true });
  route(slide, "edge-score-2ff-to-digit", [[605, 435], [635, 435], [635, 482], [665, 482]], { color: C.green, width: 1.5, arrow: true });
  route(slide, "edge-square-sync-to-render", [[605, 535], [635, 535], [635, 542], [665, 542]], { color: C.gray, width: 1.2, dashed: true, arrow: true });
  route(slide, "edge-timing-bus", [[810, 278], [825, 278], [825, 545]], { color: C.teal, width: 1.2, dashed: true });
  route(slide, "edge-timing-tile", [[825, 365], [810, 365]], { color: C.teal, width: 1.2, dashed: true });
  route(slide, "edge-timing-digit", [[825, 480], [810, 480]], { color: C.teal, width: 1.2, dashed: true });
  route(slide, "edge-timing-square", [[825, 542], [810, 542]], { color: C.gray, width: 1.1, dashed: true });
  route(slide, "edge-tile-render-to-rgb", [[810, 390], [830, 390], [830, 410], [845, 410]], { color: C.teal, width: 1.7, arrow: true });
  route(slide, "edge-digit-render-to-rgb", [[810, 482], [830, 482], [830, 448], [845, 448]], { color: C.green, width: 1.7, arrow: true });
  route(slide, "edge-square-render-to-rgb", [[810, 542], [830, 542], [830, 486], [845, 486]], { color: C.gray, width: 1.2, dashed: true, arrow: true });
  route(slide, "edge-rgb-to-tmds", [[955, 432], [975, 432]], { color: C.blue, width: 1.9, arrow: true });
  route(slide, "edge-sync-to-tmds", [[810, 278], [1018, 278], [1018, 355]], { color: C.slate, width: 1.1, dashed: true, arrow: true });
  route(slide, "edge-tmds-to-serial", [[1063, 430], [1105, 430]], { color: C.blue, width: 1.9, arrow: true });
  route(slide, "edge-serial-to-hdmi", [[1162, 480], [1162, 510]], { color: C.navy, width: 1.9, arrow: true });

  // Top support nodes.
  rect(slide, "board-inputs", 55, 135, 180, 55, "AX7020 板级接口\nsys_clk=50 MHz · key_n", C.white, C.slate, 13, { rounded: true, bold: true });
  rect(slide, "por-key-sync", 270, 135, 205, 55, "16周期 POR 移位寄存器\nKEY 双触发器同步", C.blueSoft, C.blue, 13, { rounded: true, bold: true });
  rect(slide, "video-clock-gen-mmcm", 785, 135, 230, 55, "video_clock_gen / MMCM\n25 MHz pixel · 125 MHz TMDS", C.tealSoft, C.teal, 13, { rounded: true, bold: true });
  rect(slide, "reset-hdmi-enable", 1040, 135, 185, 55, "POR完成且 locked 后释放复位\nhdmi_oen=0（低有效）", C.amberSoft, C.amber, 12, { rounded: true, bold: true });

  // Domain titles.
  textbox(slide, "cpu-domain-title", 58, 224, 250, 24, "CPU 时钟域 · 50 MHz", 16, { bold: true, color: C.blue, alignment: "left" });
  textbox(slide, "cdc-domain-title", 435, 222, 180, 22, "跨时钟域桥", 15, { bold: true, color: C.purple, insets: { top: 0, right: 2, bottom: 0, left: 2 } });
  textbox(slide, "pixel-domain-title", 660, 224, 300, 24, "像素子域 · 25 MHz", 16, { bold: true, color: C.teal, alignment: "left" });
  textbox(slide, "serial-domain-title", 1095, 222, 138, 42, "串行子域\n125 MHz", 14, { bold: true, color: C.amber });

  // CPU domain nodes.
  rect(slide, "riscv-cpu-blackbox", 58, 270, 150, 120, "RISC-V CPU\n五级流水线\nRV32I", C.white, C.blue, 18, { rounded: true, bold: true, lineWidth: 1.7 });
  rect(slide, "instruction-memory", 235, 248, 150, 60, "IM / 程序存储\n贪吃蛇软件", C.tealSoft, C.teal, 14, { rounded: true, bold: true });
  rect(slide, "dm-mmio-decoder", 235, 322, 150, 73, "DM + MMIO 地址译码\nKEY / LED / 显示寄存器", C.white, C.blue, 13, { rounded: true, bold: true });
  rect(slide, "timer-lfsr", 235, 408, 150, 58, "Timer 计数器\nLFSR 随机数", C.blueSoft, C.blue, 14, { rounded: true, bold: true });
  rect(slide, "tile-pending-status", 235, 480, 150, 88, "Tile 写控制\n1深度 pending\nstatus = cdc_busy || pending\n软件轮询 · 不暂停流水线", C.purpleSoft, C.purple, 12, { rounded: true, bold: true });
  rect(slide, "board-key-led", 58, 420, 150, 70, "板级交互\nkey_n 输入\nLED低有效反相 → led_n", C.amberSoft, C.amber, 13, { rounded: true, bold: true });
  rect(slide, "score-register", 58, 510, 150, 50, "Score 计分寄存器\n软件同步至LED低4位", C.greenSoft, C.green, 13, { rounded: true, bold: true });

  // CDC nodes.
  rect(slide, "tile-write-cdc", 438, 270, 174, 115, "tile_write_cdc\nreq/ack toggle · 2FF\naddr/value hold until ack\npixel_we one cycle\ncpu_busy = request outstanding", C.white, C.purple, 12, { rounded: true, bold: true, lineWidth: 1.6 });
  rect(slide, "score-2ff", 445, 405, 160, 60, "Score CDC\n2FF 采样 → digit_renderer", C.greenSoft, C.green, 13, { rounded: true, bold: true });
  rect(slide, "square-2ff-frame", 445, 500, 160, 70, "兼容方块属性\n2FF 采样 + frame_start锁存", C.graySoft, C.gray, 12, { rounded: true, bold: true, dashed: true });

  // Pixel and serial nodes.
  rect(slide, "video-timing-640x480", 665, 248, 145, 62, "640×480 视频时序\nx / y / active / sync", C.white, C.teal, 13, { rounded: true, bold: true });
  rect(slide, "tile-ram-renderer", 665, 340, 145, 80, "Tile RAM 53×30\n+ tile_renderer\n蛇身 / 食物 / 边框", C.tealSoft, C.teal, 13, { rounded: true, bold: true });
  rect(slide, "digit-renderer", 665, 455, 145, 55, "digit_renderer\n两位十进制计分", C.greenSoft, C.green, 13, { rounded: true, bold: true });
  rect(slide, "square-renderer", 665, 520, 145, 45, "square_renderer · 兼容覆盖", C.graySoft, C.gray, 12, { rounded: true, bold: true, dashed: true });
  rect(slide, "rgb-priority-compositor", 838, 375, 125, 115, "RGB 优先级合成\n数字计分 > 方块覆盖\n> Tile 图层", C.amberSoft, C.amber, 13, { geometry: "hexagon", bold: true, lineWidth: 1.5 });
  rect(slide, "tmds-encoders-x3", 975, 355, 88, 150, "TMDS\n编码 ×3\n\nRGB + DE\nsync仅入蓝通道", C.white, C.blue, 12, { rounded: true, bold: true, lineWidth: 1.5 });
  rect(slide, "tmds-serializers-x4", 1105, 350, 115, 130, "TMDS 串行化 ×4\n数据×3 + 时钟×1\n\npixel_clk / CLKDIV\ntmds_clk / CLK", C.white, C.amber, 12, { rounded: true, bold: true, lineWidth: 1.5 });
  rect(slide, "hdmi-output", 1105, 505, 115, 55, "HDMI 差分输出\nTMDS ×4", C.navy, C.navy, 13, { rounded: true, bold: true, color: C.white, lineWidth: 0 });

  // Labels in dedicated whitespace.
  textbox(slide, "tile-request-label", 435, 245, 180, 22, "Tile req：addr / data / write", 12, { bold: true, color: C.purple, insets: { top: 0, right: 2, bottom: 0, left: 2 } });
  textbox(slide, "status-feedback-label", 435, 384, 160, 20, "busy / ack / status", 12, { bold: true, color: C.purple, insets: { top: 0, right: 2, bottom: 0, left: 2 } });
  textbox(slide, "timing-bus-label", 830, 315, 85, 24, "x/y/active", 12, { bold: true, color: C.teal });
  textbox(slide, "clock-boundary-label", 1068, 310, 158, 24, "25 MHz ↔ 125 MHz", 12, { bold: true, color: C.amber });

  rect(slide, "verification-loop", 52, 606, 1175, 42,
    "验证闭环：按键控制 → CPU执行贪吃蛇程序 → MMIO更新图块与分数 → CDC / 像素渲染 → HDMI实时显示",
    C.navy, C.navy, 16, { rounded: true, bold: true, color: C.white, lineWidth: 0 });
}

async function main() {
  await fs.mkdir(PREVIEW, { recursive: true });
  await fs.mkdir(LAYOUT, { recursive: true });

  const presentation = await PresentationFile.importPptx(await FileBlob.load(STARTER));
  if (presentation.slides.items.length !== 1) throw new Error(`Expected one starter slide, got ${presentation.slides.items.length}`);
  await clearInheritedBody(presentation);
  const slide = presentation.slides.items[0];
  drawDiagram(slide);

  await writeBlob(`${PREVIEW}/slide-01.png`, await presentation.export({ slide, format: "png", scale: 1 }));
  await writeBlob(`${PREVIEW}/slide-01@2x.png`, await presentation.export({ slide, format: "png", scale: 2 }));
  await fs.writeFile(`${LAYOUT}/slide-01.layout.json`, await (await slide.export({ format: "layout" })).text());
  const inspect = await presentation.inspect({ kind: "slide,textbox,shape,image,table,chart", maxChars: 120000 });
  await fs.writeFile(`${TMP}/final-inspect.ndjson`, inspect.ndjson, "utf8");

  const pptx = await PresentationFile.exportPptx(presentation);
  await pptx.save(FINAL);
  console.log(FINAL);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
