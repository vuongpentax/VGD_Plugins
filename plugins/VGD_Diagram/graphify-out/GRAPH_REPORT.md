# Graph Report - VGD_Diagram  (2026-11-29)

## Corpus Check
- 21 files · ~50,487 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .css 3, (none) 2, .woff2 2)

## Summary
- 415 nodes · 833 edges · 29 communities (20 shown, 9 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 58 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c659d274`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Sketchup
- UI::HtmlDialog
- VGD::Diagram::Tree
- VGD::Diagram::Dialog
- VGD::Diagram::ModelIO
- Quy tắc riêng
- test_ui.cjs
- vgd-theme.js
- VGD Diagram 0.10.5-beta.1
- VGD
- pickAt
- VGD
- VGD
- prepareVideo
- buildWebm
- dialog.js
- VGD Diagram — hướng dẫn cho Claude
- segments.js
- setModel
- exportImages
- encodeVideoFrames
- explodedOffset
- Sketchup
- test_formats.rb

## God Nodes (most connected - your core abstractions)
1. `Quy tắc riêng` - 45 edges
2. `VGD::Diagram::Dialog` - 26 edges
3. `VGD::Diagram::Tree` - 20 edges
4. `exportImages()` - 18 edges
5. `drawTimelineFrame()` - 15 edges
6. `VGD::Diagram::ModelIO` - 12 edges
7. `pickAt()` - 11 edges
8. `applyExport()` - 11 edges
9. `updateLabels()` - 11 edges
10. `encodeVideoFrames()` - 11 edges

## Surprising Connections (you probably didn't know these)
- `Quy tắc riêng` --references--> `normalize()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `orderMembers()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `schedule()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `evaluate()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js
- `Quy tắc riêng` --references--> `fromLegacySteps()`  [INFERRED]
  CLAUDE.md → runtime/vgd_diagram/segments.js

## Import Cycles
- None detected.

## Communities (29 total, 9 thin omitted)

### Community 0 - "Sketchup"
Cohesion: 0.07
Nodes (7): Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::FakeModel, Sketchup::FakeSelection, Sketchup::Group

### Community 1 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (6): Sketchup, UI, UI::Command, UI::HtmlDialog, UI::Menu, UI::Toolbar

### Community 2 - "VGD::Diagram::Tree"
Cohesion: 0.14
Nodes (3): VGD, VGD::Diagram, VGD::Diagram::Tree

### Community 3 - "VGD::Diagram::Dialog"
Cohesion: 0.13
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::Dialog, menu(), VGD, VGD::Diagram

### Community 4 - "VGD::Diagram::ModelIO"
Cohesion: 0.14
Nodes (6): VGD, VGD::Diagram, VGD::Diagram::ModelIO, VGD, VGD::Diagram, VGD::Diagram::Scene

### Community 5 - "Quy tắc riêng"
Cohesion: 0.19
Nodes (20): Quy tắc riêng, addArrow(), arrowCount(), cameraDirection(), captureView(), clearArrows(), clearPlaybackArrows(), drawCaption() (+12 more)

### Community 7 - "test_ui.cjs"
Cohesion: 0.15
Nodes (4): { chromium }, failed, path, sample

### Community 8 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 9 - "VGD Diagram 0.10.5-beta.1"
Cohesion: 0.25
Nodes (7): Cài đặt và tải lại, Cách dùng, Kiểm thử, Mô hình 3D, Quy tắc gom và thứ tự (giả định cần xác nhận), Trạng thái, VGD Diagram 0.18.0-beta.1

### Community 12 - "pickAt"
Cohesion: 0.11
Nodes (29): applyOrder(), bindDrop(), checkOrder(), commitModel(), currentModel(), highlight(), hoverPick(), idsOf() (+21 more)

### Community 17 - "prepareVideo"
Cohesion: 0.24
Nodes (13): advancePlayback(), hexString(), orderedParts(), playSeconds(), prepareVideo(), secondsText(), startPlayback(), stepOrders() (+5 more)

### Community 18 - "buildWebm"
Cohesion: 0.62
Nodes (7): buildWebm(), closeCluster(), concatBytes(), ebml(), ebmlFloat(), ebmlText(), ebmlUint()

### Community 20 - "dialog.js"
Cohesion: 0.13
Nodes (26): applyAppearance(), applyExport(), applyNumbers(), bindSeconds(), changeFrameAspect(), changeVideoSize(), clampSize(), collectItems() (+18 more)

### Community 21 - "VGD Diagram — hướng dẫn cho Claude"
Cohesion: 0.29
Nodes (6): Cấu trúc, Kiểm thử, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Diagram — hướng dẫn cho Claude, Đóng gói

### Community 22 - "segments.js"
Cohesion: 0.14
Nodes (11): assert, centroid(), clamp(), ease(), evaluate(), finiteOr(), fromLegacySteps(), normalize() (+3 more)

### Community 23 - "setModel"
Cohesion: 0.13
Nodes (19): bindOrbit(), clamp(), clampSeconds(), clearParts(), createView(), fillPartSelect(), loop(), numberedNodes() (+11 more)

### Community 24 - "exportImages"
Cohesion: 0.21
Nodes (13): colorParts(), diagramWarnings(), exportImages(), fitCamera(), orthoCamera(), padNumber(), paintPart(), placeParts() (+5 more)

### Community 25 - "encodeVideoFrames"
Cohesion: 0.31
Nodes (11): disposeVideo(), encodeVideoFrames(), exportVideo(), finishVideo(), frameEncoderAvailable(), pickFrameCodec(), pickVideoType(), recordRealtime() (+3 more)

### Community 26 - "explodedOffset"
Cohesion: 0.42
Nodes (9): bindExplodeControls(), changeScope(), displayDistance(), explodeDirection(), explodeDistance(), explodedOffset(), refreshExplodeControls(), scopeParts() (+1 more)

### Community 28 - "Sketchup"
Cohesion: 0.06
Nodes (14): Geom, Geom::Point3d, Geom::Transformation, Sketchup, Sketchup::ComponentDefinition, Sketchup::ComponentInstance, Sketchup::Entity, Sketchup::Face (+6 more)

## Knowledge Gaps
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Quy tắc riêng` connect `Quy tắc riêng` to `VGD::Diagram::Dialog`, `pickAt`, `prepareVideo`, `buildWebm`, `dialog.js`, `VGD Diagram — hướng dẫn cho Claude`, `segments.js`, `setModel`, `exportImages`, `encodeVideoFrames`, `explodedOffset`?**
  _High betweenness centrality (0.290) - this node is a cross-community bridge._
- **Are the 44 inferred relationships involving `Quy tắc riêng` (e.g. with `addArrow()` and `applyExport()`) actually correct?**
  _`Quy tắc riêng` has 44 INFERRED edges - model-reasoned connections that need verification._
- **Should `Sketchup` be split into smaller, more focused modules?**
  _Cohesion score 0.06881720430107527 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::Diagram::Dialog`?**
  _High betweenness centrality (0.088) - this node is a cross-community bridge._
- **Should `UI::HtmlDialog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Tree` be split into smaller, more focused modules?**
  _Cohesion score 0.14492753623188406 - nodes in this community are weakly interconnected._
- **Should `VGD::Diagram::Dialog` be split into smaller, more focused modules?**
  _Cohesion score 0.13174603174603175 - nodes in this community are weakly interconnected._