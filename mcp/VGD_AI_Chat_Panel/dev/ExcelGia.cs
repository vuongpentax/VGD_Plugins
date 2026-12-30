// Excel giả chạy thành chương trình riêng, trả lời qua COM thật của Windows, để thử lớp WIN32OLE của Ruby trong gói cài (test_office_windows.py).
// Chỉ có phần đọc, ghi ô và mở file; phần tính của app/office thì test_office.rb lo.
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace Gia
{
    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Size { public int Count { get; set; } public object Visible { get { return true; } } public object Item(object i) { return this; } }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Cells { readonly Range all; public Cells(Range r) { all = r; } 
        // Một số thì đếm ô theo hàng, như Excel
        public Range Item(object row, [Optional] object column)
        {
            int r = Convert.ToInt32(row) - 1, c = 0;
            if (column == null || column is System.Reflection.Missing) { c = r % all.W; r = r / all.W; }
            else c = Convert.ToInt32(column) - 1;
            return new Range(all.Sheet, all.Row + r, all.Column + c, 1, 1);
        }
        public int Count { get { return all.H * all.W; } } }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Range
    {
        [ComVisible(false)] public readonly Sheet Sheet;
        [ComVisible(false)] public readonly int H, W;
        public int Row { get; private set; }
        public int Column { get; private set; }
        public Range(Sheet sheet, int r, int c, int h, int w) { Sheet = sheet; Row = r; Column = c; H = h; W = w; }
        static string Name(int r, int c) { return (char)(64 + c) + r.ToString(); }
        public string Address(object row, object column) { if ((bool)row || (bool)column) throw new Exception("sai tham số"); return H * W == 1 ? Name(Row, Column) : Name(Row, Column) + ":" + Name(Row + H - 1, Column + W - 1); }
        public Size Rows { get { return new Size { Count = H }; } }
        public Size Columns { get { return new Size { Count = W }; } }
        public Size Areas { get { return new Size { Count = 1 }; } }
        public Range Resize(object rows, object columns) { return new Range(Sheet, Row, Column, Convert.ToInt32(rows), Convert.ToInt32(columns)); }
        public Cells Cells { get { return new Cells(this); } }
        public object MergeCells { get { return DBNull.Value; } }

        object Grid(Func<object, string, object> show)
        {
            // Excel đưa mảng đếm từ 1
            var all = Array.CreateInstance(typeof(object), new[] { H, W }, new[] { 1, 1 });
            for (int i = 0; i < H; i++) for (int j = 0; j < W; j++) all.SetValue(show(Sheet.At(Row + i, Column + j), Sheet.Kind(Row + i, Column + j)), i + 1, j + 1);
            return H * W == 1 ? all.GetValue(1, 1) : all;
        }

        public object Value2
        {
            get { return Grid((v, kind) => v is string && ((string)v).StartsWith("=1/0") ? new ErrorWrapper(unchecked((int)0x800A07D7)) : v); }
            set
            {
                var many = value as Array;
                if (many != null && (many.Rank != 2 || many.GetLength(0) != H || many.GetLength(1) != W)) throw new Exception("mảng phải hai chiều, đủ hàng đủ cột");
                for (int i = 0; i < H; i++) for (int j = 0; j < W; j++) Sheet.Put(Row + i, Column + j, many == null ? value : many.GetValue(many.GetLowerBound(0) + i, many.GetLowerBound(1) + j));
            }
        }
        public object Value { get { return Grid((v, kind) => v is double && kind.Contains("yy") ? DateTime.FromOADate((double)v) : v); } }
        public object NumberFormat { get { return Sheet.Kind(Row, Column); } set { for (int i = 0; i < H; i++) for (int j = 0; j < W; j++) Sheet.Kinds[Name(Row + i, Column + j)] = (string)value; } }
    }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Sheet
    {
        [ComVisible(false)] public readonly Dictionary<string, string> Kinds = new Dictionary<string, string>();
        readonly Dictionary<string, object> values = new Dictionary<string, object>();
        public string Name { get; set; }
        public int Visible { get { return -1; } }
        public int Type { get { return -4167; } }
        public bool ProtectContents { get { return false; } }
        public bool FilterMode { get { return false; } }
        public Size ListObjects { get { return new Size(); } }
        public Size ChartObjects { get { return new Size(); } }
        public Range UsedRange { get { return new Range(this, 1, 1, 3, 4); } }
        static string Key(int r, int c) { return (char)(64 + c) + r.ToString(); }
        [ComVisible(false)] public object At(int r, int c) { object v; return values.TryGetValue(Key(r, c), out v) ? v : null; }
        [ComVisible(false)] public string Kind(int r, int c) { string v; return Kinds.TryGetValue(Key(r, c), out v) ? v : "General"; }

        [ComVisible(false)]
        public void Put(int r, int c, object value)
        {
            // Chỉ nhận đúng kiểu mà Excel hiểu: chữ, số thực, đúng sai
            if (!(value is string || value is double || value is bool)) throw new Exception("kiểu lạ: " + (value == null ? "trống" : value.GetType().Name));
            var text = value as string;
            values[Key(r, c)] = text == "" ? null : text != null && text.StartsWith("'") ? text.Substring(1) : value;
        }

        public Range Range(object one, [Optional] object two)
        {
            var first = one as Range;
            if (first != null) return new Range(this, first.Row, first.Column, 1, 1);
            var parts = ((string)one).Split(':');
            if (parts[0].Length < 2 || !char.IsDigit(parts[0][1])) throw new COMException("Exception from HRESULT: 0x800A03EC", unchecked((int)0x800A03EC));
            int r = int.Parse(parts[0].Substring(1)), c = parts[0][0] - 64;
            return parts.Length == 1 ? new Range(this, r, c, 1, 1) : new Range(this, r, c, int.Parse(parts[1].Substring(1)) - r + 1, parts[1][0] - 64 - c + 1);
        }
    }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Sheets
    {
        readonly List<Sheet> all;
        public Sheets(List<Sheet> list) { all = list; }
        public int Count { get { return all.Count; } }
        public Sheet Item(object i) { return all[Convert.ToInt32(i) - 1]; }
        public Sheet Add([Optional] object Before, [Optional] object After)
        {
            if (!(After is Sheet) || Before is Sheet) throw new Exception("tham số theo tên không tới nơi");
            var made = new Sheet { Name = "mới" };
            all.Insert(all.IndexOf((Sheet)After) + 1, made);
            return made;
        }
    }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Book
    {
        readonly List<Sheet> sheets = new List<Sheet> { new Sheet { Name = "Bảng giá" } };
        public string FullName { get; set; }
        public string Name { get { return System.IO.Path.GetFileName(FullName); } }
        public string Path { get { return System.IO.Path.GetDirectoryName(FullName); } }
        public bool Saved { get { return false; } }
        public bool ReadOnly { get { return false; } }
        public bool HasVBProject { get { return false; } }
        public bool Date1904 { get { return false; } }
        public Size Windows { get { return new Size { Count = 1 }; } }
        public Sheets Worksheets { get { return new Sheets(sheets); } }
        public Sheet ActiveSheet { get { return sheets[0]; } }
        public void SaveCopyAs(object path) { File.WriteAllText((string)path, "bản cũ"); }
    }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch)]
    public class Books
    {
        readonly App app;
        public Books(App a) { app = a; }
        public int Count { get { return app.All.Count; } }
        public Book Item(object i) { return app.All[Convert.ToInt32(i) - 1]; }
        public Book Open(string path, object links) { if (app.AutomationSecurity != 3) throw new Exception("macro phải tắt"); var made = new Book { FullName = path }; app.All.Add(made); return made; }
    }

    [ComImport, Guid("00000016-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IOleMessageFilter
    {
        [PreserveSig] int HandleInComingCall(int kind, IntPtr caller, int ticks, IntPtr about);
        [PreserveSig] int RetryRejectedCall(IntPtr callee, int ticks, int kind);
        [PreserveSig] int MessagePending(IntPtr callee, int ticks, int kind);
    }

    // Từ chối hai lệnh đầu, đúng kiểu Office làm khi người dùng đang gõ dở một ô
    class Busy : IOleMessageFilter
    {
        int left = 2;
        public int HandleInComingCall(int kind, IntPtr caller, int ticks, IntPtr about)
        {
            // Lệnh IDispatch::Invoke
            bool call = about != IntPtr.Zero && ((Guid)Marshal.PtrToStructure(new IntPtr(about.ToInt64() + 8), typeof(Guid))) == new Guid("00020400-0000-0000-C000-000000000046") && Marshal.ReadInt16(about, 24) == 6;
            return call && left-- > 0 ? 2 : 0;
        }
        public int RetryRejectedCall(IntPtr callee, int ticks, int kind) { return -1; }
        public int MessagePending(IntPtr callee, int ticks, int kind) { return 1; }
    }

    [ComVisible(true), ClassInterface(ClassInterfaceType.AutoDispatch), Guid("6B0C2B0E-6E0B-4E53-9B52-0D2B6E1F7A10"), ProgId("Excel.Application")]
    public class App
    {
        [ComVisible(false)] public List<Book> All = new List<Book>();
        [ComVisible(false)] public static App Now;
        public App() { AutomationSecurity = 1; EnableEvents = true; Now = this; }
        public Books Workbooks { get { return new Books(this); } }
        public object Visible { get; set; }
        public bool UserControl { get; set; }
        public bool EnableEvents { get; set; }
        public bool DisplayAlerts { get; set; }
        public int AutomationSecurity { get; set; }
        public int Calculation { get { return -4105; } }
        public Book ActiveWorkbook { get { return All.Count > 0 ? All[All.Count - 1] : null; } }
        public Range Selection { get { return new Range((Sheet)ActiveWorkbook.ActiveSheet, 1, 1, 1, 1); } }
        public Range Intersect(Range one, Range two) { return one; }
        public Size ProtectedViewWindows { get { return new Size(); } }

        [DllImport("oleaut32.dll", PreserveSig = false)]
        static extern void RegisterActiveObject([MarshalAs(UnmanagedType.IUnknown)] object me, ref Guid id, int how, out int key);

        [DllImport("ole32.dll", PreserveSig = false)]
        static extern void CoRegisterMessageFilter(IOleMessageFilter filter, out IOleMessageFilter before);

        // Có tên file: đang mở sẵn file đó. Không có: Windows tự chạy khi có ai gọi Excel.Application
        [STAThread]
        static void Main(string[] args)
        {
            if (args.Length > 0 && !args[0].StartsWith("-"))
            {
                var app = new App();
                app.All.Add(new Book { FullName = args[0] });
                var id = typeof(App).GUID;
                int key;
                RegisterActiveObject(app, ref id, 0, out key);
            }
            else new RegistrationServices().RegisterTypeForComClients(typeof(App), RegistrationClassContext.LocalServer, RegistrationConnectionType.MultipleUse);
            IOleMessageFilter before;
            CoRegisterMessageFilter(new Busy(), out before);
            var stop = new Timer { Interval = 60000, Enabled = true };
            stop.Tick += delegate { Application.Exit(); };
            Application.Run();
        }
    }
}
