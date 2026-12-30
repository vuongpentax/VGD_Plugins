// Chụp vùng vẽ của AutoCAD, kể cả khi bị cửa sổ khác che
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

namespace VGD.AutoCad
{
    static class Shot
    {
        public static byte[] Take(IntPtr window, IntPtr area, int width)
        {
            Native.Rect all, part;
            Native.GetWindowRect(window, out all);
            if (area == IntPtr.Zero || !Native.GetWindowRect(area, out part)) part = all;
            using (Bitmap whole = new Bitmap(Math.Max(1, all.Right - all.Left), Math.Max(1, all.Bottom - all.Top), PixelFormat.Format24bppRgb))
            {
                using (Graphics canvas = Graphics.FromImage(whole))
                {
                    IntPtr hdc = canvas.GetHdc();
                    bool drawn = Native.PrintWindow(window, hdc, 2);  // 2: lấy cả phần vẽ bằng card đồ hoạ
                    canvas.ReleaseHdc(hdc);
                    if (!drawn) throw new NotDone("Windows không cho chụp cửa sổ AutoCAD.");
                }
                Rectangle cut = Rectangle.Intersect(new Rectangle(part.Left - all.Left, part.Top - all.Top, part.Right - part.Left, part.Bottom - part.Top), new Rectangle(Point.Empty, whole.Size));
                if (cut.Width < 20 || cut.Height < 20) cut = new Rectangle(Point.Empty, whole.Size);
                if (Empty(whole)) throw new NotDone("Ảnh chụp AutoCAD ra toàn một màu đen. Nhờ người dùng mở cửa sổ AutoCAD lên trên rồi chụp lại, hoặc dùng read_objects để kiểm bằng số.");
                double scale = Math.Min(1.0, (double)width / cut.Width);
                using (Bitmap small = new Bitmap(Math.Max(1, (int)(cut.Width * scale)), Math.Max(1, (int)(cut.Height * scale)), PixelFormat.Format24bppRgb))
                using (MemoryStream file = new MemoryStream())
                {
                    using (Graphics canvas = Graphics.FromImage(small))
                    {
                        canvas.InterpolationMode = InterpolationMode.HighQualityBicubic;
                        canvas.DrawImage(whole, new Rectangle(Point.Empty, small.Size), cut, GraphicsUnit.Pixel);
                    }
                    small.Save(file, ImageFormat.Png);
                    return file.ToArray();
                }
            }
        }

        // Xét cả cửa sổ, vì vùng vẽ nền đen trống là chuyện thường
        static bool Empty(Bitmap image)
        {
            for (int x = 0; x < image.Width; x += Math.Max(1, image.Width / 60))
                for (int y = 0; y < image.Height; y += Math.Max(1, image.Height / 60))
                    if ((image.GetPixel(x, y).ToArgb() & 0xFFFFFF) != 0) return false;
            return true;
        }
    }
}
