// Đọc và viết biểu thức AutoLISP. Dùng cho hai chiều: xét code Claude gửi, và đọc số liệu AutoCAD trả về.
// Viết theo C# 5, vì biên dịch bằng csc.exe có sẵn trong Windows.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace VGD.AutoCad
{
    public class LispError : Exception
    {
        public LispError(string message) : base(message) { }
    }

    // Tên, số: giữ nguyên chữ đã gõ
    public class Atom
    {
        public readonly string Text;
        public Atom(string text) { Text = text; }
        public string Name { get { return Text.ToLowerInvariant(); } }
        public double? Number
        {
            get
            {
                double value;
                bool number = Text.Length > 0 && (char.IsDigit(Text[0]) || "+-.".IndexOf(Text[0]) >= 0);
                return number && double.TryParse(Text, NumberStyles.Float, CultureInfo.InvariantCulture, out value) ? value : (double?)null;
            }
        }
    }

    // Chữ trong ngoặc kép. Raw còn nguyên dấu \ như trong code
    public class Str
    {
        public readonly string Raw;
        public Str(string raw) { Raw = raw; }
        public string Value
        {
            get
            {
                StringBuilder text = new StringBuilder();
                for (int i = 0; i < Raw.Length; i++)
                {
                    if (Raw[i] != '\\' || i + 1 == Raw.Length) { text.Append(Raw[i]); continue; }
                    char next = Raw[++i];
                    int code;
                    if (next == 'U' && i + 5 < Raw.Length && Raw[i + 1] == '+' && int.TryParse(Raw.Substring(i + 2, 4), NumberStyles.HexNumber, CultureInfo.InvariantCulture, out code))
                    {
                        text.Append((char)code);
                        i += 5;
                    }
                    else if (next >= '0' && next <= '7' && i + 2 < Raw.Length && IsOctal(Raw, i))
                    {
                        text.Append((char)Convert.ToInt32(Raw.Substring(i, 3), 8));
                        i += 2;
                    }
                    else text.Append(next == 'n' ? '\n' : next == 't' ? '\t' : next == 'r' ? '\r' : next == 'e' ? '\x1b' : next);
                }
                return text.ToString();
            }
        }

        static bool IsOctal(string text, int at)
        {
            for (int i = at; i < at + 3; i++) if (text[i] < '0' || text[i] > '7') return false;
            return true;
        }
    }

    // Danh sách; Tail khác null là có dấu chấm: (a b . c)
    public class LList
    {
        public readonly List<object> Items = new List<object>();
        public object Tail;
        public object this[int i] { get { return i < Items.Count ? Items[i] : null; } }
        public Atom Head { get { return this[0] as Atom; } }
    }

    public static class Lisp
    {
        // AutoCAD báo lỗi khi đọc một tên hoặc một chuỗi quá 2305 ký tự
        public const int LongText = 2000;

        // nil và () đều là null
        public static List<object> Read(string text)
        {
            int at = 0;
            List<object> forms = new List<object>();
            for (Skip(text, ref at); at < text.Length; Skip(text, ref at)) forms.Add(One(text, ref at, 0));
            return forms;
        }

        static void Skip(string text, ref int at)
        {
            while (at < text.Length)
            {
                if (char.IsWhiteSpace(text[at]) || text[at] == '\uFEFF') at++;
                else if (text[at] == ';' && at + 1 < text.Length && text[at + 1] == '|')
                {
                    int end = text.IndexOf("|;", at + 2, StringComparison.Ordinal);
                    at = end < 0 ? text.Length : end + 2;
                }
                else if (text[at] == ';')
                {
                    int end = text.IndexOf('\n', at);
                    at = end < 0 ? text.Length : end;
                }
                else return;
            }
        }

        static object One(string text, ref int at, int depth)
        {
            if (depth > 200) throw new LispError("Ngoặc lồng nhau quá sâu.");
            Skip(text, ref at);
            if (at >= text.Length) throw new LispError("Thiếu dấu đóng ngoặc.");
            char c = text[at];
            if (c == ')') throw new LispError("Dư dấu đóng ngoặc ở dòng " + Line(text, at) + ".");
            if (c == '\'')
            {
                at++;
                LList quoted = new LList();
                quoted.Items.Add(new Atom("quote"));
                quoted.Items.Add(One(text, ref at, depth + 1));
                return quoted;
            }
            if (c == '"') return Text(text, ref at);
            if (c == '(') return List(text, ref at, depth);
            int start = at;
            while (at < text.Length && !char.IsWhiteSpace(text[at]) && "()'\";".IndexOf(text[at]) < 0) at++;
            string word = text.Substring(start, at - start);
            return word.ToLowerInvariant() == "nil" ? null : new Atom(word);
        }

        static Str Text(string text, ref int at)
        {
            int start = ++at;
            while (at < text.Length && text[at] != '"') at += text[at] == '\\' ? 2 : 1;
            if (at >= text.Length) throw new LispError("Thiếu dấu ngoặc kép đóng, chuỗi mở ở dòng " + Line(text, start) + ".");
            return new Str(text.Substring(start, at++ - start));
        }

        static object List(string text, ref int at, int depth)
        {
            int start = at++;
            LList list = new LList();
            while (true)
            {
                Skip(text, ref at);
                if (at >= text.Length) throw new LispError("Thiếu dấu đóng ngoặc, ngoặc mở ở dòng " + Line(text, start) + ".");
                if (text[at] == ')') { at++; return list.Items.Count == 0 ? null : list; }
                bool dot = text[at] == '.' && at + 1 < text.Length && char.IsWhiteSpace(text[at + 1]);
                if (!dot) { list.Items.Add(One(text, ref at, depth + 1)); continue; }
                at++;
                object tail = One(text, ref at, depth + 1);
                Skip(text, ref at);
                if (list.Items.Count == 0 || at >= text.Length || text[at] != ')') throw new LispError("Sai chỗ dấu chấm ở dòng " + Line(text, start) + ".");
                at++;
                LList rest = tail as LList;  // (a . (b c)) là (a b c)
                if (rest != null) { list.Items.AddRange(rest.Items); list.Tail = rest.Tail; }
                else list.Tail = tail;
                return list;
            }
        }

        static int Line(string text, int at)
        {
            int line = 1;
            for (int i = 0; i < at && i < text.Length; i++) if (text[i] == '\n') line++;
            return line;
        }

        // Viết lại code để gửi đi: bỏ chú thích, chuỗi dài thì cắt ra rồi nối bằng strcat
        public static string Write(object x) { return Write(x, false); }

        static string Write(object x, bool data)
        {
            if (x == null) return "nil";
            Atom atom = x as Atom;
            if (atom != null)
            {
                if (atom.Text.Length > LongText) throw new LispError("Có tên dài quá " + LongText + " ký tự.");
                return atom.Text;
            }
            Str text = x as Str;
            if (text != null) return WriteText(text.Raw, data);
            LList list = (LList)x;
            StringBuilder all = new StringBuilder("(");
            bool quote = list.Head != null && list.Head.Name == "quote";
            for (int i = 0; i < list.Items.Count; i++) all.Append(i == 0 ? "" : i % 12 == 0 ? "\n" : " ").Append(Write(list.Items[i], data || quote));
            if (list.Tail != null) all.Append(" . ").Append(Write(list.Tail, data || quote));
            return all.Append(')').ToString();
        }

        static string WriteText(string raw, bool data)
        {
            // Xuống dòng thật trong chuỗi: tệp trao đổi đọc theo dòng nên vẫn giữ được, nhưng viết \n cho chắc
            raw = raw.Replace("\r\n", "\\n").Replace("\n", "\\n").Replace("\r", "\\n");
            if (raw.Length <= LongText) return "\"" + raw + "\"";
            if (data) throw new LispError("Có chuỗi dài quá " + LongText + " ký tự trong danh sách có dấu '. Dùng list và cons để ghép.");
            StringBuilder all = new StringBuilder("(strcat");
            for (int at = 0; at < raw.Length; )
            {
                int length = Math.Min(LongText, raw.Length - at);
                while (length > 0 && at + length < raw.Length && OpenSlash(raw, at, at + length)) length--;
                all.Append(" \"").Append(raw, at, length).Append('"');
                at += length;
            }
            return all.Append(')').ToString();
        }

        // Cắt ở đây thì có làm đứt đôi một dấu \ với ký tự theo sau không
        static bool OpenSlash(string raw, int start, int end)
        {
            int slashes = 0;
            for (int i = end - 1; i >= start && raw[i] == '\\'; i--) slashes++;
            return slashes % 2 == 1;
        }

        public static string Quote(string value)
        {
            StringBuilder raw = new StringBuilder();
            foreach (char c in value) raw.Append(c == '\\' ? "\\\\" : c == '"' ? "\\\"" : c == '\n' ? "\\n" : c == '\r' ? "" : c == '\t' ? "\\t" : c.ToString());
            if (raw.Length > LongText) throw new Bad("Chữ dài quá " + LongText + " ký tự, chia ra nhiều đoạn.");
            return "\"" + raw + "\"";
        }

        public static string Real(double value)
        {
            return value.ToString("0.0#########", CultureInfo.InvariantCulture);
        }
    }

    // Dữ liệu đưa vào không dùng được; lời nói rõ sai ở đâu
    public class Bad : Exception
    {
        public Bad(string message) : base(message) { }
    }
}
