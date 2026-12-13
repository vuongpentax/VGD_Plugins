# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 79 files · ~233,075 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1803 nodes · 3870 edges · 102 communities (66 shown, 36 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 426 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2d183adf`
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
- setStatus
- shots.js
- applyExport
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- renderTimeline
- render_views.js
- VGD::Render::RenderViews
- explodedOffset
- updateTransport
- timeline.js
- FakeModel
- Sketchup
- test_render_env.cjs
- Sketchup
- Quy tắc riêng
- dialog.js
- applyCamera
- test_mp4.rb
- VGD::Render::RenderLibrary
- vgd-theme.js
- build.sh
- buildWebm
- VGD::Render::LightTool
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
- VGD Render 0.20.0-beta.16
- pickMaterialAt
- render.js
- Cấu trúc
- .close
- test_compat.cjs
- VGD::Render::RenderLights
- test_render_lights.cjs
- setMsg
- VGD
- applyEnv
- test_render_lights.rb
- test_light_tool.rb
- render_materials.js
- render_lights.js
- applyQuality
- Sketchup::Edge
- test_render_env.rb
- highlight
- renderLights
- Sketchup
- Geom::Transformation
- Sketchup::Material
- test_formats.rb
- VGD::Render::RenderEnv
- Sketchup::Attributes
- applyTimelineOrder
- Geom
- FakeDialog
- UI
- VGD

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 93 edges
3. `build()` - 45 edges
4. `setStatus()` - 39 edges
5. `Cấu trúc` - 36 edges
6. `renderTimeline()` - 35 edges
7. `create()` - 24 edges
8. `Sketchup` - 23 edges
9. `VGD::Render::Phasing` - 22 edges
10. `Sketchup::Model` - 22 edges

## Surprising Connections (you probably didn't know these)
- `Cấu trúc` --references--> `kelvinRgb()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_lights.js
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

## Communities (102 total, 36 thin omitted)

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
Cohesion: 0.05
Nodes (12): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+4 more)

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

### Community 11 - "setStatus"
Cohesion: 0.11
Nodes (34): diagramWarnings(), disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportImages(), exportMp4(), exportVideo() (+26 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.12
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
Cohesion: 0.07
Nodes (51): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+43 more)

### Community 22 - "render_views.js"
Cohesion: 0.09
Nodes (22): assert, assert, cam(), three(), assert, scenes, normalize(), settings() (+14 more)

### Community 23 - "VGD::Render::RenderViews"
Cohesion: 0.29
Nodes (3): VGD, VGD::Render, VGD::Render::RenderViews

### Community 24 - "explodedOffset"
Cohesion: 0.16
Nodes (22): Lịch sử các bản thử, applyHinge(), applyShot(), autoDistanceOf(), bindExplodeControls(), buildPartKeys(), changeScope(), displayDistance() (+14 more)

### Community 25 - "updateTransport"
Cohesion: 0.17
Nodes (22): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

### Community 26 - "timeline.js"
Cohesion: 0.13
Nodes (36): add(), applyMany(), clipOrigin(), copy(), copyMany(), cut(), cutMany(), disassemble() (+28 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "test_render_env.cjs"
Cohesion: 0.08
Nodes (22): casesFile, d, E, ex, fail, fs, geo, INPUTS (+14 more)

### Community 30 - "Sketchup"
Cohesion: 0.11
Nodes (6): Sketchup, Sketchup::Color, Sketchup::Group, Sketchup::Layer, Sketchup::Page, Sketchup::Texture

### Community 31 - "Quy tắc riêng"
Cohesion: 0.08
Nodes (50): Quy tắc riêng, addArrow(), addCurrentView(), addShotFromScene(), aimCamera(), anyHidden(), arrowCount(), cameraDirection() (+42 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (80): addMaterialGroups(), applyAppearance(), applyLights(), applyNumbers(), applyPanels(), blobWorker(), boxUvForBump(), buildSkin() (+72 more)

### Community 33 - "applyCamera"
Cohesion: 0.22
Nodes (11): applyCamera(), applySketchupCamera(), fitView(), formatValue(), goToPage(), goToView(), navSettingsChanged(), showSpeed() (+3 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "VGD::Render::RenderLibrary"
Cohesion: 0.09
Nodes (8): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, VGD, VGD::Render, VGD::Render::RenderLibrary

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 45 - "test_live_sync.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 51 - "package.json"
Cohesion: 0.16
Nodes (10): out, description, devDependencies, esbuild@0.28.2, three@0.187.0, name, private, type (+2 more)

### Community 53 - "Geom::Vector3d"
Cohesion: 0.23
Nodes (3): Geom, Geom::Point3d, Geom::Vector3d

### Community 54 - "Sketchup::Observable"
Cohesion: 0.15
Nodes (4): Sketchup::Entities, Sketchup::Observable, Sketchup::ShadowInfo, Sketchup::View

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

### Community 69 - "VGD Render 0.20.0-beta.16"
Cohesion: 0.14
Nodes (12): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng, VGD Render 0.20.0-beta.19 (+4 more)

### Community 71 - "pickMaterialAt"
Cohesion: 0.32
Nodes (8): baseOf(), materialsDebug(), pickMaterialAt(), readJson(), readNavSettings(), setPanel(), setTab(), writeJson()

### Community 72 - "render.js"
Cohesion: 0.13
Nodes (32): addMapFiles(), applyAllMaterials(), applyMaps(), applyParams(), canWriteBack(), changeField(), chooseMapFile(), chooseTemplate() (+24 more)

### Community 73 - "Cấu trúc"
Cohesion: 0.15
Nodes (21): Cấu trúc, loadRender(), loadScript(), setRenderMode(), applyPost(), buildInstances(), cacheResources(), disposeModel() (+13 more)

### Community 74 - ".close"
Cohesion: 0.18
Nodes (3): menu(), VGD, VGD::Render

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 76 - "VGD::Render::RenderLights"
Cohesion: 0.24
Nodes (3): VGD, VGD::Render, VGD::Render::RenderLights

### Community 77 - "test_render_lights.cjs"
Cohesion: 0.12
Nodes (12): casesFile, cone, cool, day, fail, fs, INPUTS, L (+4 more)

### Community 78 - "setMsg"
Cohesion: 0.36
Nodes (11): addView(), button(), currentView(), pageItem(), removeView(), renameView(), renderViews(), savedItem() (+3 more)

### Community 80 - "applyEnv"
Cohesion: 0.12
Nodes (28): applyEnv(), applyFog(), applySky(), backgroundColor(), blocked(), build(), changeEnv(), changeSun() (+20 more)

### Community 81 - "test_render_lights.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 82 - "test_light_tool.rb"
Cohesion: 0.20
Nodes (3): FakeCamera, FakeFace, FakeView

### Community 83 - "render_materials.js"
Cohesion: 0.08
Nodes (38): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, angles(), clamp01(), clampField() (+30 more)

### Community 84 - "render_lights.js"
Cohesion: 0.33
Nodes (7): clampField(), defaults(), intensity(), kelvinRgb(), normalize(), ranges(), spotCone()

### Community 85 - "applyQuality"
Cohesion: 0.33
Nodes (7): applyQuality(), eachMaterial(), finishLoad(), refresh(), renderStats(), setAnisotropy(), setLoading()

### Community 87 - "test_render_env.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 88 - "highlight"
Cohesion: 0.15
Nodes (21): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+13 more)

### Community 89 - "renderLights"
Cohesion: 0.33
Nodes (10): applyLight(), changeLight(), clearLights(), lightEntry(), lightSettings(), pickLightAt(), placeLightAt(), rebuildLights() (+2 more)

### Community 90 - "Sketchup"
Cohesion: 0.18
Nodes (3): Sketchup, Sketchup::InputPoint, Sketchup::Model

### Community 94 - "VGD::Render::RenderEnv"
Cohesion: 0.24
Nodes (3): VGD, VGD::Render, VGD::Render::RenderEnv

### Community 96 - "Sketchup::Attributes"
Cohesion: 0.15
Nodes (3): Sketchup::Attributes, Sketchup::ComponentDefinition, Sketchup::ComponentInstance

### Community 97 - "applyTimelineOrder"
Cohesion: 0.21
Nodes (13): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+5 more)

### Community 98 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::BoundingBox, Geom::Point3d, Geom::Vector3d

## Knowledge Gaps
- **36 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `bindOrbit`, `test_ui.cjs`, `renderInspector`, `test_mp4mux.cjs`, `setStatus`, `shots.js`, `applyExport`, `scenes.js`, `segments.js`, `renderTimeline`, `explodedOffset`, `updateTransport`, `timeline.js`, `dialog.js`, `buildWebm`, `render_materials.js`, `highlight`, `.start_export`, `applyTimelineOrder`?**
  _High betweenness centrality (0.481) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `.push_live_state` to `VGD::Render::Dialog`, `VGD::Render::RenderLibrary`, `.save_segments`, `.close`, `VGD::Render::Mp4Export::Job`, `VGD`, `VGD::Render::Phasing`, `.start_export`?**
  _High betweenness centrality (0.395) - this node is a cross-community bridge._
- **Are the 12 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 12 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Why does `Cấu trúc` connect `Cấu trúc` to `dialog.js`, `pickMaterialAt`, `render.js`, `applyEnv`, `render_materials.js`, `render_lights.js`, `renderLights`?**
  _High betweenness centrality (0.174) - this node is a cross-community bridge._