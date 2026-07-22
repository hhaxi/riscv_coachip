import fs from "node:fs/promises";

const [starterInspectPath, finalInspectPath, ...layoutPaths] = process.argv.slice(2);
if (!starterInspectPath || !finalInspectPath || layoutPaths.length !== 2) {
  throw new Error("Usage: node qa_sram_slides.mjs <starter.inspect.ndjson> <final.inspect.ndjson> <slide1.layout.json> <slide2.layout.json>");
}

const EXPECTED_TITLES = [
  "同步SRAM预读取与路径隔离",
  "SRAM按需使能与低功耗访问",
];

const CONTAINER_NAMES = new Set([
  "path-frame",
  "benefit-band",
  "cost-band",
  "equation-strip",
]);

function parseNdjson(text) {
  return text.split(/\r?\n/).filter(Boolean).map((line) => JSON.parse(line));
}

function intersectionRatio(a, b) {
  const [ax, ay, aw, ah] = a;
  const [bx, by, bw, bh] = b;
  const iw = Math.max(0, Math.min(ax + aw, bx + bw) - Math.max(ax, bx));
  const ih = Math.max(0, Math.min(ay + ah, by + bh) - Math.max(ay, by));
  const area = iw * ih;
  if (!area) return 0;
  return area / Math.min(Math.max(aw * ah, 0.01), Math.max(bw * bh, 0.01));
}

const starterInspect = parseNdjson(await fs.readFile(starterInspectPath, "utf8"));
const finalInspect = parseNdjson(await fs.readFile(finalInspectPath, "utf8"));
const layouts = await Promise.all(layoutPaths.map(async (path) => JSON.parse(await fs.readFile(path, "utf8"))));
const issues = [];

const finalSlides = finalInspect.filter((record) => record.kind === "slide");
const starterImages = starterInspect.filter((record) => record.kind === "image");
const finalImages = finalInspect.filter((record) => record.kind === "image");

if (finalSlides.length !== 2) issues.push(`Expected 2 slides; got ${finalSlides.length}`);
if (starterImages.length !== finalImages.length) {
  issues.push(`Inherited image count changed: starter=${starterImages.length}, final=${finalImages.length}`);
}
if (finalImages.length !== 4) issues.push(`Expected only 4 inherited images; got ${finalImages.length}`);

finalSlides.forEach((slide, index) => {
  if (slide.title !== EXPECTED_TITLES[index]) {
    issues.push(`Slide ${index + 1} title mismatch: ${slide.title}`);
  }
});

for (const [index, layout] of layouts.entries()) {
  const { width, height } = layout.slide.frame;
  if (width !== 1280 || height !== 720) issues.push(`Slide ${index + 1} is not 1280x720`);

  for (const element of layout.elements) {
    if (!element.bbox || element.kind === "image") continue;
    const [x, y, w, h] = element.bbox;
    if (x < -0.5 || y < -0.5 || x + w > width + 0.5 || y + h > height + 0.5) {
      issues.push(`Slide ${index + 1} overflow: ${element.name}`);
    }
    const scale = element.resolvedTextStyle?.autoFitScale;
    if (scale !== undefined && scale < 0.85) {
      issues.push(`Slide ${index + 1} excessive text shrink (${scale}): ${element.name}`);
    }
  }

  const textElements = layout.elements.filter((element) =>
    element.bbox &&
    element.text &&
    element.kind !== "image" &&
    element.geometry !== "line" &&
    !CONTAINER_NAMES.has(element.name)
  );
  for (let a = 0; a < textElements.length; a += 1) {
    for (let b = a + 1; b < textElements.length; b += 1) {
      const ratio = intersectionRatio(textElements[a].bbox, textElements[b].bbox);
      if (ratio > 0.08) {
        issues.push(`Slide ${index + 1} text-object overlap ${ratio.toFixed(2)}: ${textElements[a].name} <> ${textElements[b].name}`);
      }
    }
  }
}

const report = {
  status: issues.length ? "fail" : "pass",
  slides: finalSlides.length,
  inheritedImages: finalImages.length,
  canvas: layouts.map((layout) => `${layout.slide.frame.width}x${layout.slide.frame.height}`),
  issueCount: issues.length,
  issues,
};

console.log(JSON.stringify(report, null, 2));
if (issues.length) process.exitCode = 1;
