# Graph Report - VGD_Render  (2026-12-15)

## Corpus Check
- 97 files · ~293,154 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 2250 nodes · 4901 edges · 125 communities (79 shown, 46 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 547 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `face3cf4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- .initialize
- VGD::Render::LiveSync::ModelSwitchWatcher
- bindOrbit
- test_ui.cjs
- renderInspector
- test_mp4mux.cjs
- smoke.py
- renderTimeline
- shots.js
- camera
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- renderLights
- render_output.js
- test_render_scatter.cjs
- explodedOffset
- updateTransport
- FakeModel
- Sketchup
- test_render_env.cjs
- Sketchup
- Quy tắc riêng
- dialog.js
- shot_render_ui.cjs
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
- setStatus
- applyExport
- FakeDialog
- render.js
- .close
- test_compat.cjs
- VGD::Render::RenderLights
- test_render_lights.cjs
- openSession
- render.js
- envSettings
- test_render_lights.rb
- test_light_tool.rb
- timeline.js
- render_lights.js
- build
- Sketchup
- test_render_env.rb
- test_render_library.rb
- VGD::Render::LiveSync::Changes
- Sketchup
- Geom::Transformation
- setMsg
- test_formats.rb
- VGD::Render::RenderEnv
- FakeDialog
- Sketchup::Attributes
- VGD::Render::RenderOutput::Job
- Geom
- highlight
- VGD::Render::RenderMaterials
- VGD::Render::RenderFavorites
- VGD::Render::LiveSync::ViewWatcher
- test_render_assets.rb
- FakeDialog
- UI
- setModel
- render_scatter.js
- VGD
- FakeDialog
- .find
- VGD::Render::LiveSync::SelectionWatcher
- VGD::Render::LiveSync::EntitiesWatcher
- VGD::Render::RenderQueue
- VGD::Render::LiveSync
- VGD::Render::LiveSync::LayersWatcher
- VGD::Render::LiveSync::MaterialsWatcher
- VGD::Render::LiveSync::UndoWatcher
- Sketchup::Selection
- Sketchup::Edge
- Sketchup::Material
- FakeDialog
- applyTimelineOrder
- VGD::Render::ModelExport
- Geom::BoundingBox

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 167 edges
2. `VGD::Render::Dialog` - 126 edges
3. `Cấu trúc` - 118 edges
4. `build()` - 75 edges
5. `setStatus()` - 39 edges
6. `renderTimeline()` - 34 edges
7. `setMsg()` - 28 edges
8. `Sketchup` - 24 edges
9. `create()` - 24 edges
10. `setModel()` - 22 edges

## Surprising Connections (you probably didn't know these)
- `Cấu trúc` --references--> `reveal()`  [INFERRED]
  CLAUDE.md → dev/test_render_ui.cjs
- `Cấu trúc` --references--> `kelvinRgb()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_lights.js
- `Cấu trúc` --references--> `bitrate()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js
- `Cấu trúc` --references--> `chunks()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js
- `Cấu trúc` --references--> `queueSummary()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js

## Import Cycles
- None detected.

## Communities (125 total, 46 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (8): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group, UnitsModel

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.05
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d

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

### Community 11 - "renderTimeline"
Cohesion: 0.07
Nodes (52): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+44 more)

### Community 12 - "shots.js"
Cohesion: 0.12
Nodes (28): assert, scenes, add(), applyMotion(), cameraOf(), ease(), end(), evaluate() (+20 more)

### Community 13 - "camera"
Cohesion: 0.30
Nodes (13): add(), autoName(), cleanName(), find(), isNumber(), nextNumber(), normalize(), normalizeOne() (+5 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.13
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.10
Nodes (29): assert, assert, assert, cam(), three(), normalize(), settings(), add() (+21 more)

### Community 17 - "segments.js"
Cohesion: 0.09
Nodes (23): assert, idOf(), ids(), bounceOut(), bounceScale(), centroid(), clamp(), ease() (+15 more)

### Community 18 - "create"
Cohesion: 0.20
Nodes (22): clamp(), create(), apply(), changed(), forward(), lookAt(), onDown(), onKey() (+14 more)

### Community 20 - "VGD::Render::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Render, VGD::Render::Tree

### Community 21 - "renderLights"
Cohesion: 0.13
Nodes (34): Cấu trúc, applyLight(), askFavorites(), changeLight(), clearLights(), favShown(), libraryGet(), librarySearch() (+26 more)

### Community 22 - "render_output.js"
Cohesion: 0.12
Nodes (19): bitrate(), channel(), chunks(), dimensions(), ease(), find(), halton(), idColor() (+11 more)

### Community 23 - "test_render_scatter.cjs"
Cohesion: 0.10
Nodes (17): again, big, casesFile, fail, flat, fs, INPUTS, n (+9 more)

### Community 24 - "explodedOffset"
Cohesion: 0.14
Nodes (24): Lịch sử các bản thử, applyHinge(), applyShot(), autoDistanceOf(), bindExplodeControls(), buildPartKeys(), changeScope(), displayDistance() (+16 more)

### Community 25 - "updateTransport"
Cohesion: 0.19
Nodes (22): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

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
Cohesion: 0.07
Nodes (60): Quy tắc riêng, addArrow(), addCurrentView(), addShotFromScene(), aimCamera(), anyHidden(), arrowCount(), cameraDirection() (+52 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (76): addMaterialGroups(), applyAppearance(), applyLights(), applyNumbers(), applyPanels(), blobWorker(), boxUvForBump(), buildSkin() (+68 more)

### Community 33 - "shot_render_ui.cjs"
Cohesion: 0.15
Nodes (7): { chromium }, { execFileSync }, fs, gltfBox, os, path, tmp

### Community 34 - "test_mp4.rb"
Cohesion: 0.12
Nodes (3): FakeDialog, Sketchup, UI

### Community 35 - "VGD::Render::RenderLibrary"
Cohesion: 0.14
Nodes (3): VGD, VGD::Render, VGD::Render::RenderLibrary

### Community 36 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 41 - ".push_live_state"
Cohesion: 0.08
Nodes (4): VGD, VGD::Render, VGD::Render::Dialog, VGD::Render::Dialog::EnvWatcher

### Community 45 - "test_live_sync.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 51 - "package.json"
Cohesion: 0.12
Nodes (17): lic(), out, pkg(), version, description, devDependencies, esbuild@0.28.2, three@0.187.0 (+9 more)

### Community 53 - "Geom::Vector3d"
Cohesion: 0.23
Nodes (3): Geom, Geom::Point3d, Geom::Vector3d

### Community 55 - "VGD::Render::Phasing"
Cohesion: 0.08
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.10
Nodes (16): base, d, fail, fresh, lin, list, M, ms (+8 more)

### Community 59 - "VGD::Render::GlbWriter"
Cohesion: 0.17
Nodes (4): SampleModel, VGD, VGD::Render, VGD::Render::GlbWriter

### Community 65 - "test_render_ui.cjs"
Cohesion: 0.12
Nodes (9): { chromium }, { execFileSync }, failed, fs, os, path, pngBuffer(), reveal() (+1 more)

### Community 67 - "FakeDialog"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 68 - "FakeDialog"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 69 - "VGD Render 0.20.0-beta.16"
Cohesion: 0.14
Nodes (12): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng, VGD Render 0.20.0-beta.43 (+4 more)

### Community 70 - "setStatus"
Cohesion: 0.14
Nodes (28): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+20 more)

### Community 71 - "applyExport"
Cohesion: 0.16
Nodes (18): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), exportRatio() (+10 more)

### Community 72 - "FakeDialog"
Cohesion: 0.17
Nodes (3): FakeDialog, Sketchup, UI

### Community 73 - "render.js"
Cohesion: 0.11
Nodes (30): addMapFiles(), applyAllMaterials(), applyMaps(), applyParams(), baseOf(), changeField(), chooseMapFile(), chooseTemplate() (+22 more)

### Community 74 - ".close"
Cohesion: 0.25
Nodes (3): menu(), VGD, VGD::Render

### Community 75 - "test_compat.cjs"
Cohesion: 0.25
Nodes (4): esbuild, fs, path, ui

### Community 76 - "VGD::Render::RenderLights"
Cohesion: 0.09
Nodes (9): VGD, VGD::Render, VGD::Render::RenderAssets, VGD, VGD::Render, VGD::Render::RenderLights, VGD, VGD::Render (+1 more)

### Community 77 - "test_render_lights.cjs"
Cohesion: 0.12
Nodes (12): casesFile, cone, cool, day, fail, fs, INPUTS, L (+4 more)

### Community 78 - "openSession"
Cohesion: 0.11
Nodes (27): aimSun(), applyBounce(), applyProbe(), applyQuality(), bounceDebug(), bounceOn(), drawTile(), dropProbe() (+19 more)

### Community 79 - "render.js"
Cohesion: 0.09
Nodes (39): blobBase64(), boxCorners(), buildInstances(), canFfmpeg(), canvasBase64(), cubeToEquirect(), depthRange(), encodeVideo() (+31 more)

### Community 80 - "envSettings"
Cohesion: 0.14
Nodes (25): camera(), applyEnv(), applyFog(), applyPost(), applySky(), backgroundColor(), changeEnv(), changeSun() (+17 more)

### Community 81 - "test_render_lights.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 82 - "test_light_tool.rb"
Cohesion: 0.20
Nodes (3): FakeCamera, FakeFace, FakeView

### Community 83 - "timeline.js"
Cohesion: 0.05
Nodes (74): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, angles(), clamp01(), clampField() (+66 more)

### Community 84 - "render_lights.js"
Cohesion: 0.33
Nodes (7): clampField(), defaults(), intensity(), kelvinRgb(), normalize(), ranges(), spotCone()

### Community 85 - "build"
Cohesion: 0.10
Nodes (30): askEnv(), askViews(), assetSearch(), blocked(), build(), canWriteBack(), currentTab(), envSlider() (+22 more)

### Community 86 - "Sketchup"
Cohesion: 0.06
Nodes (12): FakeDialog, Sketchup, Sketchup::Box, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Face, Sketchup::FakeModel, Sketchup::Group (+4 more)

### Community 87 - "test_render_env.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 88 - "test_render_library.rb"
Cohesion: 0.14
Nodes (5): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response

### Community 90 - "Sketchup"
Cohesion: 0.18
Nodes (3): Sketchup, Sketchup::InputPoint, Sketchup::Model

### Community 92 - "setMsg"
Cohesion: 0.13
Nodes (36): addToQueue(), addView(), applyCamera(), applySketchupCamera(), beginOut(), button(), cancelOut(), currentView() (+28 more)

### Community 94 - "VGD::Render::RenderEnv"
Cohesion: 0.24
Nodes (3): VGD, VGD::Render, VGD::Render::RenderEnv

### Community 95 - "FakeDialog"
Cohesion: 0.14
Nodes (4): FakeDialog, Sketchup, Sketchup::FakeModel, UI

### Community 96 - "Sketchup::Attributes"
Cohesion: 0.12
Nodes (4): Sketchup::Attributes, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entities

### Community 97 - "VGD::Render::RenderOutput::Job"
Cohesion: 0.25
Nodes (4): VGD, VGD::Render, VGD::Render::RenderOutput, VGD::Render::RenderOutput::Job

### Community 98 - "Geom"
Cohesion: 0.33
Nodes (3): Geom, Geom::Point3d, Geom::Vector3d

### Community 99 - "highlight"
Cohesion: 0.15
Nodes (21): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+13 more)

### Community 100 - "VGD::Render::RenderMaterials"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderMaterials

### Community 101 - "VGD::Render::RenderFavorites"
Cohesion: 0.26
Nodes (3): VGD, VGD::Render, VGD::Render::RenderFavorites

### Community 103 - "test_render_assets.rb"
Cohesion: 0.11
Nodes (6): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, UI

### Community 106 - "setModel"
Cohesion: 0.15
Nodes (26): addScatterItem(), areaTriangles(), assetFailed(), cacheResources(), changeScatter(), clearAssets(), clearScatter(), collectScatter() (+18 more)

### Community 107 - "render_scatter.js"
Cohesion: 0.33
Nodes (7): clampField(), defaults(), items(), normalize(), random(), sample(), size()

### Community 109 - "FakeDialog"
Cohesion: 0.12
Nodes (3): FakeDialog, Sketchup, UI

### Community 110 - ".find"
Cohesion: 0.21
Nodes (3): VGD, VGD::Render, VGD::Render::RenderObjects

### Community 113 - "VGD::Render::RenderQueue"
Cohesion: 0.29
Nodes (3): VGD, VGD::Render, VGD::Render::RenderQueue

### Community 114 - "VGD::Render::LiveSync"
Cohesion: 0.17
Nodes (4): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::PagesWatcher

### Community 124 - "applyTimelineOrder"
Cohesion: 0.19
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+6 more)

### Community 126 - "VGD::Render::ModelExport"
Cohesion: 0.06
Nodes (12): VGD, VGD::Render, VGD::Render::ModelExport, VGD, VGD::Render, VGD::Render::ModelIO, VGD, VGD::Render (+4 more)

## Knowledge Gaps
- **46 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `dialog.js`, `highlight`, `bindOrbit`, `test_ui.cjs`, `applyExport`, `test_mp4mux.cjs`, `buildWebm`, `renderTimeline`, `shots.js`, `setStatus`, `renderInspector`, `scenes.js`, `segments.js`, `timeline.js`, `explodedOffset`, `updateTransport`, `.render_out_pick`, `applyTimelineOrder`?**
  _High betweenness centrality (0.385) - this node is a cross-community bridge._
- **Are the 166 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 166 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `.push_live_state` to `VGD::Render::RenderLibrary`, `VGD::Render::Dialog`, `VGD::Render::RenderFavorites`, `.close`, `.find`, `VGD::Render::Phasing`, `.render_out_pick`?**
  _High betweenness centrality (0.305) - this node is a cross-community bridge._
- **Are the 117 inferred relationships involving `Cấu trúc` (e.g. with `reveal()` and `angles()`) actually correct?**
  _`Cấu trúc` has 117 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05405405405405406 - nodes in this community are weakly interconnected._
- **Why does `Cấu trúc` connect `renderLights` to `dialog.js`, `test_render_ui.cjs`, `setStatus`, `render.js`, `setModel`, `openSession`, `render.js`, `envSettings`, `create`, `timeline.js`, `render_lights.js`, `build`, `render_output.js`, `setMsg`?**
  _High betweenness centrality (0.204) - this node is a cross-community bridge._