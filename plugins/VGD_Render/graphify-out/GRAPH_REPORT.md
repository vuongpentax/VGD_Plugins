# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 67 files · ~204,323 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1537 nodes · 3370 edges · 85 communities (47 shown, 38 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 373 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7a62a42e`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Render::Dialog
- .initialize
- VGD::Render::ModelExport
- bindOrbit
- test_ui.cjs
- renderInspector
- test_mp4mux.cjs
- smoke.py
- renderNode
- shots.js
- addCurrentView
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- renderTimeline
- render_views.js
- render.js
- timeline.js
- updateTransport
- VGD::Render::RenderMaterials
- FakeModel
- Sketchup
- VGD::Render::GlbWriter
- Sketchup
- Quy tắc riêng
- dialog.js
- applyTimelineOrder
- test_mp4.rb
- VGD::Render::RenderLibrary
- vgd-theme.js
- build.sh
- buildWebm
- test_render_library.rb
- test_scene_send.rb
- .push_live_state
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
- applyExport
- Sketchup::LayerFolder
- Sketchup::Texture
- test_render_ui.cjs
- fake_observers.rb
- FakeDialog
- FakeDialog
- explodedOffset
- VGD Render 0.20.0-beta.10
- menu
- test_compat.cjs
- VGD::Render::LiveSync::EntitiesWatcher
- VGD::Render::LiveSync
- VGD
- VGD::Render::LiveSync::LayersWatcher
- VGD::Render::LiveSync::MaterialsWatcher
- VGD::Render::LiveSync::PagesWatcher
- VGD::Render::LiveSync::UndoWatcher
- VGD::Render::LiveSync::Changes
- Sketchup::Edge
- Sketchup::Texture
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 81 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `build()` - 28 edges
6. `create()` - 24 edges
7. `VGD::Render::Phasing` - 22 edges
8. `Sketchup` - 21 edges
9. `drawTimelineFrame()` - 20 edges
10. `VGD::Render::Tree` - 20 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js
- `Quy tắc riêng` --references--> `reconcile()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/shots.js

## Import Cycles
- None detected.

## Communities (85 total, 38 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

### Community 5 - "VGD::Render::ModelExport"
Cohesion: 0.06
Nodes (12): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+4 more)

### Community 6 - "bindOrbit"
Cohesion: 0.12
Nodes (32): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition(), clamp() (+24 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.12
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderInspector"
Cohesion: 0.08
Nodes (50): applyTiming(), enterEditObjects(), eoMemberIds(), eoSegment(), eoSetGroup(), exitEditObjects(), fillKindSelect(), highlight() (+42 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "renderNode"
Cohesion: 0.11
Nodes (26): applyHinge(), buildPartKeys(), collectItems(), eoKeysOf(), eoParentOf(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+18 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "addCurrentView"
Cohesion: 0.15
Nodes (27): addCurrentView(), anyHidden(), captureThumb(), currentCamera(), findNode(), hiddenKeyList(), hiddenTagList(), miniButton() (+19 more)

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

### Community 21 - "renderTimeline"
Cohesion: 0.09
Nodes (46): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+38 more)

### Community 22 - "render_views.js"
Cohesion: 0.11
Nodes (19): assert, assert, scenes, normalize(), settings(), add(), autoName(), camera() (+11 more)

### Community 23 - "render.js"
Cohesion: 0.06
Nodes (89): Cấu trúc, detectSlots(), loadRender(), loadScript(), setRenderMode(), addMapFiles(), addView(), applyAllMaterials() (+81 more)

### Community 24 - "timeline.js"
Cohesion: 0.07
Nodes (58): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, cleanColor(), cleanCommon(), cleanField() (+50 more)

### Community 25 - "updateTransport"
Cohesion: 0.19
Nodes (20): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+12 more)

### Community 26 - "VGD::Render::RenderMaterials"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderMaterials

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "VGD::Render::GlbWriter"
Cohesion: 0.17
Nodes (4): SampleModel, VGD, VGD::Render, VGD::Render::GlbWriter

### Community 30 - "Sketchup"
Cohesion: 0.10
Nodes (7): Sketchup, Sketchup::Color, Sketchup::ComponentInstance, Sketchup::Group, Sketchup::Layer, Sketchup::Material, Sketchup::Page

### Community 31 - "Quy tắc riêng"
Cohesion: 0.06
Nodes (62): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraDirection(), captureView(), clearArrows() (+54 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (76): addMaterialGroups(), addShotFromScene(), applyAppearance(), applyLights(), applyNumbers(), applyPanels(), blobWorker(), boxUvForBump() (+68 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.17
Nodes (16): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+8 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "VGD::Render::RenderLibrary"
Cohesion: 0.17
Nodes (3): VGD, VGD::Render, VGD::Render::RenderLibrary

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "test_render_library.rb"
Cohesion: 0.15
Nodes (5): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response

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
Nodes (3): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Observable

### Community 55 - "VGD::Render::Phasing"
Cohesion: 0.12
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.10
Nodes (16): base, d, fail, fresh, lin, list, M, ms (+8 more)

### Community 59 - "applyExport"
Cohesion: 0.19
Nodes (15): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+7 more)

### Community 65 - "test_render_ui.cjs"
Cohesion: 0.12
Nodes (8): { chromium }, { execFileSync }, failed, fs, os, path, pngBuffer(), tmp

### Community 67 - "FakeDialog"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 68 - "FakeDialog"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 69 - "explodedOffset"
Cohesion: 0.33
Nodes (12): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+4 more)

### Community 72 - "VGD Render 0.20.0-beta.10"
Cohesion: 0.13
Nodes (13): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+5 more)

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 78 - "VGD::Render::LiveSync"
Cohesion: 0.20
Nodes (4): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::ViewWatcher

## Knowledge Gaps
- **38 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `dialog.js`, `applyTimelineOrder`, `VGD::Render::Dialog`, `explodedOffset`, `bindOrbit`, `test_ui.cjs`, `buildWebm`, `test_mp4mux.cjs`, `renderInspector`, `renderNode`, `shots.js`, `addCurrentView`, `scenes.js`, `segments.js`, `renderTimeline`, `timeline.js`, `updateTransport`, `applyExport`?**
  _High betweenness centrality (0.413) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `.push_live_state` to `VGD::Render::RenderLibrary`, `VGD::Render::Dialog`, `.save_segments`, `VGD`, `VGD::Render::Phasing`?**
  _High betweenness centrality (0.307) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 11 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.12473118279569892 - nodes in this community are weakly interconnected._