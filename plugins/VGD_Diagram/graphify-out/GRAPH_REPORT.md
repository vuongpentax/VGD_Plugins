# Graph Report - VGD_Diagram  (2026-12-01)

## Corpus Check
- 35 files · ~125,423 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 855 nodes · 1965 edges · 45 communities (29 shown, 16 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 255 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e9c8408d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
- VGD::Diagram::Dialog
- setStatus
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
- drawTimelineFrame
- VGD::Diagram::Tree
- Quy tắc riêng
- currentModel
- segments.js
- FakeModel
- Sketchup
- setModel
- applyExport
- Quy tắc riêng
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
1. `Quy tắc riêng` - 137 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 32 edges
4. `renderTimeline()` - 30 edges
5. `drawTimelineFrame()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `refused()` - 20 edges
8. `exportImages()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `setModel()` - 14 edges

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

## Communities (45 total, 16 thin omitted)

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

### Community 4 - "setStatus"
Cohesion: 0.06
Nodes (63): Cấu trúc, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, Cài đặt và tải lại, Cách dùng, Kiểm thử (+55 more)

### Community 5 - "dialog.js"
Cohesion: 0.08
Nodes (39): applyNumbers(), applyPanels(), applyTiming(), blobWorker(), clampPanels(), endDrag(), fitText(), frameEncoderAvailable() (+31 more)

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
Cohesion: 0.19
Nodes (23): add(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr(), fits() (+15 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "updateTransport"
Cohesion: 0.17
Nodes (24): advanceClock(), advancePlayback(), clockText(), hasTimeline(), leaveClock(), orderedParts(), pauseClock(), placePlayhead() (+16 more)

### Community 20 - "scenes.js"
Cohesion: 0.23
Nodes (22): add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb(), copyName(), duplicate(), find() (+14 more)

### Community 21 - "drawTimelineFrame"
Cohesion: 0.11
Nodes (27): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clampSeconds(), clearArrows(), clearPlaybackArrows() (+19 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "Quy tắc riêng"
Cohesion: 0.13
Nodes (39): Kiểm thử, add(), addStep(), applyMany(), clipOrigin(), copy(), copyMany(), cut() (+31 more)

### Community 25 - "currentModel"
Cohesion: 0.09
Nodes (37): applyOrder(), bindDrop(), checkOrder(), collectItems(), commitModel(), currentModel(), findNode(), highlight() (+29 more)

### Community 26 - "segments.js"
Cohesion: 0.06
Nodes (26): assert, idOf(), ids(), assert, cam(), three(), assert, scenes (+18 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "setModel"
Cohesion: 0.17
Nodes (15): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors(), fillPartSelect() (+7 more)

### Community 30 - "applyExport"
Cohesion: 0.21
Nodes (14): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSize(), defaultExportSettings(), hexString(), loadExportSettings() (+6 more)

### Community 31 - "Quy tắc riêng"
Cohesion: 0.09
Nodes (38): Quy tắc riêng, aimCamera(), bindOrbit(), createView(), exportRatio(), guideSegments(), h264Codecs(), hideActive() (+30 more)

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
Cohesion: 0.20
Nodes (18): applyShot(), autoDistanceOf(), bindExplodeControls(), buildPartKeys(), changeScope(), displayDistance(), explodeDirection(), explodeDistance() (+10 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

## Knowledge Gaps
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `test_mp4.rb`, `buildWebm`, `setStatus`, `dialog.js`, `VGD::Diagram::Dialog`, `test_ui.cjs`, `renderScenes`, `test_mp4mux.cjs`, `explodedOffset`, `shots.js`, `updateTransport`, `scenes.js`, `drawTimelineFrame`, `Quy tắc riêng`, `currentModel`, `segments.js`, `setModel`, `applyExport`?**
  _High betweenness centrality (0.564) - this node is a cross-community bridge._
- **Are the 136 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 136 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.106) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06882882882882883 - nodes in this community are weakly interconnected._
- **Should `setStatus` be split into smaller, more focused modules?**
  _Cohesion score 0.055288461538461536 - nodes in this community are weakly interconnected._