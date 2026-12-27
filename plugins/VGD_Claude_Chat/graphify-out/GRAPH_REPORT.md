# Graph Report - VGD_Claude_Chat  (2026-12-27)

## Corpus Check
- 102 files · ~160,818 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: (none) 2, .dxf 2, .woff2 2)

## Summary
- 2759 nodes · 6604 edges · 122 communities (70 shown, 52 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 84 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e982e569`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::ClaudeChat::Chat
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
- max_that.py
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
- Geom::BoundingBox
- VGD::ClaudeChat::Editor
- ClaudeChatPinsTest
- FakeModel::Item
- VGD::ClaudeChat::Scenes
- FakeAttributes
- ClaudeChatStandardsTest
- VGD::ClaudeChat::Voice
- VGD::ClaudeChat::Shot
- .v
- FakeModel::Definition
- VGD::ClaudeChat::LayoutBook
- VGD::ClaudeChat::Engines
- VGD::ClaudeChat::Office
- ClaudeChatSolidsTest
- VGD::ClaudeChat::Solids
- VGD::ClaudeChat::Builder
- VGD::ClaudeChat
- files.js
- VGD::ClaudeChat::Backup
- VGD::ClaudeChat::Links
- package.json
- VGD::ClaudeChat::Rules
- VGD::ClaudeChat::Outside
- ClaudeChatSurveyTest
- VGD::ClaudeChat::Takeoff
- .multi?
- VGD::ClaudeChat::WinProcess
- VGD::ClaudeChat::Checkup
- ClaudeChatOutsideTest
- fake_hinh.rb
- Sketchup
- UI::HtmlDialog
- VGD::ClaudeChat::PinPanel
- Sketchup::Instance
- ReloadBox::UI
- Sketchup::Entities
- VGD::ClaudeChat::Dxf
- .command
- VGD::ClaudeChat::Skills
- Sketchup::Bounds
- VGD::ClaudeChat::AppWatcher
- Sketchup::Face
- VGD::ClaudeChat::Shape
- Sketchup::Model
- ClaudeChatDockTest::Fake
- ClaudeChatLinksTest
- ClaudeChatLayoutTest
- VGD::ClaudeChat::Dock
- .run_dir
- VGD::ClaudeChat::WinWindow
- ClaudeChatEditorTest
- VGD::ClaudeChat::Changes
- Dựng hình nhiều món (tủ, nội thất, công trình)
- .plus
- Vật liệu, hatch mặt cắt, tag và scene
- .scan
- layout.md
- Sketchup::Model
- .copy
- Layout::Document
- ClaudeChatShotsTest
- ClaudeChatRealLinksTest
- .change!
- Sketchup::InputPoint
- Layout
- VGD
- VGD::ClaudeChat::Mcpb
- Sketchup::Model
- .entities
- Sketchup
- Layout::Style
- Layout::FormattedText
- .make
- Sketchup::Instance
- VGD
- noi_gia.rb
- ClaudeChatPinsTest::Dialog

## God Nodes (most connected - your core abstractions)
1. `VGD::ClaudeChat::Chat` - 117 edges
2. `VGD::ClaudeChat::Tools` - 96 edges
3. `VGD::ClaudeChat::Outside` - 77 edges
4. `VGD::ClaudeChat::Editor` - 67 edges
5. `ClaudeChatChatTest` - 58 edges
6. `VGD::ClaudeChat::LayoutBook` - 52 edges
7. `VGD::ClaudeChat::Gate` - 48 edges
8. `VGD::ClaudeChat::Survey` - 47 edges
9. `VGD::ClaudeChat::Pins` - 47 edges
10. `ClaudeChatOutsideTest` - 42 edges

## Surprising Connections (you probably didn't know these)
- `Sketchup::Model` --mixes_in--> `FakeAttributes`  [EXTRACTED]
  dev/test_gate.rb → dev/fake_model.rb

## Import Cycles
- None detected.

## Communities (122 total, 52 thin omitted)

### Community 1 - "VGD::ClaudeChat::Setup"
Cohesion: 0.25
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Setup

### Community 2 - "VGD::ClaudeChat::StandardsSync"
Cohesion: 0.11
Nodes (9): VGD, VGD::ClaudeChat, VGD::ClaudeChat::StandardsSync, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Standards, VGD::ClaudeChat::Standards::BadSet, VGD::ClaudeChat::Standards::Set (+1 more)

### Community 3 - "VGD::ClaudeChat::McpServer"
Cohesion: 0.07
Nodes (9): VGD, VGD::ClaudeChat, VGD::ClaudeChat::McpServer, VGD::ClaudeChat::McpServer::Client, VGD::ClaudeChat::McpServer::Waiting, VGD, VGD::ClaudeChat, VGD::ClaudeChat::OutsideServer (+1 more)

### Community 4 - "VGD::ClaudeChat::Models"
Cohesion: 0.24
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Models

### Community 5 - "VGD::ClaudeChat::Tools"
Cohesion: 0.13
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tools

### Community 8 - "ReloadBox"
Cohesion: 0.11
Nodes (8): ReloadBox, ReloadBox::ClaudeChat, ReloadBox::Sketchup, ReloadBox::Sketchup::AppObserver, ReloadBox::Sketchup::Http, ReloadBox::Sketchup::Http::Request, ReloadBox::Sketchup::Model, ReloadBox::Sketchup::ModelObserver

### Community 9 - "VGD::ClaudeChat::Turn"
Cohesion: 0.23
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Turn

### Community 11 - "ClaudeChatEnginesTest"
Cohesion: 0.07
Nodes (11): ClaudeChatEnginesTest, ClaudeChatEnginesTest::Server, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Limits, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Meter (+3 more)

### Community 12 - "test_files_ui.cjs"
Cohesion: 0.06
Nodes (29): { chromium }, failures, fs, PAGE, path, { pathToFileURL }, { chromium }, failures (+21 more)

### Community 15 - "VGD::ClaudeChat::Store"
Cohesion: 0.11
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Store

### Community 16 - "VGD Claude Chat"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Claude Chat, Đóng gói

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.08
Nodes (24): Bóc khối lượng, soát model, tạo scene, Cho Claude Code hoặc app Claude nối vào SketchUp, Comment trên model, Cài một lần trên mỗi máy, Cấp độ quyền, Cần biết, Dùng, Dùng 3ds Max và AutoCAD từ khung chat (+16 more)

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.08
Nodes (23): 3ds Max và AutoCAD trong khung chat (`links.rb`, `relay.rb`), Bot tự hoàn tác (`undo_last`: `own_undo.rb`), Chụp ảnh (`screenshot`: `shot.rb`, `view_state.rb`), Claude bên ngoài (`outside.rb`, `outside_server.rb`, `outside/bridge.js`), Comment ghim trên model, Cách hoạt động, Cấp độ quyền và luật cứng, Dựng, đo, tìm khối chồng nhau (+15 more)

### Community 19 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 21 - "VGD::ClaudeChat::TurnUndo"
Cohesion: 0.06
Nodes (10): VGD, VGD::ClaudeChat, VGD::ClaudeChat::OwnUndo, VGD, VGD::ClaudeChat, VGD::ClaudeChat::TurnUndo, VGD, VGD::ClaudeChat (+2 more)

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.12
Nodes (11): ClaudeChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Definition, Sketchup::Entity, Sketchup::Face, Sketchup::Group (+3 more)

### Community 28 - "VGD::ClaudeChat::Gate"
Cohesion: 0.10
Nodes (7): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Gate, VGD::ClaudeChat::Gate::Verdict, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Risk

### Community 29 - "VGD::ClaudeChat::Guard"
Cohesion: 0.05
Nodes (12): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Guard, VGD::ClaudeChat::Guard::Refused, VGD::ClaudeChat::Permit, VGD, VGD::ClaudeChat, VGD::ClaudeChat::PluginCommands (+4 more)

### Community 30 - "ClaudeChatGateTest"
Cohesion: 0.21
Nodes (4): ClaudeChatGateTest, Sketchup, Sketchup::View, UI

### Community 31 - "VGD::ClaudeChat::Consent"
Cohesion: 0.20
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Consent

### Community 32 - "VGD::ClaudeChat::Pins"
Cohesion: 0.15
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Pins, VGD::ClaudeChat::Pins::Spot

### Community 33 - "Geom::BoundingBox"
Cohesion: 0.10
Nodes (8): Geom, Geom::BoundingBox, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Numeric, Sketchup::Camera, UI

### Community 34 - "VGD::ClaudeChat::Editor"
Cohesion: 0.08
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Editor, VGD::ClaudeChat::Editor::BadInput, VGD::ClaudeChat::Editor::Place

### Community 37 - "VGD::ClaudeChat::Scenes"
Cohesion: 0.21
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Scenes

### Community 38 - "FakeAttributes"
Cohesion: 0.15
Nodes (5): FakeAttributes, FakeModel::Box, FakeModel::Move, FakeModel::Named, Sketchup::Model

### Community 39 - "ClaudeChatStandardsTest"
Cohesion: 0.15
Nodes (6): ClaudeChatStandardsTest, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, UI

### Community 40 - "VGD::ClaudeChat::Voice"
Cohesion: 0.30
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Voice

### Community 41 - "VGD::ClaudeChat::Shot"
Cohesion: 0.11
Nodes (7): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Shot, VGD::ClaudeChat::Shot::BadInput, VGD, VGD::ClaudeChat, VGD::ClaudeChat::ViewState

### Community 42 - ".v"
Cohesion: 0.22
Nodes (3): Geom, Geom::Transformation, Sketchup::FakeEdge

### Community 44 - "VGD::ClaudeChat::LayoutBook"
Cohesion: 0.08
Nodes (11): Geom, Geom::Bounds2d, Geom::Point2d, Geom::Transformation2d, Geom::Vector2d, VGD, VGD::ClaudeChat, VGD::ClaudeChat::LayoutBook (+3 more)

### Community 45 - "VGD::ClaudeChat::Engines"
Cohesion: 0.22
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Engines

### Community 46 - "VGD::ClaudeChat::Office"
Cohesion: 0.13
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Office, VGD::ClaudeChat::Office::BadFile, VGD::ClaudeChat::Office::Zip

### Community 48 - "VGD::ClaudeChat::Solids"
Cohesion: 0.14
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Solids, VGD::ClaudeChat::Solids::Overlap, VGD::ClaudeChat::Solids::Solid, VGD::ClaudeChat::Survey::Side

### Community 49 - "VGD::ClaudeChat::Builder"
Cohesion: 0.17
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Builder, VGD::ClaudeChat::Builder::BadInput, VGD::ClaudeChat::Builder::Item

### Community 51 - "files.js"
Cohesion: 0.11
Nodes (26): addFiles(), addImage(), answerWait(), base64(), drawPage(), ending(), fileQueue, fileResult() (+18 more)

### Community 52 - "VGD::ClaudeChat::Backup"
Cohesion: 0.26
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Backup

### Community 53 - "VGD::ClaudeChat::Links"
Cohesion: 0.06
Nodes (10): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Links, VGD::ClaudeChat::Links::Cad, VGD::ClaudeChat::Links::Job, VGD::ClaudeChat::Links::Link, VGD::ClaudeChat::Links::Max, VGD (+2 more)

### Community 54 - "package.json"
Cohesion: 0.12
Nodes (15): noAwait, out, version, copy(), description, devDependencies, core-js@3.45.1, esbuild@0.28.2 (+7 more)

### Community 56 - "VGD::ClaudeChat::Rules"
Cohesion: 0.13
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Rules, VGD::ClaudeChat::Rules::BadRule

### Community 57 - "VGD::ClaudeChat::Outside"
Cohesion: 0.06
Nodes (8): VGD::ClaudeChat::InsideServer, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Outside, VGD::ClaudeChat::Outside::Batch, VGD::ClaudeChat::Outside::Call, VGD::ClaudeChat::Outside::Question, VGD::ClaudeChat::Outside::Session

### Community 59 - "VGD::ClaudeChat::Takeoff"
Cohesion: 0.18
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Takeoff, VGD::ClaudeChat::Takeoff::Line

### Community 60 - ".multi?"
Cohesion: 0.12
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tab

### Community 61 - "VGD::ClaudeChat::WinProcess"
Cohesion: 0.36
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 62 - "VGD::ClaudeChat::Checkup"
Cohesion: 0.13
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Checkup, VGD::ClaudeChat::Checkup::Finding

### Community 63 - "ClaudeChatOutsideTest"
Cohesion: 0.15
Nodes (6): ClaudeChatOutsideTest, ClaudeChatOutsideTest::Ask, ClaudeChatOutsideTest::Second, Numeric, VGD, VGD::ClaudeChat

### Community 64 - "fake_hinh.rb"
Cohesion: 0.15
Nodes (6): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Numeric, Sketchup::Material

### Community 65 - "Sketchup"
Cohesion: 0.12
Nodes (6): Sketchup, Sketchup::Instance, Sketchup::Marked, Sketchup::Page, Sketchup::SectionPlane, Sketchup::View

### Community 66 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (9): Geom, Geom::Point3d, Sketchup, UI, UI::HtmlDialog, VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess (+1 more)

### Community 67 - "VGD::ClaudeChat::PinPanel"
Cohesion: 0.06
Nodes (10): Sketchup::Color, VGD, VGD::ClaudeChat, VGD::ClaudeChat::PinPanel, VGD, VGD::ClaudeChat, VGD::ClaudeChat::PinDrawing, VGD::ClaudeChat::PinOverlay (+2 more)

### Community 68 - "Sketchup::Instance"
Cohesion: 0.18
Nodes (4): Sketchup, Sketchup::Definition, Sketchup::Entities, Sketchup::Instance

### Community 69 - "ReloadBox::UI"
Cohesion: 0.10
Nodes (6): ReloadBox::UI, ReloadBox::UI::Command, ReloadBox::UI::Menu, ReloadBox::UI::Toolbar, menu(), VGD

### Community 70 - "Sketchup::Entities"
Cohesion: 0.15
Nodes (5): Sketchup::Definition, Sketchup::Definitions, Sketchup::Entities, Sketchup::NamedList, Sketchup::Pages

### Community 72 - "VGD::ClaudeChat::Dxf"
Cohesion: 0.29
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Dxf

### Community 74 - "VGD::ClaudeChat::Skills"
Cohesion: 0.18
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Skills

### Community 78 - "VGD::ClaudeChat::Shape"
Cohesion: 0.16
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Shape, VGD::ClaudeChat::Shape::BadSize, VGD::ClaudeChat::Shape::Edge, VGD::ClaudeChat::Shape::Side

### Community 80 - "ClaudeChatDockTest::Fake"
Cohesion: 0.13
Nodes (6): ClaudeChatDockTest, ClaudeChatDockTest::Fake, Sketchup, Sketchup::Model, Sketchup::View, UI

### Community 83 - "VGD::ClaudeChat::Dock"
Cohesion: 0.13
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Dock

### Community 84 - ".run_dir"
Cohesion: 0.15
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Attachments, VGD::ClaudeChat::Attachments::BadFile

### Community 86 - "VGD::ClaudeChat::WinWindow"
Cohesion: 0.18
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinWindow

### Community 88 - "VGD::ClaudeChat::Changes"
Cohesion: 0.19
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Changes

### Community 89 - "Dựng hình nhiều món (tủ, nội thất, công trình)"
Cohesion: 0.33
Nodes (5): Dựng, Dựng hình nhiều món (tủ, nội thất, công trình), Kiểm trước khi báo xong, Sửa, Trước khi dựng

### Community 90 - ".plus"
Cohesion: 0.23
Nodes (3): Sketchup::Vertex, Bsp, Bsp::Node

### Community 91 - "Vật liệu, hatch mặt cắt, tag và scene"
Cohesion: 0.40
Nodes (4): Hatch mặt cắt (SketchUp 2027), Tag và scene, Vật liệu, hatch mặt cắt, tag và scene, Vật liệu và vân

### Community 92 - ".scan"
Cohesion: 0.13
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Survey::Thing, VGD, VGD::ClaudeChat, VGD::ClaudeChat::TagKinds

### Community 97 - "Layout::Document"
Cohesion: 0.19
Nodes (3): Layout::Document, Layout::Page, Layout::PageInfo

### Community 99 - "ClaudeChatShotsTest"
Cohesion: 0.12
Nodes (10): ClaudeChatShotsTest, Sketchup, Sketchup::Bounds, Sketchup::Camera, Sketchup::Instance, Sketchup::Model, Sketchup::Model::Styles, Sketchup::Page (+2 more)

### Community 104 - "Layout"
Cohesion: 0.20
Nodes (6): Layout, Layout::AngularDimension, Layout::Layer, Layout::LockedEntityError, Layout::LockedLayerError, Layout::Rectangle

### Community 106 - "VGD::ClaudeChat::Mcpb"
Cohesion: 0.32
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Mcpb

### Community 109 - "Sketchup"
Cohesion: 0.16
Nodes (6): Sketchup, Sketchup::Definition, Sketchup::Entity, Sketchup::Overlay, Sketchup::Overlays, Sketchup::Selection

### Community 112 - "Layout::FormattedText"
Cohesion: 0.20
Nodes (3): Layout::FormattedText, Layout::Group, Layout::LinearDimension

## Knowledge Gaps
- **52 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::ClaudeChat::Tools` connect `VGD::ClaudeChat::Tools` to `VGD::ClaudeChat::Chat`, `VGD::ClaudeChat::LayoutBook`, `VGD::ClaudeChat::Outside`, `VGD::ClaudeChat::Checkup`, `.run_dir`, `.call`, `.text`, `.measure`, `.takeoff_report`, `.screenshot`, `.topics`?**
  _High betweenness centrality (0.156) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::StandardsSync` be split into smaller, more focused modules?**
  _Cohesion score 0.11153846153846154 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Outside` connect `VGD::ClaudeChat::Outside` to `VGD::ClaudeChat::TurnUndo`, `VGD::ClaudeChat::AppWatcher`?**
  _High betweenness centrality (0.156) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::McpServer` be split into smaller, more focused modules?**
  _Cohesion score 0.06753246753246753 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Chat` connect `VGD::ClaudeChat::Chat` to `ClaudeChatEnginesTest`, `VGD::ClaudeChat::Store`, `VGD::ClaudeChat`, `VGD::ClaudeChat::Backup`, `.add_callbacks`, `VGD::ClaudeChat::Rules`, `.multi?`, `ClaudeChatOutsideTest`, `VGD::ClaudeChat::Skills`, `VGD::ClaudeChat::AppWatcher`, `VGD::ClaudeChat::Changes`, `VGD`, `VGD`?**
  _High betweenness centrality (0.088) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Tools` be split into smaller, more focused modules?**
  _Cohesion score 0.12615384615384614 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::Engines::Claude` be split into smaller, more focused modules?**
  _Cohesion score 0.09359605911330049 - nodes in this community are weakly interconnected._