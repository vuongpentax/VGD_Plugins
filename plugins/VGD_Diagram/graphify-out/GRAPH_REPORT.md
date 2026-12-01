# Graph Report - VGD_Diagram  (2026-12-01)

## Corpus Check
- 35 files · ~120,704 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 11 file(s) not represented in the graph (top: (none) 4, .css 3, .woff2 2)

## Summary
- 845 nodes · 1930 edges · 48 communities (30 shown, 18 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 240 edges (avg confidence: 0.91)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ac5ed435`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- Sketchup::MeshStub
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- dialog.js
- test_ui.cjs
- vgd-theme.js
- test_mp4mux.cjs
- smoke.py
- VGD
- exportImages
- VGD
- VGD
- pickAt
- scenes.js
- applyExport
- Quy tắc riêng
- setStatus
- VGD::Diagram::Mp4Export::Job
- Quy tắc riêng
- shotApply
- Quy tắc riêng
- FakeModel
- Sketchup
- drawTimelineFrame
- renderTimeline
- shots.js
- setModel
- test_mp4.rb
- renderScenes
- build.sh
- buildWebm
- Geom::Vector3d
- Sketchup::Face
- runProbe
- test_scene.rb
- Sketchup::Entity
- Sketchup::Edge
- renderNode
- Sketchup::Texture
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 131 edges
2. `VGD::Diagram::Dialog` - 43 edges
3. `setStatus()` - 32 edges
4. `renderTimeline()` - 30 edges
5. `drawTimelineFrame()` - 20 edges
6. `VGD::Diagram::Tree` - 20 edges
7. `exportImages()` - 18 edges
8. `refused()` - 18 edges
9. `VGD::Diagram::Phasing` - 15 edges
10. `setModel()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `encodeQueueSize()`  [INFERRED]
  CLAUDE.md → dev/test_ui.cjs
- `Quy tắc riêng` --references--> `removeScene()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/shots.js
- `Quy tắc riêng` --references--> `reconcile()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/shots.js
- `Quy tắc riêng` --references--> `currentModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js
- `Quy tắc riêng` --references--> `commitModel()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/dialog.js

## Import Cycles
- None detected.

## Communities (48 total, 18 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.06
Nodes (10): Sketchup::ComponentInstance, Sketchup::Group, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection (+2 more)

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.05
Nodes (12): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram, VGD, VGD::Diagram (+4 more)

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.11
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "dialog.js"
Cohesion: 0.09
Nodes (35): applyNumbers(), applyPanels(), arrowCount(), cameraDirection(), captureView(), clampPanels(), drawCaption(), drawLabels() (+27 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.11
Nodes (6): { chromium }, configure(), encodeQueueSize(), failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "test_mp4mux.cjs"
Cohesion: 0.10
Nodes (28): assert, boxes(), child(), concat(), delta, delta2, dive(), idr (+20 more)

### Community 12 - "exportImages"
Cohesion: 0.25
Nodes (11): diagramWarnings(), exportImages(), fitCamera(), orthoCamera(), padNumber(), placeParts(), releaseRenderer(), showParts() (+3 more)

### Community 17 - "pickAt"
Cohesion: 0.12
Nodes (24): applyOrder(), bindDrop(), checkOrder(), commitModel(), currentModel(), itemIndex(), markEntry(), miniButton() (+16 more)

### Community 18 - "scenes.js"
Cohesion: 0.15
Nodes (25): assert, cam(), three(), add(), angleSame(), cleanHidden(), cleanTags(), cleanThumb() (+17 more)

### Community 20 - "applyExport"
Cohesion: 0.17
Nodes (17): applyExport(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSeconds(), clampSize(), defaultExportSettings(), hexString() (+9 more)

### Community 21 - "Quy tắc riêng"
Cohesion: 0.08
Nodes (39): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói, assert, idOf() (+31 more)

### Community 22 - "setStatus"
Cohesion: 0.17
Nodes (24): disposeVideo(), encodeFramesWith(), encodeMp4InBrowser(), encodeVideoFrames(), exportMp4(), exportVideo(), finishMp4(), finishVideo() (+16 more)

### Community 23 - "VGD::Diagram::Mp4Export::Job"
Cohesion: 0.14
Nodes (4): VGD, VGD::Diagram, VGD::Diagram::Mp4Export, VGD::Diagram::Mp4Export::Job

### Community 24 - "Quy tắc riêng"
Cohesion: 0.23
Nodes (17): advanceClock(), advancePlayback(), clockText(), hasTimeline(), orderedParts(), pauseClock(), placePlayhead(), seek() (+9 more)

### Community 25 - "shotApply"
Cohesion: 0.33
Nodes (7): deleteShot(), renderShotInspector(), shotApply(), shotFinishDrag(), shotSelect(), shotSelectedObject(), updateShotButtons()

### Community 26 - "Quy tắc riêng"
Cohesion: 0.07
Nodes (50): Quy tắc riêng, aimCamera(), bindOrbit(), createView(), drawGuides(), exportRatio(), guideSegments(), h264Codecs() (+42 more)

### Community 28 - "Sketchup"
Cohesion: 0.17
Nodes (6): Sketchup, Sketchup::Color, Sketchup::ComponentDefinition, Sketchup::FakeModel, Sketchup::LayerFolder, Sketchup::Material

### Community 29 - "drawTimelineFrame"
Cohesion: 0.08
Nodes (37): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.19.0-beta.23, addArrow() (+29 more)

### Community 31 - "renderTimeline"
Cohesion: 0.12
Nodes (29): marqueeFinish(), memberName(), plural(), renderBands(), renderInspector(), renderRuler(), renderShotLane(), renderTimeline() (+21 more)

### Community 32 - "shots.js"
Cohesion: 0.13
Nodes (25): assert, scenes, add(), cameraOf(), ease(), end(), evaluate(), find() (+17 more)

### Community 33 - "setModel"
Cohesion: 0.17
Nodes (15): addMaterialGroups(), applyAppearance(), buildSkin(), clearParts(), colorParts(), disposeSkin(), effectiveColors(), fillPartSelect() (+7 more)

### Community 34 - "test_mp4.rb"
Cohesion: 0.13
Nodes (3): FakeDialog, Sketchup, UI

### Community 36 - "renderScenes"
Cohesion: 0.11
Nodes (36): addCurrentView(), addShotFromScene(), anyHidden(), captureThumb(), currentCamera(), findNode(), hiddenKeyList(), hiddenTagList() (+28 more)

### Community 38 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 39 - "Geom::Vector3d"
Cohesion: 0.25
Nodes (3): Geom, Geom::Transformation, Geom::Vector3d

### Community 41 - "runProbe"
Cohesion: 0.24
Nodes (9): blobWorker(), probeEncoder(), probeFetch(), probeVerdict(), probeWasm(), probeWorker(), runProbe(), withTimeout() (+1 more)

### Community 42 - "test_scene.rb"
Cohesion: 0.33
Nodes (3): Sketchup::Layer, tagged_group(), tri()

### Community 45 - "renderNode"
Cohesion: 0.39
Nodes (8): collectItems(), highlight(), idsOf(), itemKeysUnder(), renderNode(), stepRow(), toggleHidden(), toggleLocked()

## Knowledge Gaps
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `dialog.js`, `test_ui.cjs`, `test_mp4mux.cjs`, `exportImages`, `pickAt`, `scenes.js`, `applyExport`, `Quy tắc riêng`, `setStatus`, `Quy tắc riêng`, `drawTimelineFrame`, `renderTimeline`, `shots.js`, `setModel`, `test_mp4.rb`, `renderScenes`, `buildWebm`, `runProbe`?**
  _High betweenness centrality (0.606) - this node is a cross-community bridge._
- **Are the 130 inferred relationships involving `Quy tắc riêng` (e.g. with `.start_timer()` and `encodeQueueSize()`) actually correct?**
  _`Quy tắc riêng` has 130 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.05873015873015873 - nodes in this community are weakly interconnected._
- **Why does `Geom::Transformation` connect `Geom::Vector3d` to `VGD::Diagram::ModelIO`?**
  _High betweenness centrality (0.168) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.0506872852233677 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::ModelIO` be split into smaller, more focused modules?**
  _Cohesion score 0.11494252873563218 - nodes in this community are weakly interconnected._