# Graph Report - VGD_Diagram  (2026-11-29)

## Corpus Check
- 24 files · ~65,873 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 512 nodes · 1092 edges · 32 communities (22 shown, 10 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 106 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2325d245`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- VGD::Diagram::Tree
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- Quy tắc riêng
- test_ui.cjs
- vgd-theme.js
- VGD Diagram 0.10.5-beta.1
- VGD
- renderTimeline
- VGD
- VGD
- pickAt
- buildWebm
- dialog.js
- timeline.js
- segments.js
- prepareVideo
- applyExport
- exportImages
- poseParts
- FakeModel
- Sketchup
- setModel
- setModel
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 54 edges
2. `VGD::Diagram::Dialog` - 30 edges
3. `VGD::Diagram::Tree` - 20 edges
4. `exportImages()` - 18 edges
5. `setStatus()` - 17 edges
6. `drawTimelineFrame()` - 16 edges
7. `renderTimeline()` - 15 edges
8. `Kiểm thử` - 13 edges
9. `refused()` - 12 edges
10. `VGD::Diagram::ModelIO` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `offsetFactor()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `setPanelOpen()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `pickAt()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (32 total, 10 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (7): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.09
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.14
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "Quy tắc riêng"
Cohesion: 0.18
Nodes (22): Quy tắc riêng, addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows() (+14 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.15
Nodes (4): { chromium }, failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "VGD Diagram 0.10.5-beta.1"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.5

### Community 12 - "renderTimeline"
Cohesion: 0.10
Nodes (35): disposeVideo(), encodeVideoFrames(), exportVideo(), finishVideo(), frameEncoderAvailable(), memberName(), pickFrameCodec(), pickVideoType() (+27 more)

### Community 17 - "pickAt"
Cohesion: 0.11
Nodes (27): applyOrder(), bindDrop(), checkOrder(), commitModel(), currentModel(), hoverPick(), idsOf(), itemIndex() (+19 more)

### Community 18 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 20 - "dialog.js"
Cohesion: 0.12
Nodes (27): applyAppearance(), applyNumbers(), applyPanels(), clampPanels(), collectItems(), colorParts(), effectiveColors(), endDrag() (+19 more)

### Community 21 - "timeline.js"
Cohesion: 0.17
Nodes (23): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), copy() (+15 more)

### Community 22 - "segments.js"
Cohesion: 0.12
Nodes (12): assert, centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps(), normalize() (+4 more)

### Community 23 - "prepareVideo"
Cohesion: 0.16
Nodes (23): advanceClock(), advancePlayback(), clockText(), diagramWarnings(), leaveClock(), orderedParts(), pauseClock(), placePlayhead() (+15 more)

### Community 24 - "applyExport"
Cohesion: 0.22
Nodes (13): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+5 more)

### Community 25 - "exportImages"
Cohesion: 0.31
Nodes (9): exportImages(), fitCamera(), orthoCamera(), padNumber(), placeParts(), releaseRenderer(), showParts(), viewDirection() (+1 more)

### Community 26 - "poseParts"
Cohesion: 0.50
Nodes (5): buildPartKeys(), itemOfPart(), keyOfPart(), poseParts(), timelineStates()

### Community 28 - "Sketchup"
Cohesion: 0.06
Nodes (14): Geom, Geom::Point3d, Geom::Transformation, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::Face (+6 more)

### Community 29 - "setModel"
Cohesion: 0.40
Nodes (10): bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls(), scopeParts() (+2 more)

### Community 30 - "setModel"
Cohesion: 0.14
Nodes (17): bindOrbit(), clearParts(), createView(), fillPartSelect(), loop(), numberedNodes(), partT(), placeCamera() (+9 more)

## Knowledge Gaps
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `renderTimeline`, `pickAt`, `buildWebm`, `dialog.js`, `timeline.js`, `segments.js`, `prepareVideo`, `applyExport`, `exportImages`, `poseParts`, `setModel`, `setModel`?**
  _High betweenness centrality (0.326) - this node is a cross-community bridge._
- **Are the 53 inferred relationships involving `Quy tắc riêng` (e.g. with `addArrow()` and `applyExport()`) actually correct?**
  _`Quy tắc riêng` has 53 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06881720430107527 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Diagram::Dialog`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.08635703918722787 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.1422924901185771 - nodes in this community are weakly interconnected._