# Graph Report - VGD_Diagram  (2026-12-10)

## Corpus Check
- 39 files · ~148,705 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 922 nodes · 2187 edges · 48 communities (32 shown, 16 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 270 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6d78face`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
- VGD::Diagram::Dialog
- setModel
- exportImages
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
- applyExport
- setStatus
- VGD::Diagram::Tree
- timeline.js
- createView
- segments.js
- FakeModel
- Sketchup
- Quy tắc riêng
- layoutLabels
- bindOrbit
- dialog.js
- vgd-theme.js
- test_mp4.rb
- buildWebm
- build.sh
- Geom
- test_scene_send.rb
- poseParts
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- renderNode
- Sketchup::Texture
- Sketchup::ComponentInstance
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 147 edges
2. `VGD::Diagram::Dialog` - 46 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `drawTimelineFrame()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `refused()` - 20 edges
8. `exportImages()` - 18 edges
9. `renderScenes()` - 17 edges
10. `VGD::Diagram::Phasing` - 16 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/segments.js
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/shots.js

## Import Cycles
- None detected.

## Communities (48 total, 16 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Sketchup::Face"
Cohesion: 0.18
Nodes (3): Geom::Vector3d, Sketchup::Face, Sketchup::MeshStub

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.07
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Phasing, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "setModel"
Cohesion: 0.16
Nodes (15): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), disposeSkin(), effectiveColors(), fillPartSelect(), loadSkinTexture() (+7 more)

### Community 5 - "exportImages"
Cohesion: 0.15
Nodes (16): clearArrows(), clearPlaybackArrows(), colorParts(), diagramWarnings(), exportImages(), fitCamera(), orthoCamera(), padNumber() (+8 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderScenes"
Cohesion: 0.12
Nodes (33): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), deleteShot(), hiddenKeyList(), hiddenTagList() (+25 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "updateTransport"
Cohesion: 0.18
Nodes (23): advanceClock(), advancePlayback(), clockText(), eoSetGroup(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead() (+15 more)

### Community 20 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 21 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 22 - "setStatus"
Cohesion: 0.06
Nodes (81): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+73 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "timeline.js"
Cohesion: 0.10
Nodes (44): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+36 more)

### Community 25 - "createView"
Cohesion: 0.20
Nodes (10): createView(), followSelection(), resize(), savedPanels(), setColumnHidden(), setFreeCamera(), setObjectTab(), setPanelOpen() (+2 more)

### Community 26 - "segments.js"
Cohesion: 0.09
Nodes (23): assert, idOf(), ids(), bounceOut(), bounceScale(), centroid(), clamp(), ease() (+15 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "Quy tắc riêng"
Cohesion: 0.11
Nodes (38): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraDirection(), captureView(), clamp() (+30 more)

### Community 30 - "layoutLabels"
Cohesion: 0.60
Nodes (5): fitText(), labelText(), layoutLabels(), layoutSides(), textWidth()

### Community 31 - "bindOrbit"
Cohesion: 0.24
Nodes (11): bindOrbit(), cameraPosition(), dolly(), flyMove(), lookView(), orbitView(), panView(), setNavMode() (+3 more)

### Community 32 - "dialog.js"
Cohesion: 0.07
Nodes (45): applyNumbers(), applyPanels(), applyTiming(), blobWorker(), clampPanels(), commitModel(), endDrag(), eoTagKeys() (+37 more)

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

### Community 41 - "poseParts"
Cohesion: 0.12
Nodes (26): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.41, applyHinge() (+18 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

### Community 45 - "renderNode"
Cohesion: 0.10
Nodes (31): applyOrder(), bindDrop(), checkOrder(), collectItems(), currentModel(), eoKeysOf(), eoMemberIds(), eoParentOf() (+23 more)

## Knowledge Gaps
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `setModel`, `exportImages`, `test_ui.cjs`, `renderScenes`, `test_mp4mux.cjs`, `shots.js`, `updateTransport`, `scenes.js`, `applyExport`, `setStatus`, `timeline.js`, `createView`, `segments.js`, `layoutLabels`, `bindOrbit`, `dialog.js`, `test_mp4.rb`, `buildWebm`, `poseParts`, `renderNode`?**
  _High betweenness centrality (0.556) - this node is a cross-community bridge._
- **Are the 146 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 146 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06653683868873743 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Scene` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._