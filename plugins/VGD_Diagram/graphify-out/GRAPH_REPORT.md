# Graph Report - VGD_Diagram  (2026-12-10)

## Corpus Check
- 40 files · ~150,939 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 943 nodes · 2241 edges · 56 communities (40 shown, 16 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 281 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7a75db07`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::Face
- VGD::Diagram::Dialog
- renderInspector
- drawTimelineFrame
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
- exportImages
- scenes.js
- encodeMp4InBrowser
- setStatus
- VGD::Diagram::Tree
- timeline.js
- scApply
- segments.js
- FakeModel
- Sketchup
- Quy tắc riêng
- explodedOffset
- applyExport
- dialog.js
- vgd-theme.js
- test_mp4.rb
- cameraPosition
- renderTimeline
- build.sh
- Geom
- test_scene_send.rb
- VGD Diagram 0.19.0-beta.44
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- updateLabels
- Sketchup::Texture
- Sketchup::ComponentInstance
- segLoad
- runProbe
- bindOrbit
- updatePositions
- isPartHidden
- bindCameraPanel
- clampPanels
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 160 edges
2. `VGD::Diagram::Dialog` - 46 edges
3. `setStatus()` - 38 edges
4. `renderTimeline()` - 35 edges
5. `drawTimelineFrame()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `refused()` - 20 edges
8. `exportImages()` - 18 edges
9. `bindOrbit()` - 17 edges
10. `renderScenes()` - 17 edges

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

## Communities (56 total, 16 thin omitted)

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

### Community 4 - "renderInspector"
Cohesion: 0.15
Nodes (20): applyTiming(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), markIntervalPreset(), memberName(), parseSeconds() (+12 more)

### Community 5 - "drawTimelineFrame"
Cohesion: 0.21
Nodes (14): addArrow(), arrowCount(), cameraDirection(), captureView(), clamp(), clearArrows(), clearPlaybackArrows(), drawCaption() (+6 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "highlight"
Cohesion: 0.12
Nodes (26): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+18 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "exportImages"
Cohesion: 0.07
Nodes (49): addMaterialGroups(), advanceClock(), advancePlayback(), applyAppearance(), buildSkin(), clearParts(), clockText(), colorParts() (+41 more)

### Community 20 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 21 - "encodeMp4InBrowser"
Cohesion: 0.12
Nodes (28): buildWebm(), closeCluster(), concatBytes(), disposeVideo(), ebml(), ebmlFloat(), ebmlText(), ebmlUint() (+20 more)

### Community 22 - "setStatus"
Cohesion: 0.18
Nodes (28): allSegments(), allShots(), clipAdd(), clipDelete(), clipFind(), clipRenameEnd(), clipsChanged(), ensureClips() (+20 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "timeline.js"
Cohesion: 0.07
Nodes (45): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, assert, idOf() (+37 more)

### Community 25 - "scApply"
Cohesion: 0.15
Nodes (24): addCurrentView(), addShotFromScene(), anyHidden(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton(), playheadTime() (+16 more)

### Community 26 - "segments.js"
Cohesion: 0.15
Nodes (20): bounceOut(), bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+12 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "Quy tắc riêng"
Cohesion: 0.17
Nodes (20): Quy tắc riêng, aimCamera(), captureThumb(), createView(), exportRatio(), flyKey(), hideActive(), imageSize() (+12 more)

### Community 30 - "explodedOffset"
Cohesion: 0.33
Nodes (12): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+4 more)

### Community 31 - "applyExport"
Cohesion: 0.19
Nodes (15): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+7 more)

### Community 32 - "dialog.js"
Cohesion: 0.08
Nodes (30): cleanClips(), clipMenuArm(), clipRenameStart(), deleteShot(), endDrag(), followSelection(), freeClipName(), lanePoint() (+22 more)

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
Cohesion: 0.17
Nodes (20): enterEditObjects(), marqueeFinish(), plural(), segAdd(), segApply(), segCommit(), segCopy(), segCreateFromTemplate() (+12 more)

### Community 39 - "Geom"
Cohesion: 0.25
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 41 - "VGD Diagram 0.19.0-beta.44"
Cohesion: 0.13
Nodes (13): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+5 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

### Community 45 - "updateLabels"
Cohesion: 0.22
Nodes (11): applyNumbers(), fitText(), hideLabel(), labelText(), layoutLabels(), layoutSides(), leaderEnd(), saveNumberSettings() (+3 more)

### Community 48 - "segLoad"
Cohesion: 0.21
Nodes (12): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+4 more)

### Community 49 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 50 - "bindOrbit"
Cohesion: 0.22
Nodes (11): bindOrbit(), cameraBasis(), dolly(), lookView(), orbitAround(), orbitView(), panView(), setNavMode() (+3 more)

### Community 51 - "updatePositions"
Cohesion: 0.31
Nodes (9): applyHinge(), applyShot(), buildPartKeys(), hingeFrame(), keyOfPart(), partT(), poseParts(), timelineStates() (+1 more)

### Community 52 - "isPartHidden"
Cohesion: 0.25
Nodes (9): guideSegments(), isPartHidden(), numberedNodes(), pickPivot(), rebuildLabels(), silhouetteCorners(), svgElement(), toScreen() (+1 more)

### Community 53 - "bindCameraPanel"
Cohesion: 0.50
Nodes (5): bindCameraPanel(), setOpen(), show(), decimal(), setMouseSpeed()

### Community 54 - "clampPanels"
Cohesion: 0.50
Nodes (4): applyPanels(), clampPanels(), loadPanels(), resizeFromKeyboard()

## Knowledge Gaps
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `renderInspector`, `drawTimelineFrame`, `test_ui.cjs`, `highlight`, `test_mp4mux.cjs`, `shots.js`, `exportImages`, `scenes.js`, `encodeMp4InBrowser`, `setStatus`, `timeline.js`, `scApply`, `segments.js`, `explodedOffset`, `applyExport`, `dialog.js`, `test_mp4.rb`, `cameraPosition`, `renderTimeline`, `updateLabels`, `segLoad`, `runProbe`, `bindOrbit`, `updatePositions`, `isPartHidden`, `bindCameraPanel`, `clampPanels`?**
  _High betweenness centrality (0.555) - this node is a cross-community bridge._
- **Are the 159 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 159 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.097) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0658876987990912 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Scene` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._