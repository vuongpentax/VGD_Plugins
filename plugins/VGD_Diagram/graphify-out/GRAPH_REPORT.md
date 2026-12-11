# Graph Report - VGD_Diagram  (2026-12-11)

## Corpus Check
- 40 files · ~154,930 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 963 nodes · 2303 edges · 50 communities (33 shown, 17 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 289 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `433377dd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup::FakeModel
- UI::HtmlDialog
- Sketchup::MeshStub
- VGD::Diagram::Dialog
- exportImages
- Quy tắc riêng
- VGD::Diagram::Scene
- test_ui.cjs
- highlight
- test_mp4mux.cjs
- smoke.py
- VGD
- shots.js
- VGD
- VGD
- VGD::Diagram::Mp4Export::Job
- prepareVideo
- scenes.js
- buildWebm
- Sketchup::Entity
- VGD::Diagram::Tree
- timeline.js
- setStatus
- segments.js
- FakeModel
- Sketchup
- setRightTab
- test_tree.rb
- applyExport
- dialog.js
- vgd-theme.js
- test_mp4.rb
- cameraPosition
- renderTimeline
- build.sh
- test_scene_send.rb
- VGD Diagram 0.19.0-beta.46
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- updateLabels
- Sketchup
- segLoad
- runProbe
- bindCameraPanel
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 167 edges
2. `VGD::Diagram::Dialog` - 47 edges
3. `setStatus()` - 38 edges
4. `renderTimeline()` - 35 edges
5. `VGD::Diagram::Phasing` - 20 edges
6. `drawTimelineFrame()` - 20 edges
7. `VGD::Diagram::Tree` - 20 edges
8. `refused()` - 20 edges
9. `exportImages()` - 19 edges
10. `clamp()` - 17 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/segments.js
- `Quy tắc riêng` --references--> `reconcile()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/shots.js

## Import Cycles
- None detected.

## Communities (50 total, 17 thin omitted)

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Sketchup::MeshStub"
Cohesion: 0.13
Nodes (5): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup::MeshStub

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.06
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Phasing, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "exportImages"
Cohesion: 0.21
Nodes (13): diagramWarnings(), exportImages(), fitCamera(), orthoCamera(), padNumber(), placeParts(), releaseRenderer(), resetEffects() (+5 more)

### Community 5 - "Quy tắc riêng"
Cohesion: 0.08
Nodes (51): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), bindOrbit(), cameraBasis(), cameraDirection() (+43 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "highlight"
Cohesion: 0.16
Nodes (20): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoTagKeys(), eoToggleNode(), findNode(), highlight() (+12 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "prepareVideo"
Cohesion: 0.19
Nodes (20): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), prepareRenderer() (+12 more)

### Community 20 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 21 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "timeline.js"
Cohesion: 0.11
Nodes (42): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), applyMany() (+34 more)

### Community 25 - "setStatus"
Cohesion: 0.06
Nodes (70): addCurrentView(), addShotFromScene(), allSegments(), allShots(), anyHidden(), captureThumb(), cleanClips(), clipAdd() (+62 more)

### Community 26 - "segments.js"
Cohesion: 0.09
Nodes (23): assert, idOf(), ids(), bounceOut(), bounceScale(), centroid(), clamp(), ease() (+15 more)

### Community 28 - "Sketchup"
Cohesion: 0.13
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material, Sketchup::Texture

### Community 29 - "setRightTab"
Cohesion: 0.14
Nodes (15): createView(), deleteShot(), followSelection(), renderShotInspector(), resize(), savedPanels(), setColumnHidden(), setFreeCamera() (+7 more)

### Community 31 - "applyExport"
Cohesion: 0.13
Nodes (22): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+14 more)

### Community 32 - "dialog.js"
Cohesion: 0.07
Nodes (48): addMaterialGroups(), applyAppearance(), applyLights(), applyPanels(), buildSkin(), clampPanels(), clearParts(), colorParts() (+40 more)

### Community 33 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "cameraPosition"
Cohesion: 0.38
Nodes (12): cameraPosition(), flyMove(), setWalkEye(), walkBlocked(), walkFeet(), walkForward(), walkGroundAt(), walkLand() (+4 more)

### Community 36 - "renderTimeline"
Cohesion: 0.08
Nodes (48): applyTiming(), enterEditObjects(), eoSegment(), eoSetGroup(), eoToggleKeys(), exitEditObjects(), fillKindSelect(), isDismantledTemplate() (+40 more)

### Community 41 - "VGD Diagram 0.19.0-beta.46"
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.20
Nodes (4): Sketchup::Face, Sketchup::Layer, tagged_group(), tri()

### Community 45 - "updateLabels"
Cohesion: 0.22
Nodes (11): applyNumbers(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd(), saveNumberSettings() (+3 more)

### Community 47 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup::ComponentInstance, Sketchup::Group, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Group

### Community 48 - "segLoad"
Cohesion: 0.21
Nodes (13): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+5 more)

### Community 49 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 53 - "bindCameraPanel"
Cohesion: 0.43
Nodes (7): bindCameraPanel(), applyFovInput(), setOpen(), show(), decimal(), setFov(), setMouseSpeed()

## Knowledge Gaps
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `exportImages`, `test_ui.cjs`, `highlight`, `test_mp4mux.cjs`, `shots.js`, `prepareVideo`, `scenes.js`, `buildWebm`, `timeline.js`, `setStatus`, `segments.js`, `setRightTab`, `applyExport`, `dialog.js`, `test_mp4.rb`, `cameraPosition`, `renderTimeline`, `VGD Diagram 0.19.0-beta.46`, `updateLabels`, `segLoad`, `runProbe`, `bindCameraPanel`?**
  _High betweenness centrality (0.598) - this node is a cross-community bridge._
- **Are the 166 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 166 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup::MeshStub` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.150) - this node is a cross-community bridge._
- **Should `Sketchup::MeshStub` be split into smaller, more focused modules?**
  _Cohesion score 0.13333333333333333 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06224899598393574 - nodes in this community are weakly interconnected._
- **Should `Quy tắc riêng` be split into smaller, more focused modules?**
  _Cohesion score 0.07764705882352942 - nodes in this community are weakly interconnected._