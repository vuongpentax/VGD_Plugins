// Ba phần mềm trên máy này: cài bản nào, đang chạy không, biểu tượng. Bấm ô trên đầu khung chat thì mở, hoặc đưa cửa sổ đang mở ra trước.
// Trang chỉ gửi tên phần mềm và số thứ tự trong danh sách này, không gửi được đường dẫn chương trình.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using Microsoft.Win32;

namespace VGD.Khung
{
    class Edition
    {
        public string Name, Exe;
        // Lần cuối thấy bản này đang chạy trên máy
        public DateTime Used;
    }

    class Apps
    {
        const int First = 2022, Last = 2040, IconSize = 64;
        // Vừa bấm mở thì chừng này giây sau mới nhận bấm lần nữa, vì phần mềm khởi động lâu
        const int Starting = 20;
        static readonly string[] Ids = { "su", "max", "cad" };
        static readonly Dictionary<string, string[]> Programs = new Dictionary<string, string[]> { { "su", new[] { "SketchUp" } }, { "max", new[] { "3dsmax" } }, { "cad", new[] { "acad", "acadlt" } } };
        static readonly Dictionary<string, string> Labels = new Dictionary<string, string> { { "su", "SketchUp" }, { "max", "3ds Max" }, { "cad", "AutoCAD" } };

        readonly string file;
        readonly Dictionary<string, List<Edition>> found = new Dictionary<string, List<Edition>>();
        readonly Dictionary<string, string> icons = new Dictionary<string, string>();
        readonly Dictionary<string, DateTime> started = new Dictionary<string, DateTime>();
        string shown = "";

        // file: nơi nhớ bản dùng gần nhất, mỗi dòng: phần mềm, đường dẫn, lúc dùng
        public Apps(string file)
        {
            this.file = file;
            foreach (string id in Ids) found[id] = new List<Edition>();
            Try(Folders); Try(Autodesk); Try(Uninstall); Try(Recall);
        }

        // Lần xem gần nhất có phần mềm nào đang chạy hoặc đang khởi động không
        public bool Running { get; private set; }

        // Những gì trang cần để vẽ ba ô; null là không đổi so với lần trước
        public string Changed(bool again)
        {
            List<object> list = new List<object>();
            Dictionary<string, Dictionary<int, string>> all = Processes();
            Running = Ids.Any(id => all[id].Count > 0 || Waiting(id));
            foreach (string id in Ids)
            {
                Dictionary<int, string> running = all[id];
                foreach (string exe in running.Values) Saw(id, exe);
                List<Edition> editions = found[id];
                Edition best = Best(id);
                list.Add(new Dictionary<string, object>
                {
                    { "id", id }, { "chay", running.Count > 0 }, { "cho", running.Count == 0 && Waiting(id) }, { "dung", best == null ? -1 : editions.IndexOf(best) }, { "icon", best == null ? null : Picture(best.Exe) },
                    { "ban", editions.Select(e => new Dictionary<string, object> { { "ten", e.Name }, { "chay", running.Values.Any(exe => Same(exe, e.Exe)) } }).ToArray() }
                });
            }
            string now = new JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Serialize(new Dictionary<string, object> { { "loai", "phan_mem" }, { "list", list } });
            if (now == shown && !again) return null;
            return shown = now;
        }

        // number: bản nào trong danh sách; -1 là bản đang mở, không thì bản dùng gần nhất. Trả lý do nếu không mở được
        public string Open(string id, int number)
        {
            if (!found.ContainsKey(id) || number >= found[id].Count) return null;
            Dictionary<int, string> running = Processes()[id];
            Edition wanted = number < 0 ? Best(id) : found[id][number];
            IEnumerable<int> open = running.Where(p => number < 0 || Same(p.Value, wanted.Exe)).Select(p => p.Key);
            if (Front(new HashSet<int>(open))) return null;
            if (open.Any() || Waiting(id)) return Labels[id] + " đang khởi động, chờ một chút.";
            if (wanted == null) return "Máy này chưa cài " + Labels[id] + " từ bản 2022.";
            try
            {
                using (Process.Start(new ProcessStartInfo(wanted.Exe) { UseShellExecute = true, WorkingDirectory = Path.GetDirectoryName(wanted.Exe) })) { }
                started[id] = DateTime.UtcNow;
                return null;
            }
            catch (Win32Exception error) { return "Không mở được " + wanted.Name + ": " + error.Message; }
            catch (FileNotFoundException) { return "Không thấy " + wanted.Name + " ở chỗ cũ nữa."; }
        }

        // Phần mềm nào có ít nhất một bản trên máy
        public string[] Installed() { return Ids.Where(id => Best(id) != null).ToArray(); }

        bool Waiting(string id)
        {
            DateTime at;
            return started.TryGetValue(id, out at) && DateTime.UtcNow - at < TimeSpan.FromSeconds(Starting);
        }

        Edition Best(string id)
        {
            return found[id].Where(e => File.Exists(e.Exe)).OrderByDescending(e => e.Used).ThenByDescending(e => e.Name, StringComparer.Ordinal).FirstOrDefault();
        }

        // ---- tìm trên máy

        static void Try(Action look)
        {
            // Thiếu quyền đọc một chỗ thì tìm ở chỗ khác
            try { look(); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            catch (System.Security.SecurityException) { }
        }

        void Folders()
        {
            string root = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
            for (int year = First; year <= Last; year++)
            {
                In("su", Path.Combine(root, "SketchUp", "SketchUp " + year), year);
                In("max", Path.Combine(root, "Autodesk", "3ds Max " + year), year);
                In("cad", Path.Combine(root, "Autodesk", "AutoCAD " + year), year);
                In("cad", Path.Combine(root, "Autodesk", "AutoCAD LT " + year), year);
            }
        }

        // Autodesk cài ở ổ khác thì có ghi trong registry
        void Autodesk()
        {
            foreach (string name in new[] { "3dsMax", "AutoCAD", "AutoCAD LT" })
                using (RegistryKey top = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Autodesk\" + name))
                    if (top != null)
                        foreach (string version in top.GetSubKeyNames())
                            using (RegistryKey key = top.OpenSubKey(version))
                            {
                                if (name == "3dsMax") { double number; if (key != null && double.TryParse(version, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out number)) In("max", key.GetValue("Installdir") as string, (int)number + 1998); continue; }
                                if (key == null) continue;
                                foreach (string product in key.GetSubKeyNames())
                                    using (RegistryKey one = key.OpenSubKey(product)) if (one != null) In("cad", one.GetValue("AcadLocation") as string, Year(one.GetValue("ProductName") as string));
                            }
        }

        void Uninstall()
        {
            using (RegistryKey top = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"))
                if (top != null)
                    foreach (string name in top.GetSubKeyNames())
                        using (RegistryKey key = top.OpenSubKey(name))
                        {
                            string title = key == null ? null : key.GetValue("DisplayName") as string, folder = key == null ? null : key.GetValue("InstallLocation") as string;
                            if (title == null || string.IsNullOrEmpty(folder)) continue;
                            string id = title.StartsWith("SketchUp 20") ? "su" : title.StartsWith("Autodesk 3ds Max 20") ? "max" : Regex.IsMatch(title, @"^(Autodesk )?AutoCAD (LT )?20\d\d") ? "cad" : null;
                            if (id != null) In(id, folder, Year(title));
                        }
        }

        // Bản đã từng thấy chạy, kể cả cài ở chỗ lạ
        void Recall()
        {
            if (!File.Exists(file)) return;
            foreach (string[] parts in File.ReadAllLines(file, Encoding.UTF8).Select(line => line.Split('\t')))
            {
                long ticks;
                if (parts.Length != 3 || !found.ContainsKey(parts[0]) || !long.TryParse(parts[2], out ticks) || !Known(parts[0], parts[1]) || !File.Exists(parts[1])) continue;
                Add(parts[0], parts[1], Year(parts[1])).Used = new DateTime(ticks, DateTimeKind.Utc);
            }
        }

        // Chỉ nhận đúng tên chương trình của ba phần mềm
        static bool Known(string id, string exe)
        {
            return Programs[id].Any(name => string.Equals(Path.GetFileName(exe), name + ".exe", StringComparison.OrdinalIgnoreCase));
        }

        static int Year(string text)
        {
            Match match = Regex.Match(text ?? "", @"\b20[2-4]\d\b");
            return match.Success ? int.Parse(match.Value) : 0;
        }

        void In(string id, string folder, int year)
        {
            if (string.IsNullOrEmpty(folder) || (year != 0 && year < First) || !Directory.Exists(folder)) return;
            // SketchUp bản mới nằm sâu thêm một thư mục
            foreach (string name in Programs[id])
                foreach (string exe in new[] { Path.Combine(folder, name + ".exe"), Path.Combine(folder, name, name + ".exe") })
                    if (File.Exists(exe)) { Add(id, exe, year != 0 ? year : Year(exe)); return; }
        }

        Edition Add(string id, string exe, int year)
        {
            exe = Path.GetFullPath(exe);
            Edition known = found[id].FirstOrDefault(e => Same(e.Exe, exe));
            if (known != null) return known;
            string label = Labels[id] + (Path.GetFileName(exe).ToLowerInvariant() == "acadlt.exe" ? " LT" : "") + (year > 0 ? " " + year : "");
            known = new Edition { Exe = exe, Name = label };
            found[id].Add(known);
            found[id].Sort((a, b) => string.CompareOrdinal(b.Name, a.Name));
            return known;
        }

        static bool Same(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }

        // ---- đang chạy

        // Phần mềm => số tiến trình => đường dẫn. Liệt kê một lượt cho cả ba, vì việc này lặp lại mãi
        static Dictionary<string, Dictionary<int, string>> Processes()
        {
            Dictionary<string, Dictionary<int, string>> list = Ids.ToDictionary(id => id, id => new Dictionary<int, string>());
            foreach (Process process in Process.GetProcesses())
                using (process)
                {
                    string name = process.ProcessName;
                    foreach (string id in Ids)
                        if (Programs[id].Any(one => Same(one, name))) list[id][process.Id] = Native.Program(process.Id) ?? "";
                }
            return list;
        }

        // Nhớ bản đang chạy là bản dùng gần nhất
        void Saw(string id, string exe)
        {
            if (exe.Length == 0) return;
            Edition edition = Add(id, exe, Year(exe));
            bool save = DateTime.UtcNow - edition.Used > TimeSpan.FromMinutes(10) || found[id].Any(e => e != edition && e.Used >= edition.Used);
            if (!save) return;
            edition.Used = DateTime.UtcNow;
            started.Remove(id);
            Try(delegate
            {
                Directory.CreateDirectory(Path.GetDirectoryName(file));
                File.WriteAllLines(file, Ids.SelectMany(one => found[one].Where(e => e.Used > DateTime.MinValue).Select(e => one + "\t" + e.Exe + "\t" + e.Used.Ticks)), Encoding.UTF8);
            });
        }

        // Cửa sổ gần người dùng nhất của phần mềm đó. Đang có hộp thoại thì đưa hộp thoại
        static bool Front(HashSet<int> processes)
        {
            IntPtr window = processes.Count == 0 ? IntPtr.Zero : Native.MainOf(processes);
            if (window == IntPtr.Zero) return false;
            if (Native.IsIconic(window)) Native.ShowWindow(window, 9);
            Native.SetForegroundWindow(Native.GetLastActivePopup(window));
            return true;
        }

        // ---- biểu tượng của chính phần mềm trên máy

        string Picture(string exe)
        {
            string known;
            if (icons.TryGetValue(exe, out known)) return known;
            IntPtr[] icon = new IntPtr[1];
            int[] number = new int[1];
            string made = null;
            if (Native.PrivateExtractIconsW(exe, 0, IconSize, IconSize, icon, number, 1, 0) > 0 && icon[0] != IntPtr.Zero)
                using (Icon one = Icon.FromHandle(icon[0]))
                using (Bitmap picture = one.ToBitmap())
                using (MemoryStream raw = new MemoryStream())
                {
                    picture.Save(raw, ImageFormat.Png);
                    made = "data:image/png;base64," + Convert.ToBase64String(raw.ToArray());
                    Native.DestroyIcon(icon[0]);
                }
            return icons[exe] = made;
        }
    }

    static partial class Native
    {
        delegate bool Each(IntPtr window, IntPtr extra);

        [DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr extra);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr window);
        [DllImport("user32.dll")] static extern int GetWindowTextLengthW(IntPtr window);
        [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr window, int kind);
        [DllImport("user32.dll")] static extern int GetWindowThreadProcessId(IntPtr window, out int process);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern IntPtr GetLastActivePopup(IntPtr window);
        [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr icon);
        [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int process);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int PrivateExtractIconsW(string file, int first, int width, int height, [Out] IntPtr[] icons, [Out] int[] numbers, int count, int kind);
        [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(int access, bool inherit, int process);
        [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool QueryFullProcessImageNameW(IntPtr process, int kind, StringBuilder name, ref int size);

        // Hỏi được cả phần mềm chạy bằng quyền quản trị
        public static string Program(int process)
        {
            IntPtr handle = OpenProcess(0x1000, false, process);
            if (handle == IntPtr.Zero) return null;
            StringBuilder name = new StringBuilder(1024);
            int size = name.Capacity;
            bool good = QueryFullProcessImageNameW(handle, 0, name, ref size);
            CloseHandle(handle);
            return good ? name.ToString() : null;
        }

        // Windows đưa cửa sổ theo thứ tự từ trên xuống
        public static IntPtr MainOf(HashSet<int> processes)
        {
            IntPtr found = IntPtr.Zero;
            EnumWindows(delegate(IntPtr window, IntPtr extra)
            {
                int process;
                GetWindowThreadProcessId(window, out process);
                if (!processes.Contains(process) || !IsWindowVisible(window) || GetWindow(window, 4) != IntPtr.Zero || GetWindowTextLengthW(window) == 0) return true;
                found = window;
                return false;
            }, IntPtr.Zero);
            return found;
        }
    }
}
