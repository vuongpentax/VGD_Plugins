// Nói chuyện với AutoCAD đang mở: tìm cửa sổ, gửi một dòng vào dòng lệnh, chờ tệp trả lời.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace VGD.AutoCad
{
    public class AcadWindow
    {
        public IntPtr Handle;
        public int Process;
        public string Title = "";
        public bool Lt;
    }

    // AutoCAD thật, hoặc AutoCAD giả trong bài test
    public interface IAcad
    {
        List<AcadWindow> Windows();
        // null là gửi được; không thì là lý do
        string Send(AcadWindow window, string line, bool second);
        byte[] Capture(AcadWindow window, int width);
        // Chụp đúng khung nhìn đang vẽ, cỡ wide x tall điểm. exact false: không tìm ra khung đó nên chụp cả vùng vẽ
        byte[] View(AcadWindow window, int width, int wide, int tall, out bool exact);
        // Đường dẫn bản vẽ đang mở; "" là chưa lưu, null là hỏi không ra
        string Drawing(AcadWindow window);
        // Bản vẽ đang mở có thay đổi chưa lưu không; null là hỏi không ra
        bool? Unsaved(AcadWindow window);
    }

    // AutoCAD trả lời
    public class Answer
    {
        public string Drawing = "";
        public object Value;
    }

    // Việc chưa làm được, bản vẽ như trước
    public class NotDone : Exception
    {
        public NotDone(string message) : base(message) { }
    }

    public class Runner
    {
        // Chờ AutoCAD nhận việc, rồi chờ làm xong (mili giây)
        public static int PickUp = 4000, Work = 120000;

        readonly IAcad acad;
        readonly string folder;

        public Runner(IAcad acad)
        {
            this.acad = acad;
            folder = Path.Combine(Store.Root, "viec");
        }

        public Answer Run(AcadWindow window, string code, string drawing, bool undo)
        {
            // Hai phiên Claude cùng gửi vào một AutoCAD thì lần lượt
            using (Mutex one = new Mutex(false, "VGD_AutoCAD_MCP_" + window.Process))
            {
                bool mine;
                try { mine = one.WaitOne(Work); }
                catch (AbandonedMutexException) { mine = true; }
                if (!mine) throw new NotDone("AutoCAD đang làm việc khác của Claude. Chờ một lát rồi gọi lại.");
                try { return Exchange(window, code, drawing, undo); }
                finally { one.ReleaseMutex(); }
            }
        }

        Answer Exchange(AcadWindow window, string code, string drawing, bool undo)
        {
            Directory.CreateDirectory(folder);
            string id = Guid.NewGuid().ToString("N").Substring(0, 12);
            string path = Path.Combine(folder, id);
            string job = "(" + (drawing == null ? "" : "(file . " + Lisp.Quote(drawing) + ")\n") + "(undo . " + (undo ? "T" : "nil") + ")\n(code\n" + code + "\n))\n";
            File.WriteAllText(path + ".lsp", job, new UTF8Encoding(false));
            string line = "(vgdmcp:run " + Lisp.Quote(id) + " " + Lisp.Quote(folder.Replace('\\', '/') + "/") + ")";
            try
            {
                string problem = acad.Send(window, line, false);
                if (problem == null && !Until(() => !File.Exists(path + ".lsp"), PickUp)) problem = acad.Send(window, line, true) ?? (Until(() => !File.Exists(path + ".lsp"), PickUp) ? null : "");
                // Rút việc lại trước khi báo, để AutoCAD không làm muộn. Không rút được là AutoCAD vừa nhận
                if (problem != null && Withdraw(path + ".lsp")) throw new NotDone(problem.Length > 0 ? problem : NotHeard);
                if (!Until(() => File.Exists(path + ".xong"), Work))
                    throw new NotDone("AutoCAD nhận việc rồi mà quá " + Work / 1000 + " giây chưa xong, có thể vẫn đang chạy. Chờ một lát rồi gọi cad_info xem lại bản vẽ.");
                return Read(path + ".xong");
            }
            finally
            {
                foreach (string end in new[] { ".xong", ".tam" }) try { File.Delete(path + end); } catch (IOException) { }
            }
        }

        const string NotHeard = "AutoCAD chưa nhận việc nên chưa làm gì. Nhờ người dùng xem AutoCAD: đang dở lệnh hay hộp thoại thì bấm Esc; gõ lệnh VGDMCP, báo không có lệnh đó thì chạy lại CAI_DAT.BAT rồi mở lại AutoCAD.";

        static bool Withdraw(string file)
        {
            if (!File.Exists(file)) return false;
            try { File.Delete(file); return true; }
            catch (IOException) { return false; }
        }

        static bool Until(Func<bool> done, int limit)
        {
            for (Stopwatch watch = Stopwatch.StartNew(); watch.ElapsedMilliseconds < limit; Thread.Sleep(20)) if (done()) return true;
            return done();
        }

        static Answer Read(string file)
        {
            byte[] raw = null;
            // Vừa đổi tên xong, phần mềm diệt virus có thể còn giữ tệp
            for (int i = 0; raw == null; i++)
            {
                try { raw = File.ReadAllBytes(file); }
                catch (IOException) { if (i > 50) throw; Thread.Sleep(20); }
            }
            string text;
            try { text = new UTF8Encoding(false, true).GetString(raw); }
            catch (DecoderFallbackException) { text = Encoding.Default.GetString(raw); }  // LISPSYS = 0 ghi theo bảng mã Windows
            string[] parts = text.Replace("\r\n", "\n").Split(new[] { '\n' }, 3);
            if (parts.Length < 3) throw new NotDone("AutoCAD trả lời không đọc được. Gọi cad_info xem lại bản vẽ.");
            object value = Lisp.Read(parts[2]).FirstOrDefault();
            string name = Path.GetFileName(parts[1].Replace('\\', '/'));
            switch (parts[0])
            {
                case "XONG": return new Answer { Drawing = parts[1], Value = value };
                case "BAN": throw new NotDone("Chưa làm gì: AutoCAD đang dở một lệnh. Nhờ người dùng làm xong hoặc bấm Esc, rồi gọi lại.");
                case "KHAC": throw new NotDone("Chưa làm gì: AutoCAD đang mở " + name + ", không phải bản vẽ đã xem. Gọi cad_info xem có đúng bản vẽ người dùng nói không, rồi gọi lại.");
                default: throw new NotDone("AutoCAD báo lỗi: " + Clear(value is Str ? ((Str)value).Value : "không rõ"));
            }
        }

        // Tệp .lsp chỉ có chữ không dấu nên lời báo của nó đổi lại ở đây
        static string Clear(string text)
        {
            string[][] words = {
                new[] { "khong co doi tuong ma ", "không có đối tượng mã " }, new[] { "AutoCAD khong nhan doi tuong ", "không tạo được đối tượng " },
                new[] { "khong tao duoc lop ", "không tạo được lớp " }, new[] { "ban ve chua co block ", "bản vẽ chưa có block " },
                new[] { "doi tuong ", "đối tượng " }, new[] { " khong co chu", " không có chữ để đổi" }, new[] { "chua-co", "chưa có lần sửa nào của mình để lùi" },
                new[] { "khong-du", "các lần sửa đó không nằm hết trong bản vẽ đang mở nên không tự lùi. Nhờ người dùng mở từng bản vẽ rồi bấm Ctrl+Z" },
                new[] { "xen-vao", "sau lần sửa đó người dùng đã chạy lệnh khác nên không tự lùi. Sửa tiếp cho đúng, hoặc nhờ họ bấm Ctrl+Z" }
            };
            return words.Aggregate(text, (now, row) => now.Replace(row[0], row[1]));
        }
    }

    public class RealAcad : IAcad
    {
        readonly string[] programs;

        public RealAcad(params string[] programs)
        {
            this.programs = programs.Length > 0 ? programs : new[] { "acad", "acadlt" };
        }

        public List<AcadWindow> Windows()
        {
            List<AcadWindow> found = new List<AcadWindow>();
            foreach (Process process in programs.SelectMany(Process.GetProcessesByName))
                using (process)
                {
                    IntPtr handle = process.MainWindowHandle;
                    if (handle == IntPtr.Zero) continue;
                    found.Add(new AcadWindow { Handle = handle, Process = process.Id, Title = process.MainWindowTitle, Lt = string.Equals(process.ProcessName, "acadlt", StringComparison.OrdinalIgnoreCase) });
                }
            return found;
        }

        // Chỉ hỏi khi AutoCAD rảnh, vì hỏi lúc đang dở lệnh thì ActiveX từ chối
        public string Drawing(AcadWindow window)
        {
            object name = Document(window, "FullName");
            return name == null ? null : Convert.ToString(name);
        }

        public bool? Unsaved(AcadWindow window)
        {
            object saved = Document(window, "Saved");
            return saved is bool ? !(bool)saved : (bool?)null;
        }

        static object Document(AcadWindow window, string wanted)
        {
            object app = window.Lt || Native.IsHungAppWindow(window.Handle) || !Native.IsWindowEnabled(window.Handle) ? null : FindCom(window);
            if (app == null) return null;
            try { return Get(Get(app, "ActiveDocument"), wanted); }
            catch (TargetInvocationException) { return null; }
            catch (COMException) { return null; }
        }

        public string Send(AcadWindow window, string line, bool second)
        {
            if (!Native.IsWindow(window.Handle)) return "Cửa sổ AutoCAD đã đóng.";
            if (Native.IsHungAppWindow(window.Handle)) return "AutoCAD đang bận, chưa phản hồi. Chờ một lát rồi gọi lại.";
            if (!Native.IsWindowEnabled(window.Handle)) return "AutoCAD đang mở một hộp thoại. Nhờ người dùng đóng hộp thoại đó, rồi gọi lại.";
            if (second) return Type(window, line);
            if (!window.Lt)
            {
                object app = FindCom(window);
                if (app != null) return SendCom(app, line);
            }
            return Copy(window, line);
        }

        // AutoCAD bản đủ: gửi qua ActiveX, biết được là có đang dở lệnh không
        static object FindCom(AcadWindow window)
        {
            foreach (string version in new[] { "", ".24.1", ".24.2", ".24.3", ".25", ".25.1", ".26", ".26.1", ".27" })
            {
                try
                {
                    object app = Marshal.GetActiveObject("AutoCAD.Application" + version);
                    if (Convert.ToInt64(Get(app, "HWND")) == window.Handle.ToInt64()) return app;
                }
                catch (COMException) { }
                catch (TargetInvocationException) { }
            }
            return null;
        }

        static object Get(object target, string name)
        {
            return target.GetType().InvokeMember(name, BindingFlags.GetProperty, null, target, null);
        }

        static string SendCom(object app, string line)
        {
            const string busy = "Chưa làm gì: AutoCAD đang dở một lệnh hoặc hộp thoại. Nhờ người dùng làm xong hoặc bấm Esc, rồi gọi lại.";
            try
            {
                object state = app.GetType().InvokeMember("GetAcadState", BindingFlags.InvokeMethod, null, app, null);
                if (!Convert.ToBoolean(Get(state, "IsQuiescent"))) return busy;
                object document = Get(app, "ActiveDocument");
                document.GetType().InvokeMember("SendCommand", BindingFlags.InvokeMethod, null, document, new object[] { line + "\n" });
                return null;
            }
            catch (TargetInvocationException error)
            {
                COMException inner = error.InnerException as COMException;
                if (inner == null) throw;
                return busy;
            }
            catch (COMException) { return busy; }
        }

        // AutoCAD nhận chữ gửi bằng WM_COPYDATA (dwData = 1, chữ Unicode) như gõ vào dòng lệnh. Bản LT không có ActiveX từ ngoài nên đi đường này
        static string Copy(AcadWindow window, string line)
        {
            IntPtr text = Marshal.StringToHGlobalUni(line + "\n");
            try
            {
                Native.CopyData data = new Native.CopyData { Kind = new IntPtr(1), Size = (line.Length + 2) * 2, Data = text };
                IntPtr result;
                if (Native.SendMessageTimeout(window.Handle, 0x004A, IntPtr.Zero, ref data, 2, 15000, out result) != IntPtr.Zero) return null;
                return Marshal.GetLastWin32Error() == 5 ? "AutoCAD đang chạy bằng quyền quản trị nên Claude không gửi việc vào được. Nhờ người dùng đóng rồi mở AutoCAD kiểu bình thường."
                                                        : "AutoCAD đang bận, chưa phản hồi. Chờ một lát rồi gọi lại.";
            }
            finally { Marshal.FreeHGlobal(text); }
        }

        // Cách cuối: gõ từng chữ vào vùng vẽ
        static string Type(AcadWindow window, string line)
        {
            IntPtr area = Native.Find(window.Handle, "MDIClient");
            if (area == IntPtr.Zero) return null;
            foreach (char c in line + "\r") Native.PostMessage(area, 0x0102, new IntPtr(c), IntPtr.Zero);
            return null;
        }

        public byte[] Capture(AcadWindow window, int width)
        {
            if (Native.IsIconic(window.Handle)) throw new NotDone("Cửa sổ AutoCAD đang thu nhỏ. Nhờ người dùng mở lên rồi chụp lại.");
            return Shot.Take(window.Handle, Native.Find(window.Handle, "MDIClient"), width);
        }

        public byte[] View(AcadWindow window, int width, int wide, int tall, out bool exact)
        {
            IntPtr all = Native.Find(window.Handle, "MDIClient"), view = all == IntPtr.Zero ? all : Native.Sized(all, wide, tall);
            exact = view != IntPtr.Zero && !Native.IsIconic(window.Handle);
            return exact ? Shot.Take(window.Handle, view, width) : Capture(window, width);
        }
    }

    static class Native
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct CopyData { public IntPtr Kind; public int Size; public IntPtr Data; }

        [StructLayout(LayoutKind.Sequential)]
        public struct Rect { public int Left, Top, Right, Bottom; }

        delegate bool EachWindow(IntPtr window, IntPtr data);

        [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        public static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr from, ref CopyData data, uint flags, uint timeout, out IntPtr result);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern bool PostMessage(IntPtr window, uint message, IntPtr a, IntPtr b);
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
        [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr canvas, uint flags);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
        [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr window, out Rect rect);
        [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr process, int kind, IntPtr[] info, int size, out int got);
        [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr window, EachWindow each, IntPtr data);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder name, int size);

        // 0 là không biết
        public static int Parent(Process process)
        {
            IntPtr[] info = new IntPtr[6];
            int got;
            return NtQueryInformationProcess(process.Handle, 0, info, info.Length * IntPtr.Size, out got) == 0 ? info[5].ToInt32() : 0;
        }

        // Cửa sổ con đang hiện có phần ruột đúng cỡ này; xê xích một hai điểm vì viền
        public static IntPtr Sized(IntPtr parent, int wide, int tall)
        {
            IntPtr found = IntPtr.Zero;
            EnumChildWindows(parent, delegate(IntPtr child, IntPtr data)
            {
                Rect inside;
                if (!IsWindowVisible(child) || !GetClientRect(child, out inside) || Math.Abs(inside.Right - wide) > 2 || Math.Abs(inside.Bottom - tall) > 2) return true;
                found = child;
                return true;  // cái trong cùng là chỗ vẽ thật
            }, IntPtr.Zero);
            return found;
        }

        public static IntPtr Find(IntPtr parent, string wanted)
        {
            IntPtr found = IntPtr.Zero;
            EnumChildWindows(parent, delegate(IntPtr child, IntPtr data)
            {
                StringBuilder name = new StringBuilder(80);
                GetClassName(child, name, name.Capacity);
                if (name.ToString().IndexOf(wanted, StringComparison.OrdinalIgnoreCase) >= 0) found = child;
                return found == IntPtr.Zero;
            }, IntPtr.Zero);
            return found;
        }
    }
}
