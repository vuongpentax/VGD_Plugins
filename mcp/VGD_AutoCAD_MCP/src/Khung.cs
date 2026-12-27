// Đường riêng cho bong bóng VGD AI Chat, là khung chat chạy riêng cho cả SketchUp, 3ds Max và AutoCAD.
// Khung chat biết người dùng vừa nhắn gì và đang chọn cấp độ quyền nào, nên việc phải hỏi thì khung chat hỏi, không hiện thêm ô của phần nối.
// Ở đây vẫn soi lệnh như thường: việc nào đụng tới bản vẽ hay tới file thì trả vé, chưa làm gì. Khung chat xét xong gọi lại kèm vé mới làm.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace VGD.AutoCad
{
    public class PanelSession : Session
    {
        // Where: hỏi các cửa sổ AutoCAD đang mở, kèm bản vẽ. Target: khung chat ghi rõ mỗi lần gọi là cho cửa sổ nào
        public const string Key = "ve_vgd", Where = "vgd/cua_so", Target = "cua_so";
        const int LastMinutes = 60, MaxTickets = 50;

        readonly Dictionary<int, KeyValuePair<string, string>> names = new Dictionary<int, KeyValuePair<string, string>>();
        readonly Dictionary<int, bool> unsaved = new Dictionary<int, bool>();
        readonly Dictionary<string, KeyValuePair<string, DateTime>> tickets = new Dictionary<string, KeyValuePair<string, DateTime>>();
        string ticket;
        int process;

        public PanelSession(IAcad acad) : base(acad, q => Reply.No) { }

        // Không theo công tắc của đường nối ngoài: người dùng mở khung chat là đang dùng. Khung chat có hướng dẫn riêng cho AutoCAD
        protected override bool On { get { return true; } }
        protected override bool Guided { get { return false; } }
        public override object[] List() { return Tools.List().Where(tool => (string)((Dictionary<string, object>)tool)["name"] != "windows").ToArray(); }

        // Chỉ khung chat đã cài mới được đi đường này; chương trình khác thì đi đường mcp, có ô hỏi
        public static bool Called()
        {
            string wanted = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "VGD_AI_Chat", "ruby", "bin", "rubyw.exe");
            try
            {
                // Khung chat mở qua cmd.exe để hứng kết quả ra tệp
                using (Process shell = Process.GetProcessById(Native.Parent(Process.GetCurrentProcess())))
                using (Process caller = Process.GetProcessById(Native.Parent(shell)))
                    return string.Equals(Path.GetFullPath(caller.MainModule.FileName), Path.GetFullPath(wanted), StringComparison.OrdinalIgnoreCase);
            }
            catch (ArgumentException) { return false; }
            catch (InvalidOperationException) { return false; }
            catch (Win32Exception) { return false; }
        }

        public override Dictionary<string, object> Call(string name, Dictionary<string, object> args, Func<bool> cancelled, Dictionary<string, object> meta = null)
        {
            if (name == Where) return Json.Map("cua_so", acad.Windows().Select(w => Json.Map("so", w.Process, "tep", Drawing(w), "chua_luu", Unsaved(w))).ToArray());
            if (name == "windows") return Tools.Text("Không có công cụ windows.", true);
            ticket = Json.GetText(meta, Key);
            int wanted = Convert.ToInt32(Json.Get(meta, Target) ?? 0);
            // Qua cửa sổ khác thì phải xem bản vẽ ở đó trước
            if (wanted != process) Forget();
            process = wanted;
            return base.Call(name, args, cancelled);
        }

        protected override AcadWindow Window()
        {
            AcadWindow found = acad.Windows().FirstOrDefault(w => w.Process == process);
            if (found == null) throw new NotDone("Cửa sổ AutoCAD đã chọn đã đóng.");
            return found;
        }

        // Tiêu đề không đổi thì khỏi hỏi AutoCAD lần nữa
        string Drawing(AcadWindow window)
        {
            KeyValuePair<string, string> known;
            if (names.TryGetValue(window.Process, out known) && known.Key == window.Title) return known.Value;
            string now = acad.Drawing(window);
            if (now != null) names[window.Process] = new KeyValuePair<string, string>(window.Title, now);
            return now ?? Named(window.Title) ?? "";
        }

        // AutoCAD bận hay là bản LT thì không hỏi được, giữ câu trả lời trước
        bool Unsaved(AcadWindow window)
        {
            bool? now = acad.Unsaved(window);
            if (now != null) unsaved[window.Process] = now.Value;
            bool known;
            return unsaved.TryGetValue(window.Process, out known) && known;
        }

        // AutoCAD LT không cho hỏi từ ngoài, chỉ có tên trên tiêu đề
        static string Named(string title)
        {
            int start = title.LastIndexOf('['), end = title.LastIndexOf(']');
            return start >= 0 && end > start ? title.Substring(start + 1, end - start - 1) : null;
        }

        protected override Dictionary<string, object> Allow(string name, Dictionary<string, object> args, Plan plan, AcadWindow window, string drawing, Func<bool> cancelled)
        {
            // Gọi lại phải đúng y việc đã xin: cùng công cụ, cùng nội dung, cùng bản vẽ
            string mark = Json.Write(new object[] { name, args, plan.Kinds, plan.Files, process, drawing });
            if (ticket.Length == 0) return Ask(plan, window, drawing, mark);
            KeyValuePair<string, DateTime> asked;
            bool good = tickets.TryGetValue(ticket, out asked) && asked.Key == mark && DateTime.UtcNow - asked.Value < TimeSpan.FromMinutes(LastMinutes);
            tickets.Remove(ticket);
            return good ? null : Tools.Text("Chưa làm gì: bản vẽ hoặc file vừa đổi trong lúc chờ cho phép. Gọi lại từ đầu.", true);
        }

        Dictionary<string, object> Ask(Plan plan, AcadWindow window, string drawing, string mark)
        {
            string number = Guid.NewGuid().ToString("N");
            tickets[number] = new KeyValuePair<string, DateTime>(mark, DateTime.UtcNow);
            if (tickets.Count > MaxTickets) tickets.Remove(tickets.OrderBy(t => t.Value.Value).First().Key);
            // Đóng, đổi bản vẽ thì khung chat phải biết còn phần nào chưa lưu
            bool changed = false;
            if (plan.Kinds.Contains(Risk.Scene))
            {
                Atom changes = Value(window, "(getvar \"DBMOD\")") as Atom;
                changed = changes == null || changes.Number != 0;
            }
            return Json.Map("content", new List<object>(), "isError", false, "_meta", Json.Map(Key, Json.Map("ve", number, "viec", plan.Kinds.Select(k => Risk.Ids[k]).ToArray(),
                "xoa", plan.Gone, "ghi_de", plan.Over, "ro", plan.Clear(drawing), "chi_tep", plan.OnlyFiles, "tep", drawing, "chua_luu", changed, "chi_tiet", plan.Detail)));
        }

        // Cho khung chat biết lần sửa này có lùi được không, để làm nút Hoàn tác cả lượt
        protected override Dictionary<string, object> Changed(Plan plan, Dictionary<string, object> result)
        {
            result["_meta"] = Json.Map("hoan_tac", plan.Undoable);
            return result;
        }
    }
}
