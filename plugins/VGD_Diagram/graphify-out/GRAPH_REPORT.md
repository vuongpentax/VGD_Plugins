# Graph Report - VGD_Diagram  (2026-11-29)

## Corpus Check
- 19 files · ~46,426 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 394 nodes · 799 edges · 24 communities (15 shown, 9 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 46 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `70f1ecf3`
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
- dialog.js
- VGD
- VGD
- applyExport
- buildWebm
- updateLabels
- VGD Diagram — hướng dẫn cho Claude
- Sketchup
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 40 edges
2. `VGD::Diagram::Dialog` - 26 edges
3. `VGD::Diagram::Tree` - 20 edges
4. `exportImages()` - 18 edges
5. `drawTimelineFrame()` - 15 edges
6. `VGD::Diagram::ModelIO` - 12 edges
7. `pickAt()` - 11 edges
8. `applyExport()` - 11 edges
9. `updateLabels()` - 11 edges
10. `encodeVideoFrames()` - 11 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `pickAt()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `sanitizeExport()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `effectiveColors()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (24 total, 9 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (7): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "VGD::Diagram::Tree"
Cohesion: 0.14
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.13
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.14
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "Quy tắc riêng"
Cohesion: 0.12
Nodes (33): Quy tắc riêng, addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows() (+25 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.15
Nodes (4): { chromium }, failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "VGD Diagram 0.10.5-beta.1"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.17.0-beta.1

### Community 12 - "dialog.js"
Cohesion: 0.06
Nodes (80): advancePlayback(), applyAppearance(), applyOrder(), bindDrop(), bindExplodeControls(), bindOrbit(), changeScope(), checkOrder() (+72 more)

### Community 17 - "applyExport"
Cohesion: 0.19
Nodes (15): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+7 more)

### Community 18 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 20 - "updateLabels"
Cohesion: 0.21
Nodes (12): applyNumbers(), drawLabels(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd() (+4 more)

### Community 21 - "VGD Diagram — hướng dẫn cho Claude"
Cohesion: 0.29
Nodes (6): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói

### Community 28 - "Sketchup"
Cohesion: 0.06
Nodes (14): Geom, Geom::Point3d, Geom::Transformation, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::Face (+6 more)

## Knowledge Gaps
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `dialog.js`, `applyExport`, `buildWebm`, `updateLabels`, `VGD Diagram — hướng dẫn cho Claude`?**
  _High betweenness centrality (0.248) - this node is a cross-community bridge._
- **Are the 39 inferred relationships involving `Quy tắc riêng` (e.g. with `addArrow()` and `applyExport()`) actually correct?**
  _`Quy tắc riêng` has 39 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06881720430107527 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Diagram::Dialog`?**
  _High betweenness centrality (0.090) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Tree` be split into smaller, more focused modules?**
  _Cohesion score 0.14492753623188406 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.13174603174603175 - nodes in this community are weakly interconnected._