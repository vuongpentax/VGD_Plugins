# Graph Report - VGD_Render  (2026-12-15)

## Corpus Check
- 102 files · ~328,881 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 2412 nodes · 5379 edges · 146 communities (95 shown, 51 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 629 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6b3a7d7b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Geom
- VGD::Render::Dialog
- .initialize
- VGD::Render::LiveSync::ModelSwitchWatcher
- bindOrbit
- test_ui.cjs
- renderInspector
- test_mp4mux.cjs
- smoke.py
- setStatus
- shots.js
- render_views.js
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
- build
- Cấu trúc
- FakeDialog
- render.js
- VGD::Render
- test_compat.cjs
- VGD::Render::RenderLights
- test_render_lights.cjs
- outReady
- renderScenes
- renderHdriLibrary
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
- setStatus
- VGD::Render::LiveSync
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
- renderOut
- VGD::Render::LiveSync::PagesWatcher
- VGD::Render::LiveSync::LayersWatcher
- VGD::Render::LiveSync::MaterialsWatcher
- VGD::Render::Scene
- VGD::Render::LiveSync::UndoWatcher
- Sketchup::Selection
- test_render_progress.rb
- Sketchup::Material
- Sketchup::Entities
- FakeDialog
- applyTimelineOrder
- loop
- VGD::Render::ModelExport
- Geom::BoundingBox
- render_env.js
- render_materials.js
- test_render_look.cjs
- FakeDialog
- render_look.js
- camera
- VGD
- Kiểm thử
- .close
- VGD::Render::ModelIO
- orderSteps
- VGD::Render::RenderFavorites
- VGD::Render::RenderLook
- VGD::Render::RenderQueue
- VGD::Render::RenderViews
- test_render_views.cjs
- SampleModel

## God Nodes (most connected - your core abstractions)
1. `Cấu trúc` - 171 edges
2. `Quy tắc riêng` - 164 edges
3. `VGD::Render::Dialog` - 134 edges
4. `build()` - 86 edges
5. `setStatus()` - 39 edges
6. `setMsg()` - 34 edges
7. `renderTimeline()` - 34 edges
8. `create()` - 25 edges
9. `envSettings()` - 24 edges
10. `renderOut()` - 24 edges

## Surprising Connections (you probably didn't know these)
- `Cấu trúc` --references--> `reveal()`  [INFERRED]
  CLAUDE.md → dev/test_render_ui.cjs
- `Quy tắc riêng` --references--> `isConfigSupported()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Cấu trúc` --references--> `hdris()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_look.js
- `Cấu trúc` --references--> `bitrate()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js

## Import Cycles
- None detected.

## Communities (146 total, 51 thin omitted)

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

### Community 11 - "setStatus"
Cohesion: 0.09
Nodes (39): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+31 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "render_views.js"
Cohesion: 0.29
Nodes (17): add(), autoName(), cleanName(), find(), isLook(), isNumber(), nextNumber(), normalize() (+9 more)

### Community 14 - "VGD::Render::Mp4Export::Job"
Cohesion: 0.13
Nodes (4): VGD, VGD::Render, VGD::Render::Mp4Export, VGD::Render::Mp4Export::Job

### Community 15 - "scenes.js"
Cohesion: 0.16
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 17 - "segments.js"
Cohesion: 0.09
Nodes (23): assert, idOf(), ids(), bounceOut(), bounceScale(), centroid(), clamp(), ease() (+15 more)

### Community 18 - "create"
Cohesion: 0.19
Nodes (23): clamp(), create(), apply(), changed(), forward(), lookAt(), moving(), onDown() (+15 more)

### Community 20 - "VGD::Render::Tree"
Cohesion: 0.16
Nodes (3): VGD, VGD::Render, VGD::Render::Tree

### Community 21 - "renderLights"
Cohesion: 0.17
Nodes (25): applyLight(), changeLight(), clearLights(), focusObjectAt(), lightEntry(), lightSettings(), markersShown(), markObject() (+17 more)

### Community 22 - "render_output.js"
Cohesion: 0.08
Nodes (28): adaptiveOn(), adaptiveThreshold(), bitrate(), channel(), chunks(), clock(), dimensions(), ease() (+20 more)

### Community 23 - "test_render_scatter.cjs"
Cohesion: 0.10
Nodes (17): again, big, casesFile, fail, flat, fs, INPUTS, n (+9 more)

### Community 24 - "explodedOffset"
Cohesion: 0.16
Nodes (22): Lịch sử các bản thử, applyHinge(), applyShot(), autoDistanceOf(), bindExplodeControls(), buildPartKeys(), changeScope(), displayDistance() (+14 more)

### Community 25 - "updateTransport"
Cohesion: 0.19
Nodes (22): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), playSeconds() (+14 more)

### Community 28 - "Sketchup"
Cohesion: 0.18
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::Layer, Sketchup::Material

### Community 29 - "test_render_env.cjs"
Cohesion: 0.06
Nodes (26): casesFile, cool, d, E, ex, fail, fs, geo (+18 more)

### Community 30 - "Sketchup"
Cohesion: 0.10
Nodes (6): Sketchup, Sketchup::Color, Sketchup::Edge, Sketchup::Group, Sketchup::Layer, Sketchup::Texture

### Community 31 - "Quy tắc riêng"
Cohesion: 0.07
Nodes (53): Quy tắc riêng, addArrow(), aimCamera(), arrowCount(), cameraDirection(), captureView(), clearArrows(), clearPlaybackArrows() (+45 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (83): addMaterialGroups(), applyAppearance(), applyExport(), applyLights(), applyNumbers(), applyPanels(), bindSeconds(), blobWorker() (+75 more)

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
Cohesion: 0.09
Nodes (3): VGD, VGD::Render, VGD::Render::Phasing

### Community 58 - "test_render_materials.cjs"
Cohesion: 0.10
Nodes (16): base, d, fail, fresh, lin, list, M, ms (+8 more)

### Community 59 - "VGD::Render::GlbWriter"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::GlbWriter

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
Nodes (12): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng, VGD Render 0.20.0-beta.55 (+4 more)

### Community 70 - "build"
Cohesion: 0.11
Nodes (31): askEnv(), askFavorites(), askViews(), assetSearch(), bindSplit(), build(), currentTab(), envSlider() (+23 more)

### Community 71 - "Cấu trúc"
Cohesion: 0.12
Nodes (34): Cấu trúc, accKit(), accPut(), applyBounce(), applyProbe(), applyQuality(), bounceDebug(), bounceOn() (+26 more)

### Community 72 - "FakeDialog"
Cohesion: 0.17
Nodes (3): FakeDialog, Sketchup, UI

### Community 73 - "render.js"
Cohesion: 0.09
Nodes (41): addMapFiles(), applyAllMaterials(), applyMaps(), applyParams(), baseOf(), boxCorners(), buildInstances(), canWriteBack() (+33 more)

### Community 74 - "VGD::Render"
Cohesion: 0.29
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

### Community 78 - "outReady"
Cohesion: 0.11
Nodes (26): aimSun(), blobBase64(), cancelRead(), canFfmpeg(), canvasBase64(), drawTile(), encodeVideo(), helpersShown() (+18 more)

### Community 79 - "renderScenes"
Cohesion: 0.14
Nodes (29): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), hiddenKeyList(), hiddenTagList(), miniButton() (+21 more)

### Community 80 - "renderHdriLibrary"
Cohesion: 0.18
Nodes (16): favButton(), favList(), favShown(), favStatus(), hdriGet(), hdriSearch(), isFav(), libraryGet() (+8 more)

### Community 81 - "test_render_lights.rb"
Cohesion: 0.14
Nodes (3): FakeDialog, Sketchup, UI

### Community 82 - "test_light_tool.rb"
Cohesion: 0.20
Nodes (3): FakeCamera, FakeFace, FakeView

### Community 83 - "timeline.js"
Cohesion: 0.16
Nodes (31): add(), applyMany(), clipOrigin(), copyMany(), cutMany(), disassemble(), disassembleMany(), duplicate() (+23 more)

### Community 84 - "render_lights.js"
Cohesion: 0.33
Nodes (6): clampField(), defaults(), intensity(), normalize(), ranges(), spotCone()

### Community 85 - "build"
Cohesion: 0.13
Nodes (28): applyEnv(), applyExposure(), applyFog(), applySky(), backgroundColor(), changeEnv(), changeSun(), chooseSky() (+20 more)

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
Cohesion: 0.20
Nodes (25): addToQueue(), addView(), button(), currentLook(), currentView(), goToPage(), goToView(), itemName() (+17 more)

### Community 94 - "VGD::Render::RenderEnv"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderEnv

### Community 95 - "FakeDialog"
Cohesion: 0.14
Nodes (4): FakeDialog, Sketchup, Sketchup::FakeModel, UI

### Community 96 - "Sketchup::Attributes"
Cohesion: 0.14
Nodes (3): Sketchup::Attributes, Sketchup::ComponentInstance, Sketchup::Page

### Community 97 - "VGD::Render::RenderOutput::Job"
Cohesion: 0.25
Nodes (4): VGD, VGD::Render, VGD::Render::RenderOutput, VGD::Render::RenderOutput::Job

### Community 98 - "Geom"
Cohesion: 0.33
Nodes (3): Geom, Geom::Point3d, Geom::Vector3d

### Community 99 - "highlight"
Cohesion: 0.13
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

### Community 100 - "VGD::Render::RenderMaterials"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderMaterials

### Community 101 - "setStatus"
Cohesion: 0.14
Nodes (29): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+21 more)

### Community 102 - "VGD::Render::LiveSync"
Cohesion: 0.25
Nodes (4): VGD, VGD::Render, VGD::Render::LiveSync, VGD::Render::LiveSync::ViewWatcher

### Community 103 - "test_render_assets.rb"
Cohesion: 0.11
Nodes (6): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, UI

### Community 106 - "setModel"
Cohesion: 0.16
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

### Community 113 - "renderOut"
Cohesion: 0.16
Nodes (27): activeView(), applyCamera(), applySketchupCamera(), beginOut(), cancelOut(), endOut(), jobSettings(), looksReady() (+19 more)

### Community 117 - "VGD::Render::Scene"
Cohesion: 0.21
Nodes (3): VGD, VGD::Render, VGD::Render::Scene

### Community 120 - "test_render_progress.rb"
Cohesion: 0.12
Nodes (3): FakeDialog, Sketchup, UI

### Community 124 - "applyTimelineOrder"
Cohesion: 0.19
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+6 more)

### Community 125 - "loop"
Cohesion: 0.33
Nodes (9): captureThumb(), finishLoad(), grabThumb(), loop(), makeThumb(), renderStats(), setThumb(), thumbPose() (+1 more)

### Community 126 - "VGD::Render::ModelExport"
Cohesion: 0.11
Nodes (5): VGD, VGD::Render, VGD::Render::ModelExport, VGD::Render::ModelExport::Job, VGD::Render::ModelExport::Job::Frame

### Community 128 - "render_env.js"
Cohesion: 0.14
Nodes (19): angles(), clamp01(), clampField(), dayOfYear(), defaults(), fieldDefaults(), kelvinRgb(), legacyKelvin() (+11 more)

### Community 129 - "render_materials.js"
Cohesion: 0.23
Nodes (16): cleanColor(), cleanCommon(), cleanField(), cleanMaps(), common(), create(), isNumber(), linear() (+8 more)

### Community 130 - "test_render_look.cjs"
Cohesion: 0.13
Nodes (5): assert, sunset, assert, assert, scenes

### Community 131 - "FakeDialog"
Cohesion: 0.15
Nodes (3): FakeDialog, Sketchup, UI

### Community 132 - "render_look.js"
Cohesion: 0.36
Nodes (8): capture(), clamp(), clean(), env(), hdris(), mix(), mixValue(), same()

### Community 133 - "camera"
Cohesion: 0.17
Nodes (16): camera(), applyPost(), blocked(), channelLayer(), draw(), eachGridPixel(), ensurePost(), focusCenter() (+8 more)

### Community 135 - "Kiểm thử"
Cohesion: 0.20
Nodes (10): Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Render — hướng dẫn cho Claude, Đóng gói, detectSlots(), imageIds(), tileUv() (+2 more)

### Community 137 - "VGD::Render::ModelIO"
Cohesion: 0.26
Nodes (3): VGD, VGD::Render, VGD::Render::ModelIO

### Community 138 - "orderSteps"
Cohesion: 0.67
Nodes (3): entersForOrder(), numeric(), orderSteps()

### Community 139 - "VGD::Render::RenderFavorites"
Cohesion: 0.26
Nodes (3): VGD, VGD::Render, VGD::Render::RenderFavorites

### Community 140 - "VGD::Render::RenderLook"
Cohesion: 0.26
Nodes (3): VGD, VGD::Render, VGD::Render::RenderLook

### Community 141 - "VGD::Render::RenderQueue"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::RenderQueue

### Community 142 - "VGD::Render::RenderViews"
Cohesion: 0.27
Nodes (3): VGD, VGD::Render, VGD::Render::RenderViews

### Community 144 - "test_render_views.cjs"
Cohesion: 0.29
Nodes (3): assert, normalize(), settings()

## Knowledge Gaps
- **51 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `bindOrbit`, `test_ui.cjs`, `renderInspector`, `test_mp4mux.cjs`, `Kiểm thử`, `setStatus`, `shots.js`, `scenes.js`, `.render_out_begin`, `segments.js`, `explodedOffset`, `updateTransport`, `dialog.js`, `buildWebm`, `renderScenes`, `timeline.js`, `highlight`, `setStatus`, `applyTimelineOrder`?**
  _High betweenness centrality (0.346) - this node is a cross-community bridge._
- **Are the 170 inferred relationships involving `Cấu trúc` (e.g. with `reveal()` and `angles()`) actually correct?**
  _`Cấu trúc` has 170 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `VGD::Render::Dialog` to `VGD::Render::RenderLibrary`, `VGD`, `.close`, `VGD::Render::Dialog`, `VGD::Render`, `VGD::Render::RenderFavorites`, `.find`, `.render_out_begin`, `VGD::Render::Phasing`, `.mp4_begin`?**
  _High betweenness centrality (0.264) - this node is a cross-community bridge._
- **Are the 163 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 163 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05405405405405406 - nodes in this community are weakly interconnected._
- **Why does `Cấu trúc` connect `Cấu trúc` to `render_env.js`, `render_materials.js`, `render_look.js`, `camera`, `Kiểm thử`, `render_views.js`, `create`, `renderLights`, `render_output.js`, `Quy tắc riêng`, `test_render_ui.cjs`, `build`, `render.js`, `outReady`, `renderHdriLibrary`, `render_lights.js`, `build`, `setMsg`, `setStatus`, `setModel`, `renderOut`, `loop`?**
  _High betweenness centrality (0.215) - this node is a cross-community bridge._