# Graph Report - VGD_Diagram  (2026-11-30)

## Corpus Check
- 33 files · ~107,958 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 786 nodes · 1772 edges · 46 communities (28 shown, 18 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 204 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f5ca4cd4`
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
- Quy tắc riêng
- VGD
- VGD
- pickAt
- scenes.js
- applyExport
- Quy tắc riêng
- updateLabels
- VGD::Diagram::Mp4Export::Job
- runProbe
- renderScenes
- segments.js
- FakeModel
- Sketchup
- explodedOffset
- segApply
- setModel
- test_mp4.rb
- renderNode
- build.sh
- buildWebm
- Geom::Vector3d
- Sketchup::MeshStub
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- Sketchup::Face
- Sketchup::Texture
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 113 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 30 edges
4. `VGD::Diagram::Tree` - 20 edges
5. `renderTimeline()` - 19 edges
6. `exportImages()` - 18 edges
7. `refused()` - 18 edges
8. `drawTimelineFrame()` - 17 edges
9. `setModel()` - 14 edges
10. `Sketchup` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `inRect()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/timeline.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `setPanelOpen()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `partAtPointer()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (46 total, 18 thin omitted)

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
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "dialog.js"
Cohesion: 0.08
Nodes (39): applyPanels(), bindOrbit(), clampPanels(), createView(), endDrag(), guideSegments(), h264Codecs(), hoverPick() (+31 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.13
Nodes (5): { chromium }, configure(), failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "Quy tắc riêng"
Cohesion: 0.06
Nodes (83): Quy tắc riêng, addArrow(), advanceClock(), advancePlayback(), arrowCount(), cameraDirection(), captureView(), clamp() (+75 more)

### Community 17 - "pickAt"
Cohesion: 0.17
Nodes (17): applyOrder(), bindDrop(), checkOrder(), commitModel(), idsOf(), markEntry(), miniButton(), orderValue() (+9 more)

### Community 18 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 20 - "applyExport"
Cohesion: 0.20
Nodes (14): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+6 more)

### Community 21 - "Quy tắc riêng"
Cohesion: 0.11
Nodes (41): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+33 more)

### Community 22 - "updateLabels"
Cohesion: 0.15
Nodes (15): applyNumbers(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd(), numberedNodes() (+7 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 25 - "renderScenes"
Cohesion: 0.12
Nodes (31): anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), isPartHidden(), loop(), placeCamera() (+23 more)

### Community 26 - "segments.js"
Cohesion: 0.11
Nodes (18): assert, idOf(), ids(), bounceScale(), centroid(), clamp(), ease(), evaluate() (+10 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "explodedOffset"
Cohesion: 0.13
Nodes (22): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.18, autoDistanceOf() (+14 more)

### Community 31 - "segApply"
Cohesion: 0.15
Nodes (23): marqueeFinish(), memberName(), plural(), renderInspector(), segAdd(), segAddStepAt(), segAddStepToEnd(), segApply() (+15 more)

### Community 33 - "setModel"
Cohesion: 0.17
Nodes (15): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors(), fillPartSelect() (+7 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "renderNode"
Cohesion: 0.36
Nodes (9): collectItems(), findNode(), highlight(), itemKeysUnder(), refreshEyes(), renderNode(), setHiddenKeys(), toggleHidden() (+1 more)

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Geom::Vector3d"
Cohesion: 0.25
Nodes (3): Geom, Geom::Transformation, Geom::Vector3d

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

## Knowledge Gaps
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `setModel`, `test_mp4.rb`, `VGD::Diagram::Dialog`, `dialog.js`, `buildWebm`, `test_mp4mux.cjs`, `pickAt`, `scenes.js`, `applyExport`, `Quy tắc riêng`, `updateLabels`, `runProbe`, `renderScenes`, `segments.js`, `explodedOffset`, `segApply`?**
  _High betweenness centrality (0.549) - this node is a cross-community bridge._
- **Are the 112 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `addArrow()`) actually correct?**
  _`Quy tắc riêng` has 112 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05873015873015873 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom::Vector3d` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.173) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06960385042576823 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._