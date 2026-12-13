# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 65 files · ~199,663 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1498 nodes · 3293 edges · 89 communities (51 shown, 38 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 368 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3ff72827`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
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
- drawTimelineFrame
- dialog.js
- applyTimelineOrder
- test_mp4.rb
- render_materials.js
- vgd-theme.js
- build.sh
- buildWebm
- setStatus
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
- updateLabels
- explodedOffset
- cameraPosition
- .close
- test_compat.cjs
- VGD::Render::LiveSync::EntitiesWatcher
- VGD::Render::RenderViews
- VGD::Render::LiveSync
- VGD
- VGD::Render::LiveSync::LayersWatcher
- VGD::Render::LiveSync::MaterialsWatcher
- VGD::Render::LiveSync::PagesWatcher
- VGD Render — hướng dẫn cho Claude
- VGD::Render::LiveSync::UndoWatcher
- VGD::Render::LiveSync::Changes
- Sketchup::Edge
- Sketchup::Texture
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 76 edges
3. `setStatus()` - 39 edges
4. `renderTimeline()` - 35 edges
5. `build()` - 27 edges
6. `create()` - 24 edges
7. `VGD::Render::Phasing` - 22 edges
8. `Sketchup` - 21 edges
9. `drawTimelineFrame()` - 20 edges
10. `VGD::Render::Tree` - 20 edges

## Surprising Connections (you probably didn't know these)
- `Kiểm thử` --references--> `imageIds()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_materials.js
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `timingOf()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js
- `Quy tắc riêng` --references--> `totalDuration()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/segments.js

## Import Cycles
- None detected.

## Communities (89 total, 38 thin omitted)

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
Cohesion: 0.07
Nodes (9): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+1 more)

### Community 6 - "bindOrbit"
Cohesion: 0.11
Nodes (30): Quy tắc riêng, inRect(), bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis() (+22 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.12
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderInspector"
Cohesion: 0.10
Nodes (36): applyTiming(), enterEditObjects(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), markIntervalPreset(), marqueeFinish() (+28 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "renderNode"
Cohesion: 0.13
Nodes (25): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+17 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "addCurrentView"
Cohesion: 0.12
Nodes (32): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), hideActive() (+24 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.16
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 17 - "segments.js"
Cohesion: 0.15
Nodes (20): bounceOut(), bounceScale(), centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps() (+12 more)

### Community 18 - "create"
Cohesion: 0.20
Nodes (22): clamp(), create(), apply(), changed(), forward(), lookAt(), onDown(), onKey() (+14 more)

### Community 20 - "VGD::Render::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Render, VGD::Render::Tree

### Community 21 - "renderTimeline"
Cohesion: 0.11
Nodes (31): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+23 more)

### Community 22 - "render_views.js"
Cohesion: 0.07
Nodes (22): assert, idOf(), ids(), assert, assert, scenes, normalize(), settings() (+14 more)

### Community 23 - "render.js"
Cohesion: 0.06
Nodes (82): Cấu trúc, addMapFiles(), addView(), applyAllMaterials(), applyCamera(), applyMaps(), applyParams(), applyQuality() (+74 more)

### Community 24 - "timeline.js"
Cohesion: 0.14
Nodes (36): Kiểm thử, add(), applyMany(), clipOrigin(), copy(), copyMany(), cut(), cutMany() (+28 more)

### Community 25 - "updateTransport"
Cohesion: 0.13
Nodes (30): advanceClock(), advancePlayback(), applyShot(), clockText(), createView(), hasTimeline(), keepLegacyLook(), loop() (+22 more)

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

### Community 31 - "drawTimelineFrame"
Cohesion: 0.10
Nodes (28): addArrow(), aimCamera(), arrowCount(), cameraDirection(), captureView(), clearArrows(), clearPlaybackArrows(), diagramWarnings() (+20 more)

### Community 32 - "dialog.js"
Cohesion: 0.06
Nodes (66): addMaterialGroups(), applyAppearance(), applyLights(), applyNumbers(), applyPanels(), blobWorker(), boxUvForBump(), buildSkin() (+58 more)

### Community 33 - "applyTimelineOrder"
Cohesion: 0.25
Nodes (11): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), renderSteps() (+3 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "render_materials.js"
Cohesion: 0.20
Nodes (18): cleanColor(), cleanCommon(), cleanField(), cleanMaps(), common(), create(), detectSlots(), imageIds() (+10 more)

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "setStatus"
Cohesion: 0.11
Nodes (33): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+25 more)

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
Cohesion: 0.14
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.10
Nodes (16): base, d, fail, fresh, lin, list, M, ms (+8 more)

### Community 59 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 65 - "test_render_ui.cjs"
Cohesion: 0.12
Nodes (8): { chromium }, { execFileSync }, failed, fs, os, path, pngBuffer(), tmp

### Community 67 - "FakeDialog"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 68 - "FakeDialog"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 69 - "updateLabels"
Cohesion: 0.16
Nodes (16): drawLabels(), fitText(), hideLabel(), isPartHidden(), labelText(), layoutLabels(), layoutSides(), leaderEnd() (+8 more)

### Community 72 - "explodedOffset"
Cohesion: 0.09
Nodes (31): Cài đặt và tải lại, Cách dùng, Kiểm thử, Lịch sử các bản thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng (+23 more)

### Community 73 - "cameraPosition"
Cohesion: 0.38
Nodes (12): cameraPosition(), flyMove(), setWalkEye(), walkBlocked(), walkFeet(), walkForward(), walkGroundAt(), walkLand() (+4 more)

### Community 74 - ".close"
Cohesion: 0.20
Nodes (3): menu(), VGD, VGD::Render

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 77 - "VGD::Render::RenderViews"
Cohesion: 0.29
Nodes (3): VGD, VGD::Render, VGD::Render::RenderViews

### Community 78 - "VGD::Render::LiveSync"
Cohesion: 0.20
Nodes (4): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::ViewWatcher

### Community 83 - "VGD Render — hướng dẫn cho Claude"
Cohesion: 0.40
Nodes (4): Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói

## Knowledge Gaps
- **38 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `bindOrbit` to `test_ui.cjs`, `renderInspector`, `test_mp4mux.cjs`, `renderNode`, `shots.js`, `addCurrentView`, `scenes.js`, `segments.js`, `renderTimeline`, `timeline.js`, `updateTransport`, `drawTimelineFrame`, `dialog.js`, `applyTimelineOrder`, `buildWebm`, `setStatus`, `applyExport`, `updateLabels`, `.start_export`, `explodedOffset`, `cameraPosition`, `VGD Render — hướng dẫn cho Claude`?**
  _High betweenness centrality (0.486) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `.push_live_state` to `VGD::Render::Dialog`, `.save_segments`, `.start_export`, `.close`, `VGD`, `VGD::Render::Phasing`?**
  _High betweenness centrality (0.369) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 11 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Why does `Sketchup::Model` connect `Sketchup::Model` to `Sketchup::Observable`, `Sketchup::Camera`, `FakeModel`, `VGD::Render::GlbWriter`, `Sketchup`?**
  _High betweenness centrality (0.131) - this node is a cross-community bridge._