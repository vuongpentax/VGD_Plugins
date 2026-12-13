# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 65 files · ~191,128 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1453 nodes · 3182 edges · 81 communities (50 shown, 31 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 355 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `d65405a0`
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
- renderTimeline
- test_mp4mux.cjs
- smoke.py
- setModel
- shots.js
- addCurrentView
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- VGD Render 0.20.0-beta.7
- render_views.js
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
- Sketchup::Observable
- VGD::Render::Phasing
- Sketchup::Model
- Sketchup::Camera
- test_render_materials.cjs
- Sketchup::Edge
- Sketchup::LayerFolder
- Sketchup::Texture
- test_render_ui.cjs
- fake_observers.rb
- FakeDialog
- FakeDialog
- render_materials.js
- explodedOffset
- VGD::Render::RenderViews
- .close
- test_compat.cjs
- poseParts
- followSelection
- Sketchup::Layer
- VGD
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 73 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `build()` - 24 edges
6. `create()` - 24 edges
7. `VGD::Render::Phasing` - 22 edges
8. `Sketchup` - 21 edges
9. `refused()` - 20 edges
10. `VGD::Render::Tree` - 20 edges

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

## Communities (81 total, 31 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 4 - "VGD::Render::LiveSync"
Cohesion: 0.05
Nodes (12): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::Changes, VGD::Render::LiveSync::DefinitionsWatcher, VGD::Render::LiveSync::EntitiesWatcher, VGD::Render::LiveSync::LayersWatcher, VGD::Render::LiveSync::MaterialsWatcher (+4 more)

### Community 5 - "VGD::Render::ModelExport"
Cohesion: 0.06
Nodes (12): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+4 more)

### Community 6 - "bindOrbit"
Cohesion: 0.21
Nodes (22): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraPosition(), clamp(), dolly() (+14 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.12
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderTimeline"
Cohesion: 0.08
Nodes (47): addShotFromScene(), allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm() (+39 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "setModel"
Cohesion: 0.09
Nodes (32): addMaterialGroups(), applyAppearance(), applyLights(), clearParts(), collectItems(), colorParts(), disposeSkin(), effectiveColors() (+24 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "addCurrentView"
Cohesion: 0.17
Nodes (20): addCurrentView(), anyHidden(), captureThumb(), currentCamera(), findNode(), hiddenKeyList(), hiddenTagList(), itemKeysUnder() (+12 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.16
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

### Community 21 - "VGD Render 0.20.0-beta.7"
Cohesion: 0.14
Nodes (12): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng, VGD Render 0.20.0-beta.7 (+4 more)

### Community 22 - "render_views.js"
Cohesion: 0.11
Nodes (19): assert, assert, scenes, normalize(), settings(), add(), autoName(), camera() (+11 more)

### Community 23 - "render.js"
Cohesion: 0.07
Nodes (72): Cấu trúc, loadRender(), loadScript(), setRenderMode(), addView(), applyAllMaterials(), applyCamera(), applyParams() (+64 more)

### Community 24 - "timeline.js"
Cohesion: 0.11
Nodes (41): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, add(), applyMany(), clipOrigin() (+33 more)

### Community 25 - "updateTransport"
Cohesion: 0.17
Nodes (22): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

### Community 26 - "renderInspector"
Cohesion: 0.08
Nodes (44): applyTiming(), enterEditObjects(), eoSegment(), eoSetGroup(), eoToggleKeys(), exitEditObjects(), fillKindSelect(), isDismantledTemplate() (+36 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "VGD::Render::GlbWriter"
Cohesion: 0.17
Nodes (4): SampleModel, VGD, VGD::Render, VGD::Render::GlbWriter

### Community 30 - "Sketchup"
Cohesion: 0.11
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentInstance, Sketchup::Group, Sketchup::Material, Sketchup::Page, Sketchup::Texture

### Community 31 - "setStatus"
Cohesion: 0.14
Nodes (28): diagramWarnings(), disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportImages(), exportMp4(), exportVideo() (+20 more)

### Community 32 - "dialog.js"
Cohesion: 0.06
Nodes (62): applyExport(), applyNumbers(), applyPanels(), bindSeconds(), boxUvForBump(), buildSkin(), changeFrameAspect(), changeVideoSize() (+54 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.21
Nodes (13): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+5 more)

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
Nodes (60): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraBasis(), cameraDirection(), captureView() (+52 more)

### Community 45 - "test_live_sync.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 51 - "package.json"
Cohesion: 0.16
Nodes (10): out, description, devDependencies, esbuild@0.28.2, three@0.187.0, name, private, type (+2 more)

### Community 53 - "Geom::Vector3d"
Cohesion: 0.14
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 54 - "Sketchup::Observable"
Cohesion: 0.18
Nodes (4): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Observable, Sketchup::View

### Community 55 - "VGD::Render::Phasing"
Cohesion: 0.21
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.13
Nodes (11): base, fail, fresh, lin, list, M, path, r1 (+3 more)

### Community 65 - "test_render_ui.cjs"
Cohesion: 0.13
Nodes (7): { chromium }, { execFileSync }, failed, fs, os, path, tmp

### Community 67 - "FakeDialog"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 68 - "FakeDialog"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 69 - "render_materials.js"
Cohesion: 0.29
Nodes (11): cleanColor(), cleanField(), create(), isNumber(), linear(), materials(), normalize(), normalizeMap() (+3 more)

### Community 72 - "explodedOffset"
Cohesion: 0.33
Nodes (12): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+4 more)

### Community 73 - "VGD::Render::RenderViews"
Cohesion: 0.29
Nodes (3): VGD, VGD::Render, VGD::Render::RenderViews

### Community 74 - ".close"
Cohesion: 0.22
Nodes (3): menu(), VGD, VGD::Render

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 76 - "poseParts"
Cohesion: 0.43
Nodes (7): Lịch sử các bản thử, applyHinge(), buildPartKeys(), hingeFrame(), keyOfPart(), poseParts(), timelineStates()

### Community 77 - "followSelection"
Cohesion: 0.40
Nodes (6): deleteShot(), followSelection(), renderShotInspector(), shotSelect(), shotSelectedObject(), updateShotButtons()

## Knowledge Gaps
- **31 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Render::Dialog`, `bindOrbit`, `test_ui.cjs`, `renderTimeline`, `test_mp4mux.cjs`, `setModel`, `shots.js`, `addCurrentView`, `scenes.js`, `segments.js`, `timeline.js`, `updateTransport`, `renderInspector`, `setStatus`, `dialog.js`, `applyTimelineOrder`, `runProbe`, `buildWebm`, `explodedOffset`, `poseParts`, `followSelection`?**
  _High betweenness centrality (0.423) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `VGD::Render::Dialog` to `.save_segments`, `.push_tree`, `.push_live_state`, `.close`, `VGD`?**
  _High betweenness centrality (0.323) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 11 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Why does `Sketchup::Model` connect `Sketchup::Model` to `Sketchup::Observable`, `FakeModel`, `VGD::Render::GlbWriter`, `Sketchup`?**
  _High betweenness centrality (0.121) - this node is a cross-community bridge._