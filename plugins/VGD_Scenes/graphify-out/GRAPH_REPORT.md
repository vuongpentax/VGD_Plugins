# Graph Report - VGD_Scenes  (2026-12-06)

## Corpus Check
- 84 files · ~84,924 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 3, .woff2 2)

## Summary
- 1052 nodes · 1894 edges · 84 communities (48 shown, 36 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 75 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5f00ee4b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::Scenes::SceneStore
- dialog.js
- VGD::Scenes::ExportJob
- VGD::Scenes::SceneTransfer
- designer.js
- UI
- VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2
- Sketchup::Entity
- Sketchup
- Sketchup::Camera
- UI
- Bàn giao VGD Scenes
- Sketchup
- .dispatch
- package.json
- test_designer_save_ui.cjs
- .write
- VGD::Scenes::SectionSet
- check_ruby27.py
- Sketchup::SectionPlane
- Sketchup::Model
- Sketchup::Entity
- test_cleanup_ui.cjs
- VGD Scenes
- check_ruby.cjs
- VGD::Scenes::LayoutDoc
- test_flow_ui.cjs
- test_frame_ui.cjs
- test_refresh_ui.cjs
- test_scene_workflow_ui.cjs
- Nghiên cứu Smart Camera View 3 cho VGD Scenes
- vgd-theme.js
- test_ui.cjs
- VGD::Scenes::TitleBlock
- Sketchup::View
- test_sheet_layout.rb
- Sketchup
- VGD
- ref_url
- RELEASE_NOTES_v1.5.3-beta.3.md
- RELEASE_NOTES_v1.5.3-beta.4.md
- RELEASE_NOTES_v1.6.0.md
- RELEASE_NOTES_v1.6.2.md
- RELEASE_NOTES_v1.6.3-beta.1.md
- test_designer_ortho.cjs
- ortho.js
- test_reload.rb
- UI::HtmlDialog
- test_designer_edit_ui.cjs
- Sketchup::FakeMesh
- ref_path
- UI::Toolbar
- VGD::Scenes::DesignerScene
- viewer.js
- Layout
- VGD::Scenes
- dock.js
- test_designer_dock.cjs
- .clear
- VGD::Scenes::SceneFrame
- test_sheet_dims.rb
- test_designer_sheet_ops.cjs
- sheet_ops.js
- VGD::Scenes::AutoDim
- test_designer_notes_ui.cjs
- VGD::Scenes::FrameTool
- product
- VGD

## God Nodes (most connected - your core abstractions)
1. `drawStage()` - 32 edges
2. `VGD::Scenes::SceneStore` - 24 edges
3. `VGD::Scenes::SceneTransfer` - 24 edges
4. `VGD::Scenes` - 23 edges
5. `Bàn giao VGD Scenes` - 21 edges
6. `VGD::Scenes::LayoutDoc` - 20 edges
7. `Sketchup` - 20 edges
8. `Geom::Vector3d` - 20 edges
9. `receive()` - 20 edges
10. `VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2` - 17 edges

## Surprising Connections (you probably didn't know these)
- `pageEdit()` --indirect_call--> `names()`  [INFERRED]
  runtime/vgd_scenes/designer/designer.js → runtime/vgd_scenes/designer/sheet_ops.js
- `product()` --calls--> `Sketchup::Definition`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb
- `wardrobe_model()` --calls--> `Sketchup::Model`  [EXTRACTED]
  dev/test_dim_bridge.rb → dev/fixture.rb
- `product()` --calls--> `Sketchup::Entities`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb
- `product()` --calls--> `Geom::BoundingBox`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb

## Import Cycles
- None detected.

## Communities (84 total, 36 thin omitted)

### Community 1 - "dialog.js"
Cohesion: 0.07
Nodes (71): addCutRow(), applyCamera(), applyRatioInput(), applySetPreset(), cameraMode(), chipText(), clearTransfer(), closeModal() (+63 more)

### Community 2 - "VGD::Scenes::ExportJob"
Cohesion: 0.07
Nodes (17): Geom, Geom::Bounds2d, Layout, Layout::Document, Layout::Image, Layout::Page, Layout::PageInfo, Layout::Pages (+9 more)

### Community 3 - "VGD::Scenes::SceneTransfer"
Cohesion: 0.06
Nodes (10): Geom::BoundingBox, Geom::Point3d, Geom::Transformation, Geom::Vector3d, VGD, VGD::Scenes, VGD::Scenes::CameraControl, VGD (+2 more)

### Community 4 - "designer.js"
Cohesion: 0.09
Nodes (57): addHandles(), addNote(), align(), applyDoc(), applyUi(), captionOf(), clampEntry(), clampZone() (+49 more)

### Community 5 - "UI"
Cohesion: 0.17
Nodes (3): UI, UI::Command, UI::Menu

### Community 6 - "VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2"
Cohesion: 0.07
Nodes (25): Clipping — thí nghiệm riêng, chưa tích hợp, Bỏ khung xám trước khi gửi SKP (1.2.1), Chuyển góc scene từ A sang B, Cách dùng, Cập nhật view bằng một nút, Dọn gọn và an toàn preview (1.5.2), Giao diện gọn và thao tác scene (1.5.0), Khung tự lưu và camera xem trước (1.3.0) (+17 more)

### Community 9 - "Sketchup::Camera"
Cohesion: 0.14
Nodes (3): VGD, VGD::ScenesClippingLab, Sketchup::Camera

### Community 10 - "UI"
Cohesion: 0.09
Nodes (3): UI, UI::Command, UI::Toolbar

### Community 11 - "Bàn giao VGD Scenes"
Cohesion: 0.09
Nodes (22): 1.5.0 · Sidebar, preview mặt cắt, thao tác nhiều scene, 1.5.2 · Hợp nhất bản cài 1.5.1, dọn CSS/DOM và preview, 1.6.3-beta.1 · Mỗi view một trang (dàn trang LayOut), Baseline lịch sử 1.2.2, Bàn giao VGD Scenes, Cài và phạm vi bảo vệ, Kiểm tra bản Claude ngày 04/10/2026, Kiểm tra và việc cần tiếp tục (+14 more)

### Community 12 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Drawingelement, Sketchup::Layer, Sketchup::ModelObserver, Sketchup::Page, Sketchup::Style

### Community 13 - ".dispatch"
Cohesion: 0.20
Nodes (3): menu(), VGD, VGD::Scenes

### Community 14 - "package.json"
Cohesion: 0.16
Nodes (14): devDependencies, playwright@1.58.2, @ruby/3.2-wasm-wasi@2.10.1, @ruby/wasm-wasi@2.10.1, name, private, scripts, test (+6 more)

### Community 15 - "test_designer_save_ui.cjs"
Cohesion: 0.33
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 17 - "VGD::Scenes::SectionSet"
Cohesion: 0.11
Nodes (9): VGD::Dim, VGD::Dim::SmartDim, VGD, VGD::Scenes, VGD::Scenes::DimBridge, VGD, VGD::Scenes, VGD::Scenes::ScalePlan (+1 more)

### Community 19 - "Sketchup::SectionPlane"
Cohesion: 0.24
Nodes (4): Sketchup::ComponentInstance, Sketchup::Definition, Sketchup::Image, Sketchup::SectionPlane

### Community 22 - "test_cleanup_ui.cjs"
Cohesion: 0.22
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 23 - "VGD Scenes"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Scenes, Đóng gói

### Community 24 - "check_ruby.cjs"
Cohesion: 0.29
Nodes (5): fs, localDeps, path, {RubyVM}, {WASI}

### Community 25 - "VGD::Scenes::LayoutDoc"
Cohesion: 0.08
Nodes (9): VGD, VGD::Scenes, VGD::Scenes::Designer, VGD, VGD::Scenes, VGD::Scenes::LayoutDoc, VGD, VGD::Scenes (+1 more)

### Community 26 - "test_flow_ui.cjs"
Cohesion: 0.25
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 27 - "test_frame_ui.cjs"
Cohesion: 0.25
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 28 - "test_refresh_ui.cjs"
Cohesion: 0.29
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 29 - "test_scene_workflow_ui.cjs"
Cohesion: 0.25
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 30 - "Nghiên cứu Smart Camera View 3 cho VGD Scenes"
Cohesion: 0.25
Nodes (7): Khác biệt cần thiết kế đúng, Khả năng API và giới hạn, Nghiên cứu Smart Camera View 3 cho VGD Scenes, Năm bổ sung nên ưu tiên, Phạm vi và bằng chứng, Điều kiện trước khi triển khai, Đối chiếu với bản hiện tại

### Community 31 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 32 - "test_ui.cjs"
Cohesion: 0.29
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 33 - "VGD::Scenes::TitleBlock"
Cohesion: 0.38
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::TitleBlock

### Community 36 - "Sketchup"
Cohesion: 0.20
Nodes (5): Sketchup::Axes, Sketchup::Entities, Sketchup::Layers, Sketchup::Selection, Sketchup::Styles

### Community 39 - "ref_url"
Cohesion: 0.18
Nodes (6): {chromium}, path, {pathToFileURL}, {chromium}, path, {pathToFileURL}

### Community 56 - "test_designer_ortho.cjs"
Cohesion: 0.12
Nodes (15): assert(), b, bi, box, cam, f, fit, iso (+7 more)

### Community 57 - "ortho.js"
Cohesion: 0.26
Nodes (18): cameraSetup(), corners(), cross(), dot(), finite(), fitScale(), fitSetup(), frustum() (+10 more)

### Community 60 - "test_reload.rb"
Cohesion: 0.17
Nodes (3): Geom, Numeric, SketchupExtension

### Community 62 - "test_designer_edit_ui.cjs"
Cohesion: 0.33
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 63 - "Sketchup::FakeMesh"
Cohesion: 0.15
Nodes (5): Sketchup, Sketchup::ComponentInstance, Sketchup::Face, Sketchup::FakeMesh, Sketchup::Material

### Community 64 - "ref_path"
Cohesion: 0.33
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 66 - "VGD::Scenes::DesignerScene"
Cohesion: 0.25
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::DesignerScene

### Community 68 - "viewer.js"
Cohesion: 0.60
Nodes (5): build(), draw(), drawFit(), ensureRenderer(), render()

### Community 69 - "Layout"
Cohesion: 0.12
Nodes (7): FakeNoteDoc, Geom, Geom::Point2d, Layout, Layout::AutoTextDefinition, Layout::AutoTextDefinitions, Layout::LinearDimension

### Community 71 - "dock.js"
Cohesion: 0.38
Nodes (8): clampWidth(), clone(), defaults(), dockOf(), move(), normalize(), toggle(), withWidth()

### Community 72 - "test_designer_dock.cjs"
Cohesion: 0.22
Nodes (6): c, d, dock, known, odd, path

### Community 73 - ".clear"
Cohesion: 0.24
Nodes (4): VGD::Scenes::SaveGuard, VGD, VGD::Scenes, VGD::Scenes::SectionPreview

### Community 74 - "VGD::Scenes::SceneFrame"
Cohesion: 0.22
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::SceneFrame

### Community 75 - "test_sheet_dims.rb"
Cohesion: 0.18
Nodes (5): FakeDimDoc, Geom, Geom::Point2d, Layout, Layout::LinearDimension

### Community 76 - "test_designer_sheet_ops.cjs"
Cohesion: 0.11
Nodes (14): added, box, cut, far, gone, n, ops, pasted (+6 more)

### Community 77 - "sheet_ops.js"
Cohesion: 0.33
Nodes (12): addItem(), addPage(), check(), copy(), deletePage(), movePage(), names(), pasteView() (+4 more)

### Community 78 - "VGD::Scenes::AutoDim"
Cohesion: 0.24
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::AutoDim

### Community 79 - "test_designer_notes_ui.cjs"
Cohesion: 0.33
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 81 - "product"
Cohesion: 0.18
Nodes (5): Sketchup::Group, VGD, wardrobe_model(), product(), TestScenes

## Knowledge Gaps
- **1 isolated node(s):** `Layout::FormattedText::Style`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 401 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **36 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Sketchup` connect `Sketchup` to `VGD::Scenes::ExportJob`, `Sketchup::View`, `Sketchup`, `Sketchup::Entity`, `Sketchup::Camera`, `product`, `Sketchup::SectionPlane`, `Sketchup::Model`, `Sketchup::Entity`?**
  _High betweenness centrality (0.067) - this node is a cross-community bridge._
- **What connects `Layout::FormattedText::Style` to the rest of the system?**
  _1 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `dialog.js` be split into smaller, more focused modules?**
  _Cohesion score 0.06553128470936691 - nodes in this community are weakly interconnected._
- **Why does `Sketchup::Camera` connect `Sketchup::Camera` to `Sketchup::View`, `VGD::Scenes::SceneTransfer`, `VGD::Scenes::SceneFrame`, `Sketchup`, `.write`?**
  _High betweenness centrality (0.057) - this node is a cross-community bridge._
- **Should `VGD::Scenes::ExportJob` be split into smaller, more focused modules?**
  _Cohesion score 0.07164404223227752 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Scenes::LayoutDoc`, `.dispatch`, `UI`?**
  _High betweenness centrality (0.046) - this node is a cross-community bridge._
- **Should `VGD::Scenes::SceneTransfer` be split into smaller, more focused modules?**
  _Cohesion score 0.06105834464043419 - nodes in this community are weakly interconnected._