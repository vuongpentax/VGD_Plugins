// Cài đặt và dữ liệu trên máy: %LOCALAPPDATA%\VGD_AutoCAD_MCP
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Web.Script.Serialization;

namespace VGD.AutoCad
{
    public static class App
    {
        public const string Version = "0.1.0-beta.2";
        public const string Name = "vgd-autocad";
        public const string Title = "VGD AutoCAD MCP";
    }

    public static class Json
    {
        public static string Write(object value)
        {
            return new JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Serialize(value);
        }

        public static Dictionary<string, object> Read(string text)
        {
            return new JavaScriptSerializer { MaxJsonLength = int.MaxValue }.DeserializeObject(text) as Dictionary<string, object>;
        }

        public static Dictionary<string, object> Map(params object[] pairs)
        {
            Dictionary<string, object> map = new Dictionary<string, object>();
            for (int i = 0; i < pairs.Length; i += 2) map[(string)pairs[i]] = pairs[i + 1];
            return map;
        }

        public static object Get(Dictionary<string, object> map, string key)
        {
            object value;
            return map != null && map.TryGetValue(key, out value) ? value : null;
        }

        public static Dictionary<string, object> GetMap(Dictionary<string, object> map, string key)
        {
            return Get(map, key) as Dictionary<string, object>;
        }

        public static string GetText(Dictionary<string, object> map, string key)
        {
            object value = Get(map, key);
            return value == null || value is Dictionary<string, object> || value is object[] ? "" : Convert.ToString(value, CultureInfo.InvariantCulture).Trim();
        }

        public static object[] GetList(Dictionary<string, object> map, string key)
        {
            return Get(map, key) as object[] ?? new object[0];
        }

        public static double? Number(object value)
        {
            if (value == null || value is bool || value is string || value is IEnumerable) return null;
            double number = Convert.ToDouble(value, CultureInfo.InvariantCulture);
            return double.IsNaN(number) || double.IsInfinity(number) ? (double?)null : number;
        }
    }

    public static class Store
    {
        // Bài test đặt chỗ khác
        public static string Root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "VGD_AutoCAD_MCP");

        // id, tên, giải thích
        public static readonly string[][] Levels = {
            new[] { "plan", "Chỉ xem", "Xem, đo, chụp bản vẽ. Không sửa gì." },
            new[] { "default", "Hỏi trước mỗi lần sửa", "Mỗi lần vẽ hay sửa đều hỏi." },
            new[] { "acceptEdits", "Tự sửa bản vẽ", "Vẽ và sửa không hỏi. Lưu, in, xoá, ghi file vẫn hỏi." }
        };

        static string SettingsFile { get { return Path.Combine(Root, "cai_dat.json"); } }

        static Dictionary<string, object> Settings()
        {
            try { return Json.Read(File.ReadAllText(SettingsFile, Encoding.UTF8)) ?? new Dictionary<string, object>(); }
            catch (Exception) { return new Dictionary<string, object>(); }
        }

        static void Save(string key, object value)
        {
            Dictionary<string, object> now = Settings();
            now[key] = value;
            Directory.CreateDirectory(Root);
            string draft = SettingsFile + "." + System.Diagnostics.Process.GetCurrentProcess().Id + ".tam";
            File.WriteAllText(draft, Json.Write(now), new UTF8Encoding(false));
            if (File.Exists(SettingsFile)) File.Replace(draft, SettingsFile, null); else File.Move(draft, SettingsFile);
        }

        public static bool On
        {
            get { return Json.Get(Settings(), "on") as bool? == true; }
            set { Save("on", value); }
        }

        public static string Level
        {
            get
            {
                string wanted = Json.GetText(Settings(), "level");
                return Levels.Any(row => row[0] == wanted) ? wanted : "default";
            }
            set { if (Levels.Any(row => row[0] == value)) Save("level", value); }
        }

        // Chép bản vẽ đang nằm trên đĩa trước khi sửa. Phần chưa lưu không có trong bản chép
        public static string Backup(string drawing)
        {
            if (!File.Exists(drawing)) return "Bản vẽ chưa lưu lần nào nên chưa có bản sao lưu.";
            string name = Path.GetFileNameWithoutExtension(drawing);
            if (name.Length > 60) name = name.Substring(0, 60);
            uint mark = 2166136261;
            foreach (char c in drawing.ToLowerInvariant()) mark = unchecked((mark ^ c) * 16777619);
            string folder = Path.Combine(Root, "sao_luu", name + "_" + mark.ToString("x8"));
            string target = Path.Combine(folder, name + "_" + DateTime.Now.ToString("yyMMdd_HHmmss", CultureInfo.InvariantCulture) + Path.GetExtension(drawing));
            try
            {
                Directory.CreateDirectory(folder);
                if (File.Exists(target)) return "";
                // AutoCAD đang giữ file nên phải mở kiểu cho chương trình khác cùng dùng
                using (FileStream from = new FileStream(drawing, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (FileStream to = new FileStream(target, FileMode.CreateNew)) from.CopyTo(to);
                return "Đã sao lưu bản vẽ (bản lưu gần nhất trên đĩa): " + Path.GetFileName(target);
            }
            catch (Exception error)
            {
                if (error is IOException || error is UnauthorizedAccessException) return "Chưa sao lưu được bản vẽ. Ctrl+Z vẫn dùng được.";
                throw;
            }
        }
    }
}
