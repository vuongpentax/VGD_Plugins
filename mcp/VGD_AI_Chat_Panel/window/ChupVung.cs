// Chụp một vùng trên màn hình để gửi cho bot: chụp cả màn hình trước, phủ tối, người dùng kéo chuột chọn vùng.
// Chỉ chạy khi người dùng bấm nút trong khung chat; bot không có công cụ nào gọi được phần này. Ảnh chỉ nằm trong bộ nhớ, đưa thẳng vào ô nhắn.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Windows.Forms;

namespace VGD.Khung
{
    class Snip : Form
    {
        // Nhỏ hơn chừng này điểm thì coi như bấm nhầm. Ảnh dài hơn Longest thì thu nhỏ, vì các hãng cũng tự thu lại
        const int Least = 8, Longest = 3000;
        const string How = "Kéo chuột chọn vùng cần chụp. Esc hoặc chuột phải để thôi.";

        readonly Bitmap whole;
        readonly Brush dim = new SolidBrush(Color.FromArgb(110, 0, 0, 0));
        readonly Pen edge = new Pen(Color.FromArgb(0xB5, 0x89, 0x63), 2);
        Point from;
        Rectangle area;
        bool pulling;

        // PNG của vùng đã chọn, null là thôi không chụp
        public byte[] Picture { get; private set; }

        public Snip()
        {
            Rectangle screen = SystemInformation.VirtualScreen;
            whole = new Bitmap(screen.Width, screen.Height, PixelFormat.Format24bppRgb);
            using (Graphics canvas = Graphics.FromImage(whole)) canvas.CopyFromScreen(screen.Location, Point.Empty, screen.Size);
            Text = "VGD AI Chat, chụp vùng";
            AutoScaleMode = AutoScaleMode.None;
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            ShowInTaskbar = false;
            TopMost = true;
            KeyPreview = true;
            DoubleBuffered = true;
            Cursor = Cursors.Cross;
            Font = new Font("Segoe UI", 11f);
            Bounds = screen;
        }

        // Trải qua hai màn hình khác tỉ lệ thì Windows đòi đổi cỡ cửa sổ, mà ở đây phải đúng từng điểm ảnh
        protected override void WndProc(ref Message m)
        {
            if (m.Msg != 0x2E0) base.WndProc(ref m);
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            Bounds = SystemInformation.VirtualScreen;
            Activate();
        }

        // Người dùng qua cửa sổ khác bằng bàn phím thì thôi, để màn hình không bị che mãi
        protected override void OnDeactivate(EventArgs e)
        {
            base.OnDeactivate(e);
            if (IsHandleCreated && !IsDisposed) BeginInvoke((MethodInvoker)Close);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Escape) Close();
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Right) { Close(); return; }
            if (e.Button != MouseButtons.Left) return;
            pulling = true;
            from = e.Location;
            area = Rectangle.Empty;
            Invalidate();
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (!pulling) return;
            Rectangle before = Around(area);
            area = Rectangle.FromLTRB(Math.Min(from.X, e.X), Math.Min(from.Y, e.Y), Math.Max(from.X, e.X), Math.Max(from.Y, e.Y));
            area.Intersect(ClientRectangle);
            Invalidate(before);
            Invalidate(Around(area));
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            if (!pulling || e.Button != MouseButtons.Left) return;
            pulling = false;
            if (area.Width < Least || area.Height < Least) { area = Rectangle.Empty; Invalidate(); return; }
            Picture = Cut();
            Close();
        }

        // Cả phần ghi cỡ nằm cạnh vùng chọn
        static Rectangle Around(Rectangle box)
        {
            return box.IsEmpty ? Rectangle.Empty : Rectangle.FromLTRB(box.Left - 4, box.Top - 36, Math.Max(box.Right, box.Left + 180) + 4, box.Bottom + 36);
        }

        byte[] Cut()
        {
            double scale = Math.Min(1, (double)Longest / Math.Max(area.Width, area.Height));
            Size size = new Size(Math.Max(1, (int)(area.Width * scale)), Math.Max(1, (int)(area.Height * scale)));
            using (Bitmap part = new Bitmap(size.Width, size.Height, PixelFormat.Format24bppRgb))
            using (Graphics canvas = Graphics.FromImage(part))
            using (MemoryStream file = new MemoryStream())
            {
                canvas.InterpolationMode = InterpolationMode.HighQualityBicubic;
                canvas.PixelOffsetMode = PixelOffsetMode.HighQuality;
                canvas.DrawImage(whole, new Rectangle(Point.Empty, size), area, GraphicsUnit.Pixel);
                part.Save(file, ImageFormat.Png);
                return file.ToArray();
            }
        }

        protected override void OnPaintBackground(PaintEventArgs e) { }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics canvas = e.Graphics;
            canvas.DrawImage(whole, e.ClipRectangle, e.ClipRectangle, GraphicsUnit.Pixel);
            using (Region outside = new Region(e.ClipRectangle))
            {
                outside.Exclude(area);
                canvas.FillRegion(dim, outside);
            }
            if (area.IsEmpty)
            {
                foreach (Screen one in Screen.AllScreens) Write(canvas, How, new Point(one.Bounds.Left - Left + one.Bounds.Width / 2, one.Bounds.Top - Top + 40), true);
                return;
            }
            canvas.DrawRectangle(edge, area);
            Write(canvas, area.Width + " x " + area.Height, new Point(area.Left, area.Top > 34 ? area.Top - 32 : area.Bottom + 6), false);
        }

        void Write(Graphics canvas, string text, Point at, bool middle)
        {
            Size size = TextRenderer.MeasureText(text, Font);
            Rectangle box = new Rectangle(middle ? at.X - size.Width / 2 - 8 : at.X, at.Y, size.Width + 16, size.Height + 6);
            using (Brush back = new SolidBrush(Color.FromArgb(0x22, 0x22, 0x22))) canvas.FillRectangle(back, box);
            TextRenderer.DrawText(canvas, text, Font, box, Color.White, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
        }

        protected override void Dispose(bool all)
        {
            if (all) { whole.Dispose(); dim.Dispose(); edge.Dispose(); }
            base.Dispose(all);
        }
    }
}
