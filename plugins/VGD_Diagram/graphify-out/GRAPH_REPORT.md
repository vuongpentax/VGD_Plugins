# Graph Report - VGD_Diagram  (2026-11-30)

## Corpus Check
- 33 files · ~102,888 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 772 nodes · 1723 edges · 40 communities (27 shown, 13 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 192 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3b72eda5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- VGD::Diagram::Tree
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- dialog.js
- test_ui.cjs
- vgd-theme.js
- test_mp4mux.cjs
- smoke.py
- VGD
- setStatus
- VGD
- VGD
- pickAt
- scenes.js
- applyExport
- Quy tắc riêng
- Quy tắc riêng
- VGD::Diagram::Mp4Export::Job
- runProbe
- renderScenes
- segments.js
- FakeModel
- Sketchup
- explodedOffset
- updateTransport
- setStatus
- drawTimelineFrame
- test_mp4.rb
- setModel
- build.sh
- buildWebm
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 102 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 30 edges
4. `VGD::Diagram::Tree` - 20 edges
5. `renderTimeline()` - 19 edges
6. `exportImages()` - 18 edges
7. `refused()` - 18 edges
8. `drawTimelineFrame()` - 17 edges
9. `setModel()` - 14 edges
10. `VGD::Diagram::Phasing` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Trạng thái` --references--> `poseParts()`  [INFERRED]
  README.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `inRect()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/timeline.js
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (40 total, 13 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.06
Nodes (10): Sketchup::ComponentInstance, Sketchup::Group, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection (+2 more)

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.07
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.12
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "dialog.js"
Cohesion: 0.08
Nodes (41): applyNumbers(), applyPanels(), buildPartKeys(), clampPanels(), commitModel(), drawLabels(), endDrag(), fitText() (+33 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.13
Nodes (5): { chromium }, configure(), failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "setStatus"
Cohesion: 0.13
Nodes (27): marqueeFinish(), memberName(), plural(), renderBlock(), renderInspector(), renderRuler(), renderTimeline(), segAdd() (+19 more)

### Community 17 - "pickAt"
Cohesion: 0.19
Nodes (16): applyOrder(), bindDrop(), checkOrder(), currentModel(), markEntry(), orderValue(), renderSteps(), segAddStepAt() (+8 more)

### Community 18 - "scenes.js"
Cohesion: 0.16
Nodes (24): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanThumb(), copyName() (+16 more)

### Community 20 - "applyExport"
Cohesion: 0.18
Nodes (16): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+8 more)

### Community 21 - "Quy tắc riêng"
Cohesion: 0.11
Nodes (41): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+33 more)

### Community 22 - "Quy tắc riêng"
Cohesion: 0.17
Nodes (20): Quy tắc riêng, bindOrbit(), exportRatio(), imageSize(), leaveClock(), orbitView(), panView(), pickFrameCodec() (+12 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 25 - "renderScenes"
Cohesion: 0.11
Nodes (31): captureThumb(), collectItems(), currentCamera(), findNode(), hiddenKeyList(), itemKeysUnder(), miniButton(), placeCamera() (+23 more)

### Community 26 - "segments.js"
Cohesion: 0.11
Nodes (18): assert, idOf(), ids(), bounceScale(), centroid(), clamp(), ease(), evaluate() (+10 more)

### Community 28 - "Sketchup"
Cohesion: 0.05
Nodes (17): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::Edge (+9 more)

### Community 29 - "explodedOffset"
Cohesion: 0.16
Nodes (18): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.16, autoDistanceOf() (+10 more)

### Community 31 - "updateTransport"
Cohesion: 0.17
Nodes (21): advanceClock(), advancePlayback(), clockText(), createView(), loop(), orderedParts(), partT(), pauseClock() (+13 more)

### Community 32 - "setStatus"
Cohesion: 0.18
Nodes (23): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishVideo(), frameEncoderAvailable() (+15 more)

### Community 33 - "drawTimelineFrame"
Cohesion: 0.11
Nodes (27): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows(), diagramWarnings() (+19 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "setModel"
Cohesion: 0.15
Nodes (17): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors(), fillPartSelect() (+9 more)

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

## Knowledge Gaps
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `setStatus`, `drawTimelineFrame`, `test_mp4.rb`, `VGD::Diagram::Dialog`, `setModel`, `dialog.js`, `buildWebm`, `test_mp4mux.cjs`, `setStatus`, `pickAt`, `scenes.js`, `applyExport`, `Quy tắc riêng`, `runProbe`, `renderScenes`, `segments.js`, `explodedOffset`, `updateTransport`?**
  _High betweenness centrality (0.547) - this node is a cross-community bridge._
- **Are the 101 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `addArrow()`) actually correct?**
  _`Quy tắc riêng` has 101 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05873015873015873 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.174) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06960385042576823 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11822660098522167 - nodes in this community are weakly interconnected._