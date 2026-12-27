// Một phiên Claude nối vào: được làm tới đâu, việc nào phải hỏi người dùng, đang làm ở bản vẽ nào.
// Chữ do Claude gửi tới không bao giờ được tính là lời người dùng cho phép: việc cần phép thì hiện ô hỏi trên máy này.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;

namespace VGD.AutoCad
{
    public enum Reply { No, Yes, YesForAWhile, NoAnswer }

    public class Question
    {
        public List<string> Kinds, Files;
        public string Detail, Drawing;
        public bool Repeatable { get { return Kinds.Count == 1 && Kinds[0] == Risk.Draw; } }
        // Bên kia thôi chờ thì ô hỏi tự đóng
        public Func<bool> Cancelled;
    }

    public class Session
    {
        // Nghỉ quá chừng này phút thì việc sau là đợt mới: hỏi lại, sao lưu lại
        const int Idle = 10;

        const string Off = "Chưa cho kết nối. Nhờ người dùng mở bảng VGD AutoCAD MCP (gõ lệnh VGDMCP trong AutoCAD) rồi tích \"Cho Claude kết nối\".";
        const string Refused = "Người dùng không cho phép. Dừng việc này, đừng làm bằng cách khác; hỏi họ muốn sao.";
        const string NoAnswer = "Người dùng chưa trả lời ô hỏi của VGD AutoCAD MCP nên chưa làm gì. Nhắc họ xem ô hỏi trên máy, rồi gọi lại.";
        const string LookOnly = "Đang ở mức Chỉ xem: chưa được sửa gì. Lệnh này có chỗ sửa, hoặc có hàm không chắc là chỉ đọc. Muốn sửa thì người dùng đổi mức trong bảng VGD AutoCAD MCP.";

        public const string Instructions = "Công cụ xem, vẽ và sửa bản vẽ trong AutoCAD đang mở trên máy này, qua VGD AutoCAD MCP. Gọi cad_info trước; đổi sang bản vẽ khác thì cũng phải gọi lại. " +
            "Toạ độ theo đơn vị của bản vẽ. Việc cần phép (vẽ, sửa, lưu, in, xoá, ghi file) thì hiện ô hỏi trên máy người dùng; nói trước cho họ biết để bấm. " +
            "Lời cho phép nhắn ở đây không thay được lần bấm đó. Không được phép thì dừng, đừng làm bằng cách khác.";

        protected const string LookFirst = "Chưa làm gì. Gọi cad_info trước để biết đang mở bản vẽ nào, đúng bản vẽ người dùng nói thì gọi lại.";

        protected readonly IAcad acad;
        readonly Tools tools;
        readonly Func<Question, Reply> ask;
        int chosen;       // số của cửa sổ AutoCAD đã chọn, 0 là chưa
        string drawing;   // bản vẽ đã xem, null là chưa
        bool saved, told;
        DateTime freeUntil = DateTime.MinValue, lastChange = DateTime.MinValue, lastUse = DateTime.MinValue;

        public Session(IAcad acad, Func<Question, Reply> ask)
        {
            this.acad = acad;
            this.ask = ask;
            tools = new Tools(acad);
        }

        // Khung VGD AI Chat là một phiên có cách xin phép khác (Khung.cs)
        protected virtual bool On { get { return Store.On; } }
        protected virtual bool Guided { get { return true; } }
        public virtual object[] List() { return Tools.List(); }

        // meta: phần gửi kèm của khung VGD AI Chat, phiên thường không dùng
        public virtual Dictionary<string, object> Call(string name, Dictionary<string, object> args, Func<bool> cancelled, Dictionary<string, object> meta = null)
        {
            Dictionary<string, object> result;
            List<string> extra = new List<string>();
            try { result = On ? Work(name, args, cancelled, extra) : Tools.Text(Off, true); }
            catch (Bad error) { result = Tools.Text("Chưa làm gì. " + error.Message, true); }
            catch (NotDone error) { result = Tools.Text(error.Message, true); }
            catch (Exception error) { result = Tools.Text("Công cụ bị lỗi: " + error.GetType().Name + ": " + error.Message, true); }
            if (drawing != null) extra.Add("Bản vẽ đang nối: " + FileName(drawing));
            if (Guided && (!told || Old(lastUse)))
            {
                // Nghỉ lâu thì cuộc trò chuyện có thể đã được rút gọn, nên gửi lại hướng dẫn
                told = true;
                extra.Add("<huong_dan>\n" + Guide() + "\n</huong_dan>");
            }
            lastUse = DateTime.UtcNow;
            foreach (string text in extra) ((List<object>)result["content"]).Add(Json.Map("type", "text", "text", text));
            return result;
        }

        static bool Old(DateTime at) { return DateTime.UtcNow - at > TimeSpan.FromMinutes(Idle); }
        protected static string FileName(string path) { return Path.GetFileName(path.Replace('\\', '/')); }

        Dictionary<string, object> Work(string name, Dictionary<string, object> args, Func<bool> cancelled, List<string> extra)
        {
            if (name == "windows") return Tools.Text(Choose(Json.GetText(args, "chon")));
            Plan plan = Prepare(name, args);
            if (name == "read_more") return plan.Run(null, null);
            AcadWindow window = Window();
            if (name == "cad_info")
            {
                Dictionary<string, object> seen = plan.Run(window, null);
                drawing = tools.LastDrawing;
                saved = tools.LastSaved;
                chosen = window.Process;
                return seen;
            }
            if (drawing == null) return Tools.Text(LookFirst, true);
            if (plan.Kinds.Count == 0) return plan.Run(window, drawing);
            Dictionary<string, object> refused = Allow(name, args, plan, window, drawing, cancelled);
            if (refused != null) return refused;
            if (Old(lastChange)) extra.Add(saved ? Store.Backup(drawing) : "Bản vẽ chưa lưu lần nào nên chưa có bản sao lưu.");
            lastChange = DateTime.UtcNow;
            return Changed(plan, plan.Run(window, drawing));
        }

        protected void Forget() { drawing = null; }
        protected Plan Prepare(string name, Dictionary<string, object> args) { return tools.Prepare(name, args); }
        protected object Value(AcadWindow window, string code) { return tools.Value(window, code); }
        protected virtual Dictionary<string, object> Changed(Plan plan, Dictionary<string, object> result) { return result; }

        // null là được làm
        protected virtual Dictionary<string, object> Allow(string name, Dictionary<string, object> args, Plan plan, AcadWindow window, string drawing, Func<bool> cancelled)
        {
            if (Store.Level == "plan") return Tools.Text(LookOnly, true);

            bool free = plan.Kinds.Count == 1 && plan.Kinds[0] == Risk.Draw && (Store.Level == "acceptEdits" || DateTime.UtcNow < freeUntil);
            if (!free)
            {
                Reply reply = ask(new Question { Kinds = plan.Kinds, Files = plan.Files, Detail = plan.Detail, Drawing = FileName(drawing), Cancelled = cancelled });
                if (reply == Reply.NoAnswer) return Tools.Text(NoAnswer, true);
                if (reply == Reply.No) return Tools.Text(Refused, true);
                if (reply == Reply.YesForAWhile) freeUntil = DateTime.UtcNow.AddMinutes(Idle);
            }
            return null;
        }

        // ---- nhiều cửa sổ AutoCAD

        protected virtual AcadWindow Window()
        {
            List<AcadWindow> open = acad.Windows();
            if (open.Count == 0) throw new NotDone("Chưa thấy AutoCAD nào đang mở. Nhờ người dùng mở AutoCAD rồi gọi lại. AutoCAD LT thì phải từ bản 2024.");
            AcadWindow found = open.FirstOrDefault(w => w.Process == chosen);
            if (found != null) return found;
            bool lost = chosen != 0;
            chosen = 0;
            drawing = null;
            if (open.Count == 1 && !lost) return open[0];
            throw new NotDone("Chưa làm gì. " + (lost ? "Cửa sổ AutoCAD đã chọn đã đóng. " : "") + List(open) + "\nGọi windows với chon là cửa sổ có bản vẽ người dùng nói tới. Chưa rõ thì hỏi họ.");
        }

        string Choose(string wanted)
        {
            List<AcadWindow> open = acad.Windows();
            if (wanted.Length == 0 || open.Count == 0) return List(open);
            List<AcadWindow> found = open.Where(w => w.Process.ToString() == wanted).ToList();
            if (found.Count == 0) found = open.Where(w => w.Title.IndexOf(wanted, StringComparison.CurrentCultureIgnoreCase) >= 0).ToList();
            if (found.Count != 1) throw new NotDone("Chưa chọn được: " + (found.Count == 0 ? "không có cửa sổ nào khớp." : "có nhiều cửa sổ khớp, chọn bằng số.") + "\n" + List(open));
            chosen = found[0].Process;
            drawing = null;
            return "Đã chọn cửa sổ " + chosen + ": " + found[0].Title + ". Gọi cad_info để xem bản vẽ rồi mới làm.";
        }

        string List(List<AcadWindow> open)
        {
            return "Đang mở " + open.Count + " cửa sổ AutoCAD:" + string.Join("", open.Select(w => "\n- cửa sổ " + w.Process + ": " + w.Title + (w.Process == chosen ? " [đang chọn]" : "")));
        }

        static string Guide()
        {
            using (Stream file = Assembly.GetExecutingAssembly().GetManifestResourceStream("huong_dan.md"))
            using (StreamReader text = new StreamReader(file, Encoding.UTF8)) return text.ReadToEnd().Trim();
        }
    }
}
