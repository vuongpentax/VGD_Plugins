// Cửa sổ khung VGD AI Chat cho AutoCAD và 3ds Max.
//   VGD_AI_Chat.exe cad|max [số tiến trình của phần mềm]      bỏ trống số thì lấy chương trình vừa mở nó
// Cửa sổ chỉ hiện trang và đi theo phần mềm. Phần chat là app/khung.rb, chạy bằng Ruby đi kèm; mỗi dòng nó in ra là một việc (xem khung.rb).
// Viết theo C# 5, vì CAI_DAT.BAT biên dịch bằng csc.exe có sẵn trong Windows.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

[assembly: AssemblyTitle("VGD AI Chat")]
[assembly: AssemblyVersion("0.1.0.0")]

namespace VGD.Khung
{
    static class Program
    {
        [STAThread]
        static int Main(string[] args)
        {
            Native.Sharp();
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string app = args.Length > 0 ? args[0] : "";
            int host;
            if (app != "cad" && app != "max") return Tell("Mở khung này từ trong phần mềm: gõ VGDCHAT trong AutoCAD, hoặc menu VGD, VGD AI Chat trong 3ds Max.");
            if (args.Length < 2 || !int.TryParse(args[1], out host)) host = app == "max" ? Given("pid") : Native.Parent();
            if (!Host.Alive(host)) return Tell("Không biết mở từ cửa sổ nào. Gõ lại lệnh VGDCHAT trong AutoCAD.");
            string name = "VGD_AI_Chat_" + app + "_" + host;
            bool first;
            using (EventWaitHandle toggle = new EventWaitHandle(false, EventResetMode.AutoReset, name, out first))
            {
                // Khung của phần mềm này đang chạy thì chỉ ẩn hoặc hiện nó
                if (!first) { toggle.Set(); return 0; }
                Application.Run(new Frame(app, host, toggle));
            }
            return 0;
        }

        static int Tell(string words)
        {
            MessageBox.Show(words, "VGD AI Chat");
            return 1;
        }

        // 3ds Max đưa sẵn cổng, khoá của phần nối trong biến môi trường (vgd_max_mcp/ve.py)
        public static Dictionary<string, object> Given()
        {
            string text = Environment.GetEnvironmentVariable("VGD_KHUNG");
            return string.IsNullOrEmpty(text) ? new Dictionary<string, object>() : new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(text);
        }

        static int Given(string name)
        {
            object value;
            return Given().TryGetValue(name, out value) ? Convert.ToInt32(value) : 0;
        }
    }

    // Phần mềm mở khung chat
    class Host
    {
        readonly Process process;

        public Host(int number) { process = Process.GetProcessById(number); }

        public static bool Alive(int number)
        {
            try { using (Process process = Process.GetProcessById(number)) return number != 0 && !process.HasExited; }
            catch (ArgumentException) { return false; }
        }

        public bool Gone { get { return process.HasExited; } }
        public int Number { get { return process.Id; } }
        public IntPtr Window { get { process.Refresh(); return process.MainWindowHandle; } }
    }

    class Frame : Form
    {
        const int Beat = 150, Wide = 400;
        const string Stopped = "Khung chat vừa tắt. Đóng cửa sổ này rồi mở lại; đoạn chat vẫn còn.";

        readonly string app;
        readonly Host host;
        readonly EventWaitHandle toggle;
        readonly Label words = new Label { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleCenter, Text = "Đang mở khung chat…", Padding = new Padding(24) };
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = Beat };
        WebView2 view;
        Process chat;
        string address;
        // wanted: người dùng muốn thấy khung. Phần mềm thu nhỏ thì khung tạm ẩn, mở lại thì hiện
        bool wanted = true, over;
        IntPtr last;

        public Frame(string app, int number, EventWaitHandle toggle)
        {
            this.app = app;
            this.toggle = toggle;
            host = new Host(number);
            Text = "VGD AI Chat";
            BackColor = Color.FromArgb(0xF7, 0xF7, 0xF5);
            ForeColor = Color.FromArgb(0x22, 0x22, 0x22);
            Font = new Font("Segoe UI", 9.75f);
            AutoScaleMode = AutoScaleMode.Dpi;
            FormBorderStyle = FormBorderStyle.SizableToolWindow;
            ShowInTaskbar = false;
            MinimumSize = new Size(320, 420);
            StartPosition = FormStartPosition.Manual;
            Native.Rect main;
            if (!Native.GetWindowRect(host.Window, out main)) main = new Native.Rect { Right = 1200, Bottom = 800 };
            int width = Wide * Native.Dpi(Handle) / 96, top = main.Top + (main.Bottom - main.Top) / 6;
            Bounds = new Rectangle(main.Right - width - 40, top, width, Math.Max(520, (main.Bottom - main.Top) * 2 / 3));
            Controls.Add(words);
            timer.Tick += delegate { Look(); };
        }

        protected override bool ShowWithoutActivation { get { return false; } }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            try { Begin(); }
            catch (Exception error) { words.Text = "Không mở được khung chat.\n" + error.Message; }
            timer.Start();
        }

        // Bấm dấu X là ẩn khung, đoạn chat chạy tiếp; phần mềm đóng thì mới tắt hẳn. Khung đã hỏng thì X là đóng thật
        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (e.CloseReason == CloseReason.UserClosing && !over)
            {
                e.Cancel = true;
                wanted = false;
                Hide();
                return;
            }
            timer.Stop();
            End();
            base.OnFormClosing(e);
        }

        // ---- phần chat

        void Begin()
        {
            string folder = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
            Dictionary<string, object> given = Program.Given();
            given["pid"] = host.Number;
            given["cua_so"] = Handle.ToInt64();
            ProcessStartInfo start = new ProcessStartInfo(Path.Combine(folder, "ruby", "bin", "rubyw.exe"), "--disable=gems \"" + Path.Combine(folder, "app", "khung.rb") + "\" " + app)
                { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true, StandardOutputEncoding = new UTF8Encoding(false), WorkingDirectory = folder };
            start.EnvironmentVariables["VGD_KHUNG"] = new JavaScriptSerializer().Serialize(given);
            chat = Process.Start(start);
            Process mine = chat;
            new Thread(delegate()
            {
                for (string line = mine.StandardOutput.ReadLine(); line != null; line = mine.StandardOutput.ReadLine()) { string said = line; Do(delegate { Heard(said); }); }
                Do(delegate { Heard(null); });
            }) { IsBackground = true }.Start();
            // 3ds Max mở cửa sổ này thì nói qua stdin: TAT_BAT là ẩn hoặc hiện, VUNG là chỗ của vùng nhìn, đóng stdin là tắt
            if (app == "max")
                new Thread(delegate()
                {
                    for (string line = Console.In.ReadLine(); line != null; line = Console.In.ReadLine()) { if (line == "TAT_BAT") toggle.Set(); else { string said = line; Do(delegate { Pass(said); }); } }
                    Do(delegate { over = true; Close(); });
                }) { IsBackground = true }.Start();
        }

        void Do(Action work)
        {
            try { if (!IsDisposed) BeginInvoke(work); }
            catch (InvalidOperationException) { }  // cửa sổ vừa đóng
        }

        void Heard(string line)
        {
            if (line == null) { if (!over) { over = true; Say(Stopped); } }
            else if (line.StartsWith("TRANG ")) { address = new JavaScriptSerializer().Deserialize<string>(line.Substring(6)); Open(); }
            else if (line == "HIEN") { wanted = true; Raise(); }
        }

        void Pass(string line)
        {
            if (chat == null) return;
            try { chat.StandardInput.WriteLine(line); chat.StandardInput.Flush(); }
            catch (IOException) { }
        }

        // Đóng đầu vào là phần chat tự thoát, kể cả lượt đang chạy
        void End()
        {
            if (chat == null) return;
            try { chat.StandardInput.Close(); }
            catch (IOException) { }
            chat = null;
        }

        void Say(string text)
        {
            // Đang là bong bóng thì phần chat đã giấu thanh tiêu đề: trả lại, để đọc được lời báo và bấm được X
            End();
            UpdateStyles();
            Native.SetWindowRgn(Handle, IntPtr.Zero, true);
            words.Text = text;
            if (view != null) { view.Dispose(); view = null; }
            words.Show();
        }

        // ---- trang

        async void Open()
        {
            try
            {
                view = new WebView2 { Dock = DockStyle.Fill, Visible = false };
                Controls.Add(view);
                string data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VGD_AI_Chat", "trinh_duyet");
                await view.EnsureCoreWebView2Async(await CoreWebView2Environment.CreateAsync(null, data, null));
                CoreWebView2 core = view.CoreWebView2;
                core.Settings.AreDevToolsEnabled = core.Settings.AreDefaultContextMenusEnabled = core.Settings.IsStatusBarEnabled = core.Settings.AreBrowserAcceleratorKeysEnabled = false;
                core.Settings.IsPasswordAutosaveEnabled = core.Settings.IsGeneralAutofillEnabled = false;
                // Trang chỉ được ở đúng địa chỉ của khung chat; liên kết ra ngoài do phần chat mở bằng trình duyệt
                string home = new Uri(address).GetLeftPart(UriPartial.Authority) + "/";
                core.NavigationStarting += (sender, e) => { if (!e.Uri.StartsWith(home, StringComparison.Ordinal)) e.Cancel = true; };
                core.NewWindowRequested += (sender, e) => { e.Handled = true; };
                core.NavigationCompleted += (sender, e) => { words.Hide(); view.Visible = true; view.Focus(); };
                view.Source = new Uri(address);
            }
            catch (WebView2RuntimeNotFoundException)
            {
                over = true;
                Say("Máy này thiếu Microsoft Edge WebView2 Runtime. Cài phần đó từ trang của Microsoft, rồi mở lại khung chat.");
            }
            catch (Exception error)
            {
                over = true;
                Say("Không hiện được khung chat.\n" + error.Message);
            }
        }

        // ---- đi theo phần mềm

        void Look()
        {
            if (host.Gone) { over = true; Close(); return; }
            if (toggle.WaitOne(0))
            {
                wanted = !(Visible && wanted);
                if (wanted) Raise(); else Hide();
            }
            IntPtr main = host.Window;
            if (!wanted || main == IntPtr.Zero) return;
            if (Native.IsIconic(main)) { if (Visible) Hide(); return; }
            if (!Visible) Native.ShowWindow(Handle, 4);  // hiện mà không giành con trỏ
            Order(main);
        }

        // Nằm trên phần mềm đang dùng, nhưng dưới hộp thoại của nó và dưới chương trình khác. Không gắn làm cửa sổ con, để bên này đứng thì phần mềm không đứng theo
        void Order(IntPtr main)
        {
            IntPtr front = Native.GetForegroundWindow();
            if (front == last || front == IntPtr.Zero) return;
            last = front;
            if (front == Handle) return;
            const uint quiet = 0x0001 | 0x0002 | 0x0010 | 0x0200;
            if (front == main) Native.SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, quiet);
            else
            {
                Native.SetWindowPos(Handle, new IntPtr(-2), 0, 0, 0, 0, quiet);
                Native.SetWindowPos(Handle, front, 0, 0, 0, 0, quiet);
            }
        }

        void Raise()
        {
            if (!Visible) Show();
            last = IntPtr.Zero;
            Activate();
            if (view != null && view.Visible) view.Focus();
        }
    }

    static class Native
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct Rect { public int Left, Top, Right, Bottom; }

        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
        [DllImport("user32.dll")] public static extern int SetWindowRgn(IntPtr window, IntPtr region, bool redraw);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int how);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int left, int top, int width, int height, uint how);
        [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
        [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] static extern int GetDpiForWindow(IntPtr window);
        [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr process, int kind, IntPtr[] info, int size, out int got);

        // Vẽ nét ở mọi tỉ lệ màn hình
        public static void Sharp()
        {
            try { if (SetProcessDpiAwarenessContext(new IntPtr(-4))) return; }
            catch (EntryPointNotFoundException) { }
            SetProcessDPIAware();
        }

        // 96 là cỡ hiển thị 100%
        public static int Dpi(IntPtr window)
        {
            try { return Math.Max(96, GetDpiForWindow(window)); }
            catch (EntryPointNotFoundException) { return 96; }
        }

        // Chương trình đã mở cửa sổ này; 0 là không biết
        public static int Parent()
        {
            IntPtr[] info = new IntPtr[6];
            int got;
            return NtQueryInformationProcess(Process.GetCurrentProcess().Handle, 0, info, info.Length * IntPtr.Size, out got) == 0 ? info[5].ToInt32() : 0;
        }
    }
}
