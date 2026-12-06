# Graph Report - VGD_Scenes  (2026-12-06)

## Corpus Check
- 65 files · ~57,580 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 2, .woff2 2)

## Summary
- 788 nodes · 1367 edges · 60 communities (32 shown, 28 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 48 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `eb87777d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .dispatch
- dialog.js
- VGD::Scenes::ExportJob
- Geom::Vector3d
- VGD::Scenes::SceneTransfer
- UI::HtmlDialog
- VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2
- VGD::Scenes::SectionSet
- Sketchup
- Sketchup::Camera
- UI
- Bàn giao VGD Scenes
- Sketchup
- VGD::Scenes
- package.json
- Sketchup::Entity
- .apply
- VGD::Scenes::FrameTool
- check_ruby27.py
- Sketchup::SectionPlane
- Sketchup::Model
- Sketchup::Page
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
- .entities
- VGD
- ref_path
- RELEASE_NOTES_v1.5.3-beta.3.md
- RELEASE_NOTES_v1.5.3-beta.4.md
- RELEASE_NOTES_v1.6.0.md
- RELEASE_NOTES_v1.6.2.md
- RELEASE_NOTES_v1.6.3-beta.1.md
- test_designer_ortho.cjs
- ortho.js

## God Nodes (most connected - your core abstractions)
1. `VGD::Scenes::SceneStore` - 24 edges
2. `VGD::Scenes::SceneTransfer` - 24 edges
3. `VGD::Scenes` - 23 edges
4. `Bàn giao VGD Scenes` - 21 edges
5. `Geom::Vector3d` - 20 edges
6. `Sketchup` - 20 edges
7. `receive()` - 20 edges
8. `Sketchup::Camera` - 17 edges
9. `VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2` - 17 edges
10. `UI` - 16 edges

## Surprising Connections (you probably didn't know these)
- `wardrobe_model()` --calls--> `product()`  [INFERRED]
  dev/test_dim_bridge.rb → dev/test_engine.rb
- `product()` --calls--> `Sketchup::Definition`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb
- `product()` --calls--> `Sketchup::Entities`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb
- `wardrobe_model()` --calls--> `Sketchup::Model`  [EXTRACTED]
  dev/test_dim_bridge.rb → dev/fixture.rb
- `product()` --calls--> `Geom::Point3d`  [EXTRACTED]
  dev/test_engine.rb → dev/fixture.rb

## Import Cycles
- None detected.

## Communities (60 total, 28 thin omitted)

### Community 0 - ".dispatch"
Cohesion: 0.09
Nodes (8): VGD, VGD::Scenes, VGD::Scenes::SceneFrame, VGD, VGD::Scenes, VGD::Scenes::Geometry, VGD::Scenes::SceneStore, VGD::Scenes::ViewState

### Community 1 - "dialog.js"
Cohesion: 0.07
Nodes (71): addCutRow(), applyCamera(), applyRatioInput(), applySetPreset(), cameraMode(), chipText(), clearTransfer(), closeModal() (+63 more)

### Community 2 - "VGD::Scenes::ExportJob"
Cohesion: 0.07
Nodes (20): Geom, Geom::Bounds2d, Layout, Layout::Document, Layout::Image, Layout::Page, Layout::PageInfo, Layout::Pages (+12 more)

### Community 3 - "Geom::Vector3d"
Cohesion: 0.07
Nodes (7): Geom::BoundingBox, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup::Group, product(), TestScenes

### Community 4 - "VGD::Scenes::SceneTransfer"
Cohesion: 0.17
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::SceneTransfer

### Community 5 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (5): UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 6 - "VGD Scenes 1.6.3-beta.1 — SketchUp 2022–2026.2"
Cohesion: 0.07
Nodes (25): Clipping — thí nghiệm riêng, chưa tích hợp, Bỏ khung xám trước khi gửi SKP (1.2.1), Chuyển góc scene từ A sang B, Cách dùng, Cập nhật view bằng một nút, Dọn gọn và an toàn preview (1.5.2), Giao diện gọn và thao tác scene (1.5.0), Khung tự lưu và camera xem trước (1.3.0) (+17 more)

### Community 7 - "VGD::Scenes::SectionSet"
Cohesion: 0.11
Nodes (7): VGD, VGD::Scenes, VGD::Scenes::ScalePlan, VGD::Scenes::SectionSet, VGD, VGD::Scenes, VGD::Scenes::SheetLayout

### Community 8 - "Sketchup"
Cohesion: 0.08
Nodes (5): Geom, Numeric, Sketchup, Sketchup::FakeModel, SketchupExtension

### Community 9 - "Sketchup::Camera"
Cohesion: 0.10
Nodes (6): VGD, VGD::ScenesClippingLab, Sketchup::Camera, VGD, VGD::Scenes, VGD::Scenes::CameraControl

### Community 10 - "UI"
Cohesion: 0.09
Nodes (3): UI, UI::Command, UI::Toolbar

### Community 11 - "Bàn giao VGD Scenes"
Cohesion: 0.09
Nodes (22): 1.5.0 · Sidebar, preview mặt cắt, thao tác nhiều scene, 1.5.2 · Hợp nhất bản cài 1.5.1, dọn CSS/DOM và preview, 1.6.3-beta.1 · Mỗi view một trang (dàn trang LayOut), Baseline lịch sử 1.2.2, Bàn giao VGD Scenes, Cài và phạm vi bảo vệ, Kiểm tra bản Claude ngày 04/10/2026, Kiểm tra và việc cần tiếp tục (+14 more)

### Community 12 - "Sketchup"
Cohesion: 0.15
Nodes (10): Sketchup, Sketchup::Axes, Sketchup::Drawingelement, Sketchup::Entities, Sketchup::Layer, Sketchup::Layers, Sketchup::ModelObserver, Sketchup::Selection (+2 more)

### Community 13 - "VGD::Scenes"
Cohesion: 0.07
Nodes (9): menu(), VGD, VGD::Scenes, VGD::Scenes::SaveGuard, VGD, VGD::Scenes, VGD::Scenes::SectionPreview, VGD (+1 more)

### Community 14 - "package.json"
Cohesion: 0.16
Nodes (14): devDependencies, playwright@1.58.2, @ruby/3.2-wasm-wasi@2.10.1, @ruby/wasm-wasi@2.10.1, name, private, scripts, test (+6 more)

### Community 16 - ".apply"
Cohesion: 0.16
Nodes (7): VGD, VGD::Dim, VGD::Dim::SmartDim, wardrobe_model(), VGD, VGD::Scenes, VGD::Scenes::DimBridge

### Community 19 - "Sketchup::SectionPlane"
Cohesion: 0.32
Nodes (3): Sketchup::ComponentInstance, Sketchup::Definition, Sketchup::Image

### Community 22 - "test_cleanup_ui.cjs"
Cohesion: 0.22
Nodes (4): {chromium}, fs, path, {pathToFileURL}

### Community 23 - "VGD Scenes"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Scenes, Đóng gói

### Community 24 - "check_ruby.cjs"
Cohesion: 0.25
Nodes (5): fs, localDeps, path, {RubyVM}, {WASI}

### Community 25 - "VGD::Scenes::LayoutDoc"
Cohesion: 0.18
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::LayoutDoc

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
Cohesion: 0.32
Nodes (3): VGD, VGD::Scenes, VGD::Scenes::TitleBlock

### Community 39 - "ref_path"
Cohesion: 0.33
Nodes (3): {chromium}, path, {pathToFileURL}

### Community 56 - "test_designer_ortho.cjs"
Cohesion: 0.22
Nodes (8): assert(), f, isoSet, ortho, path, practical, rect, throws()

### Community 57 - "ortho.js"
Cohesion: 0.47
Nodes (9): finite(), fitScale(), frustum(), modelMm(), objectRect(), pair(), paperMm(), pixelsPerModelMm() (+1 more)

## Knowledge Gaps
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Sketchup` connect `Sketchup` to `VGD::Scenes::ExportJob`, `Geom::Vector3d`, `.entities`, `Sketchup::View`, `Sketchup::Camera`, `Sketchup::Entity`, `Sketchup::SectionPlane`, `Sketchup::Model`, `Sketchup::Page`?**
  _High betweenness centrality (0.080) - this node is a cross-community bridge._
- **Should `.dispatch` be split into smaller, more focused modules?**
  _Cohesion score 0.09465891062929667 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Scenes`?**
  _High betweenness centrality (0.074) - this node is a cross-community bridge._
- **Should `dialog.js` be split into smaller, more focused modules?**
  _Cohesion score 0.06553128470936691 - nodes in this community are weakly interconnected._
- **Why does `Sketchup::Camera` connect `Sketchup::Camera` to `.dispatch`, `Sketchup::View`, `VGD::Scenes::SceneTransfer`, `Sketchup`, `VGD::Scenes`?**
  _High betweenness centrality (0.066) - this node is a cross-community bridge._
- **Should `VGD::Scenes::ExportJob` be split into smaller, more focused modules?**
  _Cohesion score 0.0660377358490566 - nodes in this community are weakly interconnected._
- **Should `Geom::Vector3d` be split into smaller, more focused modules?**
  _Cohesion score 0.0728744939271255 - nodes in this community are weakly interconnected._