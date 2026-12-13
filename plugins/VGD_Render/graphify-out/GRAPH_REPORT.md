# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 55 files · ~176,436 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1284 nodes · 2853 edges · 67 communities (40 shown, 27 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 317 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `95279d5a`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Render::Dialog
- VGD::Render::LiveSync
- VGD::Render::ModelExport
- clamp
- test_ui.cjs
- renderTimeline
- test_mp4mux.cjs
- smoke.py
- renderNode
- shots.js
- renderScenes
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- VGD Render 0.20.0-beta.4
- setModel
- render.js
- timeline.js
- updateTransport
- renderInspector
- FakeModel
- Sketchup
- VGD::Render::GlbWriter
- Sketchup
- setStatus
- dialog.js
- applyTimelineOrder
- test_mp4.rb
- runProbe
- vgd-theme.js
- build.sh
- buildWebm
- Quy tắc riêng
- test_scene_send.rb
- Geom::Transformation
- Sketchup::MeshStub
- Sketchup::Entity
- Sketchup::Edge
- test_live_sync.rb
- VGD
- Sketchup::ComponentInstance
- VGD
- VGD
- package.json
- Sketchup::PolygonMesh
- Geom::Vector3d
- Sketchup::Entities
- VGD Render — hướng dẫn cho Claude
- Sketchup::Collection
- Sketchup::Camera
- SampleModel
- Sketchup::Edge
- Sketchup::LayerFolder
- Sketchup::Texture
- fake_observers.rb
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 67 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `create()` - 24 edges
6. `VGD::Render::Phasing` - 22 edges
7. `Sketchup` - 20 edges
8. `refused()` - 20 edges
9. `VGD::Render::Tree` - 20 edges
10. `drawTimelineFrame()` - 20 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/shots.js

## Import Cycles
- None detected.

## Communities (67 total, 27 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 3 - "VGD::Render::Dialog"
Cohesion: 0.05
Nodes (9): VGD, VGD::Render, VGD::Render::Phasing, menu(), VGD, VGD::Render, VGD, VGD::Render (+1 more)

### Community 4 - "VGD::Render::LiveSync"
Cohesion: 0.07
Nodes (10): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::Changes, VGD::Render::LiveSync::DefinitionsWatcher, VGD::Render::LiveSync::EntitiesWatcher, VGD::Render::LiveSync::LayersWatcher, VGD::Render::LiveSync::MaterialsWatcher (+2 more)

### Community 5 - "VGD::Render::ModelExport"
Cohesion: 0.07
Nodes (9): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+1 more)

### Community 6 - "clamp"
Cohesion: 0.10
Nodes (38): applyExport(), bindCameraPanel(), applyFovInput(), setOpen(), show(), bindSeconds(), cameraPosition(), changeFrameAspect() (+30 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.06
Nodes (18): esbuild, fs, path, ui, { chromium }, { execFileSync }, failed, fs (+10 more)

### Community 8 - "renderTimeline"
Cohesion: 0.12
Nodes (29): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+21 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "renderNode"
Cohesion: 0.12
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 13 - "renderScenes"
Cohesion: 0.14
Nodes (28): addCurrentView(), addShotFromScene(), anyHidden(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton(), playheadTime() (+20 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 17 - "segments.js"
Cohesion: 0.09
Nodes (23): assert, idOf(), ids(), bounceOut(), bounceScale(), centroid(), clamp(), ease() (+15 more)

### Community 18 - "create"
Cohesion: 0.20
Nodes (22): clamp(), create(), apply(), changed(), forward(), lookAt(), onDown(), onKey() (+14 more)

### Community 20 - "VGD::Render::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Render, VGD::Render::Tree

### Community 21 - "VGD Render 0.20.0-beta.4"
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 22 - "setModel"
Cohesion: 0.13
Nodes (22): addMaterialGroups(), applyAppearance(), boxUvForBump(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors() (+14 more)

### Community 23 - "render.js"
Cohesion: 0.13
Nodes (32): applySketchupCamera(), blocked(), build(), buildInstances(), cacheResources(), disposeModel(), finishLoad(), fitShadow() (+24 more)

### Community 24 - "timeline.js"
Cohesion: 0.13
Nodes (37): Kiểm thử, add(), applyMany(), clipOrigin(), copy(), copyMany(), cut(), cutMany() (+29 more)

### Community 25 - "updateTransport"
Cohesion: 0.26
Nodes (15): advanceClock(), advancePlayback(), clockText(), hasTimeline(), pauseClock(), placePlayhead(), seek(), seekAt() (+7 more)

### Community 26 - "renderInspector"
Cohesion: 0.09
Nodes (41): applyTiming(), enterEditObjects(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), leaveClock(), markIntervalPreset() (+33 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "VGD::Render::GlbWriter"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::GlbWriter

### Community 30 - "Sketchup"
Cohesion: 0.11
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentInstance, Sketchup::Group, Sketchup::Layer, Sketchup::Material, Sketchup::Texture

### Community 31 - "setStatus"
Cohesion: 0.12
Nodes (32): Cấu trúc, disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4() (+24 more)

### Community 32 - "dialog.js"
Cohesion: 0.07
Nodes (51): applyLights(), applyNumbers(), applyPanels(), clampPanels(), createView(), decimal(), deleteShot(), endDrag() (+43 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.19
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+6 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "runProbe"
Cohesion: 0.28
Nodes (8): blobWorker(), probeEncoder(), probeFetch(), probeWasm(), probeWorker(), runProbe(), withTimeout(), yesNo()

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Quy tắc riêng"
Cohesion: 0.06
Nodes (66): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), bindOrbit(), cameraBasis(), cameraDirection() (+58 more)

### Community 45 - "test_live_sync.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 51 - "package.json"
Cohesion: 0.16
Nodes (10): out, description, devDependencies, esbuild@0.28.2, three@0.187.0, name, private, type (+2 more)

### Community 53 - "Geom::Vector3d"
Cohesion: 0.21
Nodes (3): Geom, Geom::Point3d, Geom::Vector3d

### Community 54 - "Sketchup::Entities"
Cohesion: 0.21
Nodes (4): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Observable, Sketchup::View

### Community 55 - "VGD Render — hướng dẫn cho Claude"
Cohesion: 0.40
Nodes (4): Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói

## Knowledge Gaps
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Render::Dialog`, `clamp`, `test_ui.cjs`, `renderTimeline`, `test_mp4mux.cjs`, `renderNode`, `shots.js`, `renderScenes`, `scenes.js`, `segments.js`, `VGD Render 0.20.0-beta.4`, `setModel`, `timeline.js`, `updateTransport`, `renderInspector`, `setStatus`, `dialog.js`, `applyTimelineOrder`, `runProbe`, `buildWebm`, `VGD Render — hướng dẫn cho Claude`?**
  _High betweenness centrality (0.460) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Are the 14 inferred relationships involving `create()` (e.g. with `render_camera.js` and `apply()`) actually correct?**
  _`create()` has 14 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.050673854447439354 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::LiveSync` be split into smaller, more focused modules?**
  _Cohesion score 0.06845513413506013 - nodes in this community are weakly interconnected._