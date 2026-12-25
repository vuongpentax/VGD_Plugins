# Graph Report - VGD_Claude_Chat  (2026-12-25)

## Corpus Check
- 73 files · ~105,977 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: (none) 2, .dxf 2, .woff2 2)

## Summary
- 1788 nodes · 4085 edges · 95 communities (52 shown, 43 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 41 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `76d8fde3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::ClaudeChat::Setup
- VGD::ClaudeChat::StandardsSync
- VGD::ClaudeChat::McpServer
- VGD::ClaudeChat::Models
- VGD::ClaudeChat::Tools
- VGD::ClaudeChat::Engines::Claude
- VGD::ClaudeChat::Engines::OpenAI
- ReloadBox
- VGD::ClaudeChat::Turn
- VGD::ClaudeChat::Engines::Google
- ClaudeChatEnginesTest
- test_files_ui.cjs
- VGD::ClaudeChat::Survey
- VGD::ClaudeChat::Engines::Base
- VGD::ClaudeChat::Store
- VGD Claude Chat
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
- VGD::ClaudeChat::PinTool
- Sketchup::Model
- FakeModel::Item
- VGD::ClaudeChat::Scenes
- FakeAttributes
- ClaudeChatStandardsTest
- VGD::ClaudeChat::Voice
- Sketchup::Model
- Ve
- FakeModel::Definition
- VGD::ClaudeChat::Limits
- VGD::ClaudeChat::Engines
- VGD::ClaudeChat::Office
- ClaudeChatSolidsTest
- VGD::ClaudeChat::Solids
- VGD::ClaudeChat::Builder
- VGD::ClaudeChat
- files.js
- VGD::ClaudeChat::Chat
- package.json
- ReloadBox::UI::Toolbar
- ClaudeChatSurveyTest
- VGD::ClaudeChat::Takeoff
- .multi?
- VGD::ClaudeChat::WinProcess
- VGD::ClaudeChat::Checkup
- VGD
- fake_hinh.rb
- Sketchup
- VGD::ClaudeChat::Skills
- VGD::ClaudeChat::PinPanel
- .scan
- Sketchup::Camera
- Sketchup::Entities
- VGD::ClaudeChat::PinOverlay
- VGD::ClaudeChat::Dxf
- VGD::ClaudeChat::PinDrawing
- Sketchup::Bounds
- VGD::ClaudeChat::AppWatcher
- Sketchup::Face
- Sketchup::SectionPlane
- Sketchup::Model
- VGD::ClaudeChat::WinProcess
- test_pins.rb
- Geom::Transformation
- survey.rb
- VGD
- VGD
- VGD::ClaudeChat::Changes
- Dựng hình nhiều món (tủ, nội thất, công trình)
- Vật liệu, hatch mặt cắt, tag và scene
- layout.md

## God Nodes (most connected - your core abstractions)
1. `VGD::ClaudeChat::Chat` - 108 edges
2. `VGD::ClaudeChat::Tools` - 80 edges
3. `ClaudeChatChatTest` - 56 edges
4. `VGD::ClaudeChat::Survey` - 47 edges
5. `VGD::ClaudeChat::Pins` - 47 edges
6. `VGD::ClaudeChat::Gate` - 37 edges
7. `VGD::ClaudeChat::Engines::Claude` - 34 edges
8. `VGD::ClaudeChat::Checkup` - 32 edges
9. `VGD::ClaudeChat::Engines::OpenAI` - 28 edges
10. `ClaudeChatPinsTest` - 27 edges

## Surprising Connections (you probably didn't know these)
- `Sketchup::Model` --mixes_in--> `FakeAttributes`  [EXTRACTED]
  dev/test_gate.rb → dev/fake_model.rb

## Import Cycles
- None detected.

## Communities (95 total, 43 thin omitted)

### Community 1 - "VGD::ClaudeChat::Setup"
Cohesion: 0.25
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Setup

### Community 2 - "VGD::ClaudeChat::StandardsSync"
Cohesion: 0.08
Nodes (12): VGD, VGD::ClaudeChat, VGD::ClaudeChat::KeyBox, VGD, VGD::ClaudeChat, VGD::ClaudeChat::StandardsSync, VGD, VGD::ClaudeChat (+4 more)

### Community 3 - "VGD::ClaudeChat::McpServer"
Cohesion: 0.16
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::McpServer, VGD::ClaudeChat::McpServer::Client, VGD::ClaudeChat::McpServer::Waiting

### Community 4 - "VGD::ClaudeChat::Models"
Cohesion: 0.18
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Models

### Community 5 - "VGD::ClaudeChat::Tools"
Cohesion: 0.07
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

### Community 12 - "test_files_ui.cjs"
Cohesion: 0.10
Nodes (12): { chromium }, failures, fs, PAGE, path, { pathToFileURL }, { chromium }, failures (+4 more)

### Community 15 - "VGD::ClaudeChat::Store"
Cohesion: 0.06
Nodes (14): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Attachments, VGD::ClaudeChat::Attachments::BadFile, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Backup, VGD (+6 more)

### Community 16 - "VGD Claude Chat"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Claude Chat, Đóng gói

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.10
Nodes (19): Bóc khối lượng, soát model, tạo scene, Comment trên model, Cài một lần trên mỗi máy, Cấp độ quyền, Cần biết, Dùng, Dùng Gemini hoặc ChatGPT (thử nghiệm), Dựng hình và kiểm khối chồng nhau (+11 more)

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.11
Nodes (16): Comment ghim trên model, Cách hoạt động, Cấp độ quyền và luật cứng, Dựng, đo, tìm khối chồng nhau, Giao diện, Giọng nói, Hoàn tác, sao lưu, phần người dùng tự sửa, Nhiều tab (SketchUp 2027) (+8 more)

### Community 19 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 21 - "VGD::ClaudeChat::TurnUndo"
Cohesion: 0.19
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::TurnUndo

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.12
Nodes (11): ClaudeChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Definition, Sketchup::Entity, Sketchup::Face, Sketchup::Group (+3 more)

### Community 27 - "ClaudeChatChatTest"
Cohesion: 0.12
Nodes (6): ClaudeChatChatTest, Geom, Geom::Point3d, Sketchup, UI, UI::HtmlDialog

### Community 28 - "VGD::ClaudeChat::Gate"
Cohesion: 0.11
Nodes (7): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Gate, VGD::ClaudeChat::Gate::Verdict, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Risk

### Community 29 - "VGD::ClaudeChat::Guard"
Cohesion: 0.07
Nodes (9): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Guard, VGD::ClaudeChat::Guard::Refused, VGD::ClaudeChat::Permit, VGD, VGD::ClaudeChat, VGD::ClaudeChat::RubyRunner (+1 more)

### Community 30 - "ClaudeChatGateTest"
Cohesion: 0.27
Nodes (3): ClaudeChatGateTest, Sketchup, Sketchup::View

### Community 31 - "VGD::ClaudeChat::Consent"
Cohesion: 0.20
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Consent

### Community 32 - "VGD::ClaudeChat::Pins"
Cohesion: 0.14
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Pins, VGD::ClaudeChat::Pins::Spot

### Community 35 - "Sketchup::Model"
Cohesion: 0.06
Nodes (12): ClaudeChatPinsTest, ClaudeChatPinsTest::Dialog, Sketchup, Sketchup::Definition, Sketchup::Entity, Sketchup::InputPoint, Sketchup::Instance, Sketchup::Model (+4 more)

### Community 38 - "FakeAttributes"
Cohesion: 0.33
Nodes (3): FakeAttributes, FakeModel::Box, FakeModel::Named

### Community 39 - "ClaudeChatStandardsTest"
Cohesion: 0.17
Nodes (6): ClaudeChatStandardsTest, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, UI

### Community 40 - "VGD::ClaudeChat::Voice"
Cohesion: 0.30
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Voice

### Community 44 - "VGD::ClaudeChat::Limits"
Cohesion: 0.13
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Limits, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Query

### Community 45 - "VGD::ClaudeChat::Engines"
Cohesion: 0.33
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Engines, VGD::ClaudeChat::Engines::Request

### Community 46 - "VGD::ClaudeChat::Office"
Cohesion: 0.13
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Office, VGD::ClaudeChat::Office::BadFile, VGD::ClaudeChat::Office::Zip

### Community 48 - "VGD::ClaudeChat::Solids"
Cohesion: 0.13
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Solids, VGD::ClaudeChat::Solids::Overlap, VGD::ClaudeChat::Solids::Solid

### Community 49 - "VGD::ClaudeChat::Builder"
Cohesion: 0.17
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Builder, VGD::ClaudeChat::Builder::BadInput, VGD::ClaudeChat::Builder::Item

### Community 51 - "files.js"
Cohesion: 0.11
Nodes (26): addFiles(), addImage(), answerWait(), base64(), drawPage(), ending(), fileQueue, fileResult() (+18 more)

### Community 54 - "package.json"
Cohesion: 0.12
Nodes (15): noAwait, out, version, copy(), description, devDependencies, core-js@3.45.1, esbuild@0.28.2 (+7 more)

### Community 56 - "ReloadBox::UI::Toolbar"
Cohesion: 0.11
Nodes (6): ReloadBox::UI, ReloadBox::UI::Command, ReloadBox::UI::Menu, ReloadBox::UI::Toolbar, menu(), VGD

### Community 59 - "VGD::ClaudeChat::Takeoff"
Cohesion: 0.17
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Takeoff, VGD::ClaudeChat::Takeoff::Line

### Community 60 - ".multi?"
Cohesion: 0.15
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tab

### Community 61 - "VGD::ClaudeChat::WinProcess"
Cohesion: 0.36
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 62 - "VGD::ClaudeChat::Checkup"
Cohesion: 0.13
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Checkup, VGD::ClaudeChat::Checkup::Finding

### Community 64 - "fake_hinh.rb"
Cohesion: 0.25
Nodes (4): Geom::Point3d, Geom::Vector3d, Numeric, Sketchup::Material

### Community 65 - "Sketchup"
Cohesion: 0.14
Nodes (4): Sketchup::Instance, Sketchup::Layer, Sketchup::Marked, Sketchup::Page

### Community 66 - "VGD::ClaudeChat::Skills"
Cohesion: 0.22
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Skills

### Community 68 - ".scan"
Cohesion: 0.14
Nodes (4): VGD::ClaudeChat::Survey::Thing, VGD, VGD::ClaudeChat, VGD::ClaudeChat::TagKinds

### Community 70 - "Sketchup::Entities"
Cohesion: 0.14
Nodes (7): Sketchup, Sketchup::Definitions, Sketchup::Entities, Sketchup::NamedList, Sketchup::Pages, Sketchup::Vertex, Sketchup::View

### Community 71 - "VGD::ClaudeChat::PinOverlay"
Cohesion: 0.20
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::PinOverlay, VGD::ClaudeChat::PinView

### Community 72 - "VGD::ClaudeChat::Dxf"
Cohesion: 0.29
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Dxf

### Community 80 - "VGD::ClaudeChat::WinProcess"
Cohesion: 0.38
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 81 - "test_pins.rb"
Cohesion: 0.15
Nodes (5): Geom, Geom::BoundingBox, Geom::Point3d, Numeric, UI

### Community 82 - "Geom::Transformation"
Cohesion: 0.20
Nodes (3): Geom, Geom::Transformation, Sketchup::Definition

### Community 83 - "survey.rb"
Cohesion: 0.40
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Survey::Room, VGD::ClaudeChat::Survey::Side

### Community 88 - "VGD::ClaudeChat::Changes"
Cohesion: 0.25
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Changes

### Community 89 - "Dựng hình nhiều món (tủ, nội thất, công trình)"
Cohesion: 0.33
Nodes (5): Dựng, Dựng hình nhiều món (tủ, nội thất, công trình), Kiểm trước khi báo xong, Sửa, Trước khi dựng

### Community 91 - "Vật liệu, hatch mặt cắt, tag và scene"
Cohesion: 0.40
Nodes (4): Hatch mặt cắt (SketchUp 2027), Tag và scene, Vật liệu, hatch mặt cắt, tag và scene, Vật liệu và vân

## Knowledge Gaps
- **43 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::ClaudeChat::Chat` connect `VGD::ClaudeChat::Chat` to `.run_turn`, `ClaudeChatEnginesTest`, `VGD::ClaudeChat`, `.visible?`, `.push`, `.run_turn`, `.multi?`, `VGD`, `.push_state`, `VGD::ClaudeChat::Changes`?**
  _High betweenness centrality (0.184) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::StandardsSync` be split into smaller, more focused modules?**
  _Cohesion score 0.08490566037735849 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Tools` connect `VGD::ClaudeChat::Tools` to `.run_turn`?**
  _High betweenness centrality (0.184) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Tools` be split into smaller, more focused modules?**
  _Cohesion score 0.06621067031463748 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Gate` connect `VGD::ClaudeChat::Gate` to `VGD::ClaudeChat::Tools`, `ClaudeChatToolsTest`, `VGD::ClaudeChat::Consent`, `.run_turn`?**
  _High betweenness centrality (0.100) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Engines::Claude` be split into smaller, more focused modules?**
  _Cohesion score 0.09359605911330049 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::Engines::OpenAI` be split into smaller, more focused modules?**
  _Cohesion score 0.11857707509881422 - nodes in this community are weakly interconnected._