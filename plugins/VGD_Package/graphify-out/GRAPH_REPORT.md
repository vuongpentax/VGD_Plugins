# Graph Report - VGD_Package  (2026-12-04)

## Corpus Check
- 17 files · ~4,957 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: .css 3, .woff2 2, (none) 1)

## Summary
- 149 nodes · 192 edges · 16 communities (13 shown, 3 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 4 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `02ca4412`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .show
- VGD::Pack::Compatibility
- VGD::Pack::Scanner
- VGD::Pack::Asset
- VGD::Pack::Research::EnscapeInspector
- VGD Package
- test_scan.rb
- vgd-theme.js
- VGD Package 0.1.7 — Bản nghiên cứu
- Phase 0 — Enscape data findings
- menu
- VGD
- VGD::Pack::Scanner
- Sketchup

## God Nodes (most connected - your core abstractions)
1. `VGD::Pack::Research::EnscapeInspector` - 11 edges
2. `VGD::Pack::Compatibility` - 10 edges
3. `UI::HtmlDialog` - 9 edges
4. `VGD::Pack::Asset` - 8 edges
5. `VGD Package` - 7 edges
6. `VGD::Pack::UI` - 7 edges
7. `start()` - 6 edges
8. `VGD Package 0.1.9 — Bản nghiên cứu` - 6 edges
9. `Sketchup` - 6 edges
10. `UI` - 5 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (16 total, 3 thin omitted)

### Community 0 - ".show"
Cohesion: 0.12
Nodes (6): UI, UI::HtmlDialog, UI::Menu, VGD, VGD::Pack, VGD::Pack::UI

### Community 1 - "VGD::Pack::Compatibility"
Cohesion: 0.29
Nodes (3): VGD, VGD::Pack, VGD::Pack::Compatibility

### Community 2 - "VGD::Pack::Scanner"
Cohesion: 0.25
Nodes (4): VGD, VGD::Pack, VGD::Pack::Adapters, VGD::Pack::Adapters::SketchUpPBR

### Community 3 - "VGD::Pack::Asset"
Cohesion: 0.36
Nodes (3): VGD, VGD::Pack, VGD::Pack::Asset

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

### Community 8 - "VGD Package 0.1.7 — Bản nghiên cứu"
Cohesion: 0.29
Nodes (6): Chức năng hiện tại, Cài đặt, Kiểm thử, Tương thích API, Tải lại code, VGD Package 0.1.9 — Bản nghiên cứu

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
Cohesion: 0.22
Nodes (3): Sketchup, Sketchup::Material, Sketchup::Texture

## Knowledge Gaps
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::Pack::Asset` connect `VGD::Pack::Asset` to `VGD::Pack::Scanner`, `VGD::Pack::Scanner`, `test_scan.rb`?**
  _High betweenness centrality (0.213) - this node is a cross-community bridge._
- **Should `.show` be split into smaller, more focused modules?**
  _Cohesion score 0.11594202898550725 - nodes in this community are weakly interconnected._
- **Why does `VGD::Pack::Scanner` connect `VGD::Pack::Scanner` to `.show`?**
  _High betweenness centrality (0.171) - this node is a cross-community bridge._
- **Should `test_scan.rb` be split into smaller, more focused modules?**
  _Cohesion score 0.1111111111111111 - nodes in this community are weakly interconnected._