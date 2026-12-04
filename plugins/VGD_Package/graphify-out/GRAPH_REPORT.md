# Graph Report - VGD_Package  (2026-12-04)

## Corpus Check
- 24 files · ~9,033 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: .woff2 2, (none) 1)

## Summary
- 204 nodes · 278 edges · 20 communities (16 shown, 4 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 4 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `eb87777d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::Pack::UI
- VGD::Pack::Compatibility
- VGD::Pack::Asset
- test_collect.rb
- VGD::Pack::Research::EnscapeInspector
- VGD Package
- test_scan.rb
- vgd-theme.js
- VGD Package 0.2.0-beta.1 — Bản thử
- Phase 0 — Enscape data findings
- menu
- VGD
- VGD::Pack::Scanner
- Sketchup
- VGD::Pack::Collector
- UI::HtmlDialog
- VGD::Pack::Adapters::EnscapeFiles
- .write

## God Nodes (most connected - your core abstractions)
1. `VGD::Pack::Collector` - 14 edges
2. `VGD::Pack::Research::EnscapeInspector` - 11 edges
3. `VGD::Pack::Compatibility` - 10 edges
4. `VGD::Pack::UI` - 10 edges
5. `UI::HtmlDialog` - 9 edges
6. `VGD::Pack::Asset` - 8 edges
7. `VGD Package` - 7 edges
8. `Sketchup` - 6 edges
9. `UI` - 6 edges
10. `start()` - 6 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (20 total, 4 thin omitted)

### Community 0 - "VGD::Pack::UI"
Cohesion: 0.17
Nodes (5): UI, UI::Menu, VGD, VGD::Pack, VGD::Pack::UI

### Community 1 - "VGD::Pack::Compatibility"
Cohesion: 0.29
Nodes (3): VGD, VGD::Pack, VGD::Pack::Compatibility

### Community 2 - "VGD::Pack::Asset"
Cohesion: 0.15
Nodes (7): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::SketchUpPBR, VGD, VGD::Pack, VGD::Pack::Asset

### Community 3 - "test_collect.rb"
Cohesion: 0.11
Nodes (9): FakeDict, FakeMaterial, FakeModel, FakeTexture, Sketchup, Sketchup::Material, Sketchup::Texture, VGD (+1 more)

### Community 4 - "VGD::Pack::Research::EnscapeInspector"
Cohesion: 0.23
Nodes (4): VGD, VGD::Pack, VGD::Pack::Research, VGD::Pack::Research::EnscapeInspector

### Community 5 - "VGD Package"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Package, Đóng gói

### Community 6 - "test_scan.rb"
Cohesion: 0.11
Nodes (6): Sketchup, Sketchup::Material, Sketchup::Texture, Tex, VGD, VGD::Pack

### Community 7 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 8 - "VGD Package 0.2.0-beta.1 — Bản thử"
Cohesion: 0.29
Nodes (6): Chức năng hiện tại, Cài đặt, Kiểm thử, Tương thích API, Tải lại code, VGD Package 0.2.0-beta.1 — Bản thử

### Community 9 - "Phase 0 — Enscape data findings"
Cohesion: 0.33
Nodes (5): Embedded image evidence, Inspector correction, Observed storage, Phase 0 — Enscape data findings, Safety conclusion

### Community 10 - "menu"
Cohesion: 0.40
Nodes (3): menu(), VGD, VGD::Pack

### Community 14 - "VGD::Pack::Scanner"
Cohesion: 0.18
Nodes (7): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::SketchUpTexture, VGD, VGD::Pack, VGD::Pack::Scanner

### Community 15 - "Sketchup"
Cohesion: 0.20
Nodes (3): Sketchup, Sketchup::Material, Sketchup::Texture

### Community 16 - "VGD::Pack::Collector"
Cohesion: 0.30
Nodes (3): VGD, VGD::Pack, VGD::Pack::Collector

### Community 18 - "VGD::Pack::Adapters::EnscapeFiles"
Cohesion: 0.29
Nodes (4): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::EnscapeFiles

### Community 19 - ".write"
Cohesion: 0.40
Nodes (3): VGD, VGD::Pack, VGD::Pack::ZipWriter

## Knowledge Gaps
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::Pack::Asset` connect `VGD::Pack::Asset` to `VGD::Pack::Scanner`, `test_scan.rb`?**
  _High betweenness centrality (0.153) - this node is a cross-community bridge._
- **Should `test_collect.rb` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._
- **Why does `UI` connect `VGD::Pack::UI` to `UI::HtmlDialog`, `Sketchup`?**
  _High betweenness centrality (0.108) - this node is a cross-community bridge._
- **Should `test_scan.rb` be split into smaller, more focused modules?**
  _Cohesion score 0.1111111111111111 - nodes in this community are weakly interconnected._