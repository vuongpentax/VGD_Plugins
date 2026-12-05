# Graph Report - VGD_Package  (2026-12-05)

## Corpus Check
- 26 files · ~12,728 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: .woff2 2, (none) 1)

## Summary
- 247 nodes · 355 edges · 23 communities (17 shown, 6 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 4 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `75343366`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::Pack::UI
- VGD::Pack::Compatibility
- VGD::Pack::Scanner
- test_collect.rb
- VGD::Pack::Research::EnscapeInspector
- VGD Package
- test_scan.rb
- vgd-theme.js
- VGD Package 0.2.0-beta.1 — Bản thử
- Phase 0 — Enscape data findings
- menu
- VGD
- VGD::Pack::Asset
- Sketchup
- VGD::Pack::Collector
- UI::HtmlDialog
- VGD::Pack::Adapters::EnscapeFiles
- .write
- test_dialog.cjs
- UI::Toolbar
- RELEASE_NOTES_v0.2.0-beta.5.md

## God Nodes (most connected - your core abstractions)
1. `VGD::Pack::Collector` - 23 edges
2. `VGD::Pack::UI` - 14 edges
3. `VGD::Pack::Research::EnscapeInspector` - 11 edges
4. `UI` - 10 edges
5. `VGD::Pack::Compatibility` - 10 edges
6. `UI::HtmlDialog` - 9 edges
7. `VGD::Pack::Asset` - 8 edges
8. `VGD::Pack::Adapters::EnscapeFiles` - 7 edges
9. `VGD Package` - 7 edges
10. `FakeModel` - 6 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (23 total, 6 thin omitted)

### Community 0 - "VGD::Pack::UI"
Cohesion: 0.16
Nodes (6): UI, UI::Command, UI::Menu, VGD, VGD::Pack, VGD::Pack::UI

### Community 1 - "VGD::Pack::Compatibility"
Cohesion: 0.29
Nodes (3): VGD, VGD::Pack, VGD::Pack::Compatibility

### Community 2 - "VGD::Pack::Scanner"
Cohesion: 0.15
Nodes (7): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::SketchUpPBR, VGD, VGD::Pack, VGD::Pack::Scanner

### Community 3 - "test_collect.rb"
Cohesion: 0.08
Nodes (11): Defn, Ent, FakeDict, FakeMaterial, FakeModel, FakeTexture, Sketchup, Sketchup::Material (+3 more)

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
Nodes (6): Chức năng hiện tại, Cài đặt, Kiểm thử, Tương thích API, Tải lại code, VGD Package 0.2.0-beta.5 — Bản thử

### Community 9 - "Phase 0 — Enscape data findings"
Cohesion: 0.33
Nodes (5): Embedded image evidence, Inspector correction, Observed storage, Phase 0 — Enscape data findings, Safety conclusion

### Community 10 - "menu"
Cohesion: 0.40
Nodes (3): menu(), VGD, VGD::Pack

### Community 14 - "VGD::Pack::Asset"
Cohesion: 0.18
Nodes (7): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::SketchUpTexture, VGD, VGD::Pack, VGD::Pack::Asset

### Community 15 - "Sketchup"
Cohesion: 0.20
Nodes (3): Sketchup, Sketchup::Material, Sketchup::Texture

### Community 16 - "VGD::Pack::Collector"
Cohesion: 0.17
Nodes (3): VGD, VGD::Pack, VGD::Pack::Collector

### Community 18 - "VGD::Pack::Adapters::EnscapeFiles"
Cohesion: 0.25
Nodes (4): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::EnscapeFiles

### Community 19 - ".write"
Cohesion: 0.40
Nodes (3): VGD, VGD::Pack, VGD::Pack::ZipWriter

### Community 20 - "test_dialog.cjs"
Cohesion: 0.33
Nodes (3): { chromium }, fail, path

## Knowledge Gaps
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `UI` connect `VGD::Pack::UI` to `UI::HtmlDialog`, `UI::Toolbar`, `Sketchup`?**
  _High betweenness centrality (0.136) - this node is a cross-community bridge._
- **Should `test_collect.rb` be split into smaller, more focused modules?**
  _Cohesion score 0.07671957671957672 - nodes in this community are weakly interconnected._
- **Why does `VGD::Pack::Asset` connect `VGD::Pack::Asset` to `VGD::Pack::Scanner`, `test_scan.rb`?**
  _High betweenness centrality (0.125) - this node is a cross-community bridge._
- **Should `test_scan.rb` be split into smaller, more focused modules?**
  _Cohesion score 0.1111111111111111 - nodes in this community are weakly interconnected._
- **Why does `VGD::Pack::Collector` connect `VGD::Pack::Collector` to `VGD::Pack::UI`?**
  _High betweenness centrality (0.086) - this node is a cross-community bridge._