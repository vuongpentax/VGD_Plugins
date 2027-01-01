// Các công cụ Claude dùng trong AutoCAD: khai báo, kiểm dữ liệu đưa vào, đổi ra AutoLISP, viết kết quả ra chữ.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

namespace VGD.AutoCad
{
    // Kinds rỗng: chạy luôn, khỏi hỏi. Run nhận cửa sổ và bản vẽ đã xem
    public class Plan
    {
        public List<string> Kinds = new List<string>();
        public List<string> Files = new List<string>();
        public string Detail = "";
        // Cho khung VGD AI Chat (Khung.cs): file sẽ xoá, file sẽ ghi, có biết chắc đúng những file đó không, có làm gì khác ngoài file không
        public List<string> Gone = new List<string>(), Over = new List<string>();
        public Func<string, bool> Clear = drawing => false;
        public bool OnlyFiles;
        // Vague: có đường dẫn ghép hoặc nằm trong biến. Named: mọi tên file viết thẳng trong lệnh
        public bool Vague;
        public List<string> Named = new List<string>();
        // Lần sửa này là một bước Undo, undo_last lùi được
        public bool Undoable;
        public Func<AcadWindow, string, Dictionary<string, object>> Run;
    }

    public class Tools
    {
        const int PageItems = 40, PageText = 8000, MaxShapes = 500, Scan = 20000;
        public static readonly Dictionary<string, string> Labels = new Dictionary<string, string> {
            { "cad_info", "Xem bản vẽ" }, { "read_objects", "Đọc đối tượng" }, { "draw", "Vẽ" }, { "modify", "Sửa đối tượng" }, { "run_lisp", "Chạy AutoLISP" },
            { "screenshot", "Chụp bản vẽ" }, { "undo_last", "Hoàn tác" }
        };

        readonly IAcad acad;
        readonly Runner runner;
        string longText = "";
        // Bản vẽ của kết quả gần nhất, để phiên biết vừa xem file nào
        public string LastDrawing = "";
        public bool LastSaved;

        public Tools(IAcad acad)
        {
            this.acad = acad;
            runner = new Runner(acad);
        }

        // ---- khai báo

        static object Prop(string type) { return Json.Map("type", type); }
        static object ListOf(object item) { return Json.Map("type", "array", "items", item); }
        static object OneOf(params string[] values) { return Json.Map("type", "string", "enum", values); }

        static object Tool(string name, bool look, string description, Dictionary<string, object> properties, params string[] required)
        {
            return Json.Map("name", name, "description", description, "inputSchema", Json.Map("type", "object", "properties", properties, "required", required),
                "annotations", Json.Map("readOnlyHint", look, "destructiveHint", name == "run_lisp", "openWorldHint", false));
        }

        public static object[] List()
        {
            object text = Prop("string"), number = Prop("number"), whole = Prop("integer"), yes = Prop("boolean");
            object point = ListOf(number), points = ListOf(point), texts = ListOf(text);
            return new[] {
                Tool("cad_info", true, "Xem bản vẽ AutoCAD đang mở: file, đơn vị, lớp, block, layout, số đối tượng theo loại và theo lớp. Gọi trước mọi việc khác.", Json.Map()),
                Tool("read_objects", true, "Đọc từng đối tượng: mã, loại, lớp, toạ độ, chữ, kích thước. Lọc bằng lop, loai (LINE, LWPOLYLINE, CIRCLE, ARC, TEXT, MTEXT, INSERT, DIMENSION, HATCH; nhiều loại cách nhau dấu phẩy), " +
                    "vung [[x1, y1], [x2, y2]]. dang_chon: chỉ phần người dùng đang chọn trong AutoCAD. bat_dau: xem tiếp từ số thứ tự đó.",
                    Json.Map("lop", text, "loai", text, "vung", points, "dang_chon", yes, "bat_dau", whole)),
                Tool("draw", false, "Vẽ nhiều hình một lần, cả lần là một bước Undo, sai một hình thì huỷ hết. Toạ độ theo đơn vị bản vẽ (thường là mm), góc theo độ, ngược chiều kim đồng hồ. loai: " +
                    "line (diem: nối lần lượt thành từng đoạn), pline (diem, khep), rect (diem: hai góc đối), circle (diem: tâm, ban_kinh), arc (diem: tâm, ban_kinh, tu, den), text (diem, chu, cao, goc, can), " +
                    "mtext (diem: góc trên trái, chu, cao, rong), dim (diem: hai điểm đo và chỗ đặt đường kích thước; goc 0 đo ngang, 90 đo đứng, bỏ trống là đo theo hai điểm), " +
                    "hatch (diem: đường bao, mau_to: SOLID, ANSI31..., ti_le, goc), block (diem, ten: block đang có trong bản vẽ, ti_le, goc, thuoc_tinh). lop: chưa có thì tạo. mau: số màu AutoCAD 1 tới 255.",
                    Json.Map("viec", text, "hinh", ListOf(Json.Map("type", "object", "required", new[] { "loai", "diem" }, "properties", Json.Map(
                        "loai", OneOf("line", "pline", "rect", "circle", "arc", "text", "mtext", "dim", "hatch", "block"), "diem", points, "khep", yes, "ban_kinh", number, "tu", number, "den", number,
                        "chu", text, "cao", number, "rong", number, "goc", number, "can", OneOf("trai", "giua", "phai"), "mau_to", text, "ti_le", number, "ten", text, "thuoc_tinh", Prop("object"), "lop", text, "mau", whole)))), "hinh"),
                Tool("modify", false, "Sửa đối tượng có sẵn theo mã lấy từ read_objects. Cả danh sách viec là một bước Undo, hỏng một việc thì huỷ hết. lam: dich ([x, y]), xoay (tam, goc độ), ti_le (tam, he_so), " +
                    "nhan_ban (dich, so bản), gan (lop, mau, chu), xoa.",
                    Json.Map("viec", ListOf(Json.Map("type", "object", "required", new[] { "lam", "ma" }, "properties", Json.Map(
                        "lam", OneOf("dich", "xoay", "ti_le", "nhan_ban", "gan", "xoa"), "ma", texts, "dich", point, "tam", point, "goc", number, "he_so", number, "so", whole, "lop", text, "mau", whole, "chu", text)))), "viec"),
                Tool("run_lisp", false, "Chạy AutoLISP trong bản vẽ đang mở và trả về giá trị của biểu thức cuối. Dùng cho việc các công cụ khác không làm được. Có vla-, vlax-, ssget, entmake, command-s. " +
                    "Không dùng hàm chờ người dùng bấm (getpoint, entsel...). Mỗi lần gọi là một bước Undo, lỗi thì tự huỷ. " +
                    "xoa: đường dẫn đầy đủ các file sẽ xoá, đổi tên. ghi_de: đường dẫn đầy đủ các file sẽ ghi, lưu, xuất, in ra (kể cả lưu bản vẽ). Không khai thì bị chặn.",
                    Json.Map("code", text, "xoa", texts, "ghi_de", texts), "code"),
                Tool("screenshot", true, "Ảnh vùng vẽ AutoCAD để kiểm bằng mắt, rộng 1000 px; rong tới 2000 khi cần đọc chữ nhỏ. vung [[x1, y1], [x2, y2]]: phóng vào vùng đó. vua_khung: thấy hết bản vẽ. Chụp xong góc nhìn trở lại như cũ.",
                    Json.Map("rong", whole, "vung", points, "vua_khung", yes)),
                Tool("undo_last", false, "Hoàn tác lần sửa gần nhất của mình khi vừa làm sai. Người dùng đã chạy lệnh khác sau đó thì từ chối, khi đó đừng tự lùi bằng cách khác.", Json.Map("ly_do", text)),
                Tool("windows", true, "Xem các cửa sổ AutoCAD đang mở và chọn cửa sổ để làm, khi mở từ hai cửa sổ. chon: tên bản vẽ trên tiêu đề hoặc số cửa sổ; bỏ trống thì chỉ xem.", Json.Map("chon", text)),
                Tool("read_more", true, "Xem tiếp kết quả dài gần nhất đã bị ngắt, từ ký tự bat_dau. Không chạy lại lệnh.", Json.Map("bat_dau", whole), "bat_dau")
            };
        }

        // ---- kết quả

        public static Dictionary<string, object> Text(string value, bool error = false)
        {
            return Json.Map("content", new List<object> { Json.Map("type", "text", "text", value) }, "isError", error);
        }

        Dictionary<string, object> Paged(string value)
        {
            if (value.Length <= PageText) return Text(value);
            longText = value;
            return Page(0);
        }

        Dictionary<string, object> Page(int start)
        {
            int stop = Math.Min(longText.Length, start + PageText);
            string page = longText.Substring(start, stop - start);
            return Text(stop == longText.Length ? page : page + "\n[Mới hiện tới ký tự " + stop + " trong " + longText.Length + ". Cần phần sau thì gọi read_more bat_dau=" + stop + ".]");
        }

        // Hỏi riêng một giá trị, không đổi gì trong bản vẽ
        public object Value(AcadWindow window, string code) { return runner.Run(window, code, null, false).Value; }

        object Do(AcadWindow window, string code, string drawing, bool undo)
        {
            Answer answer = runner.Run(window, code, drawing, undo);
            LastDrawing = answer.Drawing;
            return answer.Value;
        }

        // ---- lập việc

        public Plan Prepare(string name, Dictionary<string, object> args)
        {
            switch (name)
            {
                case "cad_info": return new Plan { Run = (w, d) => Text(Info(Do(w, "(vgdmcp:info " + Scan + ")", null, false))) };
                case "read_objects": return PlanRead(args);
                case "draw": return PlanDraw(args);
                case "modify": return PlanModify(args);
                case "run_lisp": return PlanLisp(args);
                case "screenshot": return PlanShot(args);
                case "undo_last":
                    // so: khung VGD AI Chat lùi cả lượt vừa rồi, không khai cho Claude
                    int times = Math.Max(1, Whole(args, "so", 1));
                    return new Plan { Kinds = { Risk.Draw }, Detail = "Lùi lần sửa gần nhất của Claude.",
                        Run = (w, d) => { Do(w, "(vgdmcp:undo " + times + ")", d, false); return Text(times == 1 ? "Đã lùi lần sửa gần nhất." : "Đã lùi " + times + " lần sửa gần nhất."); } };
                case "read_more":
                    int start = Whole(args, "bat_dau", 0);
                    if (start < 0 || start >= longText.Length) throw new Bad("Không có phần nào từ ký tự " + start + ", kết quả dài gần nhất có " + longText.Length + " ký tự.");
                    return new Plan { Run = (w, d) => Page(start) };
                default: throw new Bad("Không có công cụ " + name + ".");
            }
        }

        Plan PlanRead(Dictionary<string, object> args)
        {
            string layer = Json.GetText(args, "lop"), kinds = Json.GetText(args, "loai").ToUpperInvariant().Replace(" ", "");
            StringBuilder filter = new StringBuilder("(list (cons 410 (getvar \"CTAB\"))");
            if (layer.Length > 0) filter.Append(" (cons 8 ").Append(Lisp.Quote(Plain(layer))).Append(")");
            if (kinds.Length > 0) filter.Append(" (cons 0 ").Append(Lisp.Quote(kinds)).Append(")");
            filter.Append(")");
            string area = "nil";
            if (Json.Get(args, "vung") != null)
            {
                double[][] corners = Points(args, "vung", "vung", 2, 2);
                area = "'(" + Flat(Math.Min(corners[0][0], corners[1][0]), Math.Min(corners[0][1], corners[1][1])) + " " + Flat(Math.Max(corners[0][0], corners[1][0]), Math.Max(corners[0][1], corners[1][1])) + ")";
            }
            int start = Math.Max(0, Whole(args, "bat_dau", 0));
            string how = Json.Get(args, "dang_chon") as bool? == true ? "_I" : "_X";
            string code = "(vgdmcp:list \"" + how + "\" " + filter + " " + area + " " + start + " " + PageItems + " " + Scan + ")";
            return new Plan { Run = (w, d) => Paged(Objects(Do(w, code, d, false), start, how == "_I")) };
        }

        // Dấu đặc biệt trong tên lớp: ssget hiểu là ký tự đại diện nên phải có ` đứng trước
        static string Plain(string name)
        {
            StringBuilder text = new StringBuilder();
            foreach (char c in name) { if ("#@.*?~[]-,`".IndexOf(c) >= 0) text.Append('`'); text.Append(c); }
            return text.ToString();
        }

        Plan PlanLisp(Dictionary<string, object> args)
        {
            string code = Convert.ToString(Json.Get(args, "code"), CultureInfo.InvariantCulture) ?? "";
            List<object> forms;
            try { forms = Lisp.Read(code); }
            catch (LispError error) { throw new Bad("Code sai cú pháp: " + error.Message); }
            if (forms.Count == 0) throw new Bad("Chưa có code.");
            Risk risk = Risk.Of(forms);
            if (risk.Problem != null) throw new Bad(risk.Problem);
            List<string> gone = Paths(args, "xoa"), over = Paths(args, "ghi_de");
            if (risk.TouchesFiles && gone.Count + over.Count == 0) throw new Bad("Lệnh có chỗ ghi, lưu hoặc xoá file. Khai đường dẫn đầy đủ trong ghi_de hoặc xoa rồi gọi lại.");
            Plan plan = new Plan { Kinds = risk.Kinds, Detail = code, Gone = gone, Over = over, OnlyFiles = risk.OnlyFiles, Vague = risk.Vague, Named = risk.Mentioned };
            plan.Clear = drawing => risk.Clear(gone.Concat(over), drawing);
            plan.Files = gone.Concat(over).Concat(risk.TouchesFiles ? risk.Paths : new List<string>()).Distinct().ToList();
            if (over.Any(File.Exists)) plan.Kinds.Add(Risk.Overwrite);
            if (plan.Kinds.Count == 0 && !risk.ReadsOnly) plan.Kinds.Add(Risk.Draw);
            string ready;
            try { ready = string.Join("\n", forms.Select(Lisp.Write)); }
            catch (LispError error) { throw new Bad(error.Message); }
            // Đóng, mở bản vẽ và hoàn tác thì không gói thành một bước Undo được
            bool undo = plan.Undoable = plan.Kinds.Count > 0 && !plan.Kinds.Contains(Risk.Scene);
            // Vừa tự hoàn tác hay đổi bản vẽ thì undo_last không còn biết bước nào là của mình
            if (plan.Kinds.Contains(Risk.Scene)) ready = "(setq vgdmcp:*mine* nil)\n" + ready;
            plan.Run = (w, d) => Paged("Kết quả: " + Show(Do(w, ready, d, undo)));
            return plan;
        }

        // ---- vẽ

        Plan PlanDraw(Dictionary<string, object> args)
        {
            object[] shapes = Json.GetList(args, "hinh");
            if (shapes.Length == 0) throw new Bad("Chưa có hình nào trong hinh.");
            if (shapes.Length > MaxShapes) throw new Bad("Có " + shapes.Length + " hình, mỗi lần vẽ tối đa " + MaxShapes + ". Chia nhỏ ra.");
            List<string> layers = new List<string>(), lines = new List<string>(), count = new List<string>();
            for (int i = 0; i < shapes.Length; i++)
            {
                Dictionary<string, object> shape = shapes[i] as Dictionary<string, object>;
                if (shape == null) throw new Bad("Hình " + (i + 1) + " không đúng dạng.");
                string kind = Json.GetText(shape, "loai"), layer = Json.GetText(shape, "lop");
                if (layer.Length > 0 && !layers.Contains(layer)) { CheckLayer(layer); layers.Add(layer); }
                lines.AddRange(Shape(shape, kind, "Hình " + (i + 1) + " (" + kind + ")"));
                count.Add(kind);
            }
            string code = string.Join("\n", layers.Select(l => "(vgdmcp:layer " + Lisp.Quote(l) + " nil)")) + "\n(list\n" + string.Join("\n", lines) + "\n)";
            string job = Json.GetText(args, "viec");
            string detail = "Vẽ " + shapes.Length + " hình" + (job.Length > 0 ? ": " + job : "") + "\n" + string.Join(", ", count.GroupBy(k => k).Select(g => g.Count() + " " + g.Key)) +
                (layers.Count > 0 ? "\nLớp: " + string.Join(", ", layers) : "") + "\n\n" + string.Join("\n", lines.Take(60));
            return new Plan { Kinds = { Risk.Draw }, Detail = detail, Undoable = true, Run = (w, d) => Text("Đã vẽ " + shapes.Length + " hình. Mã: " + Handles(Do(w, code, d, true))) };
        }

        static IEnumerable<string> Shape(Dictionary<string, object> shape, string kind, string title)
        {
            string layer = Json.GetText(shape, "lop"), color = Color(shape, title);
            string looks = " '(100 . \"AcDbEntity\")" + (layer.Length > 0 ? " '(8 . " + Lisp.Quote(layer) + ")" : "") + (color != "nil" ? " '(62 . " + color + ")" : "");
            string tail = " " + (layer.Length > 0 ? Lisp.Quote(layer) : "nil") + " " + color + ")";
            double turn = Radians(Number(shape, "goc", title, 0));
            double[][] p;
            switch (kind)
            {
                case "line":
                    p = Points(shape, "diem", title, 2, 1000);
                    return Enumerable.Range(0, p.Length - 1).Select(i => "(vgdmcp:make (list '(0 . \"LINE\")" + looks + " '(100 . \"AcDbLine\")" + Dot(10, p[i]) + Dot(11, p[i + 1]) + "))");
                case "pline":
                    p = Points(shape, "diem", title, 2, 1000);
                    return new[] { "(vgdmcp:make " + Pline(p, Json.Get(shape, "khep") as bool? == true, looks) + ")" };
                case "rect":
                    p = Points(shape, "diem", title, 2, 2);
                    if (p[0][0] == p[1][0] || p[0][1] == p[1][1]) throw new Bad(title + ": hai góc phải lệch nhau cả ngang lẫn đứng.");
                    return new[] { "(vgdmcp:make " + Pline(new[] { p[0], new[] { p[1][0], p[0][1], p[0][2] }, p[1], new[] { p[0][0], p[1][1], p[0][2] } }, true, looks) + ")" };
                case "circle":
                    p = Points(shape, "diem", title, 1, 1);
                    return new[] { "(vgdmcp:make (list '(0 . \"CIRCLE\")" + looks + " '(100 . \"AcDbCircle\")" + Dot(10, p[0]) + " '(40 . " + Lisp.Real(Above(shape, "ban_kinh", title)) + ")))" };
                case "arc":
                    p = Points(shape, "diem", title, 1, 1);
                    return new[] { "(vgdmcp:make (list '(0 . \"ARC\")" + looks + " '(100 . \"AcDbCircle\")" + Dot(10, p[0]) + " '(40 . " + Lisp.Real(Above(shape, "ban_kinh", title)) + ") '(100 . \"AcDbArc\") '(50 . " +
                        Lisp.Real(Radians(Number(shape, "tu", title, null))) + ") '(51 . " + Lisp.Real(Radians(Number(shape, "den", title, null))) + ")))" };
                case "text":
                    p = Points(shape, "diem", title, 1, 1);
                    int side = Array.IndexOf(new[] { "trai", "giua", "phai" }, Json.GetText(shape, "can"));
                    return new[] { "(vgdmcp:make (list '(0 . \"TEXT\")" + looks + " '(100 . \"AcDbText\")" + Dot(10, p[0]) + " '(40 . " + Lisp.Real(Above(shape, "cao", title)) + ") '(1 . " + Words(shape, title) + ") '(50 . " + Lisp.Real(turn) +
                        ") (cons 7 (getvar \"TEXTSTYLE\"))" + (side > 0 ? " '(72 . " + side + ")" + Dot(11, p[0]) : "") + " '(100 . \"AcDbText\")))" };
                case "mtext":
                    p = Points(shape, "diem", title, 1, 1);
                    return new[] { "(vgdmcp:mtext " + Point(p[0]) + " " + Lisp.Real(Math.Max(0, Number(shape, "rong", title, 0))) + " " + Lisp.Real(Above(shape, "cao", title)) + " " + Words(shape, title, true) + tail };
                case "dim":
                    p = Points(shape, "diem", title, 3, 3);
                    if (Json.Get(shape, "goc") == null) turn = Math.Atan2(p[1][1] - p[0][1], p[1][0] - p[0][0]);
                    return new[] { "(vgdmcp:dim " + Point(p[0]) + " " + Point(p[1]) + " " + Point(p[2]) + " " + Lisp.Real(turn) + tail };
                case "hatch":
                    p = Points(shape, "diem", title, 3, 1000);
                    string pattern = Json.GetText(shape, "mau_to");
                    return new[] { "(vgdmcp:hatch " + Pline(p, true, looks) + " " + Lisp.Quote(pattern.Length > 0 ? pattern.ToUpperInvariant() : "SOLID") + " " + Lisp.Real(Scale(shape, title)) + " " + Lisp.Real(turn) + tail };
                case "block":
                    p = Points(shape, "diem", title, 1, 1);
                    string name = Json.GetText(shape, "ten");
                    // Tên có đường dẫn thì AutoCAD nạp file ngoài vào, không phải việc của công cụ này
                    if (name.Length == 0 || name.IndexOfAny(new[] { '\\', '/', ':' }) >= 0) throw new Bad(title + ": ten phải là tên block đang có trong bản vẽ.");
                    Dictionary<string, object> values = Json.GetMap(shape, "thuoc_tinh");
                    string pairs = values == null || values.Count == 0 ? "nil" : "'(" + string.Join(" ", values.Keys.Select(k => "(" + Lisp.Quote(k.ToUpperInvariant()) + " . " + Lisp.Quote(Json.GetText(values, k)) + ")")) + ")";
                    return new[] { "(vgdmcp:insert " + Lisp.Quote(name) + " " + Point(p[0]) + " " + Lisp.Real(Scale(shape, title)) + " " + Lisp.Real(turn) + " " + pairs + tail };
                default: throw new Bad(title + ": loai không có. Dùng line, pline, rect, circle, arc, text, mtext, dim, hatch, block.");
            }
        }

        static string Pline(double[][] points, bool closed, string looks)
        {
            return "(list '(0 . \"LWPOLYLINE\")" + looks + " '(100 . \"AcDbPolyline\") '(90 . " + points.Length + ") '(70 . " + (closed ? 1 : 0) + ")" +
                string.Join("", points.Select(p => " '(10 " + Lisp.Real(p[0]) + " " + Lisp.Real(p[1]) + ")")) + ")";
        }

        // ---- sửa

        Plan PlanModify(Dictionary<string, object> args)
        {
            object[] steps = Json.GetList(args, "viec");
            if (steps.Length == 0) throw new Bad("Chưa có việc nào trong viec.");
            List<string> code = new List<string>(), said = new List<string>();
            for (int i = 0; i < steps.Length; i++)
            {
                Dictionary<string, object> step = steps[i] as Dictionary<string, object>;
                string title = "Việc " + (i + 1);
                if (step == null) throw new Bad(title + " không đúng dạng.");
                string[] handles = Json.GetList(step, "ma").Select(h => Convert.ToString(h, CultureInfo.InvariantCulture)).ToArray();
                if (handles.Length == 0 || handles.Any(h => h.Length == 0 || h.Length > 16 || !h.All(Uri.IsHexDigit))) throw new Bad(title + ": ma phải là danh sách mã đối tượng lấy từ read_objects.");
                string all = "'(" + string.Join(" ", handles.Select(Lisp.Quote)) + ")", way = Json.GetText(step, "lam"), layer = Json.GetText(step, "lop");
                switch (way)
                {
                    case "dich": code.Add("(vgdmcp:move " + all + " " + Point(OnePoint(step, "dich", title)) + ")"); break;
                    case "xoay": code.Add("(vgdmcp:turn " + all + " " + Point(OnePoint(step, "tam", title)) + " " + Lisp.Real(Radians(Number(step, "goc", title, null))) + ")"); break;
                    case "ti_le": code.Add("(vgdmcp:scale " + all + " " + Point(OnePoint(step, "tam", title)) + " " + Lisp.Real(Above(step, "he_so", title)) + ")"); break;
                    case "nhan_ban":
                        int times = Whole(step, "so", 1);
                        if (times < 1 || times * handles.Length > MaxShapes) throw new Bad(title + ": so phải từ 1, cả lần tối đa " + MaxShapes + " đối tượng.");
                        code.Add("(vgdmcp:copy " + all + " " + Point(OnePoint(step, "dich", title)) + " " + times + ")");
                        break;
                    case "gan":
                        string words = Json.Get(step, "chu") == null ? "nil" : Words(step, title);
                        if (layer.Length == 0 && Color(step, title) == "nil" && words == "nil") throw new Bad(title + ": gan cần lop, mau hoặc chu.");
                        if (layer.Length > 0) { CheckLayer(layer); code.Add("(vgdmcp:layer " + Lisp.Quote(layer) + " nil)"); }
                        code.Add("(vgdmcp:set " + all + " " + (layer.Length > 0 ? Lisp.Quote(layer) : "nil") + " " + Color(step, title) + " " + words + ")");
                        break;
                    case "xoa": code.Add("(vgdmcp:erase " + all + ")"); break;
                    default: throw new Bad(title + ": lam phải là dich, xoay, ti_le, nhan_ban, gan hoặc xoa.");
                }
                said.Add(way + ": " + handles.Length + " đối tượng (" + string.Join(", ", handles.Take(20)) + (handles.Length > 20 ? "..." : "") + ")");
            }
            string ready = "(append\n" + string.Join("\n", code.Select(c => c.StartsWith("(vgdmcp:layer") ? "(progn " + c + " nil)" : c)) + "\n)";
            return new Plan { Kinds = { Risk.Draw }, Undoable = true, Detail = string.Join("\n", said) + "\n\n" + string.Join("\n", code),
                Run = (w, d) => Text("Đã làm xong " + steps.Length + " việc. Mã: " + Handles(Do(w, ready, d, true))) };
        }

        // ---- chụp

        Plan PlanShot(Dictionary<string, object> args)
        {
            int width = Math.Min(2000, Math.Max(200, Whole(args, "rong", 1000)));
            string area = null;
            if (Json.Get(args, "vung") != null)
            {
                double[][] p = Points(args, "vung", "vung", 2, 2);
                if (p[0][0] == p[1][0] || p[0][1] == p[1][1]) throw new Bad("vung: hai góc phải lệch nhau cả ngang lẫn đứng.");
                area = "'(" + Flat(p[0][0], p[0][1]) + " " + Flat(p[1][0], p[1][1]) + ")";
            }
            else if (Json.Get(args, "vua_khung") as bool? == true) area = "nil";
            return new Plan { Run = (w, d) =>
            {
                Do(w, area == null ? "T" : "(vgdmcp:zoom " + area + ")", d, false);
                byte[] image;
                try
                {
                    if (area != null) System.Threading.Thread.Sleep(500);  // chờ AutoCAD vẽ lại
                    image = acad.Capture(w, width);
                }
                finally { if (area != null) Do(w, "(vgdmcp:zoomback)", d, false); }
                return Json.Map("content", new List<object> { Json.Map("type", "image", "data", Convert.ToBase64String(image), "mimeType", "image/png") }, "isError", false);
            } };
        }

        // ---- kiểm dữ liệu

        static List<string> Paths(Dictionary<string, object> args, string key)
        {
            return Json.GetList(args, key).Select(p => Convert.ToString(p, CultureInfo.InvariantCulture).Trim()).Where(p => p.Length > 0).ToList();
        }

        static int Whole(Dictionary<string, object> args, string key, int normal)
        {
            double? value = Json.Number(Json.Get(args, key));
            return value == null || Math.Abs(value.Value) > int.MaxValue ? normal : (int)value.Value;
        }

        // normal null là bắt buộc phải có
        static double Number(Dictionary<string, object> args, string key, string title, double? normal)
        {
            object raw = Json.Get(args, key);
            if (raw == null && normal != null) return normal.Value;
            double? value = Json.Number(raw);
            if (value == null || Math.Abs(value.Value) > 1e12) throw new Bad(title + ": " + key + " phải là số.");
            return value.Value;
        }

        static double Above(Dictionary<string, object> args, string key, string title)
        {
            double value = Number(args, key, title, null);
            if (value <= 0) throw new Bad(title + ": " + key + " phải lớn hơn 0.");
            return value;
        }

        static double Scale(Dictionary<string, object> args, string title) { return Json.Get(args, "ti_le") == null ? 1 : Above(args, "ti_le", title); }

        static double[] One(object raw, string key, string title)
        {
            object[] items = raw as object[];
            double?[] values = items == null ? new double?[0] : items.Select(Json.Number).ToArray();
            if (values.Length < 2 || values.Length > 3 || values.Any(v => v == null || Math.Abs(v.Value) > 1e12)) throw new Bad(title + ": mỗi điểm trong " + key + " phải là [x, y].");
            return new[] { values[0].Value, values[1].Value, values.Length == 3 ? values[2].Value : 0 };
        }

        static double[] OnePoint(Dictionary<string, object> args, string key, string title) { return One(Json.Get(args, key), key, title); }

        static double[][] Points(Dictionary<string, object> args, string key, string title, int least, int most)
        {
            object[] items = Json.GetList(args, key);
            if (items.Length > 0 && !(items[0] is object[])) items = new object[] { items };  // [x, y] thay cho [[x, y]]
            if (items.Length < least || items.Length > most) throw new Bad(title + ": " + key + " cần " + (least == most ? least.ToString() : "từ " + least + " tới " + most) + " điểm.");
            return items.Select(i => One(i, key, title)).ToArray();
        }

        static void CheckLayer(string name)
        {
            if (name.Length > 255 || name.IndexOfAny("<>/\\\":;?*|,=`".ToCharArray()) >= 0) throw new Bad("Tên lớp " + name + " có ký tự AutoCAD không cho dùng.");
        }

        static string Color(Dictionary<string, object> args, string title)
        {
            if (Json.Get(args, "mau") == null) return "nil";
            double value = Number(args, "mau", title, null);
            if (value < 1 || value > 256 || value != Math.Floor(value)) throw new Bad(title + ": mau phải từ 1 tới 256 (256 là theo lớp).");
            return ((int)value).ToString();
        }

        // Trong MTEXT xuống dòng là \P
        static string Words(Dictionary<string, object> args, string title, bool lines = false)
        {
            string text = Convert.ToString(Json.Get(args, "chu"), CultureInfo.InvariantCulture);
            if (string.IsNullOrEmpty(text)) throw new Bad(title + ": chưa có chu.");
            return Lisp.Quote(lines ? text.Replace("\r", "").Replace("\n", "\\P") : text);
        }

        static double Radians(double degrees) { return degrees * Math.PI / 180; }
        static string Flat(double x, double y) { return "(" + Lisp.Real(x) + " " + Lisp.Real(y) + ")"; }
        static string Three(double[] p) { return Lisp.Real(p[0]) + " " + Lisp.Real(p[1]) + " " + Lisp.Real(p[2]); }
        static string Point(double[] p) { return "'(" + Three(p) + ")"; }
        static string Dot(int code, double[] p) { return " '(" + code + " " + Three(p) + ")"; }

        // ---- viết số liệu ra chữ

        static string Short(double value)
        {
            string text = Math.Round(value, 3).ToString("0.###", CultureInfo.InvariantCulture);
            return text == "-0" ? "0" : text;
        }

        static double Num(object x) { return x is Atom ? ((Atom)x).Number ?? 0 : 0; }

        // Giá trị AutoLISP trả về cho Claude đọc
        static string Show(object x)
        {
            if (x == null) return "nil";
            if (x is Atom) return ((Atom)x).Text;
            if (x is Str) return "\"" + ((Str)x).Value + "\"";
            LList list = (LList)x;
            return "(" + string.Join(" ", list.Items.Select(Show)) + (list.Tail != null ? " . " + Show(list.Tail) : "") + ")";
        }

        static string Bare(object x) { return x is Str ? ((Str)x).Value : Show(x); }

        static string Handles(object value)
        {
            List<string> found = new List<string>();
            Gather(value, found);
            return found.Count == 0 ? "không có" : string.Join(", ", found.Take(200)) + (found.Count > 200 ? " và " + (found.Count - 200) + " mã nữa" : "");
        }

        static void Gather(object x, List<string> found)
        {
            if (x is Str) { if (!found.Contains(((Str)x).Value)) found.Add(((Str)x).Value); }
            else if (x is LList) foreach (object item in ((LList)x).Items) Gather(item, found);
        }

        static string PointText(LList list, int from)
        {
            if (list == null || list.Items.Count < from + 2) return "?";
            string text = Short(Num(list[from])) + ", " + Short(Num(list[from + 1]));
            return "(" + (list.Items.Count > from + 2 && Num(list[from + 2]) != 0 ? text + ", " + Short(Num(list[from + 2])) : text) + ")";
        }

        static readonly string[] Units = { "không đặt", "inch", "feet", "mile", "mm", "cm", "m", "km" };

        string Info(object value)
        {
            Dictionary<string, LList> parts = Rows(value).ToDictionary(row => row.Head.Name, row => row);
            Dictionary<string, object> vars = new Dictionary<string, object>();
            foreach (LList row in Rest(parts["vars"])) vars[Bare(row[0])] = row.Tail ?? (row.Items.Count > 2 ? row : row.Items.Count > 1 ? row[1] : null);
            LastSaved = Num(vars["DWGTITLED"]) == 1;
            int unit = (int)Num(vars["INSUNITS"]);
            bool lt = Bare(vars["PROGRAM"]).ToLowerInvariant().Contains("lt");
            string size = Num(((LList)vars["EXTMIN"])[1]) > 1e19 ? "bản vẽ trống" : PointText((LList)vars["EXTMIN"], 1) + " tới " + PointText((LList)vars["EXTMAX"], 1);
            double total = Num(parts["total"].Tail);
            List<string> lines = new List<string> {
                "File: " + (LastSaved ? LastDrawing : Path.GetFileName(LastDrawing.Replace('\\', '/')) + " (chưa lưu lần nào)") + (Num(vars["DBMOD"]) != 0 ? " (có sửa đổi chưa lưu)" : ""),
                "AutoCAD" + (lt ? " LT" : "") + " " + Bare(vars["ACADVER"]) + ", đơn vị bản vẽ: " + (unit < Units.Length ? Units[unit] : "mã " + unit) + ", đang mở " + Bare(vars["CTAB"]),
                "Phạm vi: " + size,
                "Đối tượng trong " + Bare(vars["CTAB"]) + ": " + total + (total > Scan ? " (mới đếm " + Scan + " cái đầu)" : ""),
                "Theo loại: " + Counts(parts["kinds"]), "Theo lớp: " + Counts(parts["used"]),
                "Các lớp: " + Limit(Rest(parts["layers"]).Select(LayerText)),
                "Block: " + Limit(Rest(parts["blocks"]).Select(row => Bare(row[0])).Where(name => !name.StartsWith("*"))),
                "Layout: " + Limit(parts["layouts"].Items.Skip(1).Select(Bare)),
                "Đang dùng: lớp " + Bare(vars["CLAYER"]) + ", kiểu kích thước " + Bare(vars["DIMSTYLE"]) + ", kiểu chữ " + Bare(vars["TEXTSTYLE"])
            };
            if (Num(vars["WORLDUCS"]) == 0) lines.Add("Lưu ý: UCS đang bị xoay hoặc dời. Các công cụ dùng toạ độ gốc (World), không theo UCS này.");
            if (Num(vars["LISPSYS"]) == 0) lines.Add("Lưu ý: LISPSYS đang là 0, chữ tiếng Việt có dấu có thể bị sai. Người dùng đặt lại LISPSYS 1 rồi mở lại AutoCAD thì hết.");
            if (((int)Num(vars["UNDOCTL"]) & 3) != 1) lines.Add("Lưu ý: Undo của AutoCAD đang tắt hoặc chỉ giữ một bước, lệnh lỗi có thể không tự trả lại được.");
            return string.Join("\n", lines);
        }

        static IEnumerable<LList> Rows(object value) { return value is LList ? ((LList)value).Items.OfType<LList>() : new LList[0]; }
        static IEnumerable<LList> Rest(LList list) { return list.Items.Skip(1).OfType<LList>(); }

        static string LayerText(LList row)
        {
            int flags = (int)Num(row[2]);
            double color = Num(row[1]);
            return Bare(row[0]) + (color < 0 ? " [tắt]" : "") + ((flags & 1) != 0 ? " [đóng băng]" : "") + ((flags & 4) != 0 ? " [khoá]" : "");
        }

        static string Counts(LList part)
        {
            return Limit(Rest(part).OrderByDescending(row => Num(row.Tail)).Select(row => Bare(row[0]) + " (" + Num(row.Tail) + ")"));
        }

        static string Limit(IEnumerable<string> items)
        {
            List<string> all = items.ToList();
            return all.Count == 0 ? "không có" : string.Join(", ", all.Take(80)) + (all.Count > 80 ? " và " + (all.Count - 80) + " nữa" : "");
        }

        static string Objects(object value, int start, bool picked)
        {
            LList answer = (LList)value;
            double found = Num(answer[0]), total = Num(answer[1]);
            List<string> lines = Rows(answer[2]).Select(ObjectText).ToList();
            string head = found == 0 ? (picked ? "Người dùng chưa chọn gì trong AutoCAD." : "Không có đối tượng nào khớp.") : "Đối tượng " + Math.Min(start + 1, found) + " tới " + (start + lines.Count) + " trong " + found + ":";
            if (total > Scan) lines.Add("[Bản vẽ có " + total + " đối tượng, mới xét " + Scan + " cái đầu. Lọc thêm bằng lop, loai.]");
            if (found > start + PageItems) lines.Add("[Còn nữa: gọi read_objects bat_dau=" + (start + PageItems) + " với cùng bộ lọc.]");
            return string.Join("\n", new[] { head }.Concat(lines));
        }

        static string ObjectText(LList row)
        {
            LList data = (LList)row[2];
            Func<int, object> get = code => data.Items.OfType<LList>().Where(i => Num(i[0]) == code).Select(i => i.Tail ?? (i.Items.Count > 2 ? i : i[1])).FirstOrDefault();
            Func<int, string> point = code => PointText(get(code) as LList, 1);
            Func<int, string> degrees = code => Short(Num(get(code)) * 180 / Math.PI) + " độ";
            string kind = Bare(get(0)), text = "";
            switch (kind)
            {
                case "LINE":
                    LList a = get(10) as LList, b = get(11) as LList;
                    text = point(10) + " tới " + point(11) + ", dài " + (a == null || b == null ? "?" : Short(Math.Sqrt(Enumerable.Range(1, 3).Sum(i => Math.Pow(Num(a[i]) - Num(b[i]), 2)))));
                    break;
                case "LWPOLYLINE":
                    List<LList> dots = data.Items.OfType<LList>().Where(i => Num(i[0]) == 10).ToList();
                    bool bent = data.Items.OfType<LList>().Any(i => Num(i[0]) == 42 && Num(i.Tail) != 0);
                    text = dots.Count + " điểm" + (((int)Num(get(70)) & 1) != 0 ? ", khép kín" : "") + (bent ? ", có đoạn cong" : "") + ": " + string.Join(" ", dots.Take(24).Select(i => PointText(i, 1))) + (dots.Count > 24 ? " ..." : "");
                    break;
                case "CIRCLE": text = "tâm " + point(10) + ", bán kính " + Short(Num(get(40))); break;
                case "ARC": text = "tâm " + point(10) + ", bán kính " + Short(Num(get(40))) + ", từ " + degrees(50) + " tới " + degrees(51); break;
                case "TEXT":
                case "MTEXT":
                case "ATTDEF":
                    string words = string.Join("", data.Items.OfType<LList>().Where(i => Num(i[0]) == 3).Select(i => Bare(i.Tail))) + Bare(get(1));
                    text = "\"" + (words.Length > 300 ? words.Substring(0, 300) + "..." : words) + "\" tại " + point(10) + ", cao " + Short(Num(get(40)));
                    break;
                case "INSERT": text = "block " + Bare(get(2)) + " tại " + point(10) + ", tỉ lệ " + Short(Num(get(41))) + ", góc " + degrees(50); break;
                case "DIMENSION":
                    string shown = get(1) == null ? "" : Bare(get(1));
                    text = "đo " + Short(Num(get(42))) + ", từ " + point(13) + " tới " + point(14) + (shown.Length > 0 ? ", chữ ghi đè \"" + shown + "\"" : "");
                    break;
            }
            LList box = row[1] as LList;
            if (text.Length == 0) text = box == null ? "không rõ khung bao" : "khung bao " + PointText((LList)box[0], 0) + " tới " + PointText((LList)box[1], 0);
            object color = get(62);
            return "[" + Bare(row[0]) + "] " + kind + " | lớp " + Bare(get(8)) + (color == null ? "" : " | màu " + Show(color)) + " | " + text;
        }
    }
}
