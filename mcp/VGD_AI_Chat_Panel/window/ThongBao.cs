// Thông báo của Windows ở góc màn hình, kèm một biểu tượng ở khay cho tới khi người dùng mở khung chat ra xem.
// Dùng NotifyIcon có sẵn: Windows 10, 11 tự hiện nó như thông báo của mọi phần mềm khác, theo đúng cài đặt thông báo và chế độ Không làm phiền của máy.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace VGD.Khung
{
    class Notice : IDisposable
    {
        // Người dùng ở ngay trước khung chat mà không đụng máy quá chừng này giây thì vẫn báo
        const int Away = 30;
        // Để thông báo hiện xong rồi mới dọn
        const int Showing = 10;

        readonly NotifyIcon tray;
        DateTime shown;
        // Đoạn chat của thông báo đang hiện
        string room;

        // open: bấm vào thông báo hoặc biểu tượng, nhận mã đoạn chat cần mở
        public Notice(Icon icon, Action<string> open)
        {
            tray = new NotifyIcon { Text = "VGD AI Chat", Icon = icon ?? SystemIcons.Application, Visible = false };
            tray.BalloonTipClicked += delegate { open(room); };
            tray.MouseClick += delegate { open(room); };
        }

        // front: khung chat đang ở trước mặt
        public void Show(Dictionary<string, object> said, bool front)
        {
            if (front && Equals(Read(said, "nhin"), true) && Idle() < Away) return;
            string kind = Read(said, "loai") as string, text = Read(said, "chu") as string;
            room = Read(said, "doan") as string;
            shown = DateTime.UtcNow;
            tray.Visible = true;
            // Chữ trống thì Windows không hiện gì
            tray.ShowBalloonTip(Showing * 1000, Read(said, "tua") as string ?? "VGD AI Chat", string.IsNullOrEmpty(text) ? "Bấm để mở khung chat." : text, kind == "loi" ? ToolTipIcon.Warning : ToolTipIcon.None);
        }

        // Người dùng đã thấy khung chat thì cất biểu tượng, thông báo cũ cũng hết theo
        public void Look(bool front)
        {
            if (tray.Visible && front && Idle() < 2 && DateTime.UtcNow - shown > TimeSpan.FromSeconds(Showing)) Clear();
        }

        public void Clear() { tray.Visible = false; }

        public void Dispose() { tray.Visible = false; tray.Dispose(); }

        static object Read(Dictionary<string, object> said, string name)
        {
            object found;
            return said.TryGetValue(name, out found) ? found : null;
        }

        struct LastInput { public uint Size, At; }

        [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LastInput info);

        // Bao nhiêu giây chưa ai đụng chuột, bàn phím
        static double Idle()
        {
            LastInput info = new LastInput { Size = 8 };
            return GetLastInputInfo(ref info) ? unchecked((uint)Environment.TickCount - info.At) / 1000.0 : 0;
        }
    }
}
