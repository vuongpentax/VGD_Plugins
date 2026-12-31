// Ghép các ảnh của nhật ký màn hình thành một video H.264 (.mp4) bằng bộ làm video có sẵn trong Windows (Media Foundation), không kèm chương trình nào.
//   VGD_AI_Chat.exe viec ...   với viec là "ghep" (app/nhat_ky.rb gọi). Windows bản N và bản máy chủ không có bộ này: báo lỗi, ảnh vẫn còn nguyên.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.Runtime.InteropServices;

namespace VGD.Khung
{
    static class Film
    {
        const int Width = 1600, Height = 900, Bar = 84, Rate = 4, Best = 2500000, Least = 150000;
        // Đơn vị giờ của Media Foundation: 100 nano giây
        const long Second = 10000000;

        // tep: file ra. giay: mỗi ảnh hiện bao lâu. to_da: file không quá chừng này byte. anh: [{tep, tren, duoi, dem, thieu}]; thieu là lý do không có ảnh
        public static object Make(Dictionary<string, object> order)
        {
            // Nhường máy cho phần mềm đang làm việc
            using (Process me = Process.GetCurrentProcess()) me.PriorityClass = ProcessPriorityClass.BelowNormal;
            object[] frames = (object[])order["anh"];
            double each = Math.Max(0.25, Convert.ToDouble(order["giay"]));
            int copies = Math.Max(1, (int)Math.Round(each * Rate));
            double total = Math.Max(1, frames.Length * copies / (double)Rate);
            // Chừa một phần mười cho phần đầu, phần mục lục của file
            int bits = (int)Math.Max(Least, Math.Min(Best, Convert.ToDouble(order["to_da"]) * 8 * 0.9 / total));
            string file = (string)order["tep"];
            try { Write(file, frames, copies, bits); }
            catch (DllNotFoundException) { return Errand.Map("loi", "Máy này thiếu bộ làm video của Windows (Media Foundation)"); }
            catch (EntryPointNotFoundException) { return Errand.Map("loi", "Bộ làm video của Windows trên máy này quá cũ"); }
            catch (COMException error) { return Errand.Map("loi", "Windows không làm được video, mã " + error.ErrorCode.ToString("X8")); }
            return Errand.Map("giay", total, "co", new FileInfo(file).Length);
        }

        static void Write(string file, object[] frames, int copies, int bits)
        {
            Check(MFStartup(0x20070, 0));
            IMFSinkWriter writer = null;
            try
            {
                Check(MFCreateSinkWriterFromURL(file, IntPtr.Zero, IntPtr.Zero, out writer));
                IMFMediaType made = Kind(new Guid("34363248-0000-0010-8000-00AA00389B71")), given = Kind(new Guid("00000016-0000-0010-8000-00AA00389B71"));
                made.SetUINT32(ref bitrate, bits);
                // Dòng trên cùng đứng trước, như ảnh của GDI
                given.SetUINT32(ref stride, Width * 4);
                int stream;
                writer.AddStream(made, out stream);
                writer.SetInputMediaType(stream, given, IntPtr.Zero);
                writer.BeginWriting();
                long at = 0;
                using (Bitmap canvas = new Bitmap(Width, Height, PixelFormat.Format32bppRgb))
                    foreach (object one in frames)
                    {
                        Draw(canvas, (Dictionary<string, object>)one);
                        for (int i = 0; i < copies; i++)
                        {
                            IMFSample sample = Picture(canvas);
                            sample.SetSampleTime(at);
                            sample.SetSampleDuration(Second / Rate);
                            writer.WriteSample(stream, sample);
                            Marshal.ReleaseComObject(sample);
                            at += Second / Rate;
                        }
                    }
                writer.Finish();
            }
            finally
            {
                if (writer != null) Marshal.ReleaseComObject(writer);
                MFShutdown();
            }
        }

        static IMFMediaType Kind(Guid format)
        {
            IMFMediaType made;
            Check(MFCreateMediaType(out made));
            Guid video = new Guid("73646976-0000-0010-8000-00AA00389B71");
            made.SetGUID(ref major, ref video);
            made.SetGUID(ref subtype, ref format);
            made.SetUINT32(ref interlace, 2);
            made.SetUINT64(ref size, ((long)Width << 32) | (uint)Height);
            made.SetUINT64(ref rate, ((long)Rate << 32) | 1);
            made.SetUINT64(ref aspect, (1L << 32) | 1);
            return made;
        }

        static IMFSample Picture(Bitmap canvas)
        {
            int length = Width * 4 * Height, most, now;
            IMFMediaBuffer buffer;
            Check(MFCreateMemoryBuffer(length, out buffer));
            IntPtr place;
            buffer.Lock(out place, out most, out now);
            BitmapData data = canvas.LockBits(new Rectangle(0, 0, Width, Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppRgb);
            CopyMemory(place, data.Scan0, new IntPtr(length));
            canvas.UnlockBits(data);
            buffer.Unlock();
            buffer.SetCurrentLength(length);
            IMFSample sample;
            Check(MFCreateSample(out sample));
            sample.AddBuffer(buffer);
            Marshal.ReleaseComObject(buffer);
            return sample;
        }

        // Ảnh cửa sổ ở trên, hai dòng chữ ở dưới: giờ, phần mềm, file; bot đang làm gì
        static void Draw(Bitmap canvas, Dictionary<string, object> one)
        {
            using (Graphics paper = Graphics.FromImage(canvas))
            using (Font big = new Font("Segoe UI", 24, FontStyle.Bold, GraphicsUnit.Pixel))
            using (Font small = new Font("Segoe UI", 21, FontStyle.Regular, GraphicsUnit.Pixel))
            using (Brush back = new SolidBrush(Color.FromArgb(30, 31, 34)))
            using (Brush soft = new SolidBrush(Color.FromArgb(178, 182, 190)))
            using (StringFormat line = new StringFormat(StringFormatFlags.NoWrap) { Trimming = StringTrimming.EllipsisCharacter })
            using (StringFormat middle = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            {
                paper.InterpolationMode = InterpolationMode.HighQualityBicubic;
                paper.PixelOffsetMode = PixelOffsetMode.HighQuality;
                paper.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                paper.Clear(Color.FromArgb(16, 17, 19));
                Image shot = Load(Said(one, "tep"));
                Rectangle room = new Rectangle(0, 0, Width, Height - Bar);
                if (shot == null) paper.DrawString(Said(one, "thieu").Length > 0 ? Said(one, "thieu") : "Không có ảnh bước này", small, soft, room, middle);
                else using (shot)
                {
                    double scale = Math.Min((double)room.Width / shot.Width, (double)room.Height / shot.Height);
                    int wide = (int)(shot.Width * scale), tall = (int)(shot.Height * scale);
                    paper.DrawImage(shot, (room.Width - wide) / 2, (room.Height - tall) / 2, wide, tall);
                }
                paper.FillRectangle(back, 0, Height - Bar, Width, Bar);
                paper.DrawString(Said(one, "tren"), small, soft, new RectangleF(24, Height - Bar + 9, Width - 200, 32), line);
                paper.DrawString(Said(one, "duoi"), big, Brushes.White, new RectangleF(24, Height - Bar + 40, Width - 48, 38), line);
                using (StringFormat right = new StringFormat { Alignment = StringAlignment.Far }) paper.DrawString(Said(one, "dem"), small, soft, new RectangleF(Width - 180, Height - Bar + 9, 156, 32), right);
            }
        }

        static string Said(Dictionary<string, object> one, string name) { object found; return one.TryGetValue(name, out found) ? found as string ?? "" : ""; }

        // Ảnh hỏng thì coi như không có, đừng bỏ cả video
        static Image Load(string file)
        {
            if (file.Length == 0 || !File.Exists(file)) return null;
            try { return Image.FromFile(file); }
            catch (OutOfMemoryException) { return null; }
            catch (ArgumentException) { return null; }
        }

        static void Check(int result) { if (result < 0) Marshal.ThrowExceptionForHR(result); }

        static Guid major = new Guid("48eba18e-f8c9-4687-bf11-0a74c9f96a8f"), subtype = new Guid("f7e34c9a-42e8-4714-b74b-cb29d72c35e5"), bitrate = new Guid("20332624-fb0d-4d9e-bd0d-cbf6786c102e"),
            interlace = new Guid("e2724bb8-e676-4806-b4b2-a8d6efb44ccd"), size = new Guid("1652c33d-d6b2-4012-b834-72030849a37d"), rate = new Guid("c459a2e8-3d2c-4e44-b132-fee5156c7bb0"),
            aspect = new Guid("c6376a1e-8d0a-4027-be45-6d9a0ad39bb6"), stride = new Guid("644b4e48-1e02-4516-b0eb-c01ca9d49ac6");

        [DllImport("mfplat.dll", ExactSpelling = true)] static extern int MFStartup(int version, int how);
        [DllImport("mfplat.dll", ExactSpelling = true)] static extern int MFShutdown();
        [DllImport("mfplat.dll", ExactSpelling = true)] static extern int MFCreateMediaType(out IMFMediaType made);
        [DllImport("mfplat.dll", ExactSpelling = true)] static extern int MFCreateSample(out IMFSample made);
        [DllImport("mfplat.dll", ExactSpelling = true)] static extern int MFCreateMemoryBuffer(int length, out IMFMediaBuffer made);
        [DllImport("mfreadwrite.dll", ExactSpelling = true, CharSet = CharSet.Unicode)] static extern int MFCreateSinkWriterFromURL(string file, IntPtr stream, IntPtr how, out IMFSinkWriter made);
        [DllImport("kernel32.dll", EntryPoint = "RtlMoveMemory")] static extern void CopyMemory(IntPtr to, IntPtr from, IntPtr length);

        // Chỉ khai đúng thứ tự; hàm tên X... là không dùng tới
        [ComImport, Guid("44ae0fa8-ea31-4109-8d2e-4cae4997c555"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IMFMediaType
        {
            void X01(); void X02(); void X03(); void X04(); void X05(); void X06(); void X07(); void X08(); void X09(); void X10(); void X11(); void X12(); void X13(); void X14(); void X15(); void X16(); void X17(); void X18();
            void SetUINT32(ref Guid key, int value);
            void SetUINT64(ref Guid key, long value);
            void X21();
            void SetGUID(ref Guid key, ref Guid value);
        }

        [ComImport, Guid("c40a00f2-b93a-4d80-ae8c-5a1c634f58e4"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IMFSample
        {
            void X01(); void X02(); void X03(); void X04(); void X05(); void X06(); void X07(); void X08(); void X09(); void X10(); void X11(); void X12(); void X13(); void X14(); void X15();
            void X16(); void X17(); void X18(); void X19(); void X20(); void X21(); void X22(); void X23(); void X24(); void X25(); void X26(); void X27(); void X28(); void X29(); void X30();
            void X31(); void X32(); void X33();
            void SetSampleTime(long time);
            void X35();
            void SetSampleDuration(long time);
            void X37(); void X38(); void X39();
            void AddBuffer(IMFMediaBuffer buffer);
        }

        [ComImport, Guid("045FA593-8799-42b8-BC89-8968C6453507"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IMFMediaBuffer
        {
            void Lock(out IntPtr place, out int most, out int now);
            void Unlock();
            void X3();
            void SetCurrentLength(int length);
        }

        [ComImport, Guid("3137f1cd-fe5e-4805-a5d8-fb477448cb3d"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IMFSinkWriter
        {
            void AddStream(IMFMediaType kind, out int stream);
            void SetInputMediaType(int stream, IMFMediaType kind, IntPtr how);
            void BeginWriting();
            void WriteSample(int stream, IMFSample sample);
            void X5(); void X6(); void X7(); void X8();
            void Finish();
        }
    }
}
