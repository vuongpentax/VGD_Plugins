using System;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("VGD AutoCAD MCP")]
[assembly: AssemblyVersion("0.1.0.0")]

namespace VGD.AutoCad
{
    static class Program
    {
        // Không tham số: mở bảng điều khiển. mcp: Claude khởi động để nối. khung --cua-so=<số tiến trình AutoCAD>: khung VGD AI Chat khởi động. --chuong-trinh=<tên>: tên chương trình thay cho acad, chỉ dùng khi test
        [STAThread]
        static int Main(string[] args)
        {
            try { Native.SetProcessDPIAware(); } catch (EntryPointNotFoundException) { }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (args.Length == 2 && args[0] == "khung")
            {
                int process;
                if (!int.TryParse(args[1].Replace("--cua-so=", ""), out process) || !PanelSession.Called()) return 1;
                new Server(Console.OpenStandardInput(), Console.OpenStandardOutput(), new PanelSession(new RealAcad(process), process)).Run();
                return 0;
            }
            if (args.Length == 0 || args[0] != "mcp")
            {
                Application.Run(new Panel());
                return 0;
            }
            string[] programs = args.Where(a => a.StartsWith("--chuong-trinh=")).Select(a => a.Substring("--chuong-trinh=".Length)).ToArray();
            Asker asker = new Asker();
            Server server = new Server(Console.OpenStandardInput(), Console.OpenStandardOutput(), new Session(new RealAcad(programs), asker.Do));
            // Luồng chính lo cửa sổ hỏi; bên kia đóng stdin thì thoát
            Thread reader = new Thread(delegate() { try { server.Run(); } finally { Environment.Exit(0); } }) { IsBackground = true };
            reader.Start();
            Application.Run();
            return 0;
        }
    }
}
