import fs from "node:fs/promises";
import { FileBlob, PresentationFile } from "@oai/artifact-tool";

const TMP = "C:/Users/11210/AppData/Local/Temp/codex-presentations/019f6af3-1c20-7040-9a9e-5bbb4fd2301e/fpga-block-diagram/tmp";
const STARTER = `${TMP}/template-starter.pptx`;
const FINAL = "E:/riscv_final/CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx";
const PREVIEW = `${TMP}/preview`;
const LAYOUT = `${TMP}/layout/final`;

const C = {
  navy: "#17324D",
  blue: "#2B5F88",
  blue2: "#41789E",
  cyan: "#2F6F73",
  cyanSoft: "#E7F1F1",
  amber: "#A36B2C",
  amberSoft: "#F5EEE3",
  purple: "#665A7C",
  purpleSoft: "#EEEAF3",
  slate: "#526779",
  muted: "#7E8E9B",
  dark: "#1F2A33",
  line: "#41576A",
  border: "#AAB7C2",
  pale: "#F4F7F9",
  white: "#FFFFFF",
  cpuDomain: "#EEF3F6",
  bridgeDomain: "#F4F1F7",
  videoDomain: "#EDF5F3",
  red: "#95514A",
};

const CONNECTORS = [];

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

function textbox(slide, name, x, y, w, h, text, size = 13, opts = {}) {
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
    line: { style: opts.dashed ? "dashed" : "solid", fill: opts.color || C.line, width: opts.width || 1.5 },
    head: opts.head ? { type: "triangle", width: "sm", length: "sm" } : undefined,
    tail: opts.tail ? { type: "triangle", width: "sm", length: "sm" } : undefined,
  });
}

function connect(slide, from, to, opts = {}) {
  const connector = slide.shapes.connect(from, to, {
    kind: opts.kind || "elbow",
    fromSide: opts.fromSide || "right",
    toSide: opts.toSide || "left",
    line: { style: opts.dashed ? "dashed" : "solid", fill: opts.color || C.line, width: opts.width || 1.5 },
    // artifact-tool renders `tail` at the destination end of a connected route.
    head: opts.tail ? { type: "triangle", width: "sm", length: "sm" } : undefined,
    tail: opts.noHead ? undefined : { type: "triangle", width: "sm", length: "sm" },
  });
  CONNECTORS.push(connector);
  return connector;
}

async function writeBlob(path, blob) {
  await fs.writeFile(path, new Uint8Array(await blob.arrayBuffer()));
}

function isNearly(value, target, tolerance = 1.5) {
  return Math.abs(Number(value) - target) <= tolerance;
}

async function main() {
  await fs.mkdir(PREVIEW, { recursive: true });
  await fs.mkdir(LAYOUT, { recursive: true });

  const presentation = await PresentationFile.importPptx(await FileBlob.load(STARTER));
  if (presentation.slides.items.length !== 32) {
    throw new Error(`Expected 32 starter slides, got ${presentation.slides.items.length}`);
  }
  const slide = presentation.slides.items[24];

  // Keep only inherited background, logo, title and title underline on duplicated slide 9.
  const inventory = await presentation.inspect({ kind: "textbox,shape,image", maxChars: 250000 });
  const records = inventory.ndjson.split(/\r?\n/).filter(Boolean).map((entry) => JSON.parse(entry));
  const slideRecords = records.filter((record) => record.slide === 25 && record.bbox);
  let titleRecord;
  for (const record of slideRecords) {
    const [x, y, w, h] = record.bbox;
    const keepBackground = record.kind === "image" && w > 1200 && h > 700;
    const keepLogo = record.kind === "image" && y <= 1 && w > 180 && w < 240 && h > 110;
    const keepTitle = record.kind === "textbox" && isNearly(x, 359.07) && isNearly(y, 44.1) && w > 500;
    const keepUnderline = record.kind === "shape" && isNearly(y, 106.62) && h < 10 && w < 80;
    if (keepTitle) titleRecord = record;
    if (keepBackground || keepLogo || keepTitle || keepUnderline) continue;
    const target = presentation.resolve(record.id);
    target.delete();
  }
  if (!titleRecord) throw new Error("Could not resolve inherited title on output slide 25");
  const title = presentation.resolve(titleRecord.id);
  title.text = "FPGA软硬件协同验证架构";

  // Domain surfaces.
  // Domain frames use transparent fills so the inherited scientific template remains visible.
  rect(slide, "cpu-clock-domain", 42, 212, 375, 370, undefined, "transparent", C.blue, 12, { rounded: true, lineWidth: 1.5 });
  rect(slide, "clock-domain-bridge", 442, 212, 190, 370, undefined, "transparent", C.purple, 12, { rounded: true, lineWidth: 1.5, dashed: true });
  rect(slide, "video-clock-domain", 657, 212, 581, 370, undefined, "transparent", C.cyan, 12, { rounded: true, lineWidth: 1.5 });

  // Domain headings and clock support band.
  textbox(slide, "cpu-domain-title", 58, 217, 250, 24, "CPU 时钟域 · sys_clk", 16, { bold: true, color: C.navy, alignment: "left" });
  textbox(slide, "bridge-title", 455, 217, 164, 24, "跨时钟域桥", 16, { bold: true, color: C.purple });
  textbox(slide, "video-domain-title", 674, 217, 300, 24, "视频时钟域 · pixel_clk / tmds_clk", 16, { bold: true, color: C.cyan, alignment: "left" });

  const boardClock = rect(slide, "board-clock-reset", 55, 139, 190, 52, "AX7020 板级输入\nsys_clk · key_n · 上电复位", C.white, C.slate, 13, { rounded: true, bold: true });
  const resetSync = rect(slide, "por-key-sync", 285, 139, 190, 52, "POR / Reset 管理\n按键双触发器同步", C.pale, C.blue, 13, { rounded: true, bold: true });
  const clockGen = rect(slide, "video-clock-gen", 815, 139, 210, 52, "video_clock_gen\npixel_clk · tmds_clk · locked", C.cyanSoft, C.cyan, 13, { rounded: true, bold: true });
  const resetRule = rect(slide, "reset-release-rule", 1065, 139, 160, 52, "复位释放条件\nPOR done + PLL locked", C.amberSoft, C.amber, 12, { rounded: true, bold: true });

  // CPU domain nodes.
  const cpuCore = rect(slide, "riscv-fpga-core", 68, 270, 150, 120, "RISC-V CPU\n五级流水线\nRV32I", C.white, C.blue, 18, { rounded: true, bold: true, lineWidth: 1.7 });
  const im = rect(slide, "instruction-memory", 245, 256, 145, 76, "IM / 程序存储\n贪吃蛇软件", C.cyanSoft, C.cyan, 14, { rounded: true, bold: true });
  const dmMmio = rect(slide, "dm-mmio", 245, 350, 145, 174, "DM + MMIO 译码\n\nKEY / LED\nTimer / LFSR\nSquare X/Y/RGB\nTile Addr/Data/Status", C.white, C.blue2, 12, { rounded: true, bold: true });
  const boardIo = rect(slide, "board-io", 68, 424, 150, 100, "板级交互\nKEY 输入\nLED 状态输出", C.amberSoft, C.amber, 14, { rounded: true, bold: true });
  const softwareNote = rect(slide, "software-verification-note", 68, 538, 322, 31, "贪吃蛇逻辑以软件形式运行，验证 CPU 指令执行与外设扩展", C.navy, C.navy, 12, { rounded: true, bold: true, color: C.white });

  // CDC bridge nodes: two deliberately distinct paths.
  const tileCdc = rect(slide, "tile-write-cdc", 463, 286, 148, 91, "tile_write_cdc\n请求/应答 toggle\n2FF 同步", C.white, C.purple, 13, { rounded: true, bold: true, lineWidth: 1.6 });
  const squareSync = rect(slide, "square-frame-sync", 463, 438, 148, 91, "square_frame_sync\n独立两级采样\n帧首锁存", C.white, C.purple, 13, { rounded: true, bold: true, lineWidth: 1.6 });
  textbox(slide, "tile-lane-label", 464, 257, 146, 20, "图块写入握手通路", 12, { bold: true, color: C.purple });
  textbox(slide, "square-lane-label", 464, 409, 146, 20, "方块属性帧同步通路", 12, { bold: true, color: C.purple });

  // Video domain nodes.
  const timing = rect(slide, "video-timing", 680, 255, 150, 75, "640×480 视频时序\nx / y / active\nhsync / vsync", C.white, C.cyan, 13, { rounded: true, bold: true, lineWidth: 1.6 });
  const tileRenderer = rect(slide, "tile-renderer", 680, 356, 150, 83, "Tile Memory\n+ tile_renderer", C.white, C.cyan, 14, { rounded: true, bold: true });
  const squareRenderer = rect(slide, "square-renderer", 680, 474, 150, 72, "square_renderer\n方块覆盖层", C.white, C.cyan, 14, { rounded: true, bold: true });
  const rgbMux = rect(slide, "rgb-compositor", 862, 376, 102, 104, "RGB 合成\n\n方块命中时\n覆盖图块", C.amberSoft, C.amber, 13, { geometry: "hexagon", bold: true, lineWidth: 1.5 });
  const encoder = rect(slide, "tmds-encoders", 993, 350, 112, 142, "TMDS 编码 ×3\n\nRGB + active/de\n\nhsync/vsync\n仅进入蓝通道", C.white, C.blue, 12, { rounded: true, bold: true, lineWidth: 1.6 });
  const serializer = rect(slide, "tmds-serializers", 1132, 350, 82, 142, "串行化\nOSERDES\n\n数据 ×3\n时钟 ×1", C.white, C.blue, 12, { rounded: true, bold: true, lineWidth: 1.6 });
  const hdmi = rect(slide, "hdmi-output", 1160, 515, 58, 42, "HDMI\nTMDS", C.navy, C.navy, 12, { rounded: true, bold: true, color: C.white });

  // Main data-flow connectors. Connector API keeps routes behind nodes.
  connect(slide, boardClock, resetSync, { kind: "straight", color: C.slate });
  connect(slide, boardClock, clockGen, { kind: "elbow", color: C.cyan, width: 1.6 });
  connect(slide, clockGen, resetRule, { kind: "straight", color: C.amber });
  connect(slide, resetSync, cpuCore, { fromSide: "bottom", toSide: "top", color: C.blue, dashed: true });
  connect(slide, clockGen, timing, { fromSide: "bottom", toSide: "top", color: C.cyan, dashed: true });
  connect(slide, resetRule, serializer, { fromSide: "bottom", toSide: "top", color: C.amber, dashed: true });

  connect(slide, im, cpuCore, { fromSide: "left", toSide: "right", color: C.cyan, tail: true });
  connect(slide, cpuCore, dmMmio, { color: C.blue, tail: true });
  connect(slide, boardIo, dmMmio, { color: C.amber, tail: true });

  connect(slide, dmMmio, tileCdc, { fromSide: "right", toSide: "left", color: C.purple, width: 1.8 });
  connect(slide, tileCdc, dmMmio, { fromSide: "left", toSide: "right", color: C.muted, dashed: true, width: 1.2 });
  connect(slide, dmMmio, squareSync, { fromSide: "right", toSide: "left", color: C.purple, width: 1.8 });
  connect(slide, tileCdc, tileRenderer, { color: C.purple, width: 1.8 });
  connect(slide, squareSync, squareRenderer, { color: C.purple, width: 1.8 });

  connect(slide, timing, tileRenderer, { fromSide: "bottom", toSide: "top", color: C.cyan, dashed: true });
  connect(slide, timing, squareRenderer, { fromSide: "bottom", toSide: "top", color: C.cyan, dashed: true });
  connect(slide, timing, squareSync, { fromSide: "left", toSide: "right", color: C.amber, dashed: true, width: 1.2 });
  connect(slide, tileRenderer, rgbMux, { color: C.cyan });
  connect(slide, squareRenderer, rgbMux, { color: C.cyan });
  connect(slide, rgbMux, encoder, { color: C.blue, width: 1.8 });
  connect(slide, timing, encoder, { fromSide: "right", toSide: "top", color: C.muted, dashed: true, width: 1.2 });
  connect(slide, encoder, serializer, { color: C.blue, width: 1.8 });
  connect(slide, serializer, hdmi, { fromSide: "bottom", toSide: "top", color: C.navy, width: 1.8 });

  // Explicit TMDS clock lane follows the top and right margins, avoiding the RGB datapath.
  line(slide, "tmds-clock-down-from-generator", 920, 191, 920, 202, { color: C.cyan, dashed: true, width: 1.2 });
  line(slide, "tmds-clock-top-lane", 920, 202, 1225, 202, { color: C.cyan, dashed: true, width: 1.2 });
  line(slide, "tmds-clock-right-lane", 1225, 202, 1225, 421, { color: C.cyan, dashed: true, width: 1.2 });
  line(slide, "tmds-clock-serializer-tap", 1214, 421, 1225, 421, { color: C.cyan, dashed: true, width: 1.2 });

  // Domain fills stay at the bottom; wires sit above them; entity nodes remain above wires.
  CONNECTORS.forEach((connector) => connector.bringToFront());
  [
    boardClock, resetSync, clockGen, resetRule,
    cpuCore, im, dmMmio, boardIo, softwareNote,
    tileCdc, squareSync,
    timing, tileRenderer, squareRenderer, rgbMux, encoder, serializer, hdmi,
  ].forEach((node) => node.bringToFront());

  // Dedicated labels sit in whitespace and never cover wires.
  textbox(slide, "tile-forward-label", 393, 304, 70, 34, "we / addr\n/ value", 10, { bold: true, color: C.purple });
  textbox(slide, "tile-feedback-label", 395, 347, 68, 26, "busy / status", 10, { color: C.muted });
  textbox(slide, "square-property-label", 392, 458, 72, 32, "x / y / rgb", 10, { bold: true, color: C.purple });
  textbox(slide, "frame-start-label", 612, 452, 78, 24, "frame_start", 9, { bold: true, color: C.amber });
  textbox(slide, "timing-render-label", 719, 329, 75, 20, "x/y/active", 10, { bold: true, color: C.cyan });
  textbox(slide, "sync-encoder-label", 872, 321, 116, 28, "active/de + sync(蓝)", 10, { color: C.muted });
  textbox(slide, "tmds-clock-label", 1040, 186, 100, 20, "tmds_clk", 10, { bold: true, color: C.cyan });

  // End-to-end verification message.
  rect(slide, "verification-loop", 52, 600, 1175, 43,
    "验证闭环：按键输入 → CPU 执行贪吃蛇 → MMIO 更新显示状态 → CDC / 帧同步 → HDMI 实时输出",
    C.navy, C.navy, 16, { rounded: true, bold: true, color: C.white, lineWidth: 0 });

  // Export evidence for all slides and the editable PPTX.
  for (const [index, currentSlide] of presentation.slides.items.entries()) {
    const stem = `slide-${String(index + 1).padStart(2, "0")}`;
    await writeBlob(`${PREVIEW}/${stem}.png`, await presentation.export({ slide: currentSlide, format: "png", scale: index === 24 ? 2 : 1 }));
    await fs.writeFile(`${LAYOUT}/${stem}.layout.json`, await (await currentSlide.export({ format: "layout" })).text());
  }
  await writeBlob(`${PREVIEW}/montage.webp`, await presentation.export({ format: "webp", montage: true, scale: 1 }));
  const finalInspect = await presentation.inspect({ target: { id: slide.id }, kind: "slide,textbox,shape,image", maxChars: 30000 });
  await fs.writeFile(`${TMP}/final-slide-25-inspect.ndjson`, finalInspect.ndjson, "utf8");
  const pptx = await PresentationFile.exportPptx(presentation);
  await pptx.save(FINAL);
  console.log(FINAL);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
