import fs from "node:fs/promises";
import { FileBlob, PresentationFile } from "@oai/artifact-tool";

const TMP = "C:/Users/11210/AppData/Local/Temp/codex-presentations/019f6af3-1c20-7040-9a9e-5bbb4fd2301e/sram-adaptation-power/tmp";
const STARTER = `${TMP}/template-starter.pptx`;
const FINAL = "E:/riscv_final/CICC1002874+叩持+SRAM适配与低功耗_两页可编辑版.pptx";
const PREVIEW = `${TMP}/preview`;
const LAYOUT = `${TMP}/layout/final`;

const C = {
  navy: "#17324D",
  blue: "#2B5F88",
  blueSoft: "#EAF1F6",
  teal: "#2F6F73",
  tealSoft: "#E7F1F1",
  amber: "#A36B2C",
  amberSoft: "#F5EEE3",
  red: "#95514A",
  redSoft: "#F5E9E7",
  purple: "#665A7C",
  purpleSoft: "#EEEAF3",
  green: "#557A60",
  greenSoft: "#EAF2EC",
  slate: "#526779",
  muted: "#7E8E9B",
  border: "#AAB7C2",
  dark: "#1F2A33",
  white: "#FFFFFF",
  pale: "#F4F7F9",
};

function styleText(shape, size = 16, opts = {}) {
  shape.text.style = {
    fontSize: size,
    typeface: opts.typeface || "Microsoft YaHei",
    color: opts.color || C.dark,
    bold: opts.bold ?? false,
    alignment: opts.alignment || "center",
    verticalAlignment: opts.verticalAlignment || "middle",
    autoFit: "shrinkText",
    insets: opts.insets || { top: 3, right: 5, bottom: 3, left: 5 },
  };
  return shape;
}

function rect(slide, name, x, y, w, h, text, fill = C.white, stroke = C.border, size = 16, opts = {}) {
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

function textbox(slide, name, x, y, w, h, text, size = 16, opts = {}) {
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

function arrow(slide, name, x1, y1, x2, y2, opts = {}) {
  return line(slide, name, x1, y1, x2, y2, { ...opts, arrow: true });
}

function isNearly(value, target, tolerance = 1.5) {
  return Math.abs(Number(value) - target) <= tolerance;
}

async function writeBlob(path, blob) {
  await fs.writeFile(path, new Uint8Array(await blob.arrayBuffer()));
}

async function clearInheritedBodies(presentation, titles) {
  const inventory = await presentation.inspect({ kind: "textbox,shape,image", maxChars: 250000 });
  const records = inventory.ndjson.split(/\r?\n/).filter(Boolean).map((entry) => JSON.parse(entry));
  for (let slideNumber = 1; slideNumber <= 2; slideNumber += 1) {
    const recordsForSlide = records.filter((record) => record.slide === slideNumber && record.bbox);
    let titleRecord;
    for (const record of recordsForSlide) {
      const [x, y, w, h] = record.bbox;
      const keepImage = record.kind === "image";
      const keepTitle = record.kind === "textbox" && isNearly(x, 359.07) && isNearly(y, 44.1) && w > 500;
      const keepUnderline = record.kind === "shape" && isNearly(y, 106.62) && h < 10 && w < 80;
      if (keepTitle) titleRecord = record;
      if (keepImage || keepTitle || keepUnderline) continue;
      presentation.resolve(record.id).delete();
    }
    if (!titleRecord) throw new Error(`Missing inherited title on slide ${slideNumber}`);
    presentation.resolve(titleRecord.id).text = titles[slideNumber - 1];
  }
}

function drawThesis(slide, name, text) {
  line(slide, `${name}-accent`, 55, 142, 55, 170, { color: C.blue, width: 4 });
  textbox(slide, name, 68, 134, 1150, 42, text, 18, { bold: true, color: C.navy, alignment: "left" });
}

function drawSlide1(slide) {
  drawThesis(slide, "slide1-thesis", "NPC在当前周期提前形成下一取指地址；同步返回数据由IR/hold接收，并以寄存器隔离SRAM-Q长路径。");

  // Connectors and timing axes first.
  line(slide, "normal-axis", 75, 310, 850, 310, { color: C.blue, width: 1.8 });
  [265, 470, 675].forEach((x, i) => line(slide, `clock-edge-${i}`, x, 205, x, 470, { color: C.muted, width: 1.1, dashed: true }));
  arrow(slide, "normal-flow-1", 240, 255, 300, 255, { color: C.blue, width: 1.8 });
  arrow(slide, "normal-flow-2", 440, 255, 500, 255, { color: C.blue, width: 1.8 });
  arrow(slide, "normal-flow-3", 640, 255, 700, 255, { color: C.blue, width: 1.8 });
  arrow(slide, "stall-flow-1", 235, 405, 292, 405, { color: C.amber, width: 1.8 });
  arrow(slide, "stall-flow-2", 452, 405, 505, 405, { color: C.amber, width: 1.8 });
  arrow(slide, "stall-flow-3", 665, 405, 710, 405, { color: C.amber, width: 1.8 });

  // DM registered return path and deliberately rejected shortcut.
  arrow(slide, "dm-return-1", 1008, 278, 1008, 322, { color: C.teal, width: 1.8 });
  arrow(slide, "dm-return-2", 1008, 374, 1008, 417, { color: C.teal, width: 1.8 });
  line(slide, "direct-path-rejected-a", 1080, 260, 1152, 260, { color: C.red, width: 1.2, dashed: true });
  line(slide, "direct-path-rejected-b", 1152, 260, 1152, 346, { color: C.red, width: 1.2, dashed: true });
  line(slide, "reject-x-a", 1139, 328, 1165, 354, { color: C.red, width: 2.2 });
  line(slide, "reject-x-b", 1165, 328, 1139, 354, { color: C.red, width: 2.2 });

  // Main visual labels and nodes.
  rect(slide, "ordinary-note", 62, 181, 790, 34,
    "普通同步读：PC更新后才发起请求，需要额外等待或显式取指缓冲；本设计提前使用 NPC[11:2]。",
    C.amberSoft, C.amber, 15, { rounded: true, bold: true, alignment: "left" });

  textbox(slide, "normal-lane-title", 72, 225, 90, 28, "正常推进", 17, { bold: true, color: C.blue, alignment: "left" });
  rect(slide, "npc-form", 82, 255, 158, 70, "周期内形成\nNPC(n+1)", C.blueSoft, C.blue, 17, { rounded: true, bold: true });
  rect(slide, "sram-sample", 300, 255, 140, 70, "时钟沿采样\nIM.A / CEB", C.white, C.blue, 16, { rounded: true, bold: true });
  rect(slide, "sram-return", 500, 255, 140, 70, "沿后返回\nSRAM Q=Inst(n+1)", C.tealSoft, C.teal, 16, { rounded: true, bold: true });
  rect(slide, "ir-consume", 700, 255, 140, 70, "下一时钟沿\nIR接收并进入ID", C.white, C.blue, 16, { rounded: true, bold: true });
  textbox(slide, "edge-label-0", 225, 216, 80, 22, "采样边沿", 14, { color: C.muted });
  textbox(slide, "edge-label-1", 430, 216, 80, 22, "Q已稳定", 14, { color: C.muted });
  textbox(slide, "edge-label-2", 635, 216, 80, 22, "消费边沿", 14, { color: C.muted });
  textbox(slide, "alignment-label", 275, 322, 380, 25, "请求地址索引与 IF/ID.PC 元数据保持同一指令编号", 14, { bold: true, color: C.blue });

  textbox(slide, "stall-lane-title", 72, 354, 135, 28, "停顿与恢复", 17, { bold: true, color: C.amber, alignment: "left" });
  rect(slide, "stall-start", 82, 390, 153, 66, "相关冒险\nstall=1", C.amberSoft, C.amber, 16, { rounded: true, bold: true });
  rect(slide, "stall-controls", 292, 390, 160, 66, "PCWrite=0\nIRWrite=0 · CEB=1", C.white, C.amber, 15, { rounded: true, bold: true });
  rect(slide, "hold-capture", 505, 382, 160, 82, "read_valid=1\nhold_valid: 0→1\nhold_ins ← 前次Q", C.purpleSoft, C.purple, 15, { rounded: true, bold: true });
  rect(slide, "stall-resume", 710, 382, 140, 82, "恢复推进\nIR ← hold_ins\n同时发后续请求", C.greenSoft, C.green, 15, { rounded: true, bold: true });

  rect(slide, "path-frame", 882, 181, 336, 292, undefined, "transparent", C.teal, 16, { rounded: true, lineWidth: 1.4 });
  textbox(slide, "path-title", 900, 190, 300, 30, "结构性隔离 SRAM-Q 返回路径", 18, { bold: true, color: C.teal });
  rect(slide, "dm-sram-q", 936, 234, 144, 52, "DM SRAM Q", C.tealSoft, C.teal, 17, { rounded: true, bold: true });
  rect(slide, "memwb-reg", 924, 322, 168, 52, "MEM/WB寄存器\nmemwb_mem_data", C.white, C.teal, 15, { rounded: true, bold: true });
  rect(slide, "wb-forward", 936, 417, 144, 44, "WB / 前递", C.blueSoft, C.blue, 16, { rounded: true, bold: true });
  textbox(slide, "rejected-label", 1090, 365, 112, 70, "避免Q直接进入\n前递→ALU/ID分支", 14, { bold: true, color: C.red, alignment: "left" });

  rect(slide, "benefit-band", 62, 500, 735, 112, undefined, "transparent", C.blue, 16, { rounded: true, lineWidth: 1.4 });
  textbox(slide, "benefit-title", 82, 507, 90, 28, "结构收益", 18, { bold: true, color: C.blue, alignment: "left" });
  textbox(slide, "benefit-copy", 82, 537, 690, 62,
    "① 隐藏同步读的一周期返回延迟    ② 停顿期间保持指令稳定\n③ SRAM-Q先经寄存器进入后级，避免拉长控制与执行组合路径",
    16, { color: C.dark, alignment: "left" });

  rect(slide, "cost-band", 824, 500, 394, 112, undefined, "transparent", C.amber, 16, { rounded: true, lineWidth: 1.4 });
  textbox(slide, "cost-title", 844, 507, 110, 28, "代价与约束", 18, { bold: true, color: C.amber, alignment: "left" });
  textbox(slide, "cost-copy", 844, 537, 350, 62,
    "增加 read_valid / hold_valid / hold_ins；\n请求地址必须与流水PC元数据严格对齐。",
    16, { color: C.dark, alignment: "left" });
}

function cell(slide, name, x, y, w, h, text, fill, stroke, size = 15, opts = {}) {
  return rect(slide, name, x, y, w, h, text, fill, stroke, size, { ...opts, lineWidth: 1 });
}

function drawSlide2(slide) {
  drawThesis(slide, "slide2-thesis", "流水有效位、推进使能和访存类型共同生成请求，使SRAM仅在真实取指或有效load/store时激活。");

  // Request chains first.
  arrow(slide, "im-chain-a", 185, 286, 245, 286, { color: C.blue, width: 1.8 });
  arrow(slide, "im-chain-b", 395, 286, 455, 286, { color: C.blue, width: 1.8 });
  arrow(slide, "dm-chain-a", 790, 286, 850, 286, { color: C.teal, width: 1.8 });
  arrow(slide, "dm-chain-b", 1005, 286, 1065, 286, { color: C.teal, width: 1.8 });

  // Header principle and ordinary-design comparison.
  rect(slide, "power-equation", 62, 184, 220, 46, "Pdyn ∝ α · C · V² · f", C.blueSoft, C.blue, 22, { rounded: true, bold: true });
  textbox(slide, "alpha-note", 296, 181, 340, 52, "本设计不改变V与f，重点降低无效访问的活动因子 α", 15, { bold: true, color: C.blue, alignment: "left" });
  rect(slide, "always-on-note", 662, 184, 556, 46, "持续使能：无真实请求仍访问   →   按需使能：仅有效事件激活", C.amberSoft, C.amber, 15, { rounded: true, bold: true });

  // IM and DM request-chain nodes.
  textbox(slide, "im-chain-title", 62, 238, 110, 24, "IM使能链", 17, { bold: true, color: C.blue, alignment: "left" });
  rect(slide, "im-inputs", 62, 264, 123, 44, "InsMemRW\n&& PCWrite", C.white, C.blue, 14, { rounded: true, bold: true });
  rect(slide, "im-request", 245, 264, 150, 44, "sram_req", C.blueSoft, C.blue, 16, { rounded: true, bold: true });
  rect(slide, "im-ceb", 455, 264, 120, 44, "CEB=~req", C.white, C.blue, 15, { rounded: true, bold: true });

  textbox(slide, "dm-chain-title", 650, 238, 110, 24, "DM使能链", 17, { bold: true, color: C.teal, alignment: "left" });
  rect(slide, "dm-inputs", 650, 262, 140, 48, "valid && pipe_en\n&& load/store", C.white, C.teal, 14, { rounded: true, bold: true });
  rect(slide, "dm-requests", 850, 262, 155, 48, "ex_mem_req\n/ write_en", C.tealSoft, C.teal, 15, { rounded: true, bold: true });
  rect(slide, "dm-controls", 1065, 262, 153, 48, "CEB / WEB / BWEB\n0 = active", C.white, C.teal, 14, { rounded: true, bold: true });

  // Equation strip.
  rect(slide, "equation-strip", 62, 322, 1156, 52, undefined, "transparent", C.slate, 16, { rounded: true, lineWidth: 1.1 });
  textbox(slide, "equations", 75, 325, 1130, 45,
    "IM  sram_req = InsMemRW && PCWrite        │        DM  ex_mem_req = ExPipeValid && ExPipeEn && (ExDMCtrl || ExWDSel==WDSel_FromMEM)        │        write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl",
    14, { typeface: "Consolas", color: C.dark, alignment: "center" });

  // IM activity matrix.
  textbox(slide, "im-matrix-title", 62, 386, 400, 26, "指令SRAM：前端停顿时关闭请求并保持返回值", 17, { bold: true, color: C.blue, alignment: "left" });
  const imX = [62, 190, 324];
  const imW = [128, 134, 138];
  const imRows = [416, 448, 480, 512];
  ["状态", "正常推进", "前端停顿"].forEach((t, i) => cell(slide, `im-head-${i}`, imX[i], imRows[0], imW[i], 32, t, C.navy, C.navy, 15, { bold: true, color: C.white }));
  const imData = [
    ["sram_req", "1 · 请求", "0 · 关闭"],
    ["CEB", "0 · active", "1 · idle"],
    ["指令输出", "SRAM Q", "hold_ins保持"],
  ];
  imData.forEach((row, r) => row.forEach((t, i) => cell(slide, `im-cell-${r}-${i}`, imX[i], imRows[r + 1], imW[i], 32, t,
    i === 0 ? C.pale : (i === 1 ? C.greenSoft : C.amberSoft), i === 0 ? C.border : (i === 1 ? C.green : C.amber), 14, { bold: i === 0 })));

  // DM activity matrix.
  textbox(slide, "dm-matrix-title", 492, 386, 726, 26, "数据SRAM：非访存指令与气泡不激活宏单元", 17, { bold: true, color: C.teal, alignment: "left" });
  const dmX = [492, 622, 772, 912, 1062];
  const dmW = [130, 150, 140, 150, 156];
  ["EX阶段状态", "ALU/分支/跳转", "bubble/无效", "load", "store"].forEach((t, i) => cell(slide, `dm-head-${i}`, dmX[i], imRows[0], dmW[i], 32, t, C.navy, C.navy, 14, { bold: true, color: C.white }));
  const dmData = [
    ["ex_mem_req", "0", "0", "1 · 读", "1 · 写"],
    ["CEB / WEB", "1 / 1", "1 / 1", "0 / 1", "0 / 0"],
    ["BWEB", "全1禁写", "全1禁写", "全1禁写", "ffff_ffff_0000_0000"],
  ];
  dmData.forEach((row, r) => row.forEach((t, i) => {
    const fill = i === 0 ? C.pale : (i < 3 ? C.pale : (i === 3 ? C.tealSoft : C.amberSoft));
    const stroke = i === 0 ? C.border : (i < 3 ? C.muted : (i === 3 ? C.teal : C.amber));
    cell(slide, `dm-cell-${r}-${i}`, dmX[i], imRows[r + 1], dmW[i], 32, t, fill, stroke, i === 4 && r === 2 ? 12 : 14, { bold: i === 0 });
  }));

  rect(slide, "readonly-note", 62, 558, 495, 43,
    "IM始终只读：WEB=1，BWEB=64'hffff_ffff_ffff_ffff",
    C.blueSoft, C.blue, 15, { rounded: true, bold: true });
  rect(slide, "write-mask-note", 580, 558, 638, 43,
    "有效store：WEB=0；BWEB低32位为0，写入sram_d[31:0]",
    C.tealSoft, C.teal, 15, { rounded: true, bold: true });

  rect(slide, "evidence-footer", 62, 615, 1156, 39,
    "结论：减少无效SRAM访问及相关开关活动；实际节省比例以门级活动文件与功耗分析结果为准。",
    C.navy, C.navy, 16, { rounded: true, bold: true, color: C.white, lineWidth: 0 });
}

async function main() {
  await fs.mkdir(PREVIEW, { recursive: true });
  await fs.mkdir(LAYOUT, { recursive: true });

  const presentation = await PresentationFile.importPptx(await FileBlob.load(STARTER));
  if (presentation.slides.items.length !== 2) throw new Error(`Expected 2 starter slides, got ${presentation.slides.items.length}`);
  await clearInheritedBodies(presentation, [
    "同步SRAM预读取与路径隔离",
    "SRAM按需使能与低功耗访问",
  ]);

  drawSlide1(presentation.slides.items[0]);
  drawSlide2(presentation.slides.items[1]);

  for (const [index, slide] of presentation.slides.items.entries()) {
    const stem = `slide-${String(index + 1).padStart(2, "0")}`;
    await writeBlob(`${PREVIEW}/${stem}.png`, await presentation.export({ slide, format: "png", scale: 2 }));
    await fs.writeFile(`${LAYOUT}/${stem}.layout.json`, await (await slide.export({ format: "layout" })).text());
  }
  const inspect = await presentation.inspect({ kind: "slide,textbox,shape,image,table,chart", maxChars: 100000 });
  await fs.writeFile(`${TMP}/final-inspect.ndjson`, inspect.ndjson, "utf8");
  const pptx = await PresentationFile.exportPptx(presentation);
  await pptx.save(FINAL);
  console.log(FINAL);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
