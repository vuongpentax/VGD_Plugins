// Nối vào Claude Code và app Claude. Chỉ chạy khi người dùng bấm.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Text;

namespace VGD.AutoCad
{
    public static class Join
    {
        // Đủ cho người dùng đọc rồi bấm, cộng lúc AutoCAD làm
        const int Patience = 360000;

        static string Self { get { return Assembly.GetExecutingAssembly().Location; } }

        static string FindClaude()
        {
            List<string> folders = new List<string> { Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".local", "bin") };
            folders.AddRange((Environment.GetEnvironmentVariable("PATH") ?? "").Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries));
            foreach (string folder in folders)
                foreach (string name in new[] { "claude.exe", "claude.cmd" })
                {
                    try { string file = Path.Combine(folder.Trim('"', ' '), name); if (File.Exists(file)) return file; }
                    catch (ArgumentException) { }  // PATH có thư mục viết sai
                }
            return null;
        }

        // Dấu nháy viết theo Command Prompt của Windows
        public static string Command
        {
            get
            {
                string server = Json.Write(Json.Map("type", "stdio", "command", Self, "args", new[] { "mcp" }, "timeout", Patience));
                return "claude mcp add-json --scope user " + App.Name + " \"" + server.Replace("\"", "\\\"") + "\"";
            }
        }

        // Bỏ mục cũ rồi thêm lại, vì trùng tên thì Claude Code không nhận
        public static string Add()
        {
            string claude = FindClaude();
            if (claude == null) return "Máy này chưa có Claude Code. Cài xong rồi bấm lại.";
            Run(claude, "mcp remove --scope user " + App.Name);
            return Run(claude, Command.Substring("claude ".Length)) == 0 ? "Đã nối với Claude Code. Mở phiên Claude Code mới là dùng được."
                                                                         : "Chưa nối được với Claude Code. Bấm Chép lệnh nối rồi tự chạy trong Command Prompt.";
        }

        public static string Remove()
        {
            string claude = FindClaude();
            if (claude == null) return "Máy này chưa có Claude Code.";
            return Run(claude, "mcp remove --scope user " + App.Name) == 0 ? "Đã gỡ khỏi Claude Code." : "Trong Claude Code không có mục này để gỡ.";
        }

        static int Run(string claude, string args)
        {
            ProcessStartInfo start = new ProcessStartInfo("cmd.exe", "/d /s /c \"\"" + claude + "\" " + args + "\"") { UseShellExecute = false, CreateNoWindow = true };
            using (Process process = Process.Start(start))
            {
                if (process.WaitForExit(60000)) return process.ExitCode;
                process.Kill();
                return 1;
            }
        }

        // Gói cài cho app Claude (.mcpb là tệp zip): một tệp Node nhỏ khởi động chương trình này
        public static string Package()
        {
            string folder = Path.Combine(Store.Root, "app_claude");
            Directory.CreateDirectory(folder);
            string target = Path.Combine(folder, "VGD_AutoCAD_" + App.Version + ".mcpb");
            object manifest = Json.Map("manifest_version", "0.3", "name", App.Name, "display_name", App.Title, "version", App.Version,
                "description", "Xem, vẽ và sửa bản vẽ trong AutoCAD đang mở trên máy này.", "author", Json.Map("name", "VGD"),
                "server", Json.Map("type", "node", "entry_point", "server/index.js", "mcp_config", Json.Map("command", "node", "args", new[] { "${__dirname}/server/index.js" }, "env", Json.Map())),
                "tools", Tools.List().Cast<Dictionary<string, object>>().Select(t => Json.Map("name", t["name"], "description", t["description"])).ToArray(), "tools_generated", true,
                "compatibility", Json.Map("platforms", new[] { "win32" }, "runtimes", Json.Map("node", ">=16.0.0")));
            using (FileStream file = File.Create(target))
            using (ZipArchive pack = new ZipArchive(file, ZipArchiveMode.Create))
            {
                Put(pack, "manifest.json", Json.Write(manifest));
                Put(pack, "server/index.js", "'use strict';\n" +
                    "// Khởi động VGD_AutoCAD_MCP.exe đã cài trên máy và để nó nói chuyện thẳng với app Claude.\n" +
                    "const path = require('path');\n" +
                    "const program = path.join(process.env.LOCALAPPDATA || '', 'VGD_AutoCAD_MCP', 'VGD_AutoCAD_MCP.exe');\n" +
                    "const child = require('child_process').spawn(program, ['mcp'], { stdio: 'inherit', windowsHide: true });\n" +
                    "child.on('error', () => { console.error('Chưa cài VGD AutoCAD MCP trên máy này: ' + program); process.exit(1); });\n" +
                    "child.on('exit', code => process.exit(code || 0));\n");
            }
            return target;
        }

        static void Put(ZipArchive pack, string name, string text)
        {
            using (StreamWriter writer = new StreamWriter(pack.CreateEntry(name).Open(), new UTF8Encoding(false))) writer.Write(text);
        }
    }
}
