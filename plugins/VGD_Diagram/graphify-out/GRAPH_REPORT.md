# Graph Report - VGD_Diagram  (2026-12-13)

## Corpus Check
- 51 files · ~166,846 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1140 nodes · 2568 edges · 66 communities (41 shown, 25 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 299 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a0f2d7f5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Diagram::Dialog
- test_anim.cjs
- bindOrbit
- VGD::Diagram::ModelExport
- test_ui.cjs
- send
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
- render.js
- VGD::Diagram::Tree
- timeline.js
- renderScenes
- segments.js
- FakeModel
- Sketchup
- renderTimeline
- Sketchup
- applyExport
- dialog.js
- vgd-theme.js
- test_mp4.rb
- renderInspector
- segApply
- build.sh
- Quy tắc riêng
- test_scene_send.rb
- VGD Diagram 0.20.0-beta.1
- Sketchup::MeshStub
- Sketchup::Entity
- Sketchup::Edge
- VGD::Diagram::GlbWriter
- setStatus
- Sketchup::ComponentInstance
- applyTimelineOrder
- runProbe
- loop
- package.json
- Sketchup::PolygonMesh
- Geom::Transformation
- Sketchup::Entities
- VGD Diagram — hướng dẫn cho Claude
- Geom::Vector3d
- Sketchup::Camera
- SampleModel
- Sketchup::Edge
- onSpace
- Sketchup::LayerFolder
- Sketchup::Texture
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 170 edges
2. `VGD::Diagram::Dialog` - 48 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `VGD::Diagram::Phasing` - 22 edges
6. `refused()` - 20 edges
7. `VGD::Diagram::Tree` - 20 edges
8. `drawTimelineFrame()` - 20 edges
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
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/anim/shots.js

## Import Cycles
- None detected.

## Communities (66 total, 25 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.06
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::Phasing, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+1 more)

### Community 4 - "test_anim.cjs"
Cohesion: 0.08
Nodes (8): assert, idOf(), ids(), assert, cam(), three(), assert, scenes

### Community 5 - "bindOrbit"
Cohesion: 0.12
Nodes (32): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition(), clamp() (+24 more)

### Community 6 - "VGD::Diagram::ModelExport"
Cohesion: 0.07
Nodes (9): VGD, VGD::Diagram, VGD::Diagram::ModelExport, VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram (+1 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.06
Nodes (18): esbuild, fs, path, ui, { chromium }, { execFileSync }, failed, fs (+10 more)

### Community 8 - "send"
Cohesion: 0.11
Nodes (29): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+21 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 17 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 18 - "prepareVideo"
Cohesion: 0.19
Nodes (22): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

### Community 20 - "scenes.js"
Cohesion: 0.23
Nodes (22): add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb(), copyName(), duplicate(), find() (+14 more)

### Community 21 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 22 - "render.js"
Cohesion: 0.22
Nodes (17): applySketchupCamera(), build(), buildInstances(), disposeModel(), finishLoad(), fitShadow(), fitView(), loop() (+9 more)

### Community 23 - "VGD::Diagram::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 24 - "timeline.js"
Cohesion: 0.13
Nodes (37): Kiểm thử, add(), applyMany(), clipOrigin(), copy(), copyMany(), cut(), cutMany() (+29 more)

### Community 25 - "renderScenes"
Cohesion: 0.15
Nodes (27): addCurrentView(), addShotFromScene(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton(), placeCamera() (+19 more)

### Community 26 - "segments.js"
Cohesion: 0.15
Nodes (20): bounceOut(), bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+12 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "renderTimeline"
Cohesion: 0.13
Nodes (29): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+21 more)

### Community 30 - "Sketchup"
Cohesion: 0.12
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentInstance, Sketchup::Group, Sketchup::Layer, Sketchup::Material, Sketchup::Texture

### Community 31 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 32 - "dialog.js"
Cohesion: 0.06
Nodes (61): addMaterialGroups(), applyAppearance(), applyLights(), applyPanels(), boxUvForBump(), buildSkin(), clampPanels(), clearParts() (+53 more)

### Community 33 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "renderInspector"
Cohesion: 0.16
Nodes (18): applyTiming(), enterEditObjects(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), markIntervalPreset(), parseSeconds() (+10 more)

### Community 36 - "segApply"
Cohesion: 0.15
Nodes (23): marqueeFinish(), memberName(), plural(), renderMemberOrder(), segAdd(), segApply(), segCommit(), segCopy() (+15 more)

### Community 39 - "Quy tắc riêng"
Cohesion: 0.08
Nodes (46): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraDirection(), captureView(), clearArrows() (+38 more)

### Community 41 - "VGD Diagram 0.20.0-beta.1"
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 45 - "VGD::Diagram::GlbWriter"
Cohesion: 0.27
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::GlbWriter

### Community 46 - "setStatus"
Cohesion: 0.35
Nodes (13): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+5 more)

### Community 48 - "applyTimelineOrder"
Cohesion: 0.21
Nodes (12): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+4 more)

### Community 49 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 50 - "loop"
Cohesion: 0.12
Nodes (22): anyHidden(), applyNumbers(), fitText(), hideActive(), hideLabel(), isPartHidden(), labelText(), layoutLabels() (+14 more)

### Community 51 - "package.json"
Cohesion: 0.16
Nodes (10): out, description, devDependencies, esbuild@0.28.2, three@0.187.0, name, private, type (+2 more)

### Community 53 - "Geom::Transformation"
Cohesion: 0.20
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 54 - "Sketchup::Entities"
Cohesion: 0.20
Nodes (4): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Model, Sketchup::View

### Community 55 - "VGD Diagram — hướng dẫn cho Claude"
Cohesion: 0.25
Nodes (7): Cấu trúc, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, loadRender(), setRenderMode()

### Community 62 - "onSpace"
Cohesion: 0.50
Nodes (4): flyKey(), onSpace(), textEntry(), typingTarget()

## Knowledge Gaps
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `bindOrbit`, `test_ui.cjs`, `send`, `test_mp4mux.cjs`, `shots.js`, `prepareVideo`, `scenes.js`, `buildWebm`, `timeline.js`, `renderScenes`, `segments.js`, `renderTimeline`, `applyExport`, `dialog.js`, `test_mp4.rb`, `renderInspector`, `segApply`, `VGD Diagram 0.20.0-beta.1`, `setStatus`, `applyTimelineOrder`, `runProbe`, `loop`, `VGD Diagram — hướng dẫn cho Claude`, `onSpace`?**
  _High betweenness centrality (0.496) - this node is a cross-community bridge._
- **Are the 169 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 169 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.060678962844159315 - nodes in this community are weakly interconnected._
- **Should `test_anim.cjs` be split into smaller, more focused modules?**
  _Cohesion score 0.08307692307692308 - nodes in this community are weakly interconnected._
- **Should `bindOrbit` be split into smaller, more focused modules?**
  _Cohesion score 0.12298387096774194 - nodes in this community are weakly interconnected._