# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 72 files · ~216,468 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1650 nodes · 3592 edges · 85 communities (53 shown, 32 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 402 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b02a24cd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Render::LiveSync
- VGD::Render::ModelExport
- bindOrbit
- test_ui.cjs
- renderInspector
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
- renderTimeline
- render_views.js
- render.js
- timeline.js
- updateTransport
- VGD::Render::RenderMaterials
- FakeModel
- Sketchup
- test_render_env.cjs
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
- VGD::Render::GlbWriter
- Sketchup::LayerFolder
- Sketchup::Texture
- test_render_ui.cjs
- fake_observers.rb
- FakeDialog
- FakeDialog
- explodedOffset
- applyExport
- .close
- test_compat.cjs
- VGD
- render_materials.js
- Sketchup::Edge
- test_render_env.rb
- VGD::Render::RenderEnv
- VGD::Render::RenderViews
- setRightTab
- test_formats.rb
- Sketchup::ShadowInfo
- Sketchup::ComponentInstance

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 88 edges
3. `setStatus()` - 39 edges
4. `build()` - 37 edges
5. `renderTimeline()` - 35 edges
6. `Cấu trúc` - 26 edges
7. `create()` - 24 edges
8. `Sketchup` - 22 edges
9. `VGD::Render::Phasing` - 22 edges
10. `drawTimelineFrame()` - 20 edges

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

## Communities (85 total, 32 thin omitted)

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
Cohesion: 0.07
Nodes (9): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+1 more)

### Community 6 - "bindOrbit"
Cohesion: 0.12
Nodes (32): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition(), clamp() (+24 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.12
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderInspector"
Cohesion: 0.09
Nodes (40): applyTiming(), enterEditObjects(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), markIntervalPreset(), marqueeFinish() (+32 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "renderNode"
Cohesion: 0.12
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "renderScenes"
Cohesion: 0.13
Nodes (30): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton() (+22 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.23
Nodes (22): add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb(), copyName(), duplicate(), find() (+14 more)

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
Cohesion: 0.08
Nodes (50): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+42 more)

### Community 22 - "render_views.js"
Cohesion: 0.09
Nodes (22): assert, assert, cam(), three(), assert, scenes, normalize(), settings() (+14 more)

### Community 23 - "render.js"
Cohesion: 0.05
Nodes (110): Cấu trúc, loadRender(), loadScript(), setRenderMode(), addMapFiles(), addView(), applyAllMaterials(), applyCamera() (+102 more)

### Community 24 - "timeline.js"
Cohesion: 0.13
Nodes (36): add(), applyMany(), clipOrigin(), copy(), copyMany(), cut(), cutMany(), disassemble() (+28 more)

### Community 25 - "updateTransport"
Cohesion: 0.15
Nodes (27): advanceClock(), advancePlayback(), clockText(), createView(), hasTimeline(), keepLegacyLook(), loop(), orderedParts() (+19 more)

### Community 26 - "VGD::Render::RenderMaterials"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderMaterials

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "test_render_env.cjs"
Cohesion: 0.08
Nodes (22): casesFile, d, E, ex, fail, fs, geo, INPUTS (+14 more)

### Community 30 - "Sketchup"
Cohesion: 0.09
Nodes (7): Sketchup, Sketchup::Color, Sketchup::Group, Sketchup::Layer, Sketchup::Material, Sketchup::Page, Sketchup::Texture

### Community 31 - "Quy tắc riêng"
Cohesion: 0.07
Nodes (57): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraDirection(), captureView(), clearArrows() (+49 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (67): addMaterialGroups(), applyAppearance(), applyLights(), applyNumbers(), applyPanels(), blobWorker(), boxUvForBump(), buildSkin() (+59 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.19
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+6 more)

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
Nodes (4): Sketchup::ComponentDefinition, Sketchup::Entities, Sketchup::Observable, Sketchup::View

### Community 55 - "VGD::Render::Phasing"
Cohesion: 0.14
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.10
Nodes (16): base, d, fail, fresh, lin, list, M, ms (+8 more)

### Community 59 - "VGD::Render::GlbWriter"
Cohesion: 0.17
Nodes (4): SampleModel, VGD, VGD::Render, VGD::Render::GlbWriter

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
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 71 - "applyExport"
Cohesion: 0.19
Nodes (15): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+7 more)

### Community 74 - ".close"
Cohesion: 0.22
Nodes (3): menu(), VGD, VGD::Render

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 83 - "render_materials.js"
Cohesion: 0.08
Nodes (38): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, angles(), clamp01(), clampField() (+30 more)

### Community 87 - "test_render_env.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 88 - "VGD::Render::RenderEnv"
Cohesion: 0.24
Nodes (3): VGD, VGD::Render, VGD::Render::RenderEnv

### Community 90 - "VGD::Render::RenderViews"
Cohesion: 0.29
Nodes (3): VGD, VGD::Render, VGD::Render::RenderViews

### Community 92 - "setRightTab"
Cohesion: 0.29
Nodes (8): deleteShot(), followSelection(), renderShotInspector(), setRightTab(), setTlMode(), shotSelect(), shotSelectedObject(), updateShotButtons()

## Knowledge Gaps
- **32 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `bindOrbit`, `test_ui.cjs`, `renderInspector`, `test_mp4mux.cjs`, `renderNode`, `shots.js`, `renderScenes`, `scenes.js`, `segments.js`, `renderTimeline`, `timeline.js`, `updateTransport`, `dialog.js`, `applyTimelineOrder`, `buildWebm`, `explodedOffset`, `applyExport`, `render_materials.js`, `setRightTab`, `.start_export`?**
  _High betweenness centrality (0.464) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `.push_live_state` to `VGD::Render::RenderLibrary`, `VGD::Render::Dialog`, `.save_segments`, `.close`, `VGD`, `VGD::Render::Phasing`, `.start_export`?**
  _High betweenness centrality (0.341) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 11 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Should `VGD::Render::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.1354723707664884 - nodes in this community are weakly interconnected._