# Graph Report - VGD_Diagram  (2026-11-30)

## Corpus Check
- 29 files · ~83,140 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 629 nodes · 1326 edges · 40 communities (27 shown, 13 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 124 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `54504d66`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- VGD::Diagram::Tree
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- updatePositions
- test_ui.cjs
- vgd-theme.js
- VGD Diagram 0.10.5-beta.1
- smoke.py
- VGD
- renderTimeline
- VGD
- VGD
- pickAt
- applyExport
- dialog.js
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
- guideSegments
- drawTimelineFrame
- test_mp4.rb
- updateLabels
- build.sh
- clampPanels
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 68 edges
2. `VGD::Diagram::Dialog` - 41 edges
3. `VGD::Diagram::Tree` - 20 edges
4. `setStatus()` - 19 edges
5. `exportImages()` - 18 edges
6. `drawTimelineFrame()` - 17 edges
7. `renderTimeline()` - 15 edges
8. `setModel()` - 14 edges
9. `Sketchup` - 14 edges
10. `prepareVideo()` - 13 edges

## Surprising Connections (you probably didn't know these)
- `Trạng thái` --references--> `poseParts()`  [INFERRED]
  README.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `pickAt()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `sanitizeExport()`  [INFERRED]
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

### Community 5 - "updatePositions"
Cohesion: 0.25
Nodes (9): buildPartKeys(), itemOfPart(), keyOfPart(), partT(), poseParts(), resetEffects(), restoreParts(), timelineStates() (+1 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.15
Nodes (4): { chromium }, failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "VGD Diagram 0.10.5-beta.1"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.12

### Community 12 - "renderTimeline"
Cohesion: 0.10
Nodes (36): disposeVideo(), encodeVideoFrames(), exportMp4(), exportVideo(), finishVideo(), frameEncoderAvailable(), memberName(), mp4End() (+28 more)

### Community 17 - "pickAt"
Cohesion: 0.23
Nodes (14): applyOrder(), bindDrop(), checkOrder(), idsOf(), markEntry(), miniButton(), renderNode(), renderSteps() (+6 more)

### Community 18 - "applyExport"
Cohesion: 0.22
Nodes (13): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+5 more)

### Community 20 - "dialog.js"
Cohesion: 0.11
Nodes (31): addMaterialGroups(), applyAppearance(), bindOrbit(), buildSkin(), clearParts(), collectItems(), colorParts(), commitModel() (+23 more)

### Community 21 - "timeline.js"
Cohesion: 0.17
Nodes (23): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), copy() (+15 more)

### Community 22 - "segments.js"
Cohesion: 0.11
Nodes (16): assert, bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+8 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 25 - "Quy tắc riêng"
Cohesion: 0.16
Nodes (23): Quy tắc riêng, currentModel(), exportRatio(), imageSize(), leaveClock(), orderedParts(), orderValue(), pickFrameCodec() (+15 more)

### Community 26 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 28 - "Sketchup"
Cohesion: 0.05
Nodes (17): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::Edge (+9 more)

### Community 29 - "explodedOffset"
Cohesion: 0.36
Nodes (11): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+3 more)

### Community 31 - "updateTransport"
Cohesion: 0.21
Nodes (16): advanceClock(), advancePlayback(), clockText(), loop(), pauseClock(), placeCamera(), placePlayhead(), seek() (+8 more)

### Community 32 - "guideSegments"
Cohesion: 0.29
Nodes (8): drawGuides(), guideSegments(), numberedNodes(), rebuildLabels(), silhouetteCorners(), svgElement(), toScreen(), updateGuides()

### Community 33 - "drawTimelineFrame"
Cohesion: 0.14
Nodes (22): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows(), diagramWarnings() (+14 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "updateLabels"
Cohesion: 0.21
Nodes (12): applyNumbers(), drawLabels(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd() (+4 more)

### Community 38 - "clampPanels"
Cohesion: 0.33
Nodes (6): applyPanels(), clampPanels(), endDrag(), loadPanels(), resizeFromKeyboard(), savePanels()

## Knowledge Gaps
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `guideSegments`, `drawTimelineFrame`, `test_mp4.rb`, `VGD::Diagram::Dialog`, `updateLabels`, `updatePositions`, `clampPanels`, `renderTimeline`, `applyExport`, `dialog.js`, `timeline.js`, `segments.js`, `runProbe`, `buildWebm`, `explodedOffset`, `updateTransport`?**
  _High betweenness centrality (0.481) - this node is a cross-community bridge._
- **Are the 67 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `addArrow()`) actually correct?**
  _`Quy tắc riêng` has 67 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05873015873015873 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.202) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.07372229760289462 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11822660098522167 - nodes in this community are weakly interconnected._