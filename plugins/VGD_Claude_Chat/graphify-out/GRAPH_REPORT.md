# Graph Report - VGD_Claude_Chat  (2026-12-25)

## Corpus Check
- 52 files · ~73,040 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: .woff2 2, (none) 1)

## Summary
- 1295 nodes · 2842 edges · 62 communities (39 shown, 23 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 29 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7d3d454e`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::ClaudeChat::Chat
- VGD::ClaudeChat::Setup
- ClaudeChatPinsTest
- VGD::ClaudeChat::McpServer
- VGD::ClaudeChat::Models
- VGD::ClaudeChat::Tools
- VGD::ClaudeChat::Engines::Claude
- VGD::ClaudeChat::Engines::OpenAI
- ReloadBox
- VGD::ClaudeChat::Turn
- VGD::ClaudeChat::Engines::Google
- ClaudeChatEnginesTest
- test_ui.cjs
- VGD::ClaudeChat::Engines::Base
- VGD::ClaudeChat::Skills
- UI::HtmlDialog
- VGD Claude Chat: cài và dùng
- VGD Claude Chat 0.5.1
- vgd-theme.js
- package.py
- VGD::ClaudeChat::TurnUndo
- VGD
- ClaudeChatToolsTest
- FakeModel
- VGD
- ClaudeChatChatTest
- VGD::ClaudeChat::Gate
- VGD::ClaudeChat::Guard
- ClaudeChatGateTest
- VGD::ClaudeChat::Consent
- VGD::ClaudeChat::Pins
- Geom::Transformation
- VGD::ClaudeChat::PinPanel
- Sketchup::Model
- FakeModel::Item
- VGD::ClaudeChat::Limits
- FakeAttributes
- VGD::ClaudeChat::Store
- VGD::ClaudeChat::Voice
- Sketchup::Model
- FakeModel::Items
- FakeModel::Definition
- layout.md
- VGD::ClaudeChat::Engines
- VGD::ClaudeChat::PinOverlay
- ClaudeChatSolidsTest
- VGD::ClaudeChat::Solids
- VGD::ClaudeChat::Builder
- VGD::ClaudeChat
- ReloadBox::UI::Toolbar
- VGD::ClaudeChat::PinTool
- VGD::ClaudeChat::PinDrawing
- VGD::ClaudeChat::Backup
- VGD::ClaudeChat::Changes
- Dựng hình nhiều món (tủ, nội thất, công trình)
- Vật liệu, hatch mặt cắt, tag và scene
- VGD::ClaudeChat::Query
- VGD::ClaudeChat::AppWatcher
- VGD

## God Nodes (most connected - your core abstractions)
1. `VGD::ClaudeChat::Chat` - 95 edges
2. `VGD::ClaudeChat::Tools` - 55 edges
3. `ClaudeChatChatTest` - 50 edges
4. `VGD::ClaudeChat::Pins` - 47 edges
5. `VGD::ClaudeChat::Gate` - 33 edges
6. `VGD::ClaudeChat::Engines::Claude` - 32 edges
7. `VGD::ClaudeChat::Engines::OpenAI` - 28 edges
8. `ClaudeChatPinsTest` - 27 edges
9. `VGD::ClaudeChat::Solids` - 27 edges
10. `VGD::ClaudeChat::Guard` - 26 edges

## Surprising Connections (you probably didn't know these)
- `Sketchup::Model` --mixes_in--> `FakeAttributes`  [EXTRACTED]
  dev/test_gate.rb → dev/fake_model.rb

## Import Cycles
- None detected.

## Communities (62 total, 23 thin omitted)

### Community 0 - "VGD::ClaudeChat::Chat"
Cohesion: 0.06
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Chat, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tab

### Community 1 - "VGD::ClaudeChat::Setup"
Cohesion: 0.16
Nodes (5): ReloadBox::UI, ReloadBox::UI::Menu, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Setup

### Community 2 - "ClaudeChatPinsTest"
Cohesion: 0.10
Nodes (8): ClaudeChatPinsTest, ClaudeChatPinsTest::Dialog, Geom::Vector3d, Numeric, Sketchup::Camera, Sketchup::InputPoint, Sketchup::View, UI

### Community 3 - "VGD::ClaudeChat::McpServer"
Cohesion: 0.15
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::McpServer, VGD::ClaudeChat::McpServer::Client, VGD::ClaudeChat::McpServer::Waiting

### Community 4 - "VGD::ClaudeChat::Models"
Cohesion: 0.18
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Models

### Community 5 - "VGD::ClaudeChat::Tools"
Cohesion: 0.09
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tools

### Community 8 - "ReloadBox"
Cohesion: 0.14
Nodes (6): ReloadBox, ReloadBox::ClaudeChat, ReloadBox::Sketchup, ReloadBox::Sketchup::AppObserver, ReloadBox::Sketchup::Model, ReloadBox::Sketchup::ModelObserver

### Community 9 - "VGD::ClaudeChat::Turn"
Cohesion: 0.23
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Turn

### Community 11 - "ClaudeChatEnginesTest"
Cohesion: 0.17
Nodes (5): ClaudeChatEnginesTest, ClaudeChatEnginesTest::Server, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Meter

### Community 12 - "test_ui.cjs"
Cohesion: 0.18
Nodes (6): { chromium }, failures, fs, PAGE, path, { pathToFileURL }

### Community 15 - "VGD::ClaudeChat::Skills"
Cohesion: 0.14
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Skills, VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 16 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (15): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Claude Chat, Đóng gói, Geom (+7 more)

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.12
Nodes (15): Comment trên model, Cài một lần trên mỗi máy, Cấp độ quyền, Cần biết, Dùng, Dùng Gemini hoặc ChatGPT (thử nghiệm), Dựng hình và kiểm khối chồng nhau, Hoàn tác và bản sao lưu (+7 more)

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.12
Nodes (15): Comment ghim trên model, Cách hoạt động, Cấp độ quyền và luật cứng, Dựng, đo, tìm khối chồng nhau, Giao diện, Giọng nói, Hoàn tác, sao lưu, phần người dùng tự sửa, Nhiều tab (SketchUp 2027) (+7 more)

### Community 19 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 21 - "VGD::ClaudeChat::TurnUndo"
Cohesion: 0.19
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::TurnUndo

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.12
Nodes (11): ClaudeChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Definition, Sketchup::Entity, Sketchup::Face, Sketchup::Group (+3 more)

### Community 28 - "VGD::ClaudeChat::Gate"
Cohesion: 0.11
Nodes (7): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Gate, VGD::ClaudeChat::Gate::Verdict, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Risk

### Community 29 - "VGD::ClaudeChat::Guard"
Cohesion: 0.07
Nodes (9): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Guard, VGD::ClaudeChat::Guard::Refused, VGD::ClaudeChat::Permit, VGD, VGD::ClaudeChat, VGD::ClaudeChat::RubyRunner (+1 more)

### Community 30 - "ClaudeChatGateTest"
Cohesion: 0.26
Nodes (3): ClaudeChatGateTest, Sketchup, Sketchup::View

### Community 31 - "VGD::ClaudeChat::Consent"
Cohesion: 0.20
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Consent

### Community 32 - "VGD::ClaudeChat::Pins"
Cohesion: 0.09
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Pins, VGD::ClaudeChat::Pins::Spot

### Community 33 - "Geom::Transformation"
Cohesion: 0.27
Nodes (3): Geom, Geom::Point3d, Geom::Transformation

### Community 34 - "VGD::ClaudeChat::PinPanel"
Cohesion: 0.22
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::PinPanel

### Community 35 - "Sketchup::Model"
Cohesion: 0.06
Nodes (8): Sketchup, Sketchup::Definition, Sketchup::Entity, Sketchup::Instance, Sketchup::Model, Sketchup::Overlay, Sketchup::Overlays, Sketchup::Selection

### Community 37 - "VGD::ClaudeChat::Limits"
Cohesion: 0.22
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Limits

### Community 38 - "FakeAttributes"
Cohesion: 0.33
Nodes (3): FakeAttributes, FakeModel::Box, FakeModel::Named

### Community 40 - "VGD::ClaudeChat::Voice"
Cohesion: 0.30
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Voice

### Community 45 - "VGD::ClaudeChat::Engines"
Cohesion: 0.33
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Engines, VGD::ClaudeChat::Engines::Request

### Community 46 - "VGD::ClaudeChat::PinOverlay"
Cohesion: 0.15
Nodes (5): Geom::BoundingBox, VGD, VGD::ClaudeChat, VGD::ClaudeChat::PinOverlay, VGD::ClaudeChat::PinView

### Community 47 - "ClaudeChatSolidsTest"
Cohesion: 0.06
Nodes (18): ClaudeChatSolidsTest, Geom, Geom::Point3d, Geom::Transformation, Numeric, Sketchup, Sketchup::Bounds, Sketchup::Definition (+10 more)

### Community 48 - "VGD::ClaudeChat::Solids"
Cohesion: 0.14
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Solids, VGD::ClaudeChat::Solids::Overlap, VGD::ClaudeChat::Solids::Solid

### Community 49 - "VGD::ClaudeChat::Builder"
Cohesion: 0.17
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Builder, VGD::ClaudeChat::Builder::BadInput, VGD::ClaudeChat::Builder::Item

### Community 51 - "ReloadBox::UI::Toolbar"
Cohesion: 0.15
Nodes (4): ReloadBox::UI::Command, ReloadBox::UI::Toolbar, menu(), VGD

### Community 54 - "VGD::ClaudeChat::Backup"
Cohesion: 0.31
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Backup

### Community 55 - "VGD::ClaudeChat::Changes"
Cohesion: 0.29
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Changes

### Community 56 - "Dựng hình nhiều món (tủ, nội thất, công trình)"
Cohesion: 0.33
Nodes (5): Dựng, Dựng hình nhiều món (tủ, nội thất, công trình), Kiểm trước khi báo xong, Sửa, Trước khi dựng

### Community 57 - "Vật liệu, hatch mặt cắt, tag và scene"
Cohesion: 0.40
Nodes (4): Hatch mặt cắt (SketchUp 2027), Tag và scene, Vật liệu, hatch mặt cắt, tag và scene, Vật liệu và vân

### Community 58 - "VGD::ClaudeChat::Query"
Cohesion: 0.36
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Query

## Knowledge Gaps
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::ClaudeChat::Chat` connect `VGD::ClaudeChat::Chat` to `ClaudeChatEnginesTest`, `VGD::ClaudeChat`, `VGD::ClaudeChat::Changes`, `.save_setting`?**
  _High betweenness centrality (0.204) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Chat` be split into smaller, more focused modules?**
  _Cohesion score 0.06073674752920036 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Tools` connect `VGD::ClaudeChat::Tools` to `VGD::ClaudeChat::Chat`, `ClaudeChatPinsTest`?**
  _High betweenness centrality (0.195) - this node is a cross-community bridge._
- **Should `ClaudeChatPinsTest` be split into smaller, more focused modules?**
  _Cohesion score 0.09617486338797815 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::McpServer` be split into smaller, more focused modules?**
  _Cohesion score 0.14814814814814814 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::Tools` be split into smaller, more focused modules?**
  _Cohesion score 0.09351256575102279 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::Engines::Claude` be split into smaller, more focused modules?**
  _Cohesion score 0.10256410256410256 - nodes in this community are weakly interconnected._