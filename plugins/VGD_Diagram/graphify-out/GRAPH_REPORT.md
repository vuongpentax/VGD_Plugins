# Graph Report - VGD_Diagram  (2026-11-28)

## Corpus Check
- 19 files · ~31,517 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 341 nodes · 618 edges · 20 communities (12 shown, 8 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 17 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `d9a55a43`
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
- explodedOffset
- Sketchup
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `VGD::Diagram::Dialog` - 26 edges
2. `VGD::Diagram::Tree` - 20 edges
3. `exportImages()` - 16 edges
4. `Quy tắc riêng` - 12 edges
5. `VGD::Diagram::ModelIO` - 12 edges
6. `pickAt()` - 11 edges
7. `drawTimelineFrame()` - 11 edges
8. `updateLabels()` - 10 edges
9. `UI::HtmlDialog` - 10 edges
10. `Sketchup` - 10 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `pickAt()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `explodedOffset()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `drawLabels()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (20 total, 8 thin omitted)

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
Cohesion: 0.11
Nodes (20): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, applyNumbers() (+12 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.17
Nodes (4): { chromium }, failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "VGD Diagram 0.10.5-beta.1"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.13.0-beta.2

### Community 12 - "dialog.js"
Cohesion: 0.07
Nodes (73): addArrow(), advancePlayback(), applyOrder(), bindDrop(), bindOrbit(), captureView(), checkOrder(), clamp() (+65 more)

### Community 17 - "explodedOffset"
Cohesion: 0.42
Nodes (9): bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls(), scopeParts() (+1 more)

### Community 28 - "Sketchup"
Cohesion: 0.06
Nodes (14): Geom, Geom::Point3d, Geom::Transformation, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::Face (+6 more)

## Knowledge Gaps
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `explodedOffset`, `VGD::Diagram::Dialog`, `dialog.js`?**
  _High betweenness centrality (0.220) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `Quy tắc riêng` (e.g. with `commitModel()` and `currentModel()`) actually correct?**
  _`Quy tắc riêng` has 11 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06881720430107527 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Diagram::Dialog`?**
  _High betweenness centrality (0.096) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Tree` be split into smaller, more focused modules?**
  _Cohesion score 0.14492753623188406 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.13174603174603175 - nodes in this community are weakly interconnected._