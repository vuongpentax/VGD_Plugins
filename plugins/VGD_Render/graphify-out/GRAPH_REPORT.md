# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 22 files · ~11,694 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 2, .woff2 2)

## Summary
- 237 nodes · 334 edges · 18 communities (10 shown, 8 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 7 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `db8d4e66`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- test_ui.cjs
- .show
- VGD::Render::ModelExport
- viewer.js
- Sketchup::Camera
- VGD::Render::GlbWriter
- Geom::Vector3d
- VGD Render — hướng dẫn cho Claude
- vgd-theme.js
- VGD Render 0.1.0-beta.1
- VGD
- VGD
- VGD

## God Nodes (most connected - your core abstractions)
1. `VGD::Render::ModelExport` - 17 edges
2. `Sketchup` - 16 edges
3. `VGD::Render::GlbWriter` - 12 edges
4. `Geom::Vector3d` - 11 edges
5. `UI::HtmlDialog` - 11 edges
6. `VGD::Render::Dialog` - 9 edges
7. `Sketchup::PolygonMesh` - 8 edges
8. `Sketchup::Face` - 8 edges
9. `Sketchup::Camera` - 8 edges
10. `setModel()` - 8 edges

## Surprising Connections (you probably didn't know these)
- `Cấu trúc` --references--> `buildInstances()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/ui/viewer.js

## Import Cycles
- None detected.

## Communities (18 total, 8 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.06
Nodes (15): Geom::Transformation, Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Edge, Sketchup::Entities, Sketchup::Face (+7 more)

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "test_ui.cjs"
Cohesion: 0.10
Nodes (11): esbuild, fs, path, ui, { chromium }, { execFileSync }, failed, fs (+3 more)

### Community 3 - ".show"
Cohesion: 0.16
Nodes (6): menu(), VGD, VGD::Render, VGD, VGD::Render, VGD::Render::Dialog

### Community 4 - "VGD::Render::ModelExport"
Cohesion: 0.18
Nodes (3): VGD, VGD::Render, VGD::Render::ModelExport

### Community 5 - "viewer.js"
Cohesion: 0.19
Nodes (15): applySketchupCamera(), buildInstances(), disposeModel(), finishLoad(), fitShadow(), fitView(), loop(), prepareMaterials() (+7 more)

### Community 6 - "Sketchup::Camera"
Cohesion: 0.13
Nodes (3): Geom::Point3d, Sketchup::Camera, Sketchup::PolygonMesh

### Community 7 - "VGD::Render::GlbWriter"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::GlbWriter

### Community 9 - "VGD Render — hướng dẫn cho Claude"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói

### Community 10 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

## Knowledge Gaps
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `.show`?**
  _High betweenness centrality (0.133) - this node is a cross-community bridge._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05920444033302498 - nodes in this community are weakly interconnected._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `test_ui.cjs` be split into smaller, more focused modules?**
  _Cohesion score 0.1 - nodes in this community are weakly interconnected._
- **Should `Sketchup::Camera` be split into smaller, more focused modules?**
  _Cohesion score 0.1323529411764706 - nodes in this community are weakly interconnected._