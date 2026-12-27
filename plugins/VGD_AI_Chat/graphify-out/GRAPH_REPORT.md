# Graph Report - VGD_AI_Chat  (2026-12-27)

## Corpus Check
- 103 files · ~162,577 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: (none) 2, .dxf 2, .woff2 2)

## Summary
- 2781 nodes · 6639 edges · 112 communities (70 shown, 42 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 76 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `4f4b4755`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::AiChat::Tools
- VGD::AiChat::Editor
- VGD::AiChat::Gate
- VGD::AiChat::McpServer
- VGD::AiChat::TurnUndo
- VGD::AiChat::StandardsSync
- VGD::AiChat::Survey
- ReloadBox
- VGD::AiChat::Chat
- VGD::AiChat::Engines::Google
- AiChatEnginesTest
- test_files_ui.cjs
- VGD::AiChat::Checkup
- .settings
- VGD::AiChat::Dock
- VGD Claude Chat
- VGD Claude Chat: cài và dùng
- VGD Claude Chat 0.5.1
- VGD::AiChat::Shot
- max_that.py
- VGD::AiChat::Office
- files.js
- ClaudeChatToolsTest
- FakeModel
- VGD::AiChat::Engines::Claude
- .visible?
- AiChatChatTest
- VGD::AiChat::Shape
- VGD::AiChat::Guard
- AiChatGateTest
- VGD::AiChat::WinWindow
- VGD::AiChat::Scenes
- Geom::Transformation
- VGD::AiChat::Engines::OpenAI
- ClaudeChatPinsTest
- FakeModel::Item
- VGD::AiChat::Takeoff
- FakeAttributes
- AiChatStandardsTest
- .scan
- VGD::AiChat::Builder
- .v
- FakeModel::Definition
- VGD::AiChat::LayoutBook
- VGD::AiChat::Setup
- VGD::AiChat::Skills
- AiChatSolidsTest
- VGD::AiChat::Solids
- VGD::AiChat::Rules
- VGD::AiChat::Pins
- VGD::AiChat::Engines::Base
- .command
- VGD::AiChat::Links
- package.json
- VGD::AiChat::PinPanel
- VGD::AiChat::Consent
- VGD::AiChat::Outside
- AiChatSurveyTest
- VGD::AiChat::Turn
- .build_prompt
- VGD::AiChat::Dxf
- VGD::AiChat::Models
- AiChatOutsideTest
- fake_hinh.rb
- Sketchup
- UI::HtmlDialog
- VGD::AiChat::WinProcess
- Sketchup::Instance
- VGD::AiChat::Backup
- Sketchup::Entities
- VGD::AiChat::PinTool
- VGD::AiChat::Voice
- VGD::AiChat::Engines
- VGD::AiChat::Mcpb
- Sketchup::Bounds
- .current
- Sketchup::Face
- vgd-theme.js
- Sketchup::Model
- AiChatDockTest::Fake
- AiChatLinksTest
- AiChatLayoutTest
- Dựng hình nhiều món (tủ, nội thất, công trình)
- Vật liệu, hatch mặt cắt, tag và scene
- VGD
- AiChatEditorTest
- VGD
- VGD
- .plus
- VGD
- layout.md
- Sketchup::Model
- .copy
- Layout::Document
- ClaudeChatShotsTest
- AiChatRealLinksTest
- .change!
- test_pins.rb
- Layout
- VGD
- VGD::AiChat::PinOverlay
- .entities
- Layout::Style
- Layout::FormattedText
- .make
- VGD::AiChat::PinDrawing
- noi_gia.rb

## God Nodes (most connected - your core abstractions)
1. `VGD::AiChat::Chat` - 117 edges
2. `VGD::AiChat::Tools` - 96 edges
3. `VGD::AiChat::Outside` - 77 edges
4. `VGD::AiChat::Editor` - 67 edges
5. `AiChatChatTest` - 58 edges
6. `VGD::AiChat::LayoutBook` - 52 edges
7. `VGD::AiChat::Gate` - 48 edges
8. `VGD::AiChat::Pins` - 47 edges
9. `VGD::AiChat::Survey` - 47 edges
10. `AiChatOutsideTest` - 42 edges

## Surprising Connections (you probably didn't know these)
- `Sketchup::Model` --mixes_in--> `FakeAttributes`  [EXTRACTED]
  dev/test_gate.rb → dev/fake_model.rb

## Import Cycles
- None detected.

## Communities (112 total, 42 thin omitted)

### Community 0 - "VGD::AiChat::Tools"
Cohesion: 0.05
Nodes (7): VGD, VGD::AiChat, VGD::AiChat::Attachments, VGD::AiChat::Attachments::BadFile, VGD, VGD::AiChat, VGD::AiChat::Tools

### Community 1 - "VGD::AiChat::Editor"
Cohesion: 0.08
Nodes (5): VGD, VGD::AiChat, VGD::AiChat::Editor, VGD::AiChat::Editor::BadInput, VGD::AiChat::Editor::Place

### Community 2 - "VGD::AiChat::Gate"
Cohesion: 0.10
Nodes (7): VGD, VGD::AiChat, VGD::AiChat::Gate, VGD::AiChat::Gate::Verdict, VGD, VGD::AiChat, VGD::AiChat::Risk

### Community 3 - "VGD::AiChat::McpServer"
Cohesion: 0.07
Nodes (9): VGD, VGD::AiChat, VGD::AiChat::McpServer, VGD::AiChat::McpServer::Client, VGD::AiChat::McpServer::Waiting, VGD, VGD::AiChat, VGD::AiChat::OutsideServer (+1 more)

### Community 4 - "VGD::AiChat::TurnUndo"
Cohesion: 0.09
Nodes (6): VGD, VGD::AiChat, VGD::AiChat::OwnUndo, VGD, VGD::AiChat, VGD::AiChat::TurnUndo

### Community 6 - "VGD::AiChat::StandardsSync"
Cohesion: 0.11
Nodes (9): VGD, VGD::AiChat, VGD::AiChat::StandardsSync, VGD, VGD::AiChat, VGD::AiChat::Standards, VGD::AiChat::Standards::BadSet, VGD::AiChat::Standards::Set (+1 more)

### Community 7 - "VGD::AiChat::Survey"
Cohesion: 0.13
Nodes (5): VGD, VGD::AiChat, VGD::AiChat::Survey, VGD::AiChat::Survey::Room, VGD::AiChat::Survey::Side

### Community 8 - "ReloadBox"
Cohesion: 0.06
Nodes (12): ReloadBox, ReloadBox::AiChat, ReloadBox::Sketchup, ReloadBox::Sketchup::AppObserver, ReloadBox::Sketchup::Http, ReloadBox::Sketchup::Http::Request, ReloadBox::Sketchup::Model, ReloadBox::Sketchup::ModelObserver (+4 more)

### Community 11 - "AiChatEnginesTest"
Cohesion: 0.07
Nodes (11): AiChatEnginesTest, AiChatEnginesTest::Server, VGD, VGD::AiChat, VGD::AiChat::Limits, VGD, VGD::AiChat, VGD::AiChat::Meter (+3 more)

### Community 12 - "test_files_ui.cjs"
Cohesion: 0.06
Nodes (30): { chromium }, failures, fs, PAGE, path, { pathToFileURL }, { chromium }, failures (+22 more)

### Community 13 - "VGD::AiChat::Checkup"
Cohesion: 0.12
Nodes (4): VGD, VGD::AiChat, VGD::AiChat::Checkup, VGD::AiChat::Checkup::Finding

### Community 14 - ".settings"
Cohesion: 0.12
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Store

### Community 15 - "VGD::AiChat::Dock"
Cohesion: 0.13
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Dock

### Community 16 - "VGD Claude Chat"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD AI Chat, Đóng gói

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.08
Nodes (25): Bóc khối lượng, soát model, tạo scene, Cho Claude Code hoặc app Claude nối vào SketchUp, Comment trên model, Cài một lần trên mỗi máy, Cấp độ quyền, Cần biết, Dùng, Dùng 3ds Max và AutoCAD từ khung chat (+17 more)

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.08
Nodes (23): 3ds Max và AutoCAD trong khung chat (`links.rb`, `relay.rb`), Bot tự hoàn tác (`undo_last`: `own_undo.rb`), Chụp ảnh (`screenshot`: `shot.rb`, `view_state.rb`), Claude bên ngoài (`outside.rb`, `outside_server.rb`, `outside/bridge.js`), Comment ghim trên model, Cách hoạt động, Cấp độ quyền và luật cứng, Dựng, đo, tìm khối chồng nhau (+15 more)

### Community 19 - "VGD::AiChat::Shot"
Cohesion: 0.11
Nodes (7): VGD, VGD::AiChat, VGD::AiChat::Shot, VGD::AiChat::Shot::BadInput, VGD, VGD::AiChat, VGD::AiChat::ViewState

### Community 21 - "VGD::AiChat::Office"
Cohesion: 0.13
Nodes (5): VGD, VGD::AiChat, VGD::AiChat::Office, VGD::AiChat::Office::BadFile, VGD::AiChat::Office::Zip

### Community 22 - "files.js"
Cohesion: 0.11
Nodes (26): addFiles(), addImage(), answerWait(), base64(), drawPage(), ending(), fileQueue, fileResult() (+18 more)

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.12
Nodes (11): AiChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Definition, Sketchup::Entity, Sketchup::Face, Sketchup::Group (+3 more)

### Community 26 - ".visible?"
Cohesion: 0.12
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Tab

### Community 28 - "VGD::AiChat::Shape"
Cohesion: 0.16
Nodes (6): VGD, VGD::AiChat, VGD::AiChat::Shape, VGD::AiChat::Shape::BadSize, VGD::AiChat::Shape::Edge, VGD::AiChat::Shape::Side

### Community 29 - "VGD::AiChat::Guard"
Cohesion: 0.05
Nodes (12): VGD, VGD::AiChat, VGD::AiChat::Guard, VGD::AiChat::Guard::Refused, VGD::AiChat::Permit, VGD, VGD::AiChat, VGD::AiChat::PluginCommands (+4 more)

### Community 30 - "AiChatGateTest"
Cohesion: 0.21
Nodes (4): AiChatGateTest, Sketchup, Sketchup::View, UI

### Community 31 - "VGD::AiChat::WinWindow"
Cohesion: 0.18
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::WinWindow

### Community 32 - "VGD::AiChat::Scenes"
Cohesion: 0.21
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Scenes

### Community 35 - "ClaudeChatPinsTest"
Cohesion: 0.06
Nodes (12): AiChatPinsTest, AiChatPinsTest::Dialog, Sketchup, Sketchup::Definition, Sketchup::Entity, Sketchup::InputPoint, Sketchup::Instance, Sketchup::Model (+4 more)

### Community 37 - "VGD::AiChat::Takeoff"
Cohesion: 0.17
Nodes (4): VGD, VGD::AiChat, VGD::AiChat::Takeoff, VGD::AiChat::Takeoff::Line

### Community 38 - "FakeAttributes"
Cohesion: 0.15
Nodes (5): FakeAttributes, FakeModel::Box, FakeModel::Move, FakeModel::Named, Sketchup::Model

### Community 39 - "AiChatStandardsTest"
Cohesion: 0.16
Nodes (6): AiChatStandardsTest, Sketchup, Sketchup::Http, Sketchup::Http::Request, Sketchup::Http::Response, UI

### Community 40 - ".scan"
Cohesion: 0.15
Nodes (4): VGD::AiChat::Survey::Thing, VGD, VGD::AiChat, VGD::AiChat::TagKinds

### Community 41 - "VGD::AiChat::Builder"
Cohesion: 0.17
Nodes (5): VGD, VGD::AiChat, VGD::AiChat::Builder, VGD::AiChat::Builder::BadInput, VGD::AiChat::Builder::Item

### Community 42 - ".v"
Cohesion: 0.22
Nodes (3): Geom, Geom::Transformation, Sketchup::FakeEdge

### Community 44 - "VGD::AiChat::LayoutBook"
Cohesion: 0.09
Nodes (7): Geom::Point2d, VGD, VGD::AiChat, VGD::AiChat::LayoutBook, VGD::AiChat::LayoutBook::BadInput, VGD::AiChat::LayoutBook::Item, VGD::AiChat::LayoutZip

### Community 45 - "VGD::AiChat::Setup"
Cohesion: 0.25
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Setup

### Community 46 - "VGD::AiChat::Skills"
Cohesion: 0.18
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Skills

### Community 48 - "VGD::AiChat::Solids"
Cohesion: 0.14
Nodes (5): VGD, VGD::AiChat, VGD::AiChat::Solids, VGD::AiChat::Solids::Overlap, VGD::AiChat::Solids::Solid

### Community 49 - "VGD::AiChat::Rules"
Cohesion: 0.18
Nodes (4): VGD, VGD::AiChat, VGD::AiChat::Rules, VGD::AiChat::Rules::BadRule

### Community 50 - "VGD::AiChat::Pins"
Cohesion: 0.05
Nodes (9): menu(), VGD, VGD::AiChat, VGD::AiChat::SaveWatcher, VGD::AiChat::PinView, VGD, VGD::AiChat, VGD::AiChat::Pins (+1 more)

### Community 53 - "VGD::AiChat::Links"
Cohesion: 0.06
Nodes (10): VGD, VGD::AiChat, VGD::AiChat::Links, VGD::AiChat::Links::Cad, VGD::AiChat::Links::Job, VGD::AiChat::Links::Link, VGD::AiChat::Links::Max, VGD (+2 more)

### Community 54 - "package.json"
Cohesion: 0.12
Nodes (15): noAwait, out, version, copy(), description, devDependencies, core-js@3.45.1, esbuild@0.28.2 (+7 more)

### Community 56 - "VGD::AiChat::Consent"
Cohesion: 0.20
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Consent

### Community 57 - "VGD::AiChat::Outside"
Cohesion: 0.05
Nodes (12): VGD::AiChat::InsideServer, VGD, VGD::AiChat, VGD::AiChat::Outside, VGD::AiChat::Outside::Batch, VGD::AiChat::Outside::Call, VGD::AiChat::Outside::Question, VGD::AiChat::Outside::Session (+4 more)

### Community 59 - "VGD::AiChat::Turn"
Cohesion: 0.23
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Turn

### Community 60 - ".build_prompt"
Cohesion: 0.19
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Changes

### Community 61 - "VGD::AiChat::Dxf"
Cohesion: 0.29
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Dxf

### Community 62 - "VGD::AiChat::Models"
Cohesion: 0.24
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Models

### Community 63 - "AiChatOutsideTest"
Cohesion: 0.15
Nodes (6): AiChatOutsideTest, AiChatOutsideTest::Ask, AiChatOutsideTest::Second, Numeric, VGD, VGD::AiChat

### Community 64 - "fake_hinh.rb"
Cohesion: 0.12
Nodes (7): Geom, Geom::Point3d, Geom::Transformation, Geom::Vector3d, Numeric, Sketchup::Definition, Sketchup::Material

### Community 65 - "Sketchup"
Cohesion: 0.12
Nodes (6): Sketchup, Sketchup::Instance, Sketchup::Marked, Sketchup::Page, Sketchup::SectionPlane, Sketchup::View

### Community 66 - "UI::HtmlDialog"
Cohesion: 0.06
Nodes (10): Geom, Geom::Point3d, Sketchup, UI, UI::HtmlDialog, VGD, VGD::AiChat, VGD::AiChat::RealProcess (+2 more)

### Community 67 - "VGD::AiChat::WinProcess"
Cohesion: 0.31
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::WinProcess

### Community 68 - "Sketchup::Instance"
Cohesion: 0.18
Nodes (4): Sketchup, Sketchup::Definition, Sketchup::Entities, Sketchup::Instance

### Community 69 - "VGD::AiChat::Backup"
Cohesion: 0.26
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Backup

### Community 70 - "Sketchup::Entities"
Cohesion: 0.25
Nodes (3): Sketchup::Definitions, Sketchup::Entities, Sketchup::NamedList

### Community 72 - "VGD::AiChat::Voice"
Cohesion: 0.30
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Voice

### Community 73 - "VGD::AiChat::Engines"
Cohesion: 0.22
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Engines

### Community 74 - "VGD::AiChat::Mcpb"
Cohesion: 0.32
Nodes (3): VGD, VGD::AiChat, VGD::AiChat::Mcpb

### Community 78 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 80 - "AiChatDockTest::Fake"
Cohesion: 0.13
Nodes (6): AiChatDockTest, AiChatDockTest::Fake, Sketchup, Sketchup::Model, Sketchup::View, UI

### Community 82 - "AiChatLayoutTest"
Cohesion: 0.20
Nodes (5): Geom, Geom::Bounds2d, Geom::Transformation2d, Geom::Vector2d, AiChatLayoutTest

### Community 83 - "Dựng hình nhiều món (tủ, nội thất, công trình)"
Cohesion: 0.33
Nodes (5): Dựng, Dựng hình nhiều món (tủ, nội thất, công trình), Kiểm trước khi báo xong, Sửa, Trước khi dựng

### Community 84 - "Vật liệu, hatch mặt cắt, tag và scene"
Cohesion: 0.40
Nodes (4): Hatch mặt cắt (SketchUp 2027), Tag và scene, Vật liệu, hatch mặt cắt, tag và scene, Vật liệu và vân

### Community 90 - ".plus"
Cohesion: 0.23
Nodes (3): Sketchup::Vertex, Bsp, Bsp::Node

### Community 97 - "Layout::Document"
Cohesion: 0.19
Nodes (3): Layout::Document, Layout::Page, Layout::PageInfo

### Community 99 - "ClaudeChatShotsTest"
Cohesion: 0.11
Nodes (10): AiChatShotsTest, Sketchup, Sketchup::Bounds, Sketchup::Camera, Sketchup::Instance, Sketchup::Model, Sketchup::Model::Styles, Sketchup::Page (+2 more)

### Community 102 - "test_pins.rb"
Cohesion: 0.15
Nodes (5): Geom::Point3d, Geom::Vector3d, Numeric, Sketchup::Camera, UI

### Community 104 - "Layout"
Cohesion: 0.20
Nodes (6): Layout, Layout::AngularDimension, Layout::Layer, Layout::LockedEntityError, Layout::LockedLayerError, Layout::Rectangle

### Community 107 - "VGD::AiChat::PinOverlay"
Cohesion: 0.18
Nodes (5): Geom, Geom::BoundingBox, VGD, VGD::AiChat, VGD::AiChat::PinOverlay

### Community 112 - "Layout::FormattedText"
Cohesion: 0.20
Nodes (3): Layout::FormattedText, Layout::Group, Layout::LinearDimension

## Knowledge Gaps
- **42 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::AiChat::Tools` connect `VGD::AiChat::Tools` to `VGD::AiChat::Chat`, `VGD::AiChat::Checkup`, `VGD::AiChat::LayoutBook`, `VGD::AiChat::Outside`?**
  _High betweenness centrality (0.195) - this node is a cross-community bridge._
- **Should `VGD::AiChat::Tools` be split into smaller, more focused modules?**
  _Cohesion score 0.05007496251874063 - nodes in this community are weakly interconnected._
- **Why does `VGD::AiChat::Outside` connect `VGD::AiChat::Outside` to `.current`?**
  _High betweenness centrality (0.114) - this node is a cross-community bridge._
- **Should `VGD::AiChat::Editor` be split into smaller, more focused modules?**
  _Cohesion score 0.07589984350547731 - nodes in this community are weakly interconnected._
- **Why does `VGD::AiChat::Chat` connect `VGD::AiChat::Chat` to `.add_callbacks`, `AiChatEnginesTest`, `.settings`, `.visible?`, `VGD::AiChat::Skills`, `VGD::AiChat::Rules`, `VGD::AiChat::Pins`, `.build_prompt`, `AiChatOutsideTest`, `VGD::AiChat::Backup`, `.current`, `VGD`, `VGD`?**
  _High betweenness centrality (0.109) - this node is a cross-community bridge._
- **Should `VGD::AiChat::Gate` be split into smaller, more focused modules?**
  _Cohesion score 0.09935064935064936 - nodes in this community are weakly interconnected._
- **Should `VGD::AiChat::McpServer` be split into smaller, more focused modules?**
  _Cohesion score 0.06578947368421052 - nodes in this community are weakly interconnected._