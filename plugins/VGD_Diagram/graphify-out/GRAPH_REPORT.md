# Graph Report - VGD_Diagram  (2026-12-11)

## Corpus Check
- 40 files · ~157,635 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 970 nodes · 2324 edges · 53 communities (36 shown, 17 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 292 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2f58b2b8`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup::FakeModel
- UI::HtmlDialog
- Sketchup::MeshStub
- VGD::Diagram::Dialog
- exportImages
- bindOrbit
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
- renderScenes
- segments.js
- FakeModel
- Sketchup
- setStatus
- test_tree.rb
- applyExport
- dialog.js
- vgd-theme.js
- test_mp4.rb
- renderInspector
- renderTimeline
- build.sh
- Quy tắc riêng
- test_scene_send.rb
- VGD Diagram 0.19.0-beta.46
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- layoutLabels
- encodeMp4InBrowser
- Sketchup
- segLoad
- runProbe
- updateLabels
- drawTimelineFrame
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 170 edges
2. `VGD::Diagram::Dialog` - 47 edges
3. `setStatus()` - 38 edges
4. `renderTimeline()` - 35 edges
5. `VGD::Diagram::Phasing` - 22 edges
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

## Communities (53 total, 17 thin omitted)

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
Cohesion: 0.19
Nodes (14): colorParts(), diagramWarnings(), exportImages(), fitCamera(), orthoCamera(), padNumber(), paintPart(), placeParts() (+6 more)

### Community 5 - "bindOrbit"
Cohesion: 0.10
Nodes (38): applyPanels(), bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition() (+30 more)

### Community 6 - "VGD::Diagram::Scene"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "highlight"
Cohesion: 0.12
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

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
Cohesion: 0.12
Nodes (32): addMaterialGroups(), advanceClock(), advancePlayback(), applyShot(), clearParts(), clockText(), createView(), fillPartSelect() (+24 more)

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
Cohesion: 0.07
Nodes (45): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, assert, idOf() (+37 more)

### Community 25 - "renderScenes"
Cohesion: 0.12
Nodes (32): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), hideActive() (+24 more)

### Community 26 - "segments.js"
Cohesion: 0.15
Nodes (20): bounceOut(), bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+12 more)

### Community 28 - "Sketchup"
Cohesion: 0.13
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material, Sketchup::Texture

### Community 29 - "setStatus"
Cohesion: 0.12
Nodes (30): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+22 more)

### Community 31 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 32 - "dialog.js"
Cohesion: 0.07
Nodes (45): applyAppearance(), applyLights(), applyNumbers(), boxUvForBump(), buildSkin(), decimal(), deleteShot(), disposeSkin() (+37 more)

### Community 33 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "renderInspector"
Cohesion: 0.14
Nodes (24): applyTiming(), eoSetGroup(), exitEditObjects(), fillKindSelect(), highlight(), isDismantledTemplate(), markIntervalPreset(), memberName() (+16 more)

### Community 36 - "renderTimeline"
Cohesion: 0.14
Nodes (24): enterEditObjects(), leaveClock(), marqueeFinish(), plural(), renderBands(), renderRuler(), renderShotLane(), renderTimeline() (+16 more)

### Community 39 - "Quy tắc riêng"
Cohesion: 0.19
Nodes (16): Quy tắc riêng, aimCamera(), flyKey(), frameEncoderAvailable(), h264Codecs(), mp4Suggestions(), onSpace(), pickH264Attempts() (+8 more)

### Community 41 - "VGD Diagram 0.19.0-beta.46"
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.20
Nodes (4): Sketchup::Face, Sketchup::Layer, tagged_group(), tri()

### Community 45 - "layoutLabels"
Cohesion: 0.60
Nodes (5): fitText(), labelText(), layoutLabels(), layoutSides(), textWidth()

### Community 46 - "encodeMp4InBrowser"
Cohesion: 0.23
Nodes (14): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+6 more)

### Community 47 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup::ComponentInstance, Sketchup::Group, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Group

### Community 48 - "segLoad"
Cohesion: 0.21
Nodes (13): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+5 more)

### Community 49 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 50 - "updateLabels"
Cohesion: 0.18
Nodes (13): guideSegments(), hideLabel(), isPartHidden(), leaderEnd(), numberedNodes(), pickPivot(), rebuildLabels(), silhouetteCorners() (+5 more)

### Community 51 - "drawTimelineFrame"
Cohesion: 0.23
Nodes (12): addArrow(), arrowCount(), cameraDirection(), captureView(), clearArrows(), clearPlaybackArrows(), drawCaption(), drawGuides() (+4 more)

## Knowledge Gaps
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `exportImages`, `bindOrbit`, `test_ui.cjs`, `highlight`, `test_mp4mux.cjs`, `shots.js`, `prepareVideo`, `scenes.js`, `buildWebm`, `timeline.js`, `renderScenes`, `segments.js`, `setStatus`, `applyExport`, `dialog.js`, `test_mp4.rb`, `renderInspector`, `renderTimeline`, `VGD Diagram 0.19.0-beta.46`, `layoutLabels`, `encodeMp4InBrowser`, `segLoad`, `runProbe`, `updateLabels`, `drawTimelineFrame`?**
  _High betweenness centrality (0.597) - this node is a cross-community bridge._
- **Are the 169 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 169 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Sketchup::MeshStub` to `VGD::Diagram::Scene`?**
  _High betweenness centrality (0.149) - this node is a cross-community bridge._
- **Should `Sketchup::MeshStub` be split into smaller, more focused modules?**
  _Cohesion score 0.13333333333333333 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0612859097127223 - nodes in this community are weakly interconnected._
- **Should `bindOrbit` be split into smaller, more focused modules?**
  _Cohesion score 0.0953058321479374 - nodes in this community are weakly interconnected._