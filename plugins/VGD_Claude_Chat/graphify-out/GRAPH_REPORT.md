# Graph Report - VGD_Claude_Chat  (2026-12-24)

## Corpus Check
- 25 files · ~16,255 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: .woff2 2, (none) 1)

## Summary
- 382 nodes · 722 edges · 27 communities (16 shown, 11 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 17 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5150a508`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- VGD::ClaudeChat::Chat
- ReloadBox::UI
- VGD::ClaudeChat::Store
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
- VGD::ClaudeChat::WinProcess
- VGD Claude Chat
- VGD Claude Chat: cài và dùng
- VGD Claude Chat 0.5.1
- vgd-theme.js
- package.py
- VGD::ClaudeChat::Engines
- VGD
- ClaudeChatToolsTest
- VGD

## God Nodes (most connected - your core abstractions)
1. `VGD::ClaudeChat::Chat` - 41 edges
2. `VGD::ClaudeChat::Tools` - 25 edges
3. `VGD::ClaudeChat::Engines::Claude` - 22 edges
4. `VGD::ClaudeChat::McpServer` - 20 edges
5. `VGD::ClaudeChat::Engines::Google` - 19 edges
6. `VGD::ClaudeChat::Setup` - 18 edges
7. `VGD::ClaudeChat::Engines::OpenAI` - 15 edges
8. `VGD::ClaudeChat::Engines::Base` - 13 edges
9. `VGD::ClaudeChat::Store` - 12 edges
10. `ClaudeChatEnginesTest` - 11 edges

## Surprising Connections (you probably didn't know these)
- `VGD::ClaudeChat::Engines::Claude` --inherits--> `Base`  [EXTRACTED]
  runtime/vgd_claude_chat/engines.rb →   _Bridges community 6 → community 7_
- `VGD::ClaudeChat::Engines::Google` --inherits--> `Base`  [EXTRACTED]
  runtime/vgd_claude_chat/engines.rb →   _Bridges community 7 → community 10_

## Import Cycles
- None detected.

## Communities (27 total, 11 thin omitted)

### Community 0 - "VGD::ClaudeChat::Chat"
Cohesion: 0.14
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Chat

### Community 1 - "ReloadBox::UI"
Cohesion: 0.09
Nodes (8): ReloadBox::UI, ReloadBox::UI::Command, ReloadBox::UI::Menu, ReloadBox::UI::Toolbar, menu(), VGD, VGD::ClaudeChat, VGD::ClaudeChat::AppWatcher

### Community 2 - "VGD::ClaudeChat::Store"
Cohesion: 0.14
Nodes (6): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Skills, VGD, VGD::ClaudeChat, VGD::ClaudeChat::Store

### Community 3 - "VGD::ClaudeChat::McpServer"
Cohesion: 0.17
Nodes (5): VGD, VGD::ClaudeChat, VGD::ClaudeChat::McpServer, VGD::ClaudeChat::McpServer::Client, VGD::ClaudeChat::McpServer::Waiting

### Community 4 - "VGD::ClaudeChat::Setup"
Cohesion: 0.25
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Setup

### Community 5 - "VGD::ClaudeChat::Tools"
Cohesion: 0.16
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Tools

### Community 8 - "ReloadBox"
Cohesion: 0.20
Nodes (4): ReloadBox, ReloadBox::ClaudeChat, ReloadBox::Sketchup, ReloadBox::Sketchup::AppObserver

### Community 9 - "VGD::ClaudeChat::Turn"
Cohesion: 0.26
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Turn

### Community 12 - "test_ui.cjs"
Cohesion: 0.18
Nodes (6): { chromium }, failures, fs, PAGE, path, { pathToFileURL }

### Community 15 - "VGD::ClaudeChat::WinProcess"
Cohesion: 0.35
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::WinProcess

### Community 16 - "VGD Claude Chat"
Cohesion: 0.25
Nodes (7): Cấu trúc, Kiểm thử, Quy tắc riêng, Thông tin plugin, Tài liệu đọc trước khi sửa, VGD Claude Chat, Đóng gói

### Community 17 - "VGD Claude Chat: cài và dùng"
Cohesion: 0.22
Nodes (8): Cài một lần trên mỗi máy, Cần biết, Dùng, Dùng Gemini hoặc ChatGPT (thử nghiệm), Kỹ năng (skill), Nếu bị kẹt, VGD Claude Chat: cài và dùng, Đỡ tốn token

### Community 18 - "VGD Claude Chat 0.5.1"
Cohesion: 0.25
Nodes (6): Cách hoạt động, Trạng thái kiểm thử, Tính năng, Tải lại code, VGD Claude Chat 0.5.1, VGD Claude Chat 0.5.1

### Community 19 - "vgd-theme.js"
Cohesion: 0.54
Nodes (7): apply(), current(), readSaved(), root(), start(), systemIsDark(), writeSaved()

### Community 21 - "VGD::ClaudeChat::Engines"
Cohesion: 0.50
Nodes (3): VGD, VGD::ClaudeChat, VGD::ClaudeChat::Engines::Request

### Community 23 - "ClaudeChatToolsTest"
Cohesion: 0.14
Nodes (10): ClaudeChatToolsTest, Numeric, Sketchup, Sketchup::Box, Sketchup::Entity, Sketchup::Face, Sketchup::Group, Sketchup::Model (+2 more)

## Knowledge Gaps
- **11 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `VGD::ClaudeChat::Chat` connect `VGD::ClaudeChat::Chat` to `ReloadBox::UI`, `ClaudeChatEnginesTest`?**
  _High betweenness centrality (0.173) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Chat` be split into smaller, more focused modules?**
  _Cohesion score 0.1402439024390244 - nodes in this community are weakly interconnected._
- **Why does `VGD::ClaudeChat::Engines` connect `VGD::ClaudeChat::Engines::OpenAI` to `VGD::ClaudeChat::Chat`, `VGD::ClaudeChat::Engines::Claude`, `VGD::ClaudeChat::Engines::Google`, `VGD::ClaudeChat::Engines::Base`, `VGD::ClaudeChat::Engines`?**
  _High betweenness centrality (0.130) - this node is a cross-community bridge._
- **Should `ReloadBox::UI` be split into smaller, more focused modules?**
  _Cohesion score 0.08505747126436781 - nodes in this community are weakly interconnected._
- **Why does `ReloadBox::UI` connect `ReloadBox::UI` to `VGD::ClaudeChat::Chat`, `VGD::ClaudeChat::Setup`, `ReloadBox`?**
  _High betweenness centrality (0.114) - this node is a cross-community bridge._
- **Should `VGD::ClaudeChat::Store` be split into smaller, more focused modules?**
  _Cohesion score 0.13675213675213677 - nodes in this community are weakly interconnected._
- **Should `ClaudeChatToolsTest` be split into smaller, more focused modules?**
  _Cohesion score 0.13793103448275862 - nodes in this community are weakly interconnected._