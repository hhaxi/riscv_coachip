# SRAM Adaptation and Power Slides Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Generate a standalone, two-slide, fully editable PowerPoint that explains synchronous SRAM prefetch/timing isolation and request-gated SRAM power reduction from the current RTL.

**Architecture:** Follow the existing competition deck as the only visual template, retain its background/logo/title treatment, and replace slide-body content with native PowerPoint shapes and connectors. Use `E:\riscv_final\riscv.v` as the only technical source of truth and use Artifact Tool for import, editing, rendering, inspection, and PPTX export.

**Tech Stack:** JavaScript ES modules, `@oai/artifact-tool`, presentation template-following utilities, bundled slide rendering/QA tools, PowerShell for orchestration.

---

## File Structure

- Create `E:\riscv_final\.worktrees\fpga-block-diagram\tools\build_sram_adaptation_power_slides.mjs`: imports the two-slide starter, deletes inherited body objects, draws both editable diagrams, exports previews/layout evidence and final PPTX.
- Create external scratch workspace under the host temporary directory: template audit, frame map, starter deck, previews, layouts, inspection evidence, and QA reports.
- Create final deliverable `E:\riscv_final\CICC1002874+叩持+SRAM适配与低功耗_两页可编辑版.pptx`.
- Do not modify `E:\riscv_final\riscv.v` or any existing PPTX.

### Task 1: Audit the template and prepare a two-slide starter

**Files:**
- Read: `E:\riscv_final\CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx`
- Create: `<scratch>\tmp\template-audit.txt`
- Create: `<scratch>\tmp\template-frame-map.json`
- Create: `<scratch>\tmp\deviation-log.txt`
- Create: `<scratch>\tmp\source-notes.txt`
- Create: `<scratch>\tmp\template-starter.pptx`

- [ ] **Step 1: Read required presentation references**

Read `references/content-rules.md`, `references/template-following.md`, `artifact_tool/API_QUICK_START.md`, and `artifact_tool/api/API_DOCS.md` completely.

- [ ] **Step 2: Initialize the Artifact Tool scratch workspace**

Run the bundled `setup_artifact_tool_workspace.mjs --workspace <scratch>\tmp`.

Expected: the scratch directory contains a resolvable `@oai/artifact-tool` package.

- [ ] **Step 3: Inspect the complete source deck**

Run `inspect_template_deck.mjs` against the source PPTX.

Expected: full-deck preview, per-slide layouts, template audit, and inspect output are generated.

- [ ] **Step 4: Write and validate the two-slide frame map**

Map both output slides to inherited technical-content frames that preserve the competition background, logo, title, and underline. Record body objects as edit targets and record that the output intentionally contains only two selected template frames.

Expected: `validate_template_plan.mjs` reports PASS.

- [ ] **Step 5: Prepare the two-slide starter deck**

Run `prepare_template_starter_deck.mjs` with the validated map.

Expected: `template-starter.pptx` contains exactly two slides, in 16:9 format, with inherited brand chrome intact.

- [ ] **Step 6: Commit the template plan metadata policy**

Do not commit scratch files. Confirm only the implementation script and documentation will be committed.

### Task 2: Build slide 1—synchronous SRAM prefetch and path isolation

**Files:**
- Create: `E:\riscv_final\.worktrees\fpga-block-diagram\tools\build_sram_adaptation_power_slides.mjs`
- Read: `E:\riscv_final\riscv.v:224-288`
- Read: `E:\riscv_final\riscv.v:859-960`
- Read: `E:\riscv_final\riscv.v:1075-1159`

- [ ] **Step 1: Import the starter and remove only inherited body objects**

Use Artifact Tool shape deletion APIs. Preserve the full-slide template background, top-left logo, inherited title object, and blue underline.

- [ ] **Step 2: Add the slide title and one-sentence conclusion**

Title: `同步SRAM时序适配：预读取与关键路径隔离`.

Conclusion: `NPC提前形成下一取指地址，hold机制覆盖停顿，返回数据经寄存后进入后级。`

- [ ] **Step 3: Draw connectors first for the main timing visual**

Create orthogonal arrows for `NPC[11:2] -> IM.A/CEB -> SRAM Q -> IR/hold -> ID` and the stall/resume control path. Keep control lines dashed and label `CEB: 0=active`.

- [ ] **Step 4: Draw the cycle-aligned nodes and timing band**

Show three aligned phases with explicit clock edges: address forms during the cycle, SRAM samples `NPC[11:2]` at the first edge, Q returns after that edge, and IR/hold consumes the returned value at the next edge. Include a normal-flow lane and a stall/resume lane. The stall lane must show `PCWrite=0`, `IRWrite=0`, `CEB=1`, `read_valid=1`, transition to `hold_valid=1`, and `hold_ins` capturing the return from the preceding valid request; on resume, IR consumes `hold_ins` while the next SRAM request is launched.

- [ ] **Step 5: Add the compact ordinary-design comparison**

Use a small corner note: PC-first synchronous access needs an extra wait/buffer; this design issues `NPC` before the PC update edge. Do not describe version history.

- [ ] **Step 6: Add the DM path-isolation inset**

Draw `DM SRAM Q -> memwb_mem_data -> WB/forwarding` with a register barrier. Add a crossed-out faint direct path `SRAM Q -> forwarding -> ALU/ID branch` and label it as intentionally avoided, without numerical timing claims.

- [ ] **Step 7: Add the compact benefits-and-cost boundary**

Benefits: hides synchronous read latency, keeps the instruction stable during a stall, and structurally isolates the SRAM-Q return path. Cost: adds `read_valid/hold_valid/hold_ins` state and requires strict alignment between the issued address and pipeline PC metadata.

- [ ] **Step 8: Export and inspect slide 1 at full size**

Expected: no connector crosses a node label; cycle labels, low-active polarity, and hold/resume sequence are readable at 100% zoom.

### Task 3: Build slide 2—request-gated SRAM activity reduction

**Files:**
- Modify: `E:\riscv_final\.worktrees\fpga-block-diagram\tools\build_sram_adaptation_power_slides.mjs`
- Read: `E:\riscv_final\riscv.v:914-959`
- Read: `E:\riscv_final\riscv.v:1083-1132`

- [ ] **Step 1: Add the slide title and activity-factor principle**

Title: `SRAM按需使能：抑制无效访问开关活动`.

Show `P_dyn ∝ αCV²f` and highlight only `α`; state that request gating reduces invalid accesses, not a measured percentage.

- [ ] **Step 2: Draw connectors first for the IM and DM request chains**

IM chain: `InsMemRW && PCWrite -> sram_req -> CEB=~sram_req`.

DM chain: `ExPipeValid && ExPipeEn && load/store type -> ex_mem_req/write_en -> CEB=~ex_mem_req`, `WEB=~write_en`, and low-active `BWEB`.

- [ ] **Step 3: Draw request equations beside their corresponding chains**

Use exact RTL names:

```text
sram_req = InsMemRW && PCWrite
ex_mem_req = ExPipeValid && ExPipeEn && (ExDMCtrl || ExWDSel==WDSel_FromMEM)
write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl
```

Explicitly label `CEB/WEB/BWEB: 0=active` and `BWEB=64'hffff_ffff_0000_0000` for a valid low-32-bit store. State that non-valid writes use all-one `BWEB`; IM uses `WEB=1` and all-one `BWEB`, so it remains read-only.

- [ ] **Step 4: Build the single dominant activity matrix**

Columns: normal fetch, front-end stall, ALU/branch/jump, bubble, load, store.

Rows: IM request, DM request, write enable, retained output. Use text symbols and stable color mapping so meaning does not depend on color alone.

- [ ] **Step 5: Add the ordinary-design corner comparison and evidence boundary**

State that always-enabled SRAM produces accesses without a real request, whereas the current design is driven by valid pipeline events. Footer: `实际节省比例以门级活动文件与功耗分析结果为准`.

- [ ] **Step 6: Export and inspect slide 2 at full size**

Expected: all six matrix columns remain readable, formulas do not wrap incorrectly, and active-low meanings are unambiguous.

### Task 4: Export, validate, and deliver the two-slide deck

**Files:**
- Create: `E:\riscv_final\CICC1002874+叩持+SRAM适配与低功耗_两页可编辑版.pptx`
- Create: `<scratch>\tmp\preview\slide-01.png`
- Create: `<scratch>\tmp\preview\slide-02.png`
- Create: `<scratch>\tmp\qa\contact-sheet.png`
- Create: `<scratch>\tmp\layout\final\slide-01.layout.json`
- Create: `<scratch>\tmp\layout\final\slide-02.layout.json`

- [ ] **Step 1: Export both slides and the final PPTX**

Expected: the final deck contains exactly two slides and opens through Artifact Tool import.

- [ ] **Step 2: Run structural inspection**

Verify slide count is 2, titles are exact, and the PowerPoint page aspect ratio is 16:9 independently of render resolution. Verify the rendered evidence is 1280x720. Re-import the final PPTX with Artifact Tool, compare starter/final image and image-fill inventories, reject every newly introduced image/image fill, and assert that all new body content consists of native text, shape, table, or connector objects; only inherited template background/logo images may remain.

- [ ] **Step 3: Run template fidelity validation**

Run `check_template_fidelity.mjs` with starter/final layout directories and edit-script directory.

Expected: PASS with zero new template-fidelity issues.

- [ ] **Step 4: Run canvas-overflow validation**

Run `slides_test.py` with the bundled Python runtime.

Expected: no overflow on either slide.

- [ ] **Step 5: Run reproducible overlap and intersection validation**

Export final per-slide layout JSON and compare it with the starter/template baseline. Produce a QA report listing canvas overflow and object intersections for each slide; classify intentional connector/node contacts separately and assert zero new unintended text/shape intersections or masking overlays.

- [ ] **Step 6: Inspect both slides individually and as a contact sheet**

Check content accuracy against the design spec and current RTL. Fix every unintended overlap, clipping, broken route, small label, or false claim, regenerate, and rerun all checks.

- [ ] **Step 7: Commit the builder script**

```text
git add tools/build_sram_adaptation_power_slides.mjs
git commit -m "feat: add editable SRAM adaptation and power slides"
```

- [ ] **Step 8: Deliver one link only**

Return exactly one standalone Markdown link to the final two-slide PPTX and mention that the source decks and RTL were not modified.
