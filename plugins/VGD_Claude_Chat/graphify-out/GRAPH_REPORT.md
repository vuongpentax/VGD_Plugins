# Graph Report - VGD_Claude_Chat  (2026-12-25)

## Corpus Check
- 32 files · ~32,993 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: .woff2 2, (none) 1)

## Summary
- 623 nodes · 1308 edges · 32 communities (19 shown, 13 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 18 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5972c9a7`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::ClaudeChat::Chat
- ReloadBox::UI
- VGD
- VGD::ClaudeChat::McpServer
- VGD::ClaudeChat::Setup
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
- VGD::ClaudeChat::Engines
- VGD
- ClaudeChatToolsTest
- VGD
- ClaudeChatChatTest
- VGD::ClaudeChat::Gate
- VGD::ClaudeChat::Guard
- ClaudeChatGateTest
- VGD::ClaudeChat::Consent

## God Nodes (most connected - your core abstractions)
1. `VGD::ClaudeChat::Chat` - 60 edges
2. `VGD::ClaudeChat::Tools` - 32 edges
3. `VGD::ClaudeChat::Gate` - 30 edges
4. `ClaudeChatChatTest` - 27 edges
5. `VGD::ClaudeChat::Engines::Claude` - 25 edges
6. `VGD::ClaudeChat::McpServer` - 24 edges
7. `VGD::ClaudeChat::Guard` - 22 edges
8. `VGD::ClaudeChat::Store` - 20 edges
9. `VGD::ClaudeChat::Engines::Google` - 19 edges
10. `VGD::ClaudeChat::Setup` - 18 edges

## Surprising Connections (you probably didn't know these)
- `VGD::ClaudeChat::Engines::Claude` --inherits--> `Base`  [EXTRACTED]
  runtime/vgd_claude_chat/engines.rb →   _Bridges community 6 → community 7_
- `VGD::ClaudeChat::Engines::Google` --inherits--> `Base`  [EXTRACTED]
  runtime/vgd_claude_chat/engines.rb →   _Bridges community 7 → community 10_

## Import Cycles
- None detected.

## Communities (32 total, 13 thin omitted)

### Community 0 - "VGD::ClaudeChat::Chat"
Cohesion: 0.07
Nodes (4): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Chat, VGD::ClaudeChat::Store

### Community 1 - "ReloadBox::UI"
Cohesion: 0.08
Nodes (7): ReloadBox::UI::Command, ReloadBox::UI::Toolbar, menu(), VGD, VGD::ClaudeChat, VGD::ClaudeChat::AppWatcher, VGD::ClaudeChat::SaveWatcher

### Community 3 - "VGD::ClaudeChat::McpServer"
Cohesion: 0.15
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::McpServer, VGD::ClaudeChat::McpServer::Client, VGD::ClaudeChat::McpServer::Waiting

### Community 4 - "VGD::ClaudeChat::Setup"
Cohesion: 0.17
Nodes (5): ReloadBox::UI, ReloadBox::UI::Menu, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Setup

### Community 5 - "VGD::ClaudeChat::Tools"
Cohesion: 0.13
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tools

### Community 8 - "ReloadBox"
Cohesion: 0.15
Nodes (6): ReloadBox, ReloadBox::ClaudeChat, ReloadBox::Sketchup, ReloadBox::Sketchup::AppObserver, ReloadBox::Sketchup::Model, ReloadBox::Sketchup::ModelObserver

### Community 9 - "VGD::ClaudeChat::Turn"
Cohesion: 0.23
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Turn

### Community 12 - "test_ui.cjs"
Cohesion: 0.18
Nodes (6): { chromium }, failures, fs, PAGE, path, { pathToFileURL }

### Community 15 - "VGD::ClaudeChat::Skills"
Cohesion: 0.16
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Skills, VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 16 - "UI::HtmlDialog"
Cohesion: 0.07
Nodes (14): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Claude Chat, Đóng gói, Sketchup (+6 more)

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.20
Nodes (9): Cài một lần trên mỗi máy, Cấp độ quyền, Cần biết, Dùng, Dùng Gemini hoặc ChatGPT (thử nghiệm), Kỹ năng (skill), Nếu bị kẹt, VGD Claude Chat: cài và dùng (+1 more)

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.22
Nodes (7): Cách hoạt động, Cấp độ quyền và luật cứng, Trạng thái kiểm thử, Tính năng, Tải lại code, VGD Claude Chat 0.5.1, VGD Claude Chat 0.5.1

### Community 19 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 21 - "VGD::ClaudeChat::Engines"
Cohesion: 0.50
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Engines::Request

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.13
Nodes (11): ClaudeChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Definition, Sketchup::Entity, Sketchup::Face, Sketchup::Group (+3 more)

### Community 28 - "VGD::ClaudeChat::Gate"
Cohesion: 0.12
Nodes (7): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Gate, VGD::ClaudeChat::Gate::Verdict, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Risk

### Community 29 - "VGD::ClaudeChat::Guard"
Cohesion: 0.08
Nodes (9): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Guard, VGD::ClaudeChat::Guard::Refused, VGD::ClaudeChat::Permit, VGD, VGD::ClaudeChat, VGD::ClaudeChat::RubyRunner (+1 more)

### Community 30 - "ClaudeChatGateTest"
Cohesion: 0.17
Nodes (4): ClaudeChatGateTest, Sketchup, Sketchup::Model, Sketchup::View

### Community 31 - "VGD::ClaudeChat::Consent"
Cohesion: 0.20
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Consent

## Knowledge Gaps
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::ClaudeChat::Chat` connect `VGD::ClaudeChat::Chat` to `ReloadBox::UI`, `ClaudeChatEnginesTest`?**
  _High betweenness centrality (0.293) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Chat` be split into smaller, more focused modules?**
  _Cohesion score 0.07497741644083107 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Gate` connect `VGD::ClaudeChat::Gate` to `VGD::ClaudeChat::Chat`, `VGD::ClaudeChat::Tools`, `ClaudeChatToolsTest`, `VGD::ClaudeChat::Consent`?**
  _High betweenness centrality (0.166) - this node is a cross-community bridge._
- **Should `ReloadBox::UI` be split into smaller, more focused modules?**
  _Cohesion score 0.082010582010582 - nodes in this community are weakly interconnected._
- **Why does `UI::HtmlDialog` connect `UI::HtmlDialog` to `VGD::ClaudeChat::Chat`, `ClaudeChatChatTest`?**
  _High betweenness centrality (0.151) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::McpServer` be split into smaller, more focused modules?**
  _Cohesion score 0.14814814814814814 - nodes in this community are weakly interconnected._
- **Should `VGD::ClaudeChat::Tools` be split into smaller, more focused modules?**
  _Cohesion score 0.13012477718360071 - nodes in this community are weakly interconnected._