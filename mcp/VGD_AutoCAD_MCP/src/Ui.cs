// Bảng điều khiển và ô hỏi phép. Màu theo shared/VGD_UI_DESIGN_SYSTEM.md.
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Windows.Forms;

namespace VGD.AutoCad
{
    static class Look
    {
        public static readonly Color Back = Color.FromArgb(0xF7, 0xF7, 0xF5), Ink = Color.FromArgb(0x22, 0x22, 0x22), Muted = Color.FromArgb(0x6F, 0x6F, 0x6F),
            Strong = Color.FromArgb(0x8E, 0x6B, 0x4C), Danger = Color.FromArgb(0xA7, 0x3D, 0x36), Border = Color.FromArgb(0xE5, 0xE5, 0xE5);
        public const int Wide = 460;

        public static FlowLayoutPanel Frame(Form form, string title)
        {
            form.Text = title;
            form.BackColor = Back;
            form.ForeColor = Ink;
            form.Font = new Font("Segoe UI", 9.75f);
            form.AutoScaleMode = AutoScaleMode.Dpi;
            form.FormBorderStyle = FormBorderStyle.FixedDialog;
            form.MaximizeBox = false;
            form.AutoSize = true;
            form.AutoSizeMode = AutoSizeMode.GrowAndShrink;
            form.Padding = new Padding(14);
            FlowLayoutPanel box = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Dock = DockStyle.Fill };
            form.Controls.Add(box);
            return box;
        }

        public static Label Words(string text, Color color, float size = 9.75f, bool bold = false)
        {
            return new Label { Text = text, ForeColor = color, AutoSize = true, MaximumSize = new Size(Wide, 0), Margin = new Padding(3, 4, 3, 4), UseMnemonic = false,
                Font = new Font("Segoe UI", size, bold ? FontStyle.Bold : FontStyle.Regular) };
        }

        public static Button Button(string text, Action click, bool main = false)
        {
            Button button = new Button { Text = text, AutoSize = true, FlatStyle = FlatStyle.Flat, BackColor = main ? Strong : Color.White, ForeColor = main ? Color.White : Ink, Padding = new Padding(8, 3, 8, 3), UseMnemonic = false };
            button.FlatAppearance.BorderColor = main ? Strong : Border;
            button.Click += delegate { click(); };
            return button;
        }
    }

    // Mở bằng lệnh VGDMCP trong AutoCAD
    public class Panel : Form
    {
        readonly Label said;

        public Panel()
        {
            FlowLayoutPanel box = Look.Frame(this, App.Title + " " + App.Version);
            StartPosition = FormStartPosition.CenterScreen;
            box.Controls.Add(Look.Words(App.Title, Look.Ink, 13.5f, true));
            CheckBox on = new CheckBox { Text = "Cho Claude kết nối", AutoSize = true, Checked = Store.On };
            on.CheckedChanged += delegate { Try(() => { Store.On = on.Checked; return on.Checked ? "Đã bật. Bấm nối với Claude Code hoặc app Claude ở dưới, chỉ cần một lần." : "Đã tắt. Claude không đụng tới AutoCAD được nữa."; }); };
            box.Controls.Add(on);

            box.Controls.Add(Look.Words("Claude được làm tới đâu", Look.Ink, 11.25f, true));
            foreach (string[] row in Store.Levels)
            {
                string level = row[0];
                RadioButton radio = new RadioButton { Text = row[1] + ": " + row[2], AutoSize = true, Checked = Store.Level == level, UseMnemonic = false };
                radio.CheckedChanged += delegate { if (radio.Checked) Try(() => { Store.Level = level; return ""; }); };
                box.Controls.Add(radio);
            }

            box.Controls.Add(Look.Words("Nối với chương trình", Look.Ink, 11.25f, true));
            TableLayoutPanel buttons = new TableLayoutPanel { ColumnCount = 2, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink };
            buttons.Controls.Add(Look.Button("Nối với Claude Code", () => Slow(Join.Add)));
            buttons.Controls.Add(Look.Button("Gỡ khỏi Claude Code", () => Slow(Join.Remove)));
            buttons.Controls.Add(Look.Button("Tạo gói cho app Claude", () => Try(MakePackage)));
            buttons.Controls.Add(Look.Button("Chép lệnh nối", () => Try(() => { Clipboard.SetText(Join.Command); return "Đã chép lệnh. Dán vào Command Prompt trên máy này rồi Enter."; })));
            buttons.Controls.Add(Look.Button("Mở bản sao lưu", () => Try(OpenBackups)));
            foreach (Control button in buttons.Controls) button.Dock = DockStyle.Fill;
            box.Controls.Add(buttons);
            said = Look.Words("", Look.Muted);
            box.Controls.Add(said);
        }

        void Try(Func<string> work)
        {
            try { said.Text = work(); }
            catch (Exception error) { said.Text = "Chưa làm được: " + error.Message; }
        }

        // Claude Code trả lời mất vài giây
        void Slow(Func<string> work)
        {
            Enabled = false;
            said.Text = "Đang nói với Claude Code…";
            ThreadPool.QueueUserWorkItem(delegate
            {
                string result;
                try { result = work(); }
                catch (Exception error) { result = "Chưa làm được: " + error.Message; }
                try { BeginInvoke((Action)delegate { said.Text = result; Enabled = true; }); }
                catch (InvalidOperationException) { }  // bảng đã đóng
            });
        }

        static string MakePackage()
        {
            string target = Join.Package();
            Process.Start("explorer.exe", "/select,\"" + target + "\"");
            return "Đã tạo " + Path.GetFileName(target) + ". Trong thư mục vừa mở, bấm đúp vào tệp đó rồi bấm Install trong app Claude.";
        }

        static string OpenBackups()
        {
            string folder = Path.Combine(Store.Root, "sao_luu");
            if (!Directory.Exists(folder)) return "Chưa có bản sao lưu nào.";
            Process.Start("explorer.exe", "\"" + folder + "\"");
            return "";
        }
    }

    // Ô hỏi phép. Không nút nào nhận Enter hay phím cách sẵn, không giành con trỏ, để đang gõ dở trong AutoCAD khỏi bấm nhầm
    public class Ask : Form
    {
        public Reply Answer = Reply.No;
        public readonly Button No, Free, Yes;

        public Ask(Question question)
        {
            FlowLayoutPanel box = Look.Frame(this, "Claude xin phép");
            StartPosition = FormStartPosition.CenterScreen;
            TopMost = true;
            box.Controls.Add(Look.Words("Claude muốn " + string.Join(", ", question.Kinds), Look.Ink, 11.25f, true));
            box.Controls.Add(Look.Words("Trong bản vẽ: " + question.Drawing, Look.Muted));
            if (question.Files.Count > 0) box.Controls.Add(Look.Words("File đụng tới:\n" + string.Join("\n", question.Files), Look.Ink));
            if (Risk.Permanent(question.Kinds)) box.Controls.Add(Look.Words("Ctrl+Z trong AutoCAD không lấy lại được việc này.", Look.Danger, 9.75f, true));
            TextBox detail = new TextBox { Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Both, WordWrap = false, Size = new Size(Look.Wide, 170), BackColor = Color.White, ForeColor = Look.Ink,
                Font = new Font("Consolas", 9f), Text = question.Detail.Replace("\r\n", "\n").Replace("\n", Environment.NewLine), TabIndex = 0 };
            box.Controls.Add(detail);
            FlowLayoutPanel row = new FlowLayoutPanel { AutoSize = true, FlowDirection = FlowDirection.LeftToRight, WrapContents = false, TabIndex = 1 };
            No = Look.Button("Không", () => Finish(Reply.No));
            Free = Look.Button("Cho vẽ, sửa 10 phút", () => Finish(Reply.YesForAWhile));
            Yes = Look.Button("Cho phép lần này", () => Finish(Reply.Yes), true);
            Free.Visible = question.Repeatable;
            row.Controls.AddRange(new Control[] { No, Free, Yes });
            box.Controls.Add(row);
            ActiveControl = detail;
            detail.GotFocus += delegate { detail.Select(0, 0); };
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        public void Finish(Reply reply)
        {
            Answer = reply;
            Close();
        }

        protected override bool ProcessDialogKey(Keys key)
        {
            if (key == Keys.Escape) { Finish(Reply.No); return true; }
            return base.ProcessDialogKey(key);
        }
    }

    // Hiện ô hỏi ở luồng giao diện, luồng làm việc thì đứng chờ
    public class Asker
    {
        // Chờ người dùng bấm tối đa chừng này rồi trả lời là chưa làm
        public static int Wait = 210000;

        readonly Control owner = new Control();
        public Ask Shown;

        public Asker()
        {
            owner.CreateControl();
            IntPtr made = owner.Handle;  // phải có cửa sổ ngầm thì luồng khác mới gọi sang được
        }

        public Reply Do(Question question)
        {
            Reply reply = Reply.NoAnswer;
            using (ManualResetEvent done = new ManualResetEvent(false))
            {
                Ask form = null;
                owner.Invoke((Action)delegate
                {
                    form = Shown = new Ask(question);
                    form.FormClosed += delegate { reply = form.Answer; done.Set(); };
                    form.Show();
                });
                Stopwatch watch = Stopwatch.StartNew();
                while (!done.WaitOne(100))
                {
                    if (watch.ElapsedMilliseconds < Wait && !question.Cancelled()) continue;
                    owner.Invoke((Action)delegate { if (!done.WaitOne(0)) { form.Answer = Reply.NoAnswer; form.Close(); } });
                }
                Shown = null;
                return reply;
            }
        }
    }
}
