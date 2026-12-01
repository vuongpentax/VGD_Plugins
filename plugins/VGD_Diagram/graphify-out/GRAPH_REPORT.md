# Graph Report - VGD_Diagram  (2026-12-01)

## Corpus Check
- 35 files · ~124,750 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 853 nodes · 1957 edges · 47 communities (31 shown, 16 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 253 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `12c82174`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
- VGD::Diagram::Dialog
- renderTimeline
- dialog.js
- VGD::Diagram::Scene
- test_ui.cjs
- renderScenes
- test_mp4mux.cjs
- smoke.py
- VGD
- shots.js
- VGD
- VGD
- VGD::Diagram::Mp4Export::Job
- updateTransport
- scenes.js
- setStatus
- loop
- VGD::Diagram::Tree
- Quy tắc riêng
- currentModel
- segments.js
- FakeModel
- Sketchup
- setModel
- applyExport
- pickAt
- renderNode
- vgd-theme.js
- test_mp4.rb
- buildWebm
- build.sh
- Geom
- explodedOffset
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- Sketchup::Texture
- Entity
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 135 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 32 edges
4. `renderTimeline()` - 30 edges
5. `refused()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `drawTimelineFrame()` - 20 edges
8. `exportImages()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `Sketchup` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/shots.js
- `Quy tắc riêng` --references--> `reconcile()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/shots.js
- `Quy tắc riêng` --references--> `fromAnnexB()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/mp4mux.js
- `Quy tắc riêng` --references--> `cleanTags()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/scenes.js

## Import Cycles
- None detected.

## Communities (47 total, 16 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Sketchup::Face"
Cohesion: 0.18
Nodes (3): Geom::Vector3d, Sketchup::Face, Sketchup::MeshStub

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.07
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Phasing, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "renderTimeline"
Cohesion: 0.10
Nodes (33): applyTiming(), marqueeFinish(), memberName(), parseSeconds(), plural(), renderBands(), renderInspector(), renderRuler() (+25 more)

### Community 5 - "dialog.js"
Cohesion: 0.10
Nodes (29): anyHidden(), applyPanels(), blobWorker(), clampPanels(), deleteShot(), endDrag(), hiddenTagList(), lanePoint() (+21 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (6): { chromium }, configure(), encodeQueueSize(), failed, path, sample

### Community 8 - "renderScenes"
Cohesion: 0.13
Nodes (28): addCurrentView(), addShotFromScene(), captureThumb(), currentCamera(), hiddenKeyList(), placeCamera(), playheadTime(), refreshTags() (+20 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.19
Nodes (23): add(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr(), fits() (+15 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "updateTransport"
Cohesion: 0.13
Nodes (24): advanceClock(), clearPlaybackArrows(), clockText(), hasTimeline(), leaveClock(), onSpace(), orderedParts(), pauseClock() (+16 more)

### Community 20 - "scenes.js"
Cohesion: 0.23
Nodes (22): add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb(), copyName(), duplicate(), find() (+14 more)

### Community 21 - "setStatus"
Cohesion: 0.07
Nodes (52): Cấu trúc, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, addArrow(), applyShot(), arrowCount() (+44 more)

### Community 22 - "loop"
Cohesion: 0.11
Nodes (23): advancePlayback(), applyNumbers(), drawLabels(), fitText(), hideActive(), hideLabel(), isPartHidden(), labelText() (+15 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "Quy tắc riêng"
Cohesion: 0.06
Nodes (75): Kiểm thử, Quy tắc riêng, bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr() (+67 more)

### Community 25 - "currentModel"
Cohesion: 0.14
Nodes (21): applyOrder(), bindDrop(), checkOrder(), commitModel(), currentModel(), itemIndex(), markEntry(), miniButton() (+13 more)

### Community 26 - "segments.js"
Cohesion: 0.08
Nodes (8): assert, idOf(), ids(), assert, cam(), three(), assert, scenes

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "setModel"
Cohesion: 0.14
Nodes (18): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), createView(), disposeSkin(), effectiveColors() (+10 more)

### Community 30 - "applyExport"
Cohesion: 0.21
Nodes (14): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+6 more)

### Community 31 - "pickAt"
Cohesion: 0.21
Nodes (13): bindOrbit(), hoverPick(), isPartLocked(), itemOfPart(), orbitView(), panView(), partAtPointer(), pickAt() (+5 more)

### Community 32 - "renderNode"
Cohesion: 0.29
Nodes (11): collectItems(), findNode(), highlight(), idsOf(), itemKeysUnder(), refreshEyes(), renderNode(), setHiddenKeys() (+3 more)

### Community 33 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Geom"
Cohesion: 0.25
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 41 - "explodedOffset"
Cohesion: 0.13
Nodes (22): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.26, autoDistanceOf() (+14 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

## Knowledge Gaps
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `test_mp4.rb`, `buildWebm`, `renderTimeline`, `dialog.js`, `VGD::Diagram::Dialog`, `test_ui.cjs`, `renderScenes`, `test_mp4mux.cjs`, `explodedOffset`, `shots.js`, `updateTransport`, `scenes.js`, `setStatus`, `loop`, `currentModel`, `setModel`, `applyExport`, `pickAt`?**
  _High betweenness centrality (0.564) - this node is a cross-community bridge._
- **Are the 134 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 134 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.106) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06882882882882883 - nodes in this community are weakly interconnected._
- **Should `renderTimeline` be split into smaller, more focused modules?**
  _Cohesion score 0.10416666666666667 - nodes in this community are weakly interconnected._