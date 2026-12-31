// Bong bóng VGD AI Chat: một cửa sổ nổi trên mọi cửa sổ của Windows, chung cho SketchUp, 3ds Max và AutoCAD.
//   VGD_AI_Chat.exe [su|max|cad]      phần mềm nào mở cũng ra đúng một cửa sổ này; đang chạy rồi thì chỉ ẩn hoặc hiện nó
//   VGD_AI_Chat.exe bieu_tuong        đặt biểu tượng VGD AI Chat ngoài màn hình rồi thoát (CAI_DAT.BAT gọi)
//   VGD_AI_Chat.exe cung_windows      Windows tự mở lúc đăng nhập: như desktop nhưng thu gọn sẵn, không giành con trỏ
//   VGD_AI_Chat.exe viec <vào> <ra>   làm một việc với màn hình rồi thoát (ManHinh.cs)
//   VGD_AI_Chat.exe desktop           mở từ biểu tượng ngoài màn hình: luôn hiện, ở lại tới khi người dùng tắt dù không mở phần mềm nào
// Cửa sổ trong suốt, chỉ hiện trang; trang tự vẽ nút tròn, khung chat với mép mịn và bóng đổ. app/window_dock.rb dời cửa sổ và cắt bớt phần trống để chuột bấm xuyên qua được.
// Phần chat là app/khung.rb, chạy bằng Ruby đi kèm; mỗi dòng nó in ra là một việc (xem khung.rb).
// Viết theo C# 5, vì CAI_DAT.BAT biên dịch bằng csc.exe có sẵn trong Windows.
using System;
using System.Collections.Generic;
using System.ComponentModel;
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
            if (args.Length == 3 && args[0] == "viec") return Errand.Run(args[1], args[2]);
            if (Updating(args)) return 0;
            return Open(args);
        }

        // Đang thay tệp để lên bản mới (app/cap_nhat/cai.rb giữ sự kiện này): không mở, vì mở lúc này là giữ tệp làm hỏng việc cài. Xong thì nó tự mở lại
        static bool Updating(string[] args)
        {
            EventWaitHandle busy;
            if (!EventWaitHandle.TryOpenExisting("VGD_AI_Chat_cai", out busy)) return false;
            busy.Dispose();
            // Windows, SketchUp tự mở thì không ai ngồi đọc lời báo; bộ cài gọi bieu_tuong
            string how = args.Length > 0 ? args[0] : "";
            if (how == "bieu_tuong") return false;
            if (how != "hien" && how != "cung_windows") MessageBox.Show("Đang cập nhật. Chừng một phút nữa khung chat tự mở lại.", "VGD AI Chat", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return true;
        }

        // Để riêng: gọi tới hàm này mới nạp thư viện của cửa sổ
        [System.Runtime.CompilerServices.MethodImpl(System.Runtime.CompilerServices.MethodImplOptions.NoInlining)]
        static int Open(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (args.Length > 0 && args[0] == "bieu_tuong") { if (Shortcut.WithWindows) Shortcut.Make(true); return Shortcut.Make(false) ? 0 : 1; }
            bool first, quiet = args.Length > 0 && args[0] == "cung_windows", alone = quiet || (args.Length > 0 && args[0] == "desktop");
            using (EventWaitHandle open = new EventWaitHandle(false, EventResetMode.AutoReset, "VGD_AI_Chat_mo"))
            using (EventWaitHandle toggle = new EventWaitHandle(false, EventResetMode.AutoReset, "VGD_AI_Chat_chung", out first))
            {
                // "hien": SketchUp có câu cần hỏi. Đang chạy thì phần chat tự thấy và tự hiện, bấm toggle ở đây lại thành ẩn mất
                if (!first && (quiet || (args.Length > 0 && args[0] == "hien"))) return 0;
                // Cái đang chạy được phép lên trước thay cho chương trình vừa bấm
                if (!first) { Native.AllowSetForegroundWindow(-1); (alone ? open : toggle).Set(); return 0; }
                // Trình cài đặt gọi dậy sự kiện này để bong bóng tự tắt, vì đang chạy thì không thay tệp được
                using (EventWaitHandle quit = new EventWaitHandle(false, EventResetMode.AutoReset, "VGD_AI_Chat_tat"))
                    Application.Run(new Frame(toggle, quit, open, alone, quiet));
            }
            return 0;
        }
    }

    // Biểu tượng ngoài màn hình, và biểu tượng trong thư mục Startup để Windows tự mở lúc đăng nhập. Làm ở đây chứ không bằng lệnh Windows có sẵn, vì lệnh đó hỏng khi tên người dùng có dấu tiếng Việt
    static class Shortcut
    {
        [ComImport, Guid("00021401-0000-0000-C000-000000000046")] class ShellLink { }

        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
        interface IShellLink
        {
            void GetPath(IntPtr file, int size, IntPtr data, int kind);
            void GetIDList(out IntPtr list);
            void SetIDList(IntPtr list);
            void GetDescription(IntPtr text, int size);
            void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string text);
            void GetWorkingDirectory(IntPtr folder, int size);
            void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string folder);
            void GetArguments(IntPtr text, int size);
            void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string text);
            void GetHotkey(out short key);
            void SetHotkey(short key);
            void GetShowCmd(out int how);
            void SetShowCmd(int how);
            void GetIconLocation(IntPtr file, int size, out int number);
            void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string file, int number);
            void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string file, int zero);
            void Resolve(IntPtr window, int how);
            void SetPath([MarshalAs(UnmanagedType.LPWStr)] string file);
        }

        // Tên trùng với biểu tượng ngoài màn hình, nên ai tự chép nó vào Startup thì ở đây cũng thấy là đang bật
        static string Place(bool startup)
        {
            string folder = Environment.GetFolderPath(startup ? Environment.SpecialFolder.Startup : Environment.SpecialFolder.DesktopDirectory);
            return folder.Length == 0 ? null : Path.Combine(folder, "VGD AI Chat.lnk");
        }

        public static bool WithWindows { get { return File.Exists(Place(true)); } }

        // Trả false là Windows không cho đổi
        public static bool StartWithWindows(bool on)
        {
            if (on) return Make(true);
            try { if (WithWindows) File.Delete(Place(true)); return true; }
            catch (IOException) { return false; }
            catch (UnauthorizedAccessException) { return false; }
        }

        public static bool Make(bool startup)
        {
            string exe = Assembly.GetExecutingAssembly().Location, place = Place(startup);
            if (place == null) return false;
            try
            {
                IShellLink link = (IShellLink)new ShellLink();
                link.SetPath(exe);
                link.SetArguments(startup ? "cung_windows" : "desktop");
                link.SetWorkingDirectory(Path.GetDirectoryName(exe));
                link.SetDescription("Khung chat dùng chung cho SketchUp, 3ds Max, AutoCAD");
                link.SetIconLocation(exe, 0);
                ((System.Runtime.InteropServices.ComTypes.IPersistFile)link).Save(place, true);
                return true;
            }
            catch (COMException) { return false; }
            catch (IOException) { return false; }
            catch (UnauthorizedAccessException) { return false; }
        }
    }

    class Frame : Form
    {
        const int Beat = 150, Wide = 400;
        // Cả ba phần mềm đều đóng quá chừng này giây thì tự tắt. Chờ một lúc, phòng khi người dùng chỉ mở lại phần mềm
        const int Alone = 30;
        // Trang lâu hiện quá chừng này giây thì hiện lời báo đang mở
        const int Patience = 4;
        const string Stopped = "Khung chat vừa tắt. Đóng cửa sổ này rồi mở lại; đoạn chat vẫn còn.";

        // Bao lâu xem lại một lần phần mềm nào đang chạy
        const int Again = 2;

        readonly EventWaitHandle toggle, quit, open;
        readonly Apps apps = new Apps(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VGD_AI_Chat", "phan_mem.txt"));
        readonly Label words = new Label { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleCenter, Text = "Đang mở khung chat…", Padding = new Padding(24) };
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = Beat };
        WebView2 view;
        Process chat;
        string address;
        // seen: đã thấy ít nhất một phần mềm mở. empty: từ lúc nào không còn phần mềm nào mở
        bool over, seen;
        DateTime? empty = DateTime.UtcNow;
        IntPtr last;
        // born: lúc mở cửa sổ, hết giá trị khi trang đã hiện. telling: đang hiện lời báo trên nền đặc
        DateTime? born = DateTime.UtcNow;
        bool telling;
        // stay: mở từ ngoài màn hình. asked: trang đã hỏi phần mềm nào có trên máy
        bool stay, asked;
        // Windows tự mở lúc đăng nhập và người dùng chưa gọi tới: đừng giành con trỏ, đừng hiện lời báo đang mở
        bool quiet;
        DateTime looked;
        // free: khung tự do, có nút thu nhỏ, phóng to và có mặt trên thanh tác vụ như cửa sổ thường
        bool free;
        // Trang hỏng thì mở lại, quá chừng này lần trong một phút thì báo
        const int Reopen = 3;
        readonly List<DateTime> broken = new List<DateTime>();
        Snip snip;
        Notice notice;

        public Frame(EventWaitHandle toggle, EventWaitHandle quit, EventWaitHandle open, bool stay, bool quiet)
        {
            this.quiet = quiet;
            this.open = open;
            this.stay = stay;
            this.toggle = toggle;
            this.quit = quit;
            Text = "VGD AI Chat";
            ForeColor = Color.FromArgb(0x22, 0x22, 0x22);
            Font = new Font("Segoe UI", 9.75f);
            AutoScaleMode = AutoScaleMode.Dpi;
            FormBorderStyle = FormBorderStyle.SizableToolWindow;
            ShowInTaskbar = false;
            try { Icon = Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location); }
            catch (ArgumentException) { }  // chạy từ ổ mạng thì không lấy được
            notice = new Notice(Icon, OpenRoom);
            MinimumSize = new Size(320, 420);
            StartPosition = FormStartPosition.Manual;
            // Phần chat dời tới đúng chỗ đã nhớ sau khi trang mở (window_dock.rb)
            Rectangle screen = Screen.PrimaryScreen.WorkingArea;
            int width = Wide * Native.Dpi(Handle) / 96, height = Math.Max(520, screen.Height * 2 / 3);
            Bounds = new Rectangle(screen.Right - width - 40, screen.Bottom - height - 40, width, height);
            Controls.Add(words);
            Clear(true);
            timer.Tick += delegate { Look(); };
        }

        protected override bool ShowWithoutActivation { get { return quiet; } }

        // Nổi trên mọi cửa sổ (WS_EX_TOPMOST). Đặt ở đây chứ không bằng TopMost, vì TopMost làm cửa sổ giành con trỏ lúc vừa hiện, dù đã dặn đừng
        protected override CreateParams CreateParams { get { CreateParams all = base.CreateParams; all.ExStyle |= 0x8; return all; } }

        // Trong suốt: chỗ nào trang không vẽ thì thấy cửa sổ bên dưới. Lúc mới mở chưa có trang thì giấu đi, nhưng vẫn tô nền cả cửa sổ một lượt: chỗ chưa tô lần nào thì Windows để trắng, sau này lộ ra là thấy
        void Clear(bool on)
        {
            words.Visible = telling = !on;
            BackColor = on ? Color.Black : Color.FromArgb(0xF7, 0xF7, 0xF5);
            Native.SeeThrough(Handle, on);
            Native.Cloak(Handle, on);
            if (!on) Native.SetWindowRgn(Handle, IntPtr.Zero, true);
        }

        // Đổi tỉ lệ, màn hình, giao diện Windows, ngủ dậy: Windows có lúc quên nền trong suốt, nên đặt lại
        protected override void WndProc(ref Message m)
        {
            base.WndProc(ref m);
            const int Size = 0x5, DisplayChange = 0x7E, Power = 0x218, Session = 0x2B1, Dpi = 0x2E0, Theme = 0x31A, Composition = 0x31E;
            if (m.Msg == Size && free) Native.Top(Handle, !Native.IsZoomed(Handle));
            else if (!telling && (m.Msg == DisplayChange || m.Msg == Power || m.Msg == Session || m.Msg == Dpi || m.Msg == Theme || m.Msg == Composition)) Native.SeeThrough(Handle, true);
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            try { Begin(); }
            catch (Exception error) { over = true; Say("Không mở được khung chat.\n" + error.Message); }
            timer.Start();
        }

        // Bấm dấu X là ẩn khung, đoạn chat chạy tiếp. Khung đã hỏng thì X là đóng thật
        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (e.CloseReason == CloseReason.UserClosing && !over)
            {
                e.Cancel = true;
                Hide();
                return;
            }
            timer.Stop();
            notice.Dispose();
            End();
            base.OnFormClosing(e);
        }

        // ---- phần chat

        void Begin()
        {
            string folder = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
            ProcessStartInfo start = new ProcessStartInfo(Path.Combine(folder, "ruby", "bin", "rubyw.exe"), "--disable=gems \"" + Path.Combine(folder, "app", "khung.rb") + "\" " + Handle.ToInt64() + (quiet ? " gon" : ""))
                { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true, StandardOutputEncoding = new UTF8Encoding(false), WorkingDirectory = folder };
            chat = Process.Start(start);
            Process mine = chat;
            new Thread(delegate()
            {
                for (string line = mine.StandardOutput.ReadLine(); line != null; line = mine.StandardOutput.ReadLine()) { string said = line; Do(delegate { Heard(said); }); }
                Do(delegate { Heard(null); });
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
            // Chờ người dùng bấm: hiện ra mà không giành con trỏ, vì họ có thể đang gõ dở ở chỗ khác
            else if (line == "HIEN") Native.ShowWindow(Handle, Native.IsIconic(Handle) ? 4 : 8);
            // Người dùng vừa bấm đặt comment trên model SketchUp và sắp gõ, SketchUp đã nhường cho lên trước (desk.rb)
            else if (line == "LEN") Raise();
            else if (line.StartsWith("BAO ")) notice.Show(new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(line.Substring(4)), Front);
            else if (line == "TAT") { over = true; Close(); }
            else if (line.StartsWith("PHANMEM "))
            {
                bool any = line != "PHANMEM 0";
                seen |= any;
                empty = any ? (DateTime?)null : DateTime.UtcNow;
            }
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
            born = null;
            UpdateStyles();
            words.Text = text;
            if (view != null) { view.Dispose(); view = null; }
            Clear(false);
        }

        // ---- trang

        async void Open()
        {
            try
            {
                view = new WebView2 { Dock = DockStyle.Fill, Visible = false, DefaultBackgroundColor = Color.Transparent };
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
                // Người dùng bấm nút micro trong khung chat (ui/voice.js) là đồng ý rồi, khỏi hỏi lần nữa. Trang khác không vào được cửa sổ này
                core.PermissionRequested += (sender, e) => { if (e.PermissionKind == CoreWebView2PermissionKind.Microphone && e.Uri.StartsWith(home, StringComparison.Ordinal)) e.State = CoreWebView2PermissionState.Allow; };
                core.NavigationCompleted += (sender, e) => { view.Visible = true; view.BringToFront(); if (!quiet) view.Focus(); };
                core.ProcessFailed += (sender, e) => { CoreWebView2ProcessFailedKind kind = e.ProcessFailedKind; Do(delegate { Broken(kind); }); };
                core.WebMessageReceived += (sender, e) => { string said = e.TryGetWebMessageAsString(); Do(delegate { Told(said); }); };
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

        // Phần vẽ trang của Windows tắt ngang thì cửa sổ trống trơn: bỏ khung trình duyệt cũ, dựng cái mới. Chỉ tải lại trang thì có lúc vẫn trống. Đoạn chat nằm bên Ruby nên không mất
        void Broken(CoreWebView2ProcessFailedKind kind)
        {
            if (over || view == null || !(kind == CoreWebView2ProcessFailedKind.BrowserProcessExited || kind == CoreWebView2ProcessFailedKind.RenderProcessExited || kind == CoreWebView2ProcessFailedKind.RenderProcessUnresponsive)) return;
            broken.RemoveAll(at => DateTime.UtcNow - at > TimeSpan.FromMinutes(1));
            broken.Add(DateTime.UtcNow);
            if (broken.Count > Reopen) { over = true; Say(Stopped); return; }
            view.Dispose();
            view = null;
            Open();
        }

        // Khung tự do thì như cửa sổ thường: có nút thu nhỏ, phóng to, có ô trên thanh tác vụ. Đặt thẳng cho Windows, vì đổi qua Form thì nó dựng lại cửa sổ, phần chat mất dấu
        void Free(bool on)
        {
            if (free == on || over) return;
            free = on;
            bool shown = Visible;
            // Thanh tác vụ chỉ xem lại khi cửa sổ ẩn rồi hiện
            if (shown) Native.ShowWindow(Handle, 0);
            Native.Ordinary(Handle, on);
            if (shown) Native.ShowWindow(Handle, 8);
            Native.Top(Handle, true);
        }

        // Trang báo: "tu_do", "gan" là khung đang để tự do hay đang là bong bóng, áp mép; "tron", "vuong" là đã biết vẽ kiểu bong bóng hay kiểu khung thường; "keo" là vừa kéo nút tròn; "chup" là người dùng muốn chụp một vùng màn hình
        void Told(string said)
        {
            if (said == "keo") { Drag(); return; }
            if (said == "tu_do" || said == "gan") { Free(said == "tu_do"); return; }
            if (said == "chup") { Take(); return; }
            if (said == "phan_mem") { asked = true; Tell(true); return; }
            if (said == "cung_windows" || said == "cung_windows 1" || said == "cung_windows 0") { Startup(said); return; }
            string[] order = (said ?? "").Split(' ');
            int number;
            if (order.Length == 3 && order[0] == "mo" && int.TryParse(order[2], out number))
            {
                string problem = apps.Open(order[1], number);
                if (problem != null) Complain(problem);
                Tell(false);
                return;
            }
            if (born == null || (said != "tron" && said != "vuong")) return;
            born = null;
            bool retold = telling;
            if (telling) { words.Hide(); telling = false; BackColor = Color.Black; Native.SeeThrough(Handle, true); }
            // Phần chat đã cắt hình từ trước, trừ khi lời báo đã hiện đè lên
            if (retold && said == "tron") view.CoreWebView2.PostWebMessageAsString("cat");
            // Khung tự do không thu thành bong bóng được, nên nằm dưới thanh tác vụ
            if (quiet && free) Native.ShowWindow(Handle, 7);
            Native.Cloak(Handle, false);
        }

        // Nút gạt Mở cùng Windows: hỏi hoặc đổi, rồi báo lại đúng tình trạng thật của máy
        void Startup(string said)
        {
            if (said != "cung_windows" && !Shortcut.StartWithWindows(said.EndsWith("1"))) Complain("Windows không cho đổi việc mở cùng Windows. Xem phần mềm diệt virus có chặn không rồi thử lại.");
            view.CoreWebView2.PostWebMessageAsJson("{\"loai\":\"cung_windows\",\"bat\":" + (Shortcut.WithWindows ? "true" : "false") + "}");
        }

        void Complain(string problem)
        {
            view.CoreWebView2.PostWebMessageAsJson(new JavaScriptSerializer().Serialize(new Dictionary<string, object> { { "loai", "loi" }, { "chu", problem } }));
        }

        // Người dùng bấm Chụp vùng: giấu khung chat đi rồi mới chụp, để không dính nó trong ảnh
        void Take()
        {
            if (snip != null || over) return;
            Native.Cloak(Handle, true);
            try
            {
                // Chờ Windows vẽ lại chỗ khung chat vừa che
                for (int i = 0; i < 3; i++) if (Native.DwmFlush() != 0) Thread.Sleep(16);
                snip = new Snip();
                snip.FormClosed += delegate { Taken(); };
                snip.Show();
            }
            catch (Exception error)
            {
                // Màn hình đang khoá, hoặc đang hiện hộp hỏi quyền quản trị
                if (!(error is Win32Exception || error is ArgumentException || error is ExternalException)) throw;
                snip = null;
                Native.Cloak(Handle, false);
                Complain("Chưa chụp được màn hình. " + error.Message);
            }
        }

        void Taken()
        {
            byte[] picture = snip.Picture;
            snip = null;
            if (over || view == null || view.CoreWebView2 == null) return;
            Native.Cloak(Handle, false);
            // Chữ base64 không có gì phải đổi khi đặt vào JSON
            if (picture != null) view.CoreWebView2.PostWebMessageAsJson("{\"loai\":\"anh_chup\",\"anh\":\"" + Convert.ToBase64String(picture) + "\"}");
            Raise();
        }

        // Báo cho trang ba phần mềm trên máy, khi có đổi hoặc khi trang vừa mở
        void Tell(bool again)
        {
            string now = apps.Changed(again);
            if (now != null && asked && view != null && view.CoreWebView2 != null) view.CoreWebView2.PostWebMessageAsJson(now);
        }

        // Cửa sổ chạy theo chuột từng khung hình của màn hình, không chờ phần chat. Thả ra thì window_dock.rb nhớ chỗ
        void Drag()
        {
            Native.Point from, now;
            Native.Rect box;
            IntPtr window = Handle;
            if (!Native.Held() || !Native.GetCursorPos(out from) || !Native.GetWindowRect(window, out box)) return;
            new Thread(delegate()
            {
                while (Native.Held())
                {
                    if (Native.GetCursorPos(out now)) Native.SetWindowPos(window, IntPtr.Zero, box.Left + now.X - from.X, box.Top + now.Y - from.Y, 0, 0, 0x0001 | 0x0004 | 0x0010 | 0x0200);
                    if (Native.DwmFlush() != 0) Thread.Sleep(8);
                }
            }) { IsBackground = true }.Start();
        }

        // ---- ẩn, hiện, tự tắt

        void Look()
        {
            if (DateTime.UtcNow - looked > TimeSpan.FromSeconds(Again))
            {
                looked = DateTime.UtcNow;
                Tell(false);
                // Phần mềm đang khởi động thì chưa nối với khung chat, nhưng vẫn là đang mở
                if (apps.Running) { seen = true; if (empty != null) empty = DateTime.UtcNow; }
            }
            // Chưa mở phần mềm nào, hoặc mở từ ngoài màn hình, thì cứ để đó tới khi người dùng ẩn hay tắt nó đi
            bool alone = empty != null && (!Visible || (seen && !stay)) && DateTime.UtcNow - empty > TimeSpan.FromSeconds(Alone);
            if (alone || quit.WaitOne(0)) { over = true; if (snip != null) snip.Close(); Close(); return; }
            if (snip != null) return;
            // Đang thu nhỏ, hoặc phóng to mà nằm khuất sau cửa sổ khác, thì bấm là để thấy nó chứ không phải để ẩn
            if (toggle.WaitOne(0)) { if (Visible && !Native.IsIconic(Handle) && !Native.IsZoomed(Handle)) Hide(); else Raise(); }
            if (open.WaitOne(0))
            {
                stay = true;
                Raise();
                if (born == null && view != null && view.CoreWebView2 != null) view.CoreWebView2.PostWebMessageAsString("bung");
            }
            if (born != null && !telling && !quiet && DateTime.UtcNow - born > TimeSpan.FromSeconds(Patience)) Clear(false);
            notice.Look(Front);
            Order();
        }

        bool Front { get { return Visible && Native.GetForegroundWindow() == Handle; } }

        // Bấm vào thông báo: khung chat lên trước, bung ra, mở đúng đoạn chat
        void OpenRoom(string room)
        {
            if (over) return;
            notice.Clear();
            Raise();
            if (view != null && view.CoreWebView2 != null) view.CoreWebView2.PostWebMessageAsJson(new JavaScriptSerializer().Serialize(new Dictionary<string, object> { { "loai", "mo_doan" }, { "doan", room } }));
        }

        // Chương trình khác cũng tự đặt nó nổi trên hết thì giành lại chỗ khi người dùng qua cửa sổ thường. Cửa sổ trước mặt đang nổi, như hộp hỏi, thì không che
        void Order()
        {
            IntPtr front = Native.GetForegroundWindow();
            if (front == last || front == IntPtr.Zero) return;
            last = front;
            if (!Visible || front == Handle || Native.Floats(front) || Native.IsIconic(Handle) || Native.IsZoomed(Handle)) return;
            Native.SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010 | 0x0200);
        }

        void Raise()
        {
            quiet = false;
            if (!Visible) Show();
            if (Native.IsIconic(Handle)) Native.ShowWindow(Handle, 9);
            last = IntPtr.Zero;
            Activate();
            if (view != null && view.Visible) view.Focus();
        }
    }

    static partial class Native
    {
        public struct Point { public int X, Y; }
        public struct Rect { public int Left, Top, Right, Bottom; }
        struct Blur { public int Flags; public bool On; public IntPtr Region; public bool Max; }

        [DllImport("user32.dll")] public static extern bool GetCursorPos(out Point point);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect box);
        [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
        [DllImport("gdi32.dll")] static extern IntPtr CreateRectRgn(int left, int top, int right, int bottom);
        [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr item);
        [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr window, int kind, ref int value, int size);
        [DllImport("dwmapi.dll")] public static extern int DwmFlush();
        [DllImport("dwmapi.dll")] static extern int DwmEnableBlurBehindWindow(IntPtr window, ref Blur blur);
        [DllImport("user32.dll")] public static extern int SetWindowRgn(IntPtr window, IntPtr region, bool redraw);
        [DllImport("user32.dll")] static extern int GetWindowLongW(IntPtr window, int kind);
        [DllImport("user32.dll")] static extern int SetWindowLongW(IntPtr window, int kind, int value);
        [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr window);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int how);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int left, int top, int width, int height, uint how);
        [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
        [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] static extern int GetDpiForWindow(IntPtr window);

        // WS_MINIMIZEBOX | WS_MAXIMIZEBOX; WS_EX_TOOLWINDOW đổi với WS_EX_APPWINDOW
        public static void Ordinary(IntPtr window, bool on)
        {
            int style = GetWindowLongW(window, -16), more = GetWindowLongW(window, -20);
            SetWindowLongW(window, -16, on ? style | 0x30000 : style & ~0x30000);
            SetWindowLongW(window, -20, on ? (more & ~0x80) | 0x40000 : (more & ~0x40000) | 0x80);
            SetWindowPos(window, IntPtr.Zero, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0004 | 0x0010 | 0x0020 | 0x0200);
        }

        // Nổi trên mọi cửa sổ, hoặc nằm chung thứ tự với các cửa sổ khác khi đang phóng to
        public static void Top(IntPtr window, bool on)
        {
            if (Floats(window) != on) SetWindowPos(window, new IntPtr(on ? -1 : -2), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010 | 0x0200);
        }

        // Vẽ nét ở mọi tỉ lệ màn hình
        public static void Sharp()
        {
            try { if (SetProcessDpiAwarenessContext(new IntPtr(-4))) return; }
            catch (EntryPointNotFoundException) { }
            SetProcessDPIAware();
        }

        // Để Windows ghép cửa sổ theo độ trong của từng điểm ảnh. Vùng rỗng: không làm mờ gì phía sau
        public static void SeeThrough(IntPtr window, bool on)
        {
            Blur blur = new Blur { Flags = 1 | 2, On = on, Region = CreateRectRgn(0, 0, -1, -1) };
            DwmEnableBlurBehindWindow(window, ref blur);
            DeleteObject(blur.Region);
        }

        // Giấu khỏi màn hình mà vẫn vẽ như thường
        public static void Cloak(IntPtr window, bool on) { int value = on ? 1 : 0; DwmSetWindowAttribute(window, 13, ref value, 4); }

        // Nút chuột còn đang nhấn: nút trái, hoặc nút phải ở máy của người thuận tay trái
        public static bool Held() { return (GetAsyncKeyState(1) & 0x8000) != 0 || (GetAsyncKeyState(2) & 0x8000) != 0; }

        // 96 là cỡ hiển thị 100%
        public static int Dpi(IntPtr window)
        {
            try { return Math.Max(96, GetDpiForWindow(window)); }
            catch (EntryPointNotFoundException) { return 96; }
        }

        // Cửa sổ này cũng tự đặt nổi trên các cửa sổ khác
        public static bool Floats(IntPtr window) { return (GetWindowLongW(window, -20) & 0x8) != 0; }
    }
}
