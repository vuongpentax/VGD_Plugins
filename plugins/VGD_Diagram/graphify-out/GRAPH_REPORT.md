# Graph Report - VGD_Diagram  (2026-12-01)

## Corpus Check
- 35 files · ~123,983 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 853 nodes · 1955 edges · 50 communities (33 shown, 17 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 251 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `1b4bc03f`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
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
- updatePositions
- VGD::Diagram::Mp4Export::Job
- Quy tắc riêng
- VGD::Diagram::Tree
- segments.js
- FakeModel
- Sketchup
- explodedOffset
- renderTimeline
- shots.js
- setModel
- test_mp4.rb
- renderScenes
- build.sh
- buildWebm
- Geom
- loop
- VGD Diagram 0.19.0-beta.24
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- pickAt
- Sketchup::Texture
- Entity
- layoutLabels
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 135 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 32 edges
4. `renderTimeline()` - 30 edges
5. `drawTimelineFrame()` - 20 edges
6. `refused()` - 20 edges
7. `VGD::Diagram::Tree` - 20 edges
8. `exportImages()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `setModel()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Trạng thái` --references--> `poseParts()`  [INFERRED]
  README.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `inRect()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/timeline.js

## Import Cycles
- None detected.

## Communities (50 total, 17 thin omitted)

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
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "dialog.js"
Cohesion: 0.06
Nodes (46): applyNumbers(), applyPanels(), applyTiming(), blobWorker(), clampPanels(), clockText(), createView(), endDrag() (+38 more)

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
Cohesion: 0.13
Nodes (25): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows(), diagramWarnings() (+17 more)

### Community 17 - "pickAt"
Cohesion: 0.12
Nodes (27): applyOrder(), bindDrop(), checkOrder(), collectItems(), commitModel(), currentModel(), findNode(), highlight() (+19 more)

### Community 18 - "scenes.js"
Cohesion: 0.23
Nodes (22): add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb(), copyName(), duplicate(), find() (+14 more)

### Community 20 - "applyExport"
Cohesion: 0.18
Nodes (17): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+9 more)

### Community 21 - "Quy tắc riêng"
Cohesion: 0.10
Nodes (44): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, add(), addStep() (+36 more)

### Community 22 - "updatePositions"
Cohesion: 0.25
Nodes (9): applyShot(), buildPartKeys(), keyOfPart(), partT(), poseParts(), resetEffects(), restoreParts(), timelineStates() (+1 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "Quy tắc riêng"
Cohesion: 0.20
Nodes (25): Quy tắc riêng, advanceClock(), advancePlayback(), aimCamera(), hasTimeline(), leaveClock(), onSpace(), orderedParts() (+17 more)

### Community 25 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 26 - "segments.js"
Cohesion: 0.06
Nodes (26): assert, idOf(), ids(), assert, cam(), three(), assert, scenes (+18 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "explodedOffset"
Cohesion: 0.36
Nodes (11): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+3 more)

### Community 31 - "renderTimeline"
Cohesion: 0.09
Nodes (48): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+40 more)

### Community 32 - "shots.js"
Cohesion: 0.19
Nodes (23): add(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr(), fits() (+15 more)

### Community 33 - "setModel"
Cohesion: 0.17
Nodes (15): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors(), fillPartSelect() (+7 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "renderScenes"
Cohesion: 0.12
Nodes (33): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), deleteShot(), hiddenKeyList(), hiddenTagList() (+25 more)

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Geom"
Cohesion: 0.25
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 40 - "loop"
Cohesion: 0.15
Nodes (17): guideSegments(), hideActive(), hideLabel(), isPartHidden(), leaderEnd(), loop(), numberedNodes(), placeCamera() (+9 more)

### Community 41 - "VGD Diagram 0.19.0-beta.24"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.24

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

### Community 45 - "pickAt"
Cohesion: 0.16
Nodes (16): bindOrbit(), hoverPick(), idsOf(), isPartLocked(), itemIndex(), itemOfPart(), orbitView(), panView() (+8 more)

### Community 48 - "layoutLabels"
Cohesion: 0.60
Nodes (5): fitText(), labelText(), layoutLabels(), layoutSides(), textWidth()

## Knowledge Gaps
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `dialog.js`, `test_ui.cjs`, `test_mp4mux.cjs`, `drawTimelineFrame`, `pickAt`, `scenes.js`, `applyExport`, `Quy tắc riêng`, `updatePositions`, `segments.js`, `explodedOffset`, `renderTimeline`, `shots.js`, `setModel`, `test_mp4.rb`, `renderScenes`, `buildWebm`, `loop`, `pickAt`, `layoutLabels`?**
  _High betweenness centrality (0.610) - this node is a cross-community bridge._
- **Are the 134 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 134 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.166) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06882882882882883 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._