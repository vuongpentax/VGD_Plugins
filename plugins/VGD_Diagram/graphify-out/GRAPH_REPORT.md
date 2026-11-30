# Graph Report - VGD_Diagram  (2026-11-30)

## Corpus Check
- 35 files · ~117,300 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 841 nodes · 1914 edges · 49 communities (31 shown, 18 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 233 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ecca1131`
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
- drawTimelineFrame
- VGD
- VGD
- pickAt
- scenes.js
- applyExport
- Quy tắc riêng
- setStatus
- VGD::Diagram::Mp4Export::Job
- Quy tắc riêng
- renderScenes
- segments.js
- FakeModel
- Sketchup
- updatePositions
- setStatus
- shots.js
- setModel
- test_mp4.rb
- loop
- build.sh
- buildWebm
- Sketchup::MeshStub
- Sketchup::FakeModel
- runProbe
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- createView
- Sketchup::Entity
- test_tree.rb
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 126 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 32 edges
4. `renderTimeline()` - 30 edges
5. `drawTimelineFrame()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `exportImages()` - 18 edges
8. `refused()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `setModel()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `reconcile()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/shots.js
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/shots.js
- `Quy tắc riêng` --references--> `inRect()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/timeline.js

## Import Cycles
- None detected.

## Communities (49 total, 18 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup::ComponentInstance, Sketchup::Group, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Group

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
Nodes (37): applyNumbers(), applyOrder(), applyPanels(), checkOrder(), clampPanels(), clockText(), endDrag(), fitText() (+29 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (6): { chromium }, configure(), encodeQueueSize(), failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "drawTimelineFrame"
Cohesion: 0.15
Nodes (21): addArrow(), arrowCount(), cameraDirection(), captureView(), clearArrows(), diagramWarnings(), drawCaption(), drawGuides() (+13 more)

### Community 17 - "pickAt"
Cohesion: 0.11
Nodes (27): bindDrop(), collectItems(), commitModel(), highlight(), hoverPick(), idsOf(), isPartLocked(), itemIndex() (+19 more)

### Community 18 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 20 - "applyExport"
Cohesion: 0.16
Nodes (19): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clamp(), clampSeconds(), clampSize(), defaultExportSettings() (+11 more)

### Community 21 - "Quy tắc riêng"
Cohesion: 0.11
Nodes (41): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+33 more)

### Community 22 - "setStatus"
Cohesion: 0.15
Nodes (25): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+17 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "Quy tắc riêng"
Cohesion: 0.14
Nodes (33): Quy tắc riêng, advanceClock(), advancePlayback(), aimCamera(), bindOrbit(), clearPlaybackArrows(), hasTimeline(), leaveClock() (+25 more)

### Community 25 - "renderScenes"
Cohesion: 0.13
Nodes (24): addShotFromScene(), deleteShot(), findNode(), refreshEyes(), refreshTags(), renderScenes(), renderShotInspector(), scApply() (+16 more)

### Community 26 - "segments.js"
Cohesion: 0.11
Nodes (18): assert, idOf(), ids(), bounceScale(), centroid(), clamp(), ease(), evaluate() (+10 more)

### Community 28 - "Sketchup"
Cohesion: 0.13
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material, Sketchup::Texture

### Community 29 - "updatePositions"
Cohesion: 0.13
Nodes (22): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.21, autoDistanceOf() (+14 more)

### Community 31 - "setStatus"
Cohesion: 0.10
Nodes (34): currentModel(), marqueeFinish(), memberName(), plural(), renderBands(), renderInspector(), renderRuler(), renderShotLane() (+26 more)

### Community 32 - "shots.js"
Cohesion: 0.13
Nodes (23): assert, scenes, add(), cameraOf(), ease(), end(), evaluate(), find() (+15 more)

### Community 33 - "setModel"
Cohesion: 0.13
Nodes (20): addMaterialGroups(), applyAppearance(), applyShot(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors() (+12 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "loop"
Cohesion: 0.19
Nodes (19): addCurrentView(), anyHidden(), captureThumb(), currentCamera(), guideSegments(), hiddenKeyList(), hiddenTagList(), hideActive() (+11 more)

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Sketchup::MeshStub"
Cohesion: 0.13
Nodes (5): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Sketchup::MeshStub

### Community 41 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 42 - "test_scene.rb"
Cohesion: 0.20
Nodes (4): Sketchup::Face, Sketchup::Layer, tagged_group(), tri()

### Community 45 - "createView"
Cohesion: 0.25
Nodes (8): createView(), resize(), savedPanels(), setColumnHidden(), setObjectTab(), setPanelOpen(), setRightTab(), setTlMode()

## Knowledge Gaps
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `dialog.js`, `test_ui.cjs`, `test_mp4mux.cjs`, `drawTimelineFrame`, `pickAt`, `scenes.js`, `applyExport`, `Quy tắc riêng`, `setStatus`, `renderScenes`, `segments.js`, `updatePositions`, `setStatus`, `shots.js`, `setModel`, `test_mp4.rb`, `loop`, `buildWebm`, `runProbe`, `createView`?**
  _High betweenness centrality (0.604) - this node is a cross-community bridge._
- **Are the 125 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 125 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup::MeshStub` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.168) - this node is a cross-community bridge._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06882882882882883 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._
- **Should `dialog.js` be split into smaller, more focused modules?**
  _Cohesion score 0.07716701902748414 - nodes in this community are weakly interconnected._