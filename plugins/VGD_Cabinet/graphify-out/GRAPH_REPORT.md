# Graph Report - VGD_Cabinet  (2026-12-04)

## Corpus Check
- 65 files · ~54,989 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 806 nodes · 1269 edges · 66 communities (32 shown, 34 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 24 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7bb889e5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD_Cabinet
- redesign_ui.cjs
- Geom::Vector3d
- VGD_Cabinet::PreviewMesh::Entities
- VGD_Cabinet::GeometryEngine
- VGD_Cabinet::RailJoinery
- menu.js
- VGD_Cabinet::Modeling
- VGD_Cabinet::PlacementTool
- .run
- UI::HtmlDialog
- VGD_Cabinet::PresetStore
- VGD_Cabinet::CabinetDrawTool
- test_deploy.py
- VGD_Cabinet — bàn giao trạng thái 4.5.2
- VGD_Cabinet::LibraryStore
- Sketchup
- package.json
- ref_fs
- test_theme.cjs
- test_dom.cjs
- test_reload.rb
- VGD_Cabinet::Development
- Sketchup::Selection
- test_payload.cjs
- Sketchup::Entity
- PreviewViewFixture
- VGD_Cabinet::PreviewMesh
- .fixture_copy
- test_description.cjs
- el
- VGD_Cabinet
- check_ruby.cjs
- Sketchup::Layers
- sketchup_ui_stub.rb
- Sketchup::Entities
- Entity
- field
- RELEASE_NOTES_v4.5.5.md
- vgd_cabinet.rb
- VGD Cabinet 4.5 · Cánh và preview
- Sketchup::Entity
- .apply
- VGD_Cabinet::PreviewMesh::Face
- vgd-theme.js
- Geom::BoundingBox
- PANO_RESEARCH.md
- RELEASE_NOTES_v4.5.0-beta.4.md
- RELEASE_NOTES_v4.5.0-beta.5.md
- RELEASE_NOTES_v4.5.0-beta.6.md
- RELEASE_NOTES_v4.5.1.md
- RELEASE_NOTES_v4.5.2.md
- RELEASE_NOTES_v4.5.4.md
- Sketchup
- Sketchup::Entities
- preview_mesh.rb
- VGD_Cabinet::UIRenderer
- Sketchup::Definition
- Sketchup::ConstructionLine
- Sketchup::PolygonMesh
- Sketchup::InputPoint
- Sketchup::Model

## God Nodes (most connected - your core abstractions)
1. `VGD_Cabinet` - 44 edges
2. `VGD_Cabinet::PresetStore` - 22 edges
3. `VGD_Cabinet::CabinetDrawTool` - 21 edges
4. `Geom::Vector3d` - 21 edges
5. `Sketchup` - 20 edges
6. `Sketchup` - 19 edges
7. `VGD_Cabinet::PreviewMesh` - 17 edges
8. `VGD_Cabinet::RailJoinery` - 16 edges
9. `VGD_Cabinet::BoxToCabinetTool` - 16 edges
10. `VGD_Cabinet::LibraryStore` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Sketchup::ComponentInstance` --inherits--> `Entity`  [EXTRACTED]
  dev/sketchup_ui_stub.rb →   _Bridges community 28 → community 16_
- `Sketchup::Face` --inherits--> `Entity`  [EXTRACTED]
  dev/sketchup_stub.rb →   _Bridges community 2 → community 36_
- `Sketchup::ConstructionLine` --inherits--> `Entity`  [EXTRACTED]
  dev/sketchup_stub.rb →   _Bridges community 62 → community 36_
- `Sketchup::Entities` --inherits--> `Array`  [EXTRACTED]
  dev/sketchup_ui_stub.rb →   _Bridges community 35 → community 23_

## Import Cycles
- None detected.

## Communities (66 total, 34 thin omitted)

### Community 0 - "VGD_Cabinet"
Cohesion: 0.09
Nodes (7): VGD_Cabinet, menu(), VGD, VGD_Cabinet, VGD_Cabinet::CabinetSelectionObserver, VGD_Cabinet, VGD_Cabinet::ModelData

### Community 1 - "redesign_ui.cjs"
Cohesion: 0.04
Nodes (52): actions, bevel, box, boxAction, c, content, context, css (+44 more)

### Community 2 - "Geom::Vector3d"
Cohesion: 0.05
Nodes (11): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Numeric, Sketchup::Face, Sketchup::Vertex, UI (+3 more)

### Community 4 - "VGD_Cabinet::GeometryEngine"
Cohesion: 0.08
Nodes (15): description_packet(), description_rejected(), DescriptionDialogFixture, partial_rejected(), assert(), build(), panels(), rejected() (+7 more)

### Community 5 - "VGD_Cabinet::RailJoinery"
Cohesion: 0.16
Nodes (4): VGD_Cabinet, VGD_Cabinet::FrameDivisions, VGD_Cabinet, VGD_Cabinet::RailJoinery

### Community 6 - "menu.js"
Cohesion: 0.09
Nodes (13): applyDescriptionDraft(), checkDescription(), chooseFrameDivision(), initMenu(), insertDescriptionExample(), invalidateDescriptionPreview(), receiveDescriptionPreview(), receiveLibrary() (+5 more)

### Community 7 - "VGD_Cabinet::Modeling"
Cohesion: 0.16
Nodes (4): VGD_Cabinet, VGD_Cabinet::Modeling, VGD_Cabinet, VGD_Cabinet::Modeling

### Community 8 - "VGD_Cabinet::PlacementTool"
Cohesion: 0.07
Nodes (5): Sketchup::Color, VGD_Cabinet::BatchUpdatePreviewTool, VGD_Cabinet::PlacementTool, VGD_Cabinet::UpdatePreviewTool, VGD_Cabinet::ModelingRules::Invalid

### Community 10 - "UI::HtmlDialog"
Cohesion: 0.09
Nodes (5): UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 13 - "test_deploy.py"
Cohesion: 0.14
Nodes (3): deploy(), quoted(), with_prefix()

### Community 14 - "VGD_Cabinet — bàn giao trạng thái 4.5.2"
Cohesion: 0.12
Nodes (13): Baseline và cấu trúc, Hồ sơ xác minh, Kế thừa từ native 4.5.1, Phạm vi chưa triển khai và lưu ý triển khai, Quy tắc dữ liệu và hình học, Riêng 4.5.2 còn chờ native, VGD_Cabinet — bàn giao trạng thái 4.5.2, Đã ghi nhận qua kiểm thử tự động (+5 more)

### Community 16 - "Sketchup"
Cohesion: 0.23
Nodes (7): Sketchup, Sketchup::ConstructionLine, Sketchup::ConstructionPoint, Sketchup::Definition, Sketchup::Edge, Sketchup::Face, Sketchup::SelectionObserver

### Community 17 - "package.json"
Cohesion: 0.24
Nodes (10): devDependencies, jsdom@26.1.0, @ruby/3.2-wasm-wasi@2.10.1, @ruby/wasm-wasi@2.10.1, name, private, version, jsdom (+2 more)

### Community 18 - "ref_fs"
Cohesion: 0.20
Nodes (8): playwright@1.64.0, {chromium}, fs, {chromium}, fs, {chromium}, fs, playwright

### Community 19 - "test_theme.cjs"
Cohesion: 0.20
Nodes (11): assert, {chromium}, {execFileSync}, fs, html, fs, inlineTheme(), path (+3 more)

### Community 20 - "test_dom.cjs"
Cohesion: 0.20
Nodes (8): defaults, dom, errors, fs, html, {JSDOM,VirtualConsole}, presets, vc

### Community 23 - "Sketchup::Selection"
Cohesion: 0.20
Nodes (3): Sketchup::Layer, Sketchup::Selection, Sketchup::View

### Community 24 - "test_payload.cjs"
Cohesion: 0.22
Nodes (7): assert, defaults, fs, {JSDOM}, now, old, presets

### Community 25 - "Sketchup::Entity"
Cohesion: 0.16
Nodes (3): Sketchup::Dictionaries, Sketchup::Dictionary, Sketchup::Entity

### Community 26 - "PreviewViewFixture"
Cohesion: 0.25
Nodes (3): containers(), Geom, PreviewViewFixture

### Community 28 - ".fixture_copy"
Cohesion: 0.22
Nodes (3): Sketchup::ComponentInstance, Sketchup::Container, Sketchup::Group

### Community 29 - "test_description.cjs"
Cohesion: 0.25
Nodes (6): assert, defaults, dom, fs, html, {JSDOM}

### Community 30 - "el"
Cohesion: 0.33
Nodes (6): details(), el(), menuButton(), navIcon(), section(), tabs()

### Community 31 - "VGD_Cabinet"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD_Cabinet, Đóng gói

### Community 32 - "check_ruby.cjs"
Cohesion: 0.15
Nodes (7): {DefaultRubyVM}, fs, path, {RubyVM}, {WASI}, path, paths

### Community 33 - "Sketchup::Layers"
Cohesion: 0.25
Nodes (3): Sketchup::Layers, Sketchup::Materials, Sketchup::Model

### Community 34 - "sketchup_ui_stub.rb"
Cohesion: 0.25
Nodes (4): file_loaded(), Geom, Geom::Point3d, Geom::Transformation

### Community 36 - "Entity"
Cohesion: 0.25
Nodes (3): Sketchup::Definition, Sketchup::Edge, Sketchup::Group

### Community 44 - "VGD Cabinet 4.5 · Cánh và preview"
Cohesion: 0.50
Nodes (3): Shaker và chia khung, SketchUp 2022, VGD Cabinet 4.5 · Cánh và preview

### Community 48 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 57 - "Sketchup"
Cohesion: 0.29
Nodes (4): Sketchup, Sketchup::ComponentInstance, Sketchup::Material, Sketchup::SelectionObserver

### Community 59 - "preview_mesh.rb"
Cohesion: 0.33
Nodes (4): VGD_Cabinet, VGD_Cabinet::PreviewMesh::Guide, VGD_Cabinet::PreviewMesh::Model, VGD_Cabinet::PreviewMesh::Palette::Material

## Knowledge Gaps
- **34 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD_Cabinet` connect `VGD_Cabinet` to `VGD_Cabinet::PlacementTool`, `VGD_Cabinet::LibraryStore`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Should `VGD_Cabinet` be split into smaller, more focused modules?**
  _Cohesion score 0.08579234972677596 - nodes in this community are weakly interconnected._
- **Why does `VGD_Cabinet::PreviewMesh` connect `VGD_Cabinet::PreviewMesh` to `VGD_Cabinet`, `Geom::Vector3d`, `VGD_Cabinet::PreviewMesh::Entities`, `.run`, `VGD_Cabinet::CabinetDrawTool`, `VGD_Cabinet::PreviewMesh::Face`, `preview_mesh.rb`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **Should `redesign_ui.cjs` be split into smaller, more focused modules?**
  _Cohesion score 0.03636363636363636 - nodes in this community are weakly interconnected._
- **Why does `Sketchup` connect `Sketchup` to `Sketchup::InputPoint`, `Sketchup::Layers`, `Geom::Vector3d`, `Entity`, `VGD_Cabinet::PlacementTool`, `Sketchup::Entity`, `Sketchup::Entities`, `Sketchup::ConstructionLine`, `Sketchup::PolygonMesh`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **Should `Geom::Vector3d` be split into smaller, more focused modules?**
  _Cohesion score 0.050816696914700546 - nodes in this community are weakly interconnected._
- **Should `VGD_Cabinet::GeometryEngine` be split into smaller, more focused modules?**
  _Cohesion score 0.07632850241545894 - nodes in this community are weakly interconnected._