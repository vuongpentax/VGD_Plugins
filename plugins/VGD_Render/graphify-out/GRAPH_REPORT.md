# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 54 files · ~172,293 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1245 nodes · 2759 edges · 68 communities (41 shown, 27 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 299 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c8f97ada`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Render::Dialog
- VGD::Render::LiveSync
- VGD::Render::ModelExport
- bindOrbit
- test_ui.cjs
- openClip
- test_mp4mux.cjs
- smoke.py
- highlight
- shots.js
- renderScenes
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- setStatus
- VGD::Render::Tree
- prepareVideo
- applyExport
- render.js
- timeline.js
- exportImages
- renderInspector
- FakeModel
- Sketchup
- VGD::Render::GlbWriter
- Sketchup
- encodeMp4InBrowser
- dialog.js
- applyTimelineOrder
- test_mp4.rb
- runProbe
- vgd-theme.js
- build.sh
- buildWebm
- Quy tắc riêng
- test_scene_send.rb
- VGD Render 0.20.0-beta.3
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
- Kiểm thử
- Sketchup::Collection
- Sketchup::Camera
- SampleModel
- Sketchup::ComponentInstance
- Sketchup::LayerFolder
- Sketchup::Texture
- Sketchup::Layer
- fake_observers.rb
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 169 edges
2. `VGD::Render::Dialog` - 67 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `VGD::Render::Phasing` - 22 edges
6. `Sketchup` - 20 edges
7. `refused()` - 20 edges
8. `VGD::Render::Tree` - 20 edges
9. `drawTimelineFrame()` - 20 edges
10. `exportImages()` - 19 edges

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

## Communities (68 total, 27 thin omitted)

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

### Community 6 - "bindOrbit"
Cohesion: 0.12
Nodes (33): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition(), clamp() (+25 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.06
Nodes (18): esbuild, fs, path, ui, { chromium }, { execFileSync }, failed, fs (+10 more)

### Community 8 - "openClip"
Cohesion: 0.16
Nodes (21): allSegments(), allShots(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd(), clipRenameStart() (+13 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "highlight"
Cohesion: 0.13
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 13 - "renderScenes"
Cohesion: 0.13
Nodes (30): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton() (+22 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.09
Nodes (28): assert, idOf(), ids(), assert, cam(), three(), add(), angleSame() (+20 more)

### Community 17 - "segments.js"
Cohesion: 0.15
Nodes (20): bounceOut(), bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+12 more)

### Community 18 - "setStatus"
Cohesion: 0.14
Nodes (31): cleanClips(), enterEditObjects(), leaveClock(), marqueeFinish(), plural(), renderBands(), renderRuler(), renderShotLane() (+23 more)

### Community 20 - "VGD::Render::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Render, VGD::Render::Tree

### Community 21 - "prepareVideo"
Cohesion: 0.08
Nodes (50): addMaterialGroups(), advanceClock(), advancePlayback(), applyHinge(), applyShot(), autoDistanceOf(), bindExplodeControls(), buildPartKeys() (+42 more)

### Community 22 - "applyExport"
Cohesion: 0.10
Nodes (26): applyExport(), applyNumbers(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings() (+18 more)

### Community 23 - "render.js"
Cohesion: 0.20
Nodes (19): applySketchupCamera(), build(), buildInstances(), cacheResources(), disposeModel(), finishLoad(), fitShadow(), fitView() (+11 more)

### Community 24 - "timeline.js"
Cohesion: 0.15
Nodes (33): add(), applyMany(), clipOrigin(), copyMany(), cutMany(), disassemble(), disassembleMany(), duplicate() (+25 more)

### Community 25 - "exportImages"
Cohesion: 0.15
Nodes (17): Cấu trúc, diagramWarnings(), exportImages(), fitCamera(), keepLegacyLook(), loadRender(), mp4SendFrame(), orthoCamera() (+9 more)

### Community 26 - "renderInspector"
Cohesion: 0.15
Nodes (21): applyTiming(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), markIntervalPreset(), memberName(), parseSeconds() (+13 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "VGD::Render::GlbWriter"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::GlbWriter

### Community 30 - "Sketchup"
Cohesion: 0.12
Nodes (6): Sketchup, Sketchup::Color, Sketchup::Edge, Sketchup::Group, Sketchup::Material, Sketchup::Texture

### Community 31 - "encodeMp4InBrowser"
Cohesion: 0.17
Nodes (18): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+10 more)

### Community 32 - "dialog.js"
Cohesion: 0.06
Nodes (53): applyAppearance(), applyLights(), applyPanels(), boxUvForBump(), buildSkin(), clampPanels(), colorParts(), deleteShot() (+45 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.19
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), idsOf(), itemIndex(), numberingSegments(), orderValue() (+6 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Quy tắc riêng"
Cohesion: 0.10
Nodes (39): Quy tắc riêng, inRect(), addArrow(), aimCamera(), arrowCount(), cameraDirection(), captureView(), clearArrows() (+31 more)

### Community 41 - "VGD Render 0.20.0-beta.3"
Cohesion: 0.13
Nodes (13): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+5 more)

### Community 45 - "test_live_sync.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 51 - "package.json"
Cohesion: 0.16
Nodes (10): out, description, devDependencies, esbuild@0.28.2, three@0.187.0, name, private, type (+2 more)

### Community 53 - "Geom::Vector3d"
Cohesion: 0.14
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 54 - "Sketchup::Entities"
Cohesion: 0.21
Nodes (4): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Observable, Sketchup::View

### Community 55 - "Kiểm thử"
Cohesion: 0.29
Nodes (7): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, copy(), cut()

## Knowledge Gaps
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Render::Dialog`, `bindOrbit`, `test_ui.cjs`, `openClip`, `test_mp4mux.cjs`, `highlight`, `shots.js`, `renderScenes`, `scenes.js`, `segments.js`, `setStatus`, `prepareVideo`, `applyExport`, `timeline.js`, `exportImages`, `renderInspector`, `encodeMp4InBrowser`, `dialog.js`, `applyTimelineOrder`, `runProbe`, `buildWebm`, `Kiểm thử`?**
  _High betweenness centrality (0.464) - this node is a cross-community bridge._
- **Are the 168 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 168 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.050673854447439354 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::LiveSync` be split into smaller, more focused modules?**
  _Cohesion score 0.06845513413506013 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::ModelExport` be split into smaller, more focused modules?**
  _Cohesion score 0.06901960784313725 - nodes in this community are weakly interconnected._