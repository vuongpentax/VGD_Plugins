# Graph Report - VGD_Diagram  (2026-12-09)

## Corpus Check
- 39 files · ~135,998 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 875 nodes · 2016 edges · 48 communities (32 shown, 16 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 255 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `12a4074b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
- VGD::Diagram::Dialog
- Quy tắc riêng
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
- renderTimeline
- VGD::Diagram::Tree
- timeline.js
- renderInspector
- segments.js
- FakeModel
- Sketchup
- setModel
- applyExport
- bindOrbit
- loop
- vgd-theme.js
- test_mp4.rb
- buildWebm
- runProbe
- build.sh
- Geom
- test_scene_send.rb
- poseParts
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- Sketchup::Texture
- Sketchup::ComponentInstance
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 137 edges
2. `VGD::Diagram::Dialog` - 45 edges
3. `setStatus()` - 33 edges
4. `renderTimeline()` - 30 edges
5. `refused()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `drawTimelineFrame()` - 20 edges
8. `exportImages()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `Sketchup` - 14 edges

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
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Sketchup::Face"
Cohesion: 0.18
Nodes (3): Geom::Vector3d, Sketchup::Face, Sketchup::MeshStub

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.07
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Phasing, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "Quy tắc riêng"
Cohesion: 0.12
Nodes (39): Quy tắc riêng, aimCamera(), disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportRatio() (+31 more)

### Community 5 - "dialog.js"
Cohesion: 0.07
Nodes (41): applyNumbers(), applyOrder(), applyPanels(), checkOrder(), clampPanels(), commitModel(), createView(), endDrag() (+33 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderScenes"
Cohesion: 0.19
Nodes (22): anyHidden(), currentCamera(), hiddenKeyList(), hiddenTagList(), refreshTags(), renderScenes(), scAdd(), scApply() (+14 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.13
Nodes (25): assert, scenes, add(), cameraOf(), ease(), end(), evaluate(), find() (+17 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "updateTransport"
Cohesion: 0.23
Nodes (17): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), seek() (+9 more)

### Community 20 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 21 - "drawTimelineFrame"
Cohesion: 0.12
Nodes (25): addArrow(), arrowCount(), cameraDirection(), captureView(), clearArrows(), clearPlaybackArrows(), diagramWarnings(), drawCaption() (+17 more)

### Community 22 - "renderTimeline"
Cohesion: 0.10
Nodes (26): addShotFromScene(), currentModel(), deleteShot(), marqueeFinish(), renderBands(), renderRuler(), renderShotInspector(), renderShotLane() (+18 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "timeline.js"
Cohesion: 0.10
Nodes (44): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+36 more)

### Community 25 - "renderInspector"
Cohesion: 0.08
Nodes (40): applyTiming(), bindDrop(), collectItems(), findNode(), highlight(), idsOf(), isDismantledTemplate(), itemKeysUnder() (+32 more)

### Community 26 - "segments.js"
Cohesion: 0.09
Nodes (21): assert, idOf(), ids(), bounceScale(), centroid(), clamp(), ease(), evaluate() (+13 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "setModel"
Cohesion: 0.12
Nodes (21): addMaterialGroups(), applyAppearance(), applyShot(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors() (+13 more)

### Community 30 - "applyExport"
Cohesion: 0.22
Nodes (13): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+5 more)

### Community 31 - "bindOrbit"
Cohesion: 0.13
Nodes (23): bindOrbit(), cameraPosition(), clamp(), dolly(), flyMove(), hoverPick(), isPartLocked(), itemIndex() (+15 more)

### Community 32 - "loop"
Cohesion: 0.17
Nodes (16): addCurrentView(), captureThumb(), hideActive(), hideLabel(), isPartHidden(), leaderEnd(), loop(), numberedNodes() (+8 more)

### Community 33 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 36 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 39 - "Geom"
Cohesion: 0.25
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 41 - "poseParts"
Cohesion: 0.13
Nodes (24): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.35, applyHinge() (+16 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

## Knowledge Gaps
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `dialog.js`, `test_ui.cjs`, `renderScenes`, `test_mp4mux.cjs`, `shots.js`, `updateTransport`, `scenes.js`, `drawTimelineFrame`, `renderTimeline`, `timeline.js`, `renderInspector`, `segments.js`, `setModel`, `applyExport`, `bindOrbit`, `loop`, `test_mp4.rb`, `buildWebm`, `runProbe`, `poseParts`?**
  _High betweenness centrality (0.556) - this node is a cross-community bridge._
- **Are the 136 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 136 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.103) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06698564593301436 - nodes in this community are weakly interconnected._
- **Should `Quy tắc riêng` be split into smaller, more focused modules?**
  _Cohesion score 0.1214574898785425 - nodes in this community are weakly interconnected._