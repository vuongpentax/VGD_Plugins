// Test với AutoCAD giả (autolisp_gia.py chạy thật vgd_mcp.lsp). Tham số: python, thư mục gốc của phần nối.
// Thêm tham số thứ ba "khung": đóng vai phần nối cho khung VGD AI Chat, nói qua stdin, stdout (mcp/VGD_AI_Chat_Panel/dev). "cua-so" (nghe WM_COPYDATA) hoặc "cua-so-go" (chỉ nghe chữ gõ): đóng vai cửa sổ AutoCAD cho test_windows.py.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace VGD.AutoCad
{
    class FakeAcad : IAcad
    {
        readonly Process process;
        public int Process1 = 11;
        public bool Deaf;
        public List<AcadWindow> Open;

        public FakeAcad(string python, string root)
        {
            process = Process.Start(new ProcessStartInfo(python, "-X utf8 \"" + Path.Combine(root, "dev", "autolisp_gia.py") + "\" \"" + Path.Combine(root, "VGD_AutoCAD_MCP.bundle", "Contents", "vgd_mcp.lsp") + "\"")
                { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true, StandardOutputEncoding = Encoding.UTF8 });
            Open = new List<AcadWindow> { new AcadWindow { Process = Process1, Title = "AutoCAD 2022 - [Mặt bằng.dwg]" } };
        }

        public List<AcadWindow> Windows() { return Open; }

        public void Line(string line)
        {
            byte[] raw = Encoding.UTF8.GetBytes(line + "\n");
            process.StandardInput.BaseStream.Write(raw, 0, raw.Length);
            process.StandardInput.BaseStream.Flush();
            if (process.StandardOutput.ReadLine() == null) throw new Exception("AutoCAD giả đã dừng ở: " + line);
        }

        public string Send(AcadWindow window, string line, bool second) { if (!Deaf) Line(line); return null; }
        public byte[] Capture(AcadWindow window, int width) { return new byte[] { 1, 2, 3 }; }
        public bool Exact = true;
        public byte[] View(AcadWindow window, int width, int wide, int tall, out bool exact) { exact = Exact && wide == 1000 && tall == 500; return Capture(window, width); }
        public string Path1 = "C:\\Dự án\\Mặt bằng.dwg";
        public string Drawing(AcadWindow window) { return Path1; }
        public bool? Changed1 = false;
        public bool? Unsaved(AcadWindow window) { return window.Process == Process1 ? Changed1 : null; }
        public void Stop() { process.StandardInput.Close(); process.WaitForExit(5000); }
    }

    // Cửa sổ kiểu AutoCAD: có vùng MDIClient, nhận chữ như dòng lệnh
    class FakeWindow : Form, IMessageFilter
    {
        readonly FakeAcad acad;
        readonly bool typed;
        readonly StringBuilder line = new StringBuilder();

        public FakeWindow(FakeAcad acad, bool typed)
        {
            this.acad = acad;
            this.typed = typed;
            Text = "AutoCAD 2022";  // Windows tự thêm tên bản vẽ đang phóng to
            IsMdiContainer = true;
            Bounds = new Rectangle(40, 40, 900, 600);
            StartPosition = FormStartPosition.Manual;
            Form sheet = new Form { MdiParent = this, Text = "Mặt bằng.dwg", BackColor = Color.DarkSlateBlue, WindowState = FormWindowState.Maximized };
            sheet.Show();
            Application.AddMessageFilter(this);
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == 0x004A && !typed)
            {
                Native.CopyData data = (Native.CopyData)Marshal.PtrToStructure(m.LParam, typeof(Native.CopyData));
                string text = Marshal.PtrToStringUni(data.Data);
                if (data.Kind.ToInt64() != 1 || data.Size != (text.Length + 1) * 2 || !text.EndsWith("\n")) throw new Exception("WM_COPYDATA sai dạng");
                BeginInvoke((Action)delegate { acad.Line(text.TrimEnd('\n')); });
                m.Result = new IntPtr(1);
                return;
            }
            base.WndProc(ref m);
        }

        public bool PreFilterMessage(ref Message m)
        {
            if (m.Msg != 0x0102 || !typed) return false;
            char c = (char)m.WParam.ToInt64();
            if (c != '\r') { line.Append(c); return true; }
            string text = line.ToString();
            line.Length = 0;
            acad.Line(text);
            return true;
        }
    }

    static class Tests
    {
        static int failed, passed;
        static string python, root;
        static FakeAcad acad;
        static Session session;
        static Reply next;
        static Question asked;
        static Dictionary<string, object> meta;

        static void Check(string name, bool ok, string detail = "")
        {
            if (ok) passed++; else { failed++; Console.WriteLine("HỎNG  " + name + "  " + detail); }
        }

        static void Has(string name, string text, params string[] parts)
        {
            foreach (string part in parts) Check(name, text.Contains(part), "thiếu [" + part + "] trong: " + text);
        }

        static string Call(string tool, string args = "{}")
        {
            Dictionary<string, object> result = session.Call(tool, Json.Read(args.Replace('`', '"')), () => false, meta);
            return (string)((Dictionary<string, object>)((List<object>)result["content"])[0])["text"];
        }

        static void Fresh()
        {
            if (acad != null) acad.Stop();
            acad = new FakeAcad(python, root);
            asked = null;
            meta = null;
            next = Reply.Yes;
            session = new Session(acad, q => { asked = q; return next; });
            Store.On = true;
            Store.Level = "default";
        }

        [STAThread]
        static int Main(string[] args)
        {
            python = args[0];
            root = args[1];
            if (args.Length > 2 && args[2] == "khung")
            {
                acad = new FakeAcad(python, root);
                new Server(Console.OpenStandardInput(), Console.OpenStandardOutput(), new PanelSession(acad)).Run();
                acad.Stop();
                return 0;
            }
            if (args.Length > 2)
            {
                Application.Run(new FakeWindow(new FakeAcad(python, root), args[2] == "cua-so-go"));
                return 0;
            }
            Console.OutputEncoding = new UTF8Encoding(false);
            Store.Root = Path.Combine(Path.GetTempPath(), "vgd_acad_" + Guid.NewGuid().ToString("N"), "Dữ liệu");
            Runner.PickUp = 1500;
            foreach (Action test in new Action[] { Reading, Kinds, Looking, Drawing, Changing, Scripts, Undoing, Sure, Panel, Allowing, Busy, ManyWindows, Protocol })
            {
                try { test(); }
                catch (Exception error) { failed++; Console.WriteLine("HỎNG  " + test.Method.Name + ": " + error); }
            }
            acad.Stop();
            Directory.Delete(Path.GetDirectoryName(Store.Root), true);
            Console.WriteLine("Đạt " + passed + ", hỏng " + failed);
            return failed == 0 ? 0 : 1;
        }

        // ---- đọc, viết AutoLISP

        static string Again(string code) { return string.Join(" ", Lisp.Read(code).Select(Lisp.Write)); }

        static void Reading()
        {
            Check("đọc rồi viết", Again("(a '(1 . 2) \"x\\\"y\" ; bỏ\n ;| bỏ |; nil)") == "(a (quote (1 . 2)) \"x\\\"y\" nil)", Again("(a '(1 . 2) \"x\\\"y\")"));
            Check("đuôi là danh sách", Again("(a . (b c))") == "(a b c)");
            foreach (string bad in new[] { "(a", "a)", "(\"a)", "(a . b c)" })
            {
                try { Lisp.Read(bad); Check("phải báo sai: " + bad, false); }
                catch (LispError) { Check(bad, true); }
            }
            string text = string.Concat(Enumerable.Repeat("ab\\\\", 1500));
            string cut = Again("(f \"" + text + "\")");
            Check("chuỗi dài cắt ra", cut.StartsWith("(f (strcat \"") && ((Str)((LList)((LList)Lisp.Read(cut)[0])[1])[1]).Raw.Length <= Lisp.LongText);
            string joined = string.Concat(((LList)((LList)Lisp.Read(cut)[0])[1]).Items.Skip(1).Select(s => ((Str)s).Value));
            Check("cắt không mất chữ", joined == new Str(text).Value);
            Check("mã \\U+", new Str("T\\U+01B0\\U+1EDDng").Value == "Tường");
            Check("số bỏ số 0 đầu (DIMZIN)", ((LList)Lisp.Read("(.5 -.25 3.)")[0]).Items.Cast<Atom>().Select(a => a.Number).SequenceEqual(new double?[] { 0.5, -0.25, 3 }));
            Check("số luôn có dấu chấm", Lisp.Real(5) == "5.0" && Lisp.Real(1234567.125) == "1234567.125" && Lisp.Real(-0.5) == "-0.5");
        }

        // ---- việc nào phải hỏi

        static void Kinds()
        {
            string[][] rows = {
                new[] { "(vl-file-delete \"D:/a.txt\")", Risk.Delete }, new[] { "(open \"a\" \"w\")", Risk.Write }, new[] { "(open \"a\" m)", Risk.Write }, new[] { "(vla-saveas d \"a.dwg\")", Risk.Save },
                new[] { "(command \"_.QSAVE\")", Risk.Save }, new[] { "(command-s \"-plot\" \"\")", Risk.Save }, new[] { "(command \"LINE\" p1 p2 \"\" \"SAVE\" \"a\")", Risk.Save }, new[] { "(vlax-invoke d 'SaveAs \"a\")", Risk.Save },
                new[] { "(vlax-invoke-method d \"Close\" :vlax-false)", Risk.Scene }, new[] { "(command \"_.UNDO\" \"1\")", Risk.Scene }, new[] { "(command \"._CLOSE\")", Risk.Scene }, new[] { "(command \"LINE\" a b \"\" \"U\")", Risk.Scene },
                new[] { "(startapp \"x\")", Risk.Run }, new[] { "(vlax-create-object \"Scripting.FileSystemObject\")", Risk.LowLevel }, new[] { "(load \"a.lsp\")", Risk.Load }, new[] { "(command \"NETLOAD\" \"a\")", Risk.Load },
                new[] { "(eval (read \"(car a)\"))", Risk.Indirect }, new[] { "(mapcar 'eval a)", Risk.Indirect }, new[] { "(vlr-command-reactor nil nil)", Risk.Indirect }, new[] { "(defun c:abc () 1)", Risk.Indirect }, new[] { "(vlax-invoke d m)", Risk.Indirect },
                new[] { "(setvar \"SECURELOAD\" 0)", Risk.Settings }, new[] { "(setenv \"a\" \"b\")", Risk.Settings }, new[] { "(command cmd \"\")", Risk.Command }, new[] { "(command \"LENHLA\")", Risk.Command }, new[] { "(vla-sendcommand d \"x\")", Risk.Command },
                new[] { "(setq f vl-file-delete) (f \"a\")", Risk.Delete }, new[] { "(apply (function startapp) x)", Risk.Run }
            };
            foreach (string[] row in rows) Check("hỏi " + row[0], Risk.Of(Lisp.Read(row[0])).Kinds.Contains(row[1]), string.Join(";", Risk.Of(Lisp.Read(row[0])).Kinds));
            foreach (string code in new[] { "(entmake '((0 . \"LINE\")))", "(command \"_.LINE\" a b \"\")", "(command-s \"_.PLINE\" a b \"_Close\")", "(vla-put-layer o \"SAVE\")", "(entdel e)", "(ham-la 1)", "(setvar \"CLAYER\" \"0\")", "(vlax-put o 'Color 1)",
                                            "(defun car (x) 1) (car 2)", "(setq e entdel) (e x)", "(vla-delete o)" })
            {
                Risk risk = Risk.Of(Lisp.Read(code));
                Check("chỉ vẽ " + code, risk.Kinds.Count == 0 && !risk.ReadsOnly, string.Join(";", risk.Kinds));
            }
            foreach (string code in new[] { "(sslength (ssget \"_X\"))", "(setq n 0 ss (ssget \"_X\" '((0 . \"LINE\")))) (repeat (sslength ss) (setq n (+ n 1))) n", "(cond ((= 1 2) \"vl-file-delete\") (T 3)) ; startapp", "(defun f (x / y) (setq y (* x 2)) y) (f 3)",
                                            "(mapcar '(lambda (a) (cdr (assoc 8 (entget a)))) l)", "(vlax-get (vlax-ename->vla-object e) 'Area)", "(vla-get-area o)", "(open \"a\" \"r\")", "(foreach a l (princ a))" })
                Check("chỉ đọc " + code, Risk.Of(Lisp.Read(code)).ReadsOnly, string.Join(";", Risk.Of(Lisp.Read(code)).Kinds));
            foreach (string code in new[] { "(getpoint \"x\")", "(mapcar 'alert l)", "(defun *error* (m) 1)", "(vgdmcp:run 1 2)", "(findfile \"C:/x/VGD_AutoCAD_MCP/cai_dat.json\")", "(setq vgd:code 1)" })
                Check("từ chối " + code, Risk.Of(Lisp.Read(code)).Problem != null);
            Check("tên file trong code", string.Join("|", Risk.Of(Lisp.Read("(vl-file-delete \"D:\\\\Dự án\\\\a.dwg\") (princ \"1.25\")")).Paths) == "D:\\Dự án\\a.dwg");
        }

        // ---- công cụ

        static void Looking()
        {
            Fresh();
            Has("phải xem trước", Call("read_objects"), "Gọi cad_info trước");
            Has("cad_info", Call("cad_info"), "File: C:\\Dự án\\Mặt bằng.dwg", "đơn vị bản vẽ: mm", "tới (1234567.891, 200)", "Block: CUA\n", "Đối tượng trong Model: 0");
            next = Reply.YesForAWhile;
            Call("draw", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[3000,4000]],`lop`:`Tường`},{`loai`:`rect`,`diem`:[[0,0],[100,50]],`mau`:3},{`loai`:`text`,`diem`:[5,5],`chu`:`Phòng \\`ngủ\\` 1\\\\2`,`cao`:250},{`loai`:`circle`,`diem`:[[9000,0]],`ban_kinh`:10}]}");
            string all = Call("read_objects");
            Has("đọc hết", all, "Đối tượng 1 tới 4 trong 4:", "LINE | lớp Tường | (0, 0) tới (3000, 4000), dài 5000", "LWPOLYLINE | lớp 0 | màu 3 | 4 điểm, khép kín: (0, 0) (100, 0) (100, 50) (0, 50)", "\"Phòng \"ngủ\" 1\\2\" tại (5, 5), cao 250");
            Has("lọc lớp", Call("read_objects", "{`lop`:`Tường`}"), "trong 1:");
            Has("lọc loại", Call("read_objects", "{`loai`:`text, circle`}"), "trong 2:");
            Has("lọc vùng", Call("read_objects", "{`vung`:[[9500,100],[8000,-100]]}"), "trong 1:", "CIRCLE");
            Has("chưa chọn", Call("read_objects", "{`dang_chon`:true}"), "chưa chọn gì");
            Has("chụp", Call2("screenshot", "{`vua_khung`:true}"), "AQID");
            Has("đếm", Call("cad_info"), "Theo loại: ", "LINE (1)", "Tường (1)");
        }

        static string Call2(string tool, string args) { return Json.Write(session.Call(tool, Json.Read(args.Replace('`', '"')), () => false, meta)); }

        static void Drawing()
        {
            Fresh();
            Call("cad_info");
            string said = Call("draw", "{`viec`:`thử`,`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,0],[1,1]]},{`loai`:`arc`,`diem`:[0,0],`ban_kinh`:5,`tu`:0,`den`:90},{`loai`:`mtext`,`diem`:[0,0],`chu`:`a\\nb`,`cao`:2.5,`rong`:100}," +
                "{`loai`:`dim`,`diem`:[[0,0],[3,4],[0,10]]},{`loai`:`hatch`,`diem`:[[0,0],[1,0],[1,1]],`mau_to`:`ansi31`,`ti_le`:10},{`loai`:`block`,`diem`:[7,8],`ten`:`cua`,`goc`:90,`thuoc_tinh`:{`so`:`D1`},`lop`:`Cửa`}]}");
            Has("vẽ đủ loại", said, "Đã vẽ 6 hình. Mã: ");
            Has("câu hỏi", asked.Detail, "Vẽ 6 hình: thử", "1 dim", "Lớp: Cửa");
            Has("đọc lại", Call("read_objects"), "từ 0 độ tới 90 độ", "\"a\\Pb\"", "đo 5, từ (0, 0) tới (3, 4)", "HATCH", "block cua tại (7, 8), tỉ lệ 1, góc 90 độ");
            foreach (string bad in new[] { "{}", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0]]}]}", "{`hinh`:[{`loai`:`circle`,`diem`:[0,0]}]}", "{`hinh`:[{`loai`:`rect`,`diem`:[[0,0],[0,5]]}]}", "{`hinh`:[{`loai`:`xyz`,`diem`:[0,0]}]}",
                                           "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[`a`,1]]}]}", "{`hinh`:[{`loai`:`block`,`diem`:[0,0],`ten`:`D:/a.dwg`}]}", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,1]],`lop`:`a*b`}]}", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,1]],`mau`:300}]}" })
                Has("sai: " + bad, Call("draw", bad), "Chưa làm gì. ");
            Has("hỏng thì huỷ hết", Call("draw", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,1]]},{`loai`:`block`,`diem`:[0,0],`ten`:`KHONGCO`}]}"), "bản vẽ chưa có block KHONGCO");
            Has("không để lại gì", Call("read_objects"), "trong 7:");  // 2 đoạn thẳng, cung, chữ, kích thước, hatch, block
        }

        static string First(string kind)
        {
            string line = Call("read_objects", "{`loai`:`" + kind + "`}").Split('\n')[1];
            return line.Substring(1, line.IndexOf(']') - 1);
        }

        static void Changing()
        {
            Fresh();
            next = Reply.YesForAWhile;
            Call("cad_info");
            Call("draw", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[10,0]]},{`loai`:`text`,`diem`:[0,0],`chu`:`cũ`,`cao`:1}]}");
            string line = First("LINE"), text = First("TEXT");
            Has("sửa", Call("modify", ("{`viec`:[{`lam`:`dich`,`ma`:[`L`],`dich`:[5,5]},{`lam`:`xoay`,`ma`:[`L`],`tam`:[5,5],`goc`:90},{`lam`:`ti_le`,`ma`:[`L`],`tam`:[5,5],`he_so`:2},{`lam`:`gan`,`ma`:[`T`],`chu`:`mới`,`lop`:`Chữ`,`mau`:1}," +
                "{`lam`:`nhan_ban`,`ma`:[`L`],`dich`:[100,0],`so`:2}]}").Replace("`L`", "`" + line + "`").Replace("`T`", "`" + text + "`")), "Đã làm xong 5 việc");
            Has("kết quả sửa", Call("read_objects"), "(5, 5) tới (5, 25)", "(105, 5) tới (105, 25)", "(205, 5) tới (205, 25)", "TEXT | lớp Chữ | màu 1 | \"mới\"");
            Has("mã sai", Call("modify", "{`viec`:[{`lam`:`xoa`,`ma`:[`" + line + "`]},{`lam`:`xoa`,`ma`:[`FFFF`]}]}"), "không có đối tượng mã FFFF");
            Has("chưa xoá gì", Call("read_objects", "{`loai`:`LINE`}"), "trong 3:");
            Has("xoá", Call("modify", "{`viec`:[{`lam`:`xoa`,`ma`:[`" + line + "`]}]}"), "Đã làm xong 1 việc");
            Has("đã xoá", Call("read_objects", "{`loai`:`LINE`}"), "trong 2:");
            Has("không có chữ", Call("modify", "{`viec`:[{`lam`:`gan`,`ma`:[`" + First("LINE") + "`],`chu`:`x`}]}"), "không có chữ để đổi");
            foreach (string bad in new[] { "{}", "{`viec`:[{`lam`:`dich`,`ma`:[],`dich`:[1,1]}]}", "{`viec`:[{`lam`:`dich`,`ma`:[`2A\\`) (x`],`dich`:[1,1]}]}", "{`viec`:[{`lam`:`gan`,`ma`:[`2A`]}]}", "{`viec`:[{`lam`:`ti_le`,`ma`:[`2A`],`tam`:[0,0],`he_so`:0}]}" })
                Has("sai: " + bad, Call("modify", bad), "Chưa làm gì. ");
        }

        static void Scripts()
        {
            Fresh();
            Call("cad_info");
            Has("chỉ đọc khỏi hỏi", Call("run_lisp", "{`code`:`(* 2 3.25)`}"), "Kết quả: 6.5");
            Check("không hỏi", asked == null);
            Has("số lớn đủ chữ số", Call("run_lisp", "{`code`:`(list 1234567.891 \\`Tường\\` nil '(1 . 2))`}"), "(1234567.891 \"Tường\" nil (1 . 2))");
            Has("sai cú pháp", Call("run_lisp", "{`code`:`(+ 1 2`}"), "sai cú pháp", "dòng 1");
            Has("lỗi thì trả lại", Call("run_lisp", "{`code`:`(entmakex '((0 . \\`POINT\\`) (10 0.0 0.0))) (hamkhongco)`}"), "no function definition: HAMKHONGCO");
            Has("bản vẽ như cũ", Call("read_objects"), "Không có đối tượng nào");
            Has("phải khai file", Call("run_lisp", "{`code`:`(command-s \\`_.QSAVE\\`)`}"), "Khai đường dẫn");
            string file = Path.Combine(Store.Root, "cũ.dwg");
            File.WriteAllText(file, "x");
            next = Reply.No;
            Has("không cho", Call("run_lisp", Json.Write(Json.Map("code", "(command-s \"_.SAVEAS\" \"\" x)", "ghi_de", new[] { file }))), "không cho phép");
            Check("loại câu hỏi", asked.Kinds.SequenceEqual(new[] { Risk.Save, Risk.Overwrite }) && asked.Files[0] == file && !asked.Repeatable, string.Join(";", asked.Kinds));
            string words = string.Concat(Enumerable.Repeat("chữ ", 1200));
            Has("chuỗi dài", Call("run_lisp", Json.Write(Json.Map("code", "(strlen \"" + words + "\")"))), "Kết quả: 4800");
            string list = Call("run_lisp", "{`code`:`(setq l nil) (repeat 3000 (setq l (cons \\`abcd\\` l)))`}");
            Has("kết quả dài thì ngắt", list, "Mới hiện tới ký tự 8000", "read_more bat_dau=8000");
            Check("xem tiếp", Call("read_more", "{`bat_dau`:8000}").Contains("abcd"));
        }

        static void Undoing()
        {
            Fresh();
            Call("cad_info");
            Has("chưa có gì", Call("undo_last"), "chưa có lần sửa nào của mình");
            Call("draw", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[10,0]]}]}");
            Has("lùi", Call("undo_last"), "Đã lùi");
            Has("hết", Call("read_objects"), "Không có đối tượng nào");
            Has("chỉ lùi một lần", Call("undo_last"), "chưa có lần sửa nào");
            Call("draw", "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[10,0]]}]}");
            acad.Line("!move " + First("LINE"));
            Has("người dùng đã sửa", Call("undo_last"), "người dùng đã chạy lệnh khác");
            Has("còn nguyên", Call("read_objects"), "(1, 0) tới (11, 0)");
        }

        // ---- khung VGD AI Chat

        static void Sure()
        {
            const string open = "D:/Dự án/a.dwg", old = "D:/Dự án/cũ.txt";
            Action<string, string[], bool, bool> check = (code, files, clear, only) =>
            {
                Risk risk = Risk.Of(Lisp.Read(code));
                Check("biết chắc file: " + code, risk.Clear(files, open) == clear, "ra " + risk.Clear(files, open));
                Check("chỉ việc với file: " + code, risk.OnlyFiles == only, "ra " + risk.OnlyFiles);
            };
            check("(vl-file-delete \"D:\\\\Dự án\\\\cũ.txt\")", new[] { old }, true, true);
            check("(vl-file-delete \"D:/Dự án/cũ.txt\")", new[] { "D:/khác.txt" }, false, true);
            check("(vl-file-delete (strcat d \"cũ.txt\"))", new[] { old }, false, true);
            check("(vl-file-delete \"D:/Dự án/cũ.txt\") (vl-file-delete f)", new[] { old }, false, true);
            check("(foreach f l (vl-file-delete f))", new[] { old }, false, true);
            check("(mapcar 'vl-file-delete '(\"D:/Dự án/cũ.txt\"))", new[] { old }, false, true);
            check("(setq f vl-file-delete) (f \"D:/Dự án/cũ.txt\")", new[] { old }, false, false);
            check("(apply (function vl-file-delete) (list \"D:/Dự án/cũ.txt\"))", new[] { old }, false, true);
            check("(vl-file-rename \"D:/Dự án/cũ.txt\" n)", new[] { old }, false, true);
            check("(vl-file-delete \"D:/Dự án/cũ.txt\") (entdel e)", new[] { old }, true, false);
            check("(command-s \"_.QSAVE\")", new[] { open }, true, true);
            check("(command-s \"_.QSAVE\")", new[] { old }, false, true);
            check("(command-s \"_.SAVEAS\" \"\" \"D:/Dự án/a.dwg\")", new[] { open }, true, false);
            check("(command-s \"_.SAVEAS\" \"\" x)", new[] { open }, false, false);
            check("(vla-save d)", new[] { open }, true, true);
            check("(vla-saveas d \"D:/Dự án/a.dwg\")", new[] { open }, true, true);
            check("(vlax-invoke d 'SaveAs x)", new[] { open }, false, true);
            check("(open n \"w\")", new[] { old }, false, true);
        }

        // Người dùng chấm ghi chú lên ảnh khung nhìn: khung nhìn giả ngang 200, cao 100, tâm ở 100,50
        static void Notes(FakeAcad acad, Session session)
        {
            Dictionary<string, object> to = Json.Map(PanelSession.Target, acad.Process1);
            Func<string, Dictionary<string, object>, Dictionary<string, object>> look = (method, args) => Json.Read(Json.Write(session.Call(method, args, () => false, to)));
            acad.Line("(vgdmcp:near '(0 0 0) 1.0)");
            acad.Line("(entmakex (list (cons 0 \"LINE\") (cons 8 \"Tường\") (list 10 0.0 25.0 0.0) (list 11 60.0 25.0 0.0)))");
            Dictionary<string, object> view = look(PanelSession.View, new Dictionary<string, object>());
            Check("chụp khung nhìn để ghi chú", !(bool)view["isError"] && Json.GetText(view, "anh") == "AQID" && Json.Write(view["goc"]).Contains("[[0,100,0],[200,100,0],[0,0,0]]"), Json.Write(view));
            Dictionary<string, object> hit = look(PanelSession.Spot, Json.Map("goc", view["goc"], "x", 0.25, "y", 0.75));
            Check("chấm trúng đường thẳng", Json.GetText(hit, "cho") == "Đường thẳng, lớp Tường" && Json.GetText(hit, "tai").Contains("toạ độ 50, 25, ở đó có") && Json.GetText(hit, "tai").Contains("(mã "), Json.Write(hit));
            hit = look(PanelSession.Spot, Json.Map("goc", view["goc"], "x", 0.95, "y", 0.05));
            Check("chấm chỗ trống", Json.GetText(hit, "cho") == "toạ độ 190, 95" && Json.GetText(hit, "tai").Contains("không có đối tượng"), Json.Write(hit));
            acad.Line("(setvar \"VIEWSIZE\" 50.0)");
            hit = look(PanelSession.Spot, Json.Map("goc", view["goc"], "x", 0.95, "y", 0.05));
            Check("khung nhìn đã đổi thì không nói chắc là chỗ trống", Json.GetText(hit, "tai") == "AutoCAD, toạ độ 190, 95", Json.Write(hit));
            acad.Line("(setvar \"VIEWSIZE\" 100.0)");
            acad.Exact = false;
            Check("không tìm ra khung nhìn thì chỉ có ảnh", look(PanelSession.View, new Dictionary<string, object>())["goc"] == null, "");
            acad.Exact = true;
            Check("không có góc nhìn thì thôi", !look(PanelSession.Spot, Json.Map("goc", null, "x", 0.5, "y", 0.5)).ContainsKey("cho"), "");
            Check("cửa sổ đã đóng", (bool)Json.Read(Json.Write(session.Call(PanelSession.View, null, () => false, Json.Map(PanelSession.Target, 99))))["isError"], "");
        }

        static void Panel()
        {
            Fresh();
            Store.On = false;
            Store.Level = "plan";
            session = new PanelSession(acad);
            meta = Json.Map(PanelSession.Target, acad.Process1);
            Func<string, string, string, Dictionary<string, object>> go = (tool, args, given) => session.Call(tool, Json.Read(args.Replace('`', '"')), () => false, Json.Map(PanelSession.Key, given, PanelSession.Target, acad.Process1));
            Func<Dictionary<string, object>, Dictionary<string, object>> asks = result => Json.GetMap(Json.GetMap(result, "_meta"), PanelSession.Key);
            const string line = "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,0]]}]}";
            Check("không có windows", session.List().Length == 8 && Call("windows").Contains("Không có công cụ"));
            Has("phải xem trước", Call("draw", line), "Gọi cad_info trước");
            Check("không gửi hướng dẫn, không theo công tắc ngoài", !Call2("cad_info", "{}").Contains("huong_dan"));
            Dictionary<string, object> asking = go("draw", line, ""), ticket = asks(asking);
            Check("vé vẽ", ((string[])ticket["viec"]).SequenceEqual(new[] { "ve" }) && (string)ticket["tep"] == acad.Path1, Json.Write(asking));
            Has("chưa vẽ", Call("read_objects"), "Không có đối tượng nào");
            Has("vé của việc khác", (string)((Dictionary<string, object>)((List<object>)go("draw", line.Replace("[1,0]", "[2,0]"), (string)ticket["ve"])["content"])[0])["text"], "Gọi lại từ đầu");
            Has("vé chỉ dùng một lần", Json.Write(go("draw", line, (string)ticket["ve"])), "Gọi lại từ đầu");
            Action draw = () => { Dictionary<string, object> done = go("draw", line, (string)asks(go("draw", line, ""))["ve"]); Has("có vé thì vẽ", Json.Write(done), "Đã vẽ", "\"hoan_tac\":true"); };
            draw();
            draw();
            draw();
            ticket = asks(go("undo_last", "{`so`:2}", ""));
            Has("lùi hai lần", Json.Write(go("undo_last", "{`so`:2}", (string)ticket["ve"])), "Đã lùi 2 lần");
            Has("còn một", Call("read_objects"), "trong 1:");
            ticket = asks(go("undo_last", "{`so`:2}", ""));
            Has("không đủ thì thôi", Json.Write(go("undo_last", "{`so`:2}", (string)ticket["ve"])), "không nằm hết trong bản vẽ");
            draw();
            acad.Line("!move " + First("LINE"));
            draw();
            ticket = asks(go("undo_last", "{`so`:2}", ""));
            Has("người dùng xen giữa thì thôi", Json.Write(go("undo_last", "{`so`:2}", (string)ticket["ve"])), "không nằm hết trong bản vẽ");
            ticket = asks(go("run_lisp", "{`code`:`(vl-file-delete \\`D:/a.txt\\`)`,`xoa`:[`D:/a.txt`]}", ""));
            Check("vé xoá file", (bool)ticket["ro"] && (bool)ticket["chi_tep"] && ((List<string>)ticket["xoa"]).Single() == "D:/a.txt" && ((string[])ticket["viec"])[0] == "xoa", Json.Write(ticket));
            Check("vé ghi đủ tên file trong lệnh, không có đường dẫn ghép", !(bool)ticket["mo"] && ((List<string>)ticket["nhac"]).Single().Replace('\\', '/') == "D:/a.txt", Json.Write(ticket));
            acad.Line("!var DBMOD 1");
            ticket = asks(go("run_lisp", "{`code`:`(command-s \\`_.CLOSE\\`)`}", ""));
            Check("đóng bản vẽ chưa lưu", ((string[])ticket["viec"]).Contains("canh") && (bool)ticket["chua_luu"], Json.Write(ticket));
            Func<object[]> open = () => (object[])session.Call(PanelSession.Where, null, () => false)["cua_so"];
            Check("hỏi các cửa sổ đang mở", open().Length == 1 && Json.Write(open()[0]) == Json.Write(Json.Map("so", acad.Process1, "tep", acad.Path1, "chua_luu", false)), Json.Write(open()));
            acad.Changed1 = true;
            Check("bản vẽ có thay đổi chưa lưu thì báo", (bool)((Dictionary<string, object>)open()[0])["chua_luu"], Json.Write(open()));
            acad.Changed1 = null;
            Check("AutoCAD đang bận thì giữ câu trả lời trước", (bool)((Dictionary<string, object>)open()[0])["chua_luu"], Json.Write(open()));
            acad.Changed1 = false;
            acad.Open.Add(new AcadWindow { Process = 12, Title = "AutoCAD LT 2024 - [Bếp.dwg]" });
            string first = acad.Path1;
            acad.Path1 = null;
            Check("bản LT lấy tên trên tiêu đề", Json.Write(open()[1]).Contains("Bếp.dwg") && Json.Write(open()[0]).Contains("Mặt bằng"), Json.Write(open()));
            acad.Path1 = first;
            Call("cad_info");
            Notes(acad, session);
            draw();
            meta = Json.Map(PanelSession.Target, 12);
            Has("qua cửa sổ khác thì phải xem trước", Call("draw", line), "Gọi cad_info trước");
            meta = Json.Map(PanelSession.Target, acad.Process1);
            Has("quay lại cũng phải xem lại", Call("draw", line), "Gọi cad_info trước");
            acad.Open.Clear();
            Has("đóng AutoCAD", Call("cad_info"), "đã đóng");
        }

        static void Allowing()
        {
            Fresh();
            const string line = "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,0]]}]}";
            Has("có hướng dẫn", Call2("cad_info", "{}"), "huong_dan", "read_objects");
            Check("hướng dẫn chỉ một lần", !Call2("cad_info", "{}").Contains("huong_dan"));
            next = Reply.No;
            Has("không", Call("draw", line), "không cho phép");
            next = Reply.NoAnswer;
            Has("không trả lời", Call("draw", line), "chưa trả lời");
            Has("chưa vẽ", Call("read_objects"), "Không có đối tượng nào");
            Store.Level = "plan";
            next = Reply.Yes;
            asked = null;
            Has("chỉ xem", Call("draw", line), "Chỉ xem");
            Check("chỉ xem thì khỏi hỏi", asked == null);
            Store.Level = "acceptEdits";
            Has("tự sửa", Call("draw", line), "Đã vẽ");
            Check("tự sửa thì khỏi hỏi", asked == null);
            Call("run_lisp", "{`code`:`(vl-file-delete \\`D:/khong-co.txt\\`)`,`xoa`:[`D:/khong-co.txt`]}");
            Check("xoá file vẫn hỏi", asked != null && Risk.Permanent(asked.Kinds));
            Store.Level = "bypass";
            Check("mức lạ thì bỏ qua", Store.Level == "acceptEdits");
            Store.On = false;
            Has("tắt", Call("cad_info"), "Chưa cho kết nối");
        }

        static void Busy()
        {
            Fresh();
            Call("cad_info");
            const string line = "{`hinh`:[{`loai`:`line`,`diem`:[[0,0],[1,0]]}]}";
            acad.Line("!var CMDACTIVE 1");
            Has("đang dở lệnh", Call("draw", line), "đang dở một lệnh");
            acad.Line("!var CMDACTIVE 0");
            acad.Line("!var DWGNAME khác.dwg");
            Has("đổi bản vẽ", Call("draw", line), "đang mở khác.dwg");
            Has("xem lại", Call("cad_info"), "khác.dwg");
            Has("làm được", Call("draw", line), "Đã vẽ");
            acad.Line("!var LISPSYS 0");
            Has("bản mã cũ", Call("cad_info"), "LISPSYS đang là 0");
            acad.Line("!var LISPSYS 1");
            acad.Deaf = true;
            Has("không nghe", Call("draw", line), "chưa nhận việc", "CAI_DAT.BAT");
            Check("rút việc lại", !Directory.EnumerateFiles(Path.Combine(Store.Root, "viec")).Any());
        }

        static void ManyWindows()
        {
            Fresh();
            acad.Open.Add(new AcadWindow { Process = 22, Title = "AutoCAD LT 2024 - [Bếp.dwg]" });
            Has("chưa chọn", Call("cad_info"), "2 cửa sổ", "cửa sổ 22: AutoCAD LT 2024 - [Bếp.dwg]");
            Has("trùng", Call("windows", "{`chon`:`AutoCAD`}"), "nhiều cửa sổ khớp");
            Has("chọn", Call("windows", "{`chon`:`mặt bằng`}"), "Đã chọn cửa sổ 11");
            Has("xem", Call("cad_info"), "Mặt bằng.dwg");
            acad.Open.RemoveAt(0);
            Has("đóng mất", Call("read_objects"), "đã chọn đã đóng");
            acad.Open.Clear();
            Has("không có", Call("cad_info"), "Chưa thấy AutoCAD");
        }

        // ---- giao thức

        static void Protocol()
        {
            Fresh();
            string lines = string.Join("\n", new[] {
                "{\"jsonrpc\":\"2.0\",\"id\":0,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2025-06-18\"}}", "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}", "không phải json",
                "{\"jsonrpc\":\"2.0\",\"id\":\"a\",\"method\":\"tools/list\"}", "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"cad_info\",\"arguments\":{}}}", "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"x\"}" }) + "\n";
            using (MemoryStream answers = new MemoryStream())
            using (SlowStream input = new SlowStream(Encoding.UTF8.GetBytes(lines)))
            {
                new Server(input, answers, new Session(acad, q => Reply.No)).Run();
                List<Dictionary<string, object>> got = Encoding.UTF8.GetString(answers.ToArray()).Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries).Select(Json.Read).ToList();
                Func<object, Dictionary<string, object>> by = id => got.Single(m => Equals(m["id"], id));
                Check("đủ câu trả lời", got.Count == 4, got.Count.ToString());
                Check("bắt tay", (string)Json.GetMap(by(0), "result")["protocolVersion"] == "2025-06-18");
                Check("đủ công cụ", ((object[])Json.GetMap(by("a"), "result")["tools"]).Length == 9);
                Check("chữ có dấu", Json.Write(by(2)).Contains("Mặt bằng.dwg"));
                Check("lệnh lạ", by(3).ContainsKey("error"));
            }
        }

        // Giữ stdin mở thêm một lúc để việc cuối kịp xong
        class SlowStream : MemoryStream
        {
            public SlowStream(byte[] data) : base(data) { }
            public override int Read(byte[] buffer, int offset, int count)
            {
                if (Position == Length) Thread.Sleep(1500);
                return base.Read(buffer, offset, count);
            }
        }
    }
}
