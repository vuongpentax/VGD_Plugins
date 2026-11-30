# Graph Report - VGD_Diagram  (2026-11-30)

## Corpus Check
- 31 files · ~89,784 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 676 nodes · 1430 edges · 38 communities (25 shown, 13 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 140 edges (avg confidence: 0.92)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `841f1ad4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- VGD::Diagram::Tree
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- setStatus
- test_ui.cjs
- vgd-theme.js
- test_mp4mux.cjs
- smoke.py
- VGD
- renderTimeline
- VGD
- VGD
- pickAt
- mp4mux.js
- updateLabels
- timeline.js
- segments.js
- VGD::Diagram::Mp4Export::Job
- runProbe
- Quy tắc riêng
- buildWebm
- FakeModel
- Sketchup
- explodedOffset
- updateTransport
- drawTimelineFrame
- test_mp4.rb
- dialog.js
- build.sh
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 80 edges
2. `VGD::Diagram::Dialog` - 41 edges
3. `setStatus()` - 22 edges
4. `VGD::Diagram::Tree` - 20 edges
5. `exportImages()` - 18 edges
6. `drawTimelineFrame()` - 17 edges
7. `renderTimeline()` - 15 edges
8. `setModel()` - 14 edges
9. `Sketchup` - 14 edges
10. `prepareVideo()` - 13 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `pickAt()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `sanitizeExport()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (38 total, 13 thin omitted)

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

### Community 5 - "setStatus"
Cohesion: 0.18
Nodes (22): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishVideo(), frameEncoderAvailable() (+14 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.13
Nodes (5): { chromium }, configure(), failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.08
Nodes (17): assert, assert, boxes(), child(), concat(), delta, delta2, dive() (+9 more)

### Community 12 - "renderTimeline"
Cohesion: 0.14
Nodes (23): memberName(), renderBlock(), renderInspector(), renderRuler(), renderTimeline(), segAdd(), segApply(), segBlock() (+15 more)

### Community 17 - "pickAt"
Cohesion: 0.11
Nodes (28): applyOrder(), bindDrop(), checkOrder(), commitModel(), currentModel(), highlight(), hoverPick(), idsOf() (+20 more)

### Community 18 - "mp4mux.js"
Cohesion: 0.38
Nodes (12): ascii(), box(), build(), moov(), concat(), fromAnnexB(), full(), lengthPrefix() (+4 more)

### Community 20 - "updateLabels"
Cohesion: 0.21
Nodes (12): drawLabels(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd(), numberedNodes() (+4 more)

### Community 21 - "timeline.js"
Cohesion: 0.17
Nodes (23): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), copy() (+15 more)

### Community 22 - "segments.js"
Cohesion: 0.23
Nodes (15): bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps(), normalize() (+7 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 25 - "Quy tắc riêng"
Cohesion: 0.12
Nodes (28): Quy tắc riêng, bindOrbit(), createView(), drawGuides(), exportRatio(), guideSegments(), imageSize(), leaveClock() (+20 more)

### Community 26 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 28 - "Sketchup"
Cohesion: 0.05
Nodes (17): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::Edge (+9 more)

### Community 29 - "explodedOffset"
Cohesion: 0.13
Nodes (23): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.14, autoDistanceOf() (+15 more)

### Community 31 - "updateTransport"
Cohesion: 0.15
Nodes (22): advanceClock(), advancePlayback(), clockText(), diagramWarnings(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

### Community 33 - "drawTimelineFrame"
Cohesion: 0.14
Nodes (22): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows(), drawCaption() (+14 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "dialog.js"
Cohesion: 0.09
Nodes (38): addMaterialGroups(), applyAppearance(), applyExport(), applyNumbers(), applyPanels(), bindSeconds(), buildSkin(), changeFrameAspect() (+30 more)

## Knowledge Gaps
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `drawTimelineFrame`, `test_mp4.rb`, `VGD::Diagram::Dialog`, `dialog.js`, `setStatus`, `pickAt`, `mp4mux.js`, `updateLabels`, `timeline.js`, `segments.js`, `runProbe`, `buildWebm`, `explodedOffset`, `updateTransport`?**
  _High betweenness centrality (0.514) - this node is a cross-community bridge._
- **Are the 79 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `addArrow()`) actually correct?**
  _`Quy tắc riêng` has 79 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05873015873015873 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.192) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.07412587412587412 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11724137931034483 - nodes in this community are weakly interconnected._