// Việc với màn hình mà phần chat nhờ làm: chụp cửa sổ phần mềm, xem hộp thoại đang chặn, bấm nút của nó, mở phần mềm.
//   VGD_AI_Chat.exe viec <tệp JSON vào> <tệp JSON ra>      làm đúng một việc rồi thoát, không hiện cửa sổ nào (app/man_hinh.rb gọi)
// Chạy tiến trình riêng để phần mềm kia có treo thì khung chat và bot vẫn chạy; quá giờ thì bên gọi tắt tiến trình này.
// Ghép ảnh thành video: GhepPhim.cs.
// Chụp bằng PrintWindow: cửa sổ bị che, nằm ở màn hình khác vẫn chụp được. Không gửi ảnh đi đâu, chỉ ghi ra tệp được chỉ.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;

namespace VGD.Khung
{
    static class Errand
    {
        // Hộp nhỏ, bảng công cụ nằm rời: chừng này cái thì đủ thấy
        const int Popups = 8;
        const int Settle = 700;
        const int Listed = 30;

        static readonly JavaScriptSerializer Json = new JavaScriptSerializer { MaxJsonLength = int.MaxValue };

        public static int Run(string from, string to)
        {
            object said;
            try { said = Do((Dictionary<string, object>)Json.DeserializeObject(File.ReadAllText(from, Encoding.UTF8))); }
            catch (Exception error) { said = Bad(error.GetType().Name + ": " + error.Message); }
            // Ghi xong rồi mới đổi tên, để bên kia không đọc trúng tệp dở
            File.WriteAllText(to + ".do", Json.Serialize(said), new UTF8Encoding(false));
            File.Move(to + ".do", to);
            return 0;
        }

        static object Do(Dictionary<string, object> order)
        {
            switch (Text(order, "viec"))
            {
                case "xem": return Map("khoa", Native.Locked(), "cua_so", Names(order).Select(Look).Where(one => one != null).ToArray());
                case "hop": return Boxes(order);
                case "chup": return Shoot(order);
                case "bam": return Press(order);
                case "mo": return Open(order);
                case "cai": return Map("co", Machine().Installed());
                case "ghep": return Film.Make(order);
                default: return Bad("Việc lạ");
            }
        }

        // ---- đang mở gì

        // app: mã của khung chat => tên chương trình không có .exe. pid: chỉ một cửa sổ
        static IEnumerable<int> Names(Dictionary<string, object> order)
        {
            int only = Number(order, "pid");
            if (only > 0) return new[] { only };
            HashSet<string> names = new HashSet<string>((order.ContainsKey("ten") ? (object[])order["ten"] : new object[0]).Cast<string>(), StringComparer.OrdinalIgnoreCase);
            List<int> found = new List<int>();
            if (names.Count == 0) return found;
            foreach (Process process in Process.GetProcesses())
                using (process) if (names.Contains(process.ProcessName)) found.Add(process.Id);
            return found;
        }

        static object Look(int pid)
        {
            IntPtr main = Native.MainOf(new HashSet<int> { pid });
            if (main == IntPtr.Zero) return null;
            string name;
            try { using (Process process = Process.GetProcessById(pid)) name = process.ProcessName; }
            catch (ArgumentException) { return null; }
            return Map("pid", pid, "ten", name, "tua", Native.Title(main), "nho", Native.IsIconic(main), "treo", Native.IsHungAppWindow(main), "hop", Box(main));
        }

        // Hộp thoại đang chặn cửa sổ chính, null là không có. Cửa sổ chính bị khoá mà có cửa sổ con mở thì là đang chờ người bấm
        static object Box(IntPtr main)
        {
            if (Native.IsWindowEnabled(main)) return null;
            IntPtr box = Native.GetLastActivePopup(main);
            if (box == main || !Native.IsWindowVisible(box) || !Native.IsWindowEnabled(box)) box = Native.Owned(main).FirstOrDefault(Native.IsWindowEnabled);
            if (box == IntPtr.Zero || box == main) return null;
            List<object> keys = new List<object>();
            List<string> words = new List<string>();
            foreach (IntPtr part in Native.Children(box))
            {
                if (!Native.IsWindowVisible(part)) continue;
                string kind = Native.Kind(part), said = Native.Say(part);
                if (said.Length == 0) continue;
                // Nút bấm thường, không phải ô chọn hay khung nhóm
                if (kind == "Button" && (Native.Style(part) & 0xF) <= 1) { if (Native.IsWindowEnabled(part)) keys.Add(Map("cua_so", part.ToInt64(), "chu", said.Replace("&", ""))); }
                else if (kind == "Static") words.Add(said);
            }
            return Map("cua_so", box.ToInt64(), "tua", Native.Title(box), "chu", string.Join("\n", words), "nut", keys);
        }

        // ---- mọi cửa sổ con, cho bot đọc và bấm hộp thoại của script

        // Từ trên xuống: các cửa sổ con đang hiện, rồi cửa sổ chính. chan: cửa sổ chính đang bị khoá, tức là đang đứng chờ bấm
        static object Boxes(Dictionary<string, object> order)
        {
            IntPtr main = Native.MainOf(new HashSet<int>(Names(order)));
            if (main == IntPtr.Zero) return Bad("Không thấy cửa sổ");
            List<object> found = new List<object>();
            foreach (IntPtr window in Native.Owned(main).Take(Listed))
            {
                List<object> keys = new List<object>();
                List<string> words = new List<string>();
                foreach (IntPtr part in Native.Children(window))
                {
                    if (!Native.IsWindowVisible(part)) continue;
                    string kind = Native.Kind(part).ToUpperInvariant(), said = Native.Say(part);
                    if (said.Length == 0) continue;
                    if (kind == "BUTTON" || kind == "CUSTBUTTON" || kind.StartsWith("WINDOWSFORMS10.BUTTON"))
                    {
                        int style = kind == "CUSTBUTTON" ? 0 : Native.Style(part) & 0xF;
                        if (style == 7) words.Add(said);
                        else if (Native.IsWindowEnabled(part))
                        {
                            // Ô chọn, nút tròn: 2 tới 6 và 9
                            object on = (style >= 2 && style <= 6) || style == 9 ? (object)(Native.Ask(part, 0xF0) == 1) : null;
                            keys.Add(Map("cua_so", part.ToInt64(), "chu", said.Replace("&", ""), "bat", on));
                        }
                    }
                    else if (kind == "STATIC" || kind == "EDIT" || kind == "COMBOBOX" || kind == "CUSTEDIT" || kind == "CUSTSTATUS" || kind.StartsWith("RICHEDIT") || (kind.StartsWith("WINDOWSFORMS10.") && !kind.StartsWith("WINDOWSFORMS10.WINDOW"))) words.Add(said);
                }
                string title = Native.Title(window);
                if (title.Length > 0 || keys.Count > 0) found.Add(Map("cua_so", window.ToInt64(), "tua", title, "chu", string.Join("\n", words), "nut", keys));
            }
            found.Add(Map("cua_so", main.ToInt64(), "tua", Native.Title(main), "chu", "", "nut", new object[0]));
            return Map("chan", !Native.IsWindowEnabled(main), "cua_so", found);
        }

        // ---- chụp

        // pid, ten, hoặc cua_so: đúng một cửa sổ, tep, rong: cạnh dài nhất. mo_ra: đang thu nhỏ thì hiện lại (không giành con trỏ). JPEG
        static object Shoot(Dictionary<string, object> order)
        {
            bool exact = order.ContainsKey("cua_so");
            IntPtr main = exact ? new IntPtr(Convert.ToInt64(order["cua_so"])) : Native.MainOf(new HashSet<int>(Names(order)));
            if (main == IntPtr.Zero || (exact && (!Native.IsWindow(main) || !Native.IsWindowVisible(main)))) return Bad("Không thấy cửa sổ");
            if (Native.IsHungAppWindow(main)) return Bad("Phần mềm đang bận hoặc treo");
            if (Native.IsIconic(main))
            {
                if (!Yes(order, "mo_ra")) return Bad("Cửa sổ đang thu nhỏ");
                Native.ShowWindow(main, 4);
                Thread.Sleep(Settle);
            }
            Native.Rect box;
            Native.GetWindowRect(main, out box);
            int width = box.Right - box.Left, height = box.Bottom - box.Top;
            if (width < 50 || height < 50) return Bad("Cửa sổ quá nhỏ");
            using (Bitmap whole = Native.Print(main))
            {
                if (whole == null) return Bad("Windows không cho chụp cửa sổ này");
                if (Blank(whole)) return Bad(Native.Locked() ? "Màn hình đang khoá, ảnh đen" : "Ảnh chụp ra trống");
                using (Graphics canvas = Graphics.FromImage(whole))
                    // Windows đưa từ trên xuống, nên vẽ ngược lại
                    foreach (IntPtr part in Native.Owned(main).Take(Popups).Reverse())
                    {
                        Native.Rect at;
                        if (!Native.GetWindowRect(part, out at) || at.Right - at.Left < 20 || at.Bottom - at.Top < 20) continue;
                        using (Bitmap one = Native.Print(part)) if (one != null) canvas.DrawImage(one, at.Left - box.Left, at.Top - box.Top, one.Width, one.Height);
                    }
                int longest = Math.Max(200, Number(order, "rong"));
                double scale = Math.Min(1, (double)longest / Math.Max(width, height));
                using (Bitmap small = new Bitmap(Math.Max(2, (int)(width * scale)), Math.Max(2, (int)(height * scale)), PixelFormat.Format24bppRgb))
                {
                    using (Graphics canvas = Graphics.FromImage(small))
                    {
                        canvas.InterpolationMode = InterpolationMode.HighQualityBicubic;
                        canvas.PixelOffsetMode = PixelOffsetMode.HighQuality;
                        canvas.DrawImage(whole, 0, 0, small.Width, small.Height);
                    }
                    Save(small, Text(order, "tep"), Math.Max(40, Number(order, "net")));
                    return Map("rong", small.Width, "cao", small.Height, "tua", Native.Title(main));
                }
            }
        }

        internal static void Save(Bitmap picture, string file, int quality)
        {
            ImageCodecInfo jpeg = ImageCodecInfo.GetImageEncoders().First(one => one.FormatID == ImageFormat.Jpeg.Guid);
            using (EncoderParameters how = new EncoderParameters(1))
            {
                how.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, (long)quality);
                picture.Save(file, jpeg, how);
            }
        }

        // Cả ảnh một màu đen: phần mềm không chịu vẽ, hoặc màn hình đang khoá
        static bool Blank(Bitmap picture)
        {
            for (int y = 1; y < 12; y++)
                for (int x = 1; x < 16; x++)
                {
                    Color spot = picture.GetPixel(picture.Width * x / 16, picture.Height * y / 12);
                    if (spot.R + spot.G + spot.B > 24) return false;
                }
            return true;
        }

        // ---- bấm nút của hộp thoại, do người dùng bấm trên điện thoại

        // hop: hộp thoại lúc hỏi. mot_lan: chỉ bấm đúng một lần. nut: nút nào; bỏ trống thì phim là 13 (Enter) hoặc 27 (Esc)
        static object Press(Dictionary<string, object> order)
        {
            IntPtr box = new IntPtr(Convert.ToInt64(order["hop"])), key = new IntPtr(order.ContainsKey("nut") ? Convert.ToInt64(order["nut"]) : 0);
            if (!Native.IsWindow(box) || !Native.IsWindowVisible(box)) return Bad("Hộp thoại đó không còn nữa");
            if (key == IntPtr.Zero)
            {
                int code = Number(order, "phim");
                if (code != 13 && code != 27) return Bad("Phím lạ");
                Native.PostMessageW(box, 0x100, new IntPtr(code), IntPtr.Zero);
                Native.PostMessageW(box, 0x101, new IntPtr(code), new IntPtr(unchecked((int)0xC0000001)));
            }
            else
            {
                if (!Native.IsWindow(key) || !Native.Children(box).Contains(key)) return Bad("Nút đó không còn nữa");
                bool custom = Native.Kind(key).Equals("CustButton", StringComparison.OrdinalIgnoreCase);
                if (custom)
                {
                    // Nút riêng của 3ds Max không hiểu BM_CLICK, phải là chuột bấm xuống rồi nhả ra
                    Native.PostMessageW(key, 0x201, new IntPtr(1), new IntPtr(0x50005));
                    Native.PostMessageW(key, 0x202, IntPtr.Zero, new IntPtr(0x50005));
                }
                else Native.PostMessageW(key, 0xF5, IntPtr.Zero, IntPtr.Zero);
                Thread.Sleep(Settle);
                // Hộp nằm phía sau thì có lúc không nhận cú bấm: gửi thẳng lệnh của nút đó.
                // mot_lan: cửa sổ của script bấm xong còn mở là chuyện bình thường, gửi nữa là thành bấm hai lần
                if (!custom && !Yes(order, "mot_lan") && Native.IsWindow(box) && Native.IsWindowVisible(box) && Native.IsWindow(key)) Native.PostMessageW(Native.GetParent(key), 0x111, new IntPtr(Native.GetDlgCtrlID(key) & 0xFFFF), key);
            }
            Thread.Sleep(Settle);
            return Map("con", Native.IsWindow(box) && Native.IsWindowVisible(box));
        }

        // ---- mở phần mềm

        static Apps Machine() { return new Apps(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VGD_AI_Chat", "phan_mem.txt")); }

        // app: su, max, cad như ô trên đầu khung chat; chuong_trinh: tên chương trình Windows biết chỗ (WINWORD.EXE); tep: đường dẫn đầy đủ của app Craft
        static object Open(Dictionary<string, object> order)
        {
            string app = Text(order, "app"), program = Text(order, "chuong_trinh"), whole = Text(order, "tep");
            if (app.Length > 0)
            {
                string problem = Machine().Open(app, -1);
                return problem == null ? Map("mo", true) : Bad(problem);
            }
            if (whole.Length > 0)
            {
                if (!Path.IsPathRooted(whole) || !whole.EndsWith(".exe", StringComparison.OrdinalIgnoreCase) || !File.Exists(whole)) return Bad("Không thấy chương trình ở chỗ cũ");
                try { using (Process.Start(new ProcessStartInfo(whole.Replace('/', '\\')) { UseShellExecute = true, WorkingDirectory = Path.GetDirectoryName(whole) })) { } }
                catch (Win32Exception error) { return Bad(error.Message); }
                return Map("mo", true);
            }
            if (program.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0 || !program.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)) return Bad("Tên chương trình lạ");
            try { using (Process.Start(new ProcessStartInfo(program) { UseShellExecute = true })) { } }
            catch (Win32Exception error) { return Bad(error.Message); }
            return Map("mo", true);
        }

        // ---- lặt vặt

        static Dictionary<string, object> Bad(string why) { return Map("loi", why); }

        internal static Dictionary<string, object> Map(params object[] parts)
        {
            Dictionary<string, object> made = new Dictionary<string, object>();
            for (int i = 0; i < parts.Length; i += 2) made[(string)parts[i]] = parts[i + 1];
            return made;
        }

        static string Text(Dictionary<string, object> order, string name) { object found; return order.TryGetValue(name, out found) ? found as string ?? "" : ""; }
        static int Number(Dictionary<string, object> order, string name) { object found; return order.TryGetValue(name, out found) && found != null ? Convert.ToInt32(found) : 0; }
        static bool Yes(Dictionary<string, object> order, string name) { object found; return order.TryGetValue(name, out found) && Equals(found, true); }
    }

    static partial class Native
    {
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr window);
        [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr window);
        [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr window, int message, IntPtr one, IntPtr two);
        [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, Each each, IntPtr extra);
        [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr window, IntPtr canvas, int how);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr window, StringBuilder text, int size);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr window, StringBuilder text, int size);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeoutW(IntPtr window, int message, IntPtr one, StringBuilder two, int how, int wait, out IntPtr answer);
        [DllImport("user32.dll", SetLastError = true)] static extern IntPtr OpenInputDesktop(int how, bool inherit, int access);
        [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
        [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int kind, out int value, int size);

        // Màn hình đang khoá thì chương trình thường không mở được màn hình đang hiện
        public static bool Locked()
        {
            IntPtr desktop = OpenInputDesktop(0, false, 0x100);
            if (desktop == IntPtr.Zero) return true;
            CloseDesktop(desktop);
            return false;
        }

        public static string Title(IntPtr window)
        {
            StringBuilder text = new StringBuilder(512);
            GetWindowTextW(window, text, text.Capacity);
            return text.ToString();
        }

        public static string Kind(IntPtr window)
        {
            StringBuilder text = new StringBuilder(256);
            GetClassNameW(window, text, text.Capacity);
            return text.ToString();
        }

        // Chữ trên nút, trên hộp của chương trình khác. Bên đó treo thì thôi, không chờ
        public static string Say(IntPtr window)
        {
            StringBuilder text = new StringBuilder(1024);
            IntPtr answer;
            return SendMessageTimeoutW(window, 0xD, new IntPtr(text.Capacity), text, 0x2, 300, out answer) == IntPtr.Zero ? "" : text.ToString().Trim();
        }

        public static long Ask(IntPtr window, int message)
        {
            IntPtr answer;
            return SendMessageTimeoutW(window, message, IntPtr.Zero, null, 0x2, 300, out answer) == IntPtr.Zero ? 0 : answer.ToInt64();
        }

        public static int Style(IntPtr window) { return GetWindowLongW(window, -16); }

        public static List<IntPtr> Children(IntPtr window)
        {
            List<IntPtr> found = new List<IntPtr>();
            EnumChildWindows(window, delegate(IntPtr one, IntPtr extra) { found.Add(one); return found.Count < 300; }, IntPtr.Zero);
            return found;
        }

        // Cửa sổ con đang hiện của một cửa sổ chính: hộp thoại, bảng công cụ nằm rời. Từ trên xuống
        public static List<IntPtr> Owned(IntPtr main)
        {
            List<IntPtr> found = new List<IntPtr>();
            EnumWindows(delegate(IntPtr one, IntPtr extra)
            {
                IntPtr owner = GetWindow(one, 4);
                for (int i = 0; i < 5 && owner != IntPtr.Zero && owner != main; i++) owner = GetWindow(owner, 4);
                int hidden;
                if (owner == main && IsWindowVisible(one) && !IsIconic(one) && !(DwmGetWindowAttribute(one, 14, out hidden, 4) == 0 && hidden != 0)) found.Add(one);
                return true;
            }, IntPtr.Zero);
            return found;
        }

        // PW_RENDERFULLCONTENT: lấy hình mà Windows đang ghép, nên thấy cả khung nhìn vẽ bằng card đồ hoạ
        public static Bitmap Print(IntPtr window)
        {
            Rect box;
            if (!GetWindowRect(window, out box)) return null;
            Bitmap picture = new Bitmap(Math.Max(1, box.Right - box.Left), Math.Max(1, box.Bottom - box.Top), PixelFormat.Format24bppRgb);
            bool good;
            using (Graphics canvas = Graphics.FromImage(picture))
            {
                IntPtr paper = canvas.GetHdc();
                good = PrintWindow(window, paper, 2);
                canvas.ReleaseHdc(paper);
            }
            if (good) return picture;
            picture.Dispose();
            return null;
        }
    }
}
