# Graph Report - VGD_Render  (2026-12-13)

## Corpus Check
- 83 files · ~244,656 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: (none) 4, .woff2 2, .1 1)

## Summary
- 1887 nodes · 4071 edges · 106 communities (71 shown, 35 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 461 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `35c7ec7e`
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
- renderInspector
- test_mp4mux.cjs
- smoke.py
- setStatus
- shots.js
- renderScenes
- VGD::Render::Mp4Export::Job
- scenes.js
- segments.js
- create
- VGD::Render::Tree
- renderTimeline
- render_views.js
- VGD::Render::RenderMaterials
- explodedOffset
- updateTransport
- timeline.js
- FakeModel
- Sketchup
- test_render_env.cjs
- Sketchup
- Quy tắc riêng
- dialog.js
- Cấu trúc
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
- build
- render.js
- render.js
- .close
- test_compat.cjs
- VGD::Render::RenderLights
- test_render_lights.cjs
- setMsg
- .mp4_begin
- applyEnv
- test_render_lights.rb
- test_light_tool.rb
- render_materials.js
- render_lights.js
- renderOut
- Sketchup::Edge
- test_render_env.rb
- test_render_library.rb
- renderLights
- Sketchup
- Geom::Transformation
- Sketchup::Material
- test_formats.rb
- VGD::Render::RenderEnv
- FakeDialog
- Sketchup::Attributes
- VGD::Render::RenderOutput::Job
- Geom
- highlight
- poseParts
- applyTimelineOrder
- .close
- FakeDialog
- UI
- VGD

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 168 edges
2. `VGD::Render::Dialog` - 98 edges
3. `build()` - 52 edges
4. `Cấu trúc` - 51 edges
5. `setStatus()` - 39 edges
6. `renderTimeline()` - 35 edges
7. `create()` - 24 edges
8. `Sketchup` - 23 edges
9. `VGD::Render::Phasing` - 22 edges
10. `Sketchup::Model` - 22 edges

## Surprising Connections (you probably didn't know these)
- `Cấu trúc` --references--> `bitrate()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js
- `Cấu trúc` --references--> `tiles()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js
- `Cấu trúc` --references--> `chunks()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_output.js
- `Cấu trúc` --references--> `kelvinRgb()`  [INFERRED]
  CLAUDE.md → runtime/vgd_render/anim/render_lights.js
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs

## Import Cycles
- None detected.

## Communities (106 total, 35 thin omitted)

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
Cohesion: 0.12
Nodes (33): bindCameraPanel(), applyFovInput(), setOpen(), show(), bindOrbit(), cameraBasis(), cameraPosition(), clamp() (+25 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.12
Nodes (7): { chromium }, configure(), encodeQueueSize(), failed, isConfigSupported(), path, sample

### Community 8 - "renderInspector"
Cohesion: 0.09
Nodes (41): applyTiming(), enterEditObjects(), eoSetGroup(), exitEditObjects(), fillKindSelect(), isDismantledTemplate(), leaveClock(), markIntervalPreset() (+33 more)

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 11 - "setStatus"
Cohesion: 0.19
Nodes (21): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+13 more)

### Community 12 - "shots.js"
Cohesion: 0.17
Nodes (26): add(), applyMotion(), cameraOf(), ease(), end(), evaluate(), find(), finiteOr() (+18 more)

### Community 13 - "renderScenes"
Cohesion: 0.14
Nodes (26): addCurrentView(), addShotFromScene(), anyHidden(), currentCamera(), findNode(), hiddenKeyList(), hiddenTagList(), miniButton() (+18 more)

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
Cohesion: 0.08
Nodes (41): allSegments(), allShots(), cleanClips(), clipAdd(), clipDelete(), clipFind(), clipMenuArm(), clipRenameEnd() (+33 more)

### Community 22 - "render_views.js"
Cohesion: 0.06
Nodes (35): assert, assert, assert, scenes, bitrate(), channel(), chunks(), dimensions() (+27 more)

### Community 23 - "VGD::Render::RenderMaterials"
Cohesion: 0.22
Nodes (3): VGD, VGD::Render, VGD::Render::RenderMaterials

### Community 24 - "explodedOffset"
Cohesion: 0.33
Nodes (12): autoDistanceOf(), bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls() (+4 more)

### Community 25 - "updateTransport"
Cohesion: 0.16
Nodes (25): advanceClock(), advancePlayback(), clockText(), createView(), hasTimeline(), keepLegacyLook(), orderedParts(), pauseClock() (+17 more)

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
Cohesion: 0.07
Nodes (59): Quy tắc riêng, addArrow(), aimCamera(), applyShot(), arrowCount(), cameraDirection(), captureThumb(), captureView() (+51 more)

### Community 32 - "dialog.js"
Cohesion: 0.05
Nodes (80): addMaterialGroups(), applyAppearance(), applyExport(), applyLights(), applyNumbers(), applyPanels(), bindSeconds(), blobWorker() (+72 more)

### Community 33 - "Cấu trúc"
Cohesion: 0.14
Nodes (22): Cấu trúc, loadRender(), loadScript(), muxMp4(), setRenderMode(), applyCamera(), applySketchupCamera(), cacheResources() (+14 more)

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
Nodes (12): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, Tính năng, VGD Render 0.20.0-beta.22 (+4 more)

### Community 71 - "build"
Cohesion: 0.15
Nodes (20): baseOf(), build(), canWriteBack(), envSlider(), envSwitch(), formatValue(), lightSlider(), materialsDebug() (+12 more)

### Community 72 - "render.js"
Cohesion: 0.15
Nodes (24): addMapFiles(), applyAllMaterials(), applyMaps(), applyParams(), changeField(), chooseMapFile(), chooseTemplate(), commitMaterial() (+16 more)

### Community 73 - "render.js"
Cohesion: 0.14
Nodes (18): applySky(), backgroundColor(), blocked(), buildInstances(), depthRange(), flatMaterials(), groundAt(), hdriGet() (+10 more)

### Community 74 - ".close"
Cohesion: 0.22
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
Cohesion: 0.24
Nodes (15): addView(), button(), currentView(), finishLoad(), goToView(), pageItem(), refresh(), removeView() (+7 more)

### Community 80 - "applyEnv"
Cohesion: 0.14
Nodes (28): camera(), applyEnv(), applyFog(), applyPost(), applyQuality(), changeEnv(), changeSun(), channelLayer() (+20 more)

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

### Community 85 - "renderOut"
Cohesion: 0.21
Nodes (17): blobBase64(), cancelOut(), canvasBase64(), encodeVideo(), endOut(), outReady(), outSettings(), outSize() (+9 more)

### Community 87 - "test_render_env.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 88 - "test_render_library.rb"
Cohesion: 0.15
Nodes (5): FakeDialog, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response

### Community 89 - "renderLights"
Cohesion: 0.33
Nodes (10): applyLight(), changeLight(), clearLights(), lightEntry(), lightSettings(), pickLightAt(), placeLightAt(), rebuildLights() (+2 more)

### Community 90 - "Sketchup"
Cohesion: 0.18
Nodes (3): Sketchup, Sketchup::InputPoint, Sketchup::Model

### Community 94 - "VGD::Render::RenderEnv"
Cohesion: 0.24
Nodes (3): VGD, VGD::Render, VGD::Render::RenderEnv

### Community 95 - "FakeDialog"
Cohesion: 0.14
Nodes (4): FakeDialog, Sketchup, Sketchup::FakeModel, UI

### Community 96 - "Sketchup::Attributes"
Cohesion: 0.15
Nodes (3): Sketchup::Attributes, Sketchup::ComponentDefinition, Sketchup::ComponentInstance

### Community 97 - "VGD::Render::RenderOutput::Job"
Cohesion: 0.24
Nodes (4): VGD, VGD::Render, VGD::Render::RenderOutput, VGD::Render::RenderOutput::Job

### Community 98 - "Geom"
Cohesion: 0.20
Nodes (4): Geom, Geom::BoundingBox, Geom::Point3d, Geom::Vector3d

### Community 99 - "highlight"
Cohesion: 0.13
Nodes (24): collectItems(), eoKeysOf(), eoMemberIds(), eoParentOf(), eoSegment(), eoTagKeys(), eoToggleKeys(), eoToggleNode() (+16 more)

### Community 100 - "poseParts"
Cohesion: 0.43
Nodes (7): Lịch sử các bản thử, applyHinge(), buildPartKeys(), hingeFrame(), keyOfPart(), poseParts(), timelineStates()

### Community 101 - "applyTimelineOrder"
Cohesion: 0.18
Nodes (14): applyOrder(), applyTimelineOrder(), checkOrder(), currentModel(), itemIndex(), numberingSegments(), orderValue(), refreshParentOrders() (+6 more)

### Community 102 - ".close"
Cohesion: 0.33
Nodes (3): drawTile(), ses, resize()

## Knowledge Gaps
- **35 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Render::Dialog`, `bindOrbit`, `test_ui.cjs`, `renderInspector`, `test_mp4mux.cjs`, `setStatus`, `shots.js`, `renderScenes`, `scenes.js`, `segments.js`, `renderTimeline`, `explodedOffset`, `updateTransport`, `timeline.js`, `dialog.js`, `buildWebm`, `render_materials.js`, `highlight`, `poseParts`, `applyTimelineOrder`?**
  _High betweenness centrality (0.472) - this node is a cross-community bridge._
- **Are the 167 inferred relationships involving `Quy tắc riêng` (e.g. with `encodeQueueSize()` and `isConfigSupported()`) actually correct?**
  _`Quy tắc riêng` has 167 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06653225806451613 - nodes in this community are weakly interconnected._
- **Why does `VGD::Render::Dialog` connect `VGD::Render::Dialog` to `VGD::Render::RenderLibrary`, `.save_segments`, `.push_live_state`, `.close`, `.mp4_begin`, `VGD::Render::Phasing`?**
  _High betweenness centrality (0.382) - this node is a cross-community bridge._
- **Are the 14 inferred relationships involving `build()` (e.g. with `render.js` and `camera()`) actually correct?**
  _`build()` has 14 INFERRED edges - model-reasoned connections that need verification._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.05714285714285714 - nodes in this community are weakly interconnected._
- **Why does `Cấu trúc` connect `Cấu trúc` to `renderLights`, `build`, `render.js`, `render.js`, `applyEnv`, `create`, `render_materials.js`, `render_lights.js`, `renderOut`, `render_views.js`, `updateTransport`, `Quy tắc riêng`?**
  _High betweenness centrality (0.149) - this node is a cross-community bridge._