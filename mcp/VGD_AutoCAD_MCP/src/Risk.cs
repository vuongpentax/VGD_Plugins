// Nhận ra đoạn AutoLISP đụng tới file, chương trình khác, cài đặt; và đoạn nào chỉ đọc.
// Hàm lạ, lệnh lạ thì coi như có sửa, thà hỏi thừa. Đỡ được lỗi vô ý, không phải hàng rào chống được mọi cách viết.
using System;
using System.Collections.Generic;
using System.Linq;

namespace VGD.AutoCad
{
    public class Risk
    {
        public const string Delete = "xoá, đổi tên hoặc chép file";
        public const string Write = "ghi file";
        public const string Save = "lưu, xuất hoặc in bản vẽ";
        public const string Overwrite = "lưu đè lên file đang có";
        public const string Draw = "vẽ hoặc sửa bản vẽ";
        public const string Run = "chạy chương trình trên máy";
        public const string LowLevel = "điều khiển chương trình khác";
        public const string Scene = "mở, đóng bản vẽ hoặc hoàn tác";
        public const string Load = "nạp code hoặc file ngoài vào bản vẽ";
        public const string Indirect = "chạy code ghép từ chữ, hoặc cài lệnh chạy ngầm";
        public const string Settings = "đổi cài đặt AutoCAD";
        public const string Command = "chạy lệnh AutoCAD chưa rõ có đụng tới file không";

        static readonly string[] Files = { Delete, Write, Save };
        // Mã gửi cho khung VGD AI Chat (Khung.cs); bên đó có tên và luật riêng cho từng loại
        public static readonly Dictionary<string, string> Ids = new Dictionary<string, string> {
            { Delete, "xoa" }, { Write, "ghi" }, { Save, "luu" }, { Overwrite, "de" }, { Draw, "ve" }, { Run, "chay" }, { LowLevel, "thap" }, { Scene, "canh" }, { Load, "nap" }, { Indirect, "ngam" },
            { Settings, "cai" }, { Command, "lenh" }
        };
        // Những việc Ctrl+Z không lấy lại được
        static readonly string[] Lasting = { Delete, Write, Save, Overwrite, Run, LowLevel, Scene, Indirect, Settings, Command };

        public readonly List<string> Kinds = new List<string>();
        public string Problem;
        public bool ReadsOnly { get { return Kinds.Count == 0 && !changes; } }
        public bool TouchesFiles { get { return Kinds.Any(k => Files.Contains(k)); } }
        // Tên file viết thẳng trong code
        public List<string> Paths { get { return Written.Take(8).ToList(); } }
        IEnumerable<string> Written { get { return strings.Where(s => s.Length < 260 && LooksLikeFile(s)).Distinct(); } }
        public bool Vague { get { return vague; } }
        public List<string> Mentioned { get { return Written.ToList(); } }
        // Ngoài việc với file ra thì lệnh không làm gì khác
        public bool OnlyFiles { get { return TouchesFiles && !others && Kinds.All(k => Files.Contains(k)); } }

        public static bool Permanent(IEnumerable<string> kinds) { return kinds.Any(k => Lasting.Contains(k)); }

        readonly HashSet<string> used = new HashSet<string>(), defined = new HashSet<string>(), symbols = new HashSet<string>();
        readonly List<string> strings = new List<string>();
        // vague: có việc với file mà đường dẫn ghép hoặc nằm trong biến. saves: có lệnh lưu bản vẽ đang mở
        bool changes, others, vague, saves;

        static HashSet<string> Words(string text)
        {
            return new HashSet<string>(text.Split(new[] { ' ', '\n', '\r', '\t' }, StringSplitOptions.RemoveEmptyEntries));
        }

        static readonly Dictionary<string, HashSet<string>> Dangerous = new Dictionary<string, HashSet<string>> {
            { Delete, Words("vl-file-delete vl-file-rename vl-file-copy") },
            { Write, Words("vl-mkdir vl-list-exported-functions vlisp-compile") },
            { Save, Words("vla-save vla-saveas vla-export vla-wblock vla-plottofile vla-plottodevice vla-auditinfo") },
            { Run, Words("startapp") },
            { LowLevel, Words("vlax-create-object vlax-get-object vlax-get-or-create-object vla-getinterfaceobject vl-vbaload vl-vbarun vla-runmacro vla-loaddvb vlax-import-type-library vlax-add-cmd") },
            { Scene, Words("vla-open vla-close vla-quit vla-activate vla-put-activedocument vla-new") },
            { Load, Words("load autoload autoarxload arxload arxunload vl-load-all vla-loadarx vla-import vla-attachexternalreference vla-insertmenuincmenubar initdia") },
            { Indirect, Words("eval read vl-bt vl-acad-defun vl-doc-export vl-doc-set vl-propagate vl-bb-set s::startup acad-push-dbmod") },
            { Settings, Words("setenv vl-registry-write vl-registry-delete setcfg vla-get-preferences vla-get-files menucmd vla-resetprofile vla-put-activeprofile") },
            { Command, Words("vla-sendcommand vla-postcommand") }
        };

        // Hàm đứng chờ người dùng bấm hoặc gõ trong AutoCAD: treo cả hai bên
        static readonly HashSet<string> Waits = Words(@"alert getpoint getcorner getdist getangle getorient getint getreal getstring getkword getfiled entsel nentsel nentselp grread
            start_dialog dos_msgbox acad_colordlg acad_truecolordlg vla-getentity vla-getpoint vla-getstring initget textscr");

        static readonly HashSet<string> Reads = Words(@"
            + - * / = /= < > <= >= ~ 1+ 1- abs atan cos exp expt fix float gcd log logand logior lsh max min minusp rem sin sqrt zerop boole
            and or not if progn while repeat function apply mapcar eq equal
            car cdr caar cadr cddr cdar caddr cdddr cadddr caadr cadar cddar cadadr caddar cons list append assoc last length listp member nth reverse subst atom boundp null numberp type vl-consp vl-list* vl-list-length
            vl-position vl-remove vl-remove-if vl-remove-if-not vl-member-if vl-member-if-not vl-every vl-some vl-sort vl-sort-i acad_strlsort
            strcat strlen strcase substr ascii chr itoa atoi atof rtos angtos distof angtof cvunit wcmatch vl-string-search vl-string-position vl-string-elt vl-string-left-trim vl-string-right-trim vl-string-trim
            vl-string-subst vl-string-translate vl-string-mismatch vl-string->list vl-list->string vl-symbol-name vl-symbolp vl-princ-to-string vl-prin1-to-string princ prin1 print prompt terpri
            angle distance inters polar trans textbox osnap
            entget entnext entlast handent ssget sslength ssname ssmemb ssnamex ssgetfirst tblnext tblsearch tblobjname namedobjdict dictnext dictsearch getvar getenv getcfg layoutlist ver xdsize xdroom
            findfile findtrustedfile open close read-line read-char vl-directory-files vl-file-directory-p vl-file-size vl-file-systime vl-filename-base vl-filename-directory vl-filename-extension
            vl-load-com vl-catch-all-apply vl-catch-all-error-p vl-catch-all-error-message exit quit
            vlax-get-acad-object vlax-ename->vla-object vlax-vla-object->ename vlax-3d-point vlax-get vlax-get-property vlax-property-available-p vlax-method-applicable-p vlax-erased-p vlax-object-released-p
            vlax-make-safearray vlax-safearray-fill vlax-safearray-put-element vlax-safearray-get-element vlax-safearray->list vlax-safearray-get-l-bound vlax-safearray-get-u-bound vlax-safearray-get-dim
            vlax-make-variant vlax-variant-value vlax-variant-type vlax-variant-change-type vlax-map-collection vlax-tmatrix vlax-release-object vlax-dump-object
            vlax-curve-getstartpoint vlax-curve-getendpoint vlax-curve-getstartparam vlax-curve-getendparam vlax-curve-getdistatparam vlax-curve-getdistatpoint vlax-curve-getparamatdist vlax-curve-getparamatpoint
            vlax-curve-getpointatdist vlax-curve-getpointatparam vlax-curve-getclosestpointto vlax-curve-getfirstderiv vlax-curve-getsecondderiv vlax-curve-getarea vlax-curve-isclosed vlax-curve-isperiodic vlax-curve-isplanar
            vla-item vla-getboundingbox vla-getattributes vla-getconstantattributes vla-intersectwith vla-getvariable vla-angletoreal vla-angletostring vla-distancetoreal vla-realtostring vla-objectidtoobject vla-handletoobject");

        static readonly HashSet<string> Drawing = Words(@"
            3DFACE 3DPOLY ALIGN ARC AREA ARRAY ATTDEF ATTEDIT BLOCK BOUNDARY BOX BREAK BREAKATPOINT BURST CHAMFER CHANGE CHPROP CIRCLE COLOR COPY COPYBASE CYLINDER DIM DIMALIGNED DIMANGULAR DIMARC DIMBASELINE DIMCENTER
            DIMCONTINUE DIMDIAMETER DIMEDIT DIMLINEAR DIMORDINATE DIMRADIUS DIMSPACE DIMSTYLE DIMTEDIT DIVIDE DONUT DRAWORDER ELLIPSE ERASE EXPLODE EXTEND EXTRUDE FILLET FLATTEN GROUP HATCH BHATCH HATCHEDIT INSERT
            INTERSECT JOIN LAYER LAYERP LAYFRZ LAYISO LAYLCK LAYMCH LAYMRG LAYOFF LAYON LAYTHW LAYULK LAYUNISO LAYOUT LEADER LENGTHEN LINE LINETYPE LTSCALE LWEIGHT MATCHPROP MEASURE MIRROR MLEADER MLINE MOVE MSPACE MTEXT
            MVIEW OFFSET ORTHO OVERKILL PEDIT PLINE POINT POLYGON PSPACE PURGE QDIM QLEADER RAY RECTANG RECTANGLE REGEN REGENALL REGION RENAME REVCLOUD ROTATE ROTATE3D SCALE SCALETEXT SELECT SETBYLAYER SNAP SOLID SPLINE
            STRETCH STYLE SUBTRACT TABLE TEXT TRIM UCS UNION VIEW VPLAYER VPORTS WIPEOUT XLINE ZOOM PAN");

        static readonly Dictionary<string, HashSet<string>> Commands = new Dictionary<string, HashSet<string>> {
            { Save, Words(@"SAVE QSAVE SAVEAS SAVEALL EXPORT EXPORTPDF EXPORTDWF EXPORTDWFX EXPORTTOAUTOCAD EXPORTLAYOUT WBLOCK PLOT PUBLISH AUTOPUBLISH DXFOUT ETRANSMIT ARCHIVE PNGOUT JPGOUT TIFOUT BMPOUT WMFOUT PSOUT ACISOUT
                            STLOUT 3DDWF DWGCONVERT DATAEXTRACTION ATTEXT SHARE PUSHTODOCSOPEN RENDER LAYOUTSAVE -PLOT -WBLOCK") },
            { Scene, Words("QNEW CLOSEALL CLOSEALLOTHER QUIT RECOVER RECOVERALL PARTIALOPEN MREDO REDO FILEOPEN") },
            { Run, Words("SHELL SH BROWSER EXPLORER") },
            { Load, Words("APPLOAD NETLOAD ARX SCRIPT RSCRIPT SCRIPTCALL VBALOAD VBARUN VBASTMT XATTACH XREF XBIND ATTACH IMPORT DXFIN DWGIMPORT PDFIMPORT PDFATTACH IMAGEATTACH ADCENTER CUILOAD MENULOAD") },
            { Settings, Words("OPTIONS PREFERENCES CONFIG CUI CUIUNLOAD SECURITYOPTIONS WHOHAS PROFILE TRUSTEDPATHS SECURELOAD DWGPROPS UNITS SETVAR") }
        };
        // Tên lệnh trùng với lựa chọn trong lệnh khác (PLINE ... Close), nên chỉ tính khi đứng ở chỗ của tên lệnh
        static readonly Dictionary<string, HashSet<string>> AtStart = new Dictionary<string, HashSet<string>> {
            { Scene, Words("OPEN NEW CLOSE EXIT END U UNDO OOPS") }, { Run, Words("START") }
        };

        static readonly HashSet<string> GuardedVars = Words(@"SECURELOAD TRUSTEDPATHS TRUSTEDDOMAINS LEGACYCODESEARCH ACADLSPASDOC APPAUTOLOAD LISPSYS LISPINIT SAVEFILEPATH SAVETIME ISAVEBAK DEMANDLOAD UNDOCTL
            PROXYWEBSEARCH STARTUP SDI FILEDIA CMDDIA RECOVERYMODE AUTOPUBLISH");

        public static Risk Of(List<object> forms)
        {
            Risk risk = new Risk();
            foreach (object form in forms) risk.Walk(form);
            risk.Judge();
            return risk;
        }

        // Biết chắc lệnh đụng tới đúng những file đã khai: mọi đường dẫn viết thẳng trong code và khớp với phần khai. Lưu bản vẽ đang mở thì không có đường dẫn
        public bool Clear(IEnumerable<string> declared, string drawing)
        {
            if (vague) return false;
            HashSet<string> wanted = new HashSet<string>(declared.Select(Plain)), written = new HashSet<string>(Written.Select(Plain));
            if (saves) written.Add(Plain(drawing));
            return written.SetEquals(wanted);
        }

        static string Plain(string path) { return System.Text.RegularExpressions.Regex.Replace(path.Replace('\\', '/'), "/+", "/").ToLowerInvariant(); }

        void Add(string kind) { if (!Kinds.Contains(kind)) Kinds.Add(kind); }

        void Judge()
        {
            foreach (KeyValuePair<string, HashSet<string>> row in Dangerous)
                if (symbols.Any(row.Value.Contains)) Add(row.Key);
            if (symbols.Any(s => s.StartsWith("vlr-") || s.StartsWith(":vlr-"))) Add(Indirect);
            if (symbols.Any(s => s.StartsWith("dos_") || s.StartsWith("acet-"))) Add(LowLevel);
            string waits = symbols.FirstOrDefault(Waits.Contains);
            if (waits != null) Problem = "Hàm " + waits + " đứng chờ người dùng trong AutoCAD, không dùng được ở đây. Hỏi người dùng trong cuộc trò chuyện.";
            if (symbols.Contains("*error*")) Problem = "Đừng đặt lại *error*: lệnh lỗi thì công cụ tự báo và tự trả bản vẽ lại như cũ.";
            // Mã của phần nối và những gì chạy mãi về sau không được đụng tới
            if (symbols.Concat(strings.Select(s => s.ToLowerInvariant())).Any(s => s.Contains("vgdmcp") || s.Contains("vgd_autocad_mcp") || s.Contains("vgd_mcp") || s.StartsWith("vgd:")))
                Problem = "Lệnh không được đụng vào phần của VGD AutoCAD MCP.";
            if (defined.Any(d => Reads.Contains(d))) changes = others = true;
            foreach (string name in used.Where(name => !Reads.Contains(name) && !defined.Contains(name) && !name.StartsWith("vla-get-")))
            {
                changes = true;
                if (!OfFiles(name)) others = true;
            }
            // Hàm đụng file mà không thấy được gọi thẳng với đường dẫn viết sẵn: đặt tên khác, đem đi apply...
            if (symbols.Any(s => OfFiles(s) && !sure.Contains(s))) vague = true;
        }

        static bool OfFiles(string name) { return Files.Any(kind => Dangerous[kind].Contains(name)); }

        // Tên hàm đụng file đã gặp ở chỗ gọi thẳng
        readonly HashSet<string> sure = new HashSet<string>();

        void Sure(string name, LList list, int from)
        {
            sure.Add(name);
            if (name == "vla-save" && list.Items.Count <= from) saves = true;
            else if (list.Items.Count <= from || !(list[from] is Str)) vague = true;
            if ((name == "vl-file-rename" || name == "vl-file-copy") && !(list[from + 1] is Str)) vague = true;
        }

        static bool LooksLikeFile(string text)
        {
            // Tên lệnh kiểu "_.QSAVE" không phải file
            if (text.TrimStart('_').StartsWith(".")) return false;
            int dot = text.LastIndexOf('.');
            return dot > 0 && text.Length - dot >= 3 && text.Length - dot <= 7 && text.Skip(dot + 1).All(char.IsLetterOrDigit) && !text.Skip(dot + 1).All(char.IsDigit);
        }

        void Walk(object x)
        {
            Atom atom = x as Atom;
            Str text = x as Str;
            LList list = x as LList;
            if (atom != null) Name(atom);
            else if (text != null) strings.Add(text.Value);
            else if (list != null)
            {
                if (list.Tail != null) changes = others = true;
                if (list.Head == null) { foreach (object item in list.Items) Walk(item); if (!(list[0] is LList)) changes = others = true; }
                else Form(list.Head.Name, list);
            }
        }

        // Tên đứng ngoài chỗ gọi: có thể là hàm đem đặt tên khác hoặc đưa cho hàm khác chạy
        void Name(Atom atom)
        {
            if (atom.Number != null) return;
            symbols.Add(atom.Name);
            if (OfFiles(atom.Name)) vague = true;
        }

        void WalkFrom(LList list, int start)
        {
            for (int i = start; i < list.Items.Count; i++) Walk(list.Items[i]);
        }

        // Danh sách trong dấu ': không chạy, nhưng tên hàm nằm trong đó vẫn có thể được đem ra chạy
        void Data(object x)
        {
            Atom atom = x as Atom;
            Str text = x as Str;
            LList list = x as LList;
            if (atom != null) Name(atom);
            else if (text != null) strings.Add(text.Value);
            else if (list != null) { foreach (object item in list.Items) Data(item); Data(list.Tail); }
        }

        void Use(string name)
        {
            used.Add(name);
            symbols.Add(name);
        }

        void Form(string name, LList list)
        {
            switch (name)
            {
                case "quote":
                case "function":
                    LList inner = list[1] as LList;
                    if (list[1] is Atom) { Use(((Atom)list[1]).Name); Name((Atom)list[1]); }
                    else if (inner != null && inner.Head != null && inner.Head.Name == "lambda") Walk(inner);
                    else Data(list[1]);
                    return;
                case "lambda":
                    WalkFrom(list, 2);
                    return;
                case "defun":
                case "defun-q":
                    Atom title = list[1] as Atom;
                    if (title != null)
                    {
                        defined.Add(title.Name);
                        symbols.Add(title.Name);
                        // Tạo lệnh mới hay thay hàm có sẵn thì còn lại sau khi chạy xong
                        if (title.Name.StartsWith("c:")) Add(Indirect);
                    }
                    WalkFrom(list, 3);
                    return;
                case "setq":
                    for (int i = 1; i < list.Items.Count; i += 2)
                    {
                        Atom target = list.Items[i] as Atom;
                        if (target == null || Reads.Contains(target.Name)) changes = others = true;
                        if (target != null) symbols.Add(target.Name);
                        Walk(list[i + 1]);
                    }
                    return;
                case "cond":
                    foreach (object row in list.Items.Skip(1)) if (row is LList) foreach (object item in ((LList)row).Items) Walk(item);
                    return;
                case "foreach":
                case "vlax-for":
                    WalkFrom(list, 2);
                    return;
                case "command":
                case "command-s":
                case "vl-cmdf":
                    changes = true;
                    CommandLine(list);
                    CommandFiles(list);
                    WalkFrom(list, 1);
                    return;
                case "open":
                    Str mode = list[2] as Str;
                    if (mode == null || mode.Value.ToLowerInvariant() != "r") { Add(Write); if (!(list[1] is Str)) vague = true; }
                    break;
                case "setvar":
                    Str variable = list[1] as Str;
                    if (variable == null || GuardedVars.Contains(variable.Value.ToUpperInvariant())) Add(Settings);
                    break;
                case "vlax-invoke":
                case "vlax-invoke-method":
                    string method = Named(list[2]);
                    if (method == null) Add(Indirect); else Use("vla-" + method);
                    if (method != null && OfFiles("vla-" + method)) Sure("vla-" + method, list, 3);
                    Walk(list[1]);
                    WalkFrom(list, 3);
                    return;
                case "vlax-put":
                case "vlax-put-property":
                    string property = Named(list[2]);
                    if (property == null) Add(Indirect); else Use("vla-put-" + property);
                    Walk(list[1]);
                    WalkFrom(list, 3);
                    return;
                case "vlax-get":
                case "vlax-get-property":
                    string wanted = Named(list[2]);
                    if (wanted == null) Add(Indirect); else Use("vla-get-" + wanted);
                    Walk(list[1]);
                    WalkFrom(list, 3);
                    return;
            }
            Use(name);
            if (OfFiles(name)) Sure(name, list, name.StartsWith("vla-") ? 2 : 1);
            WalkFrom(list, 1);
        }

        // Lệnh QSAVE đứng một mình là lưu bản vẽ đang mở. Lệnh lưu khác thì mọi phần phải viết sẵn, có biến là không chắc file nào
        void CommandFiles(LList list)
        {
            Str first = list[1] as Str;
            bool alone = first != null && list.Items.Count == 2 && first.Value.TrimStart('_', '.').ToUpperInvariant() == "QSAVE";
            if (alone) { saves = true; return; }
            others = true;
            if (Kinds.Contains(Save) && list.Items.Skip(1).Any(item => !(item is Str))) vague = true;
        }

        // 'Delete hoặc "Delete"
        static string Named(object x)
        {
            Str text = x as Str;
            if (text != null) return text.Value.ToLowerInvariant();
            LList quoted = x as LList;
            return quoted != null && quoted.Head != null && quoted.Head.Name == "quote" && quoted[1] is Atom ? ((Atom)quoted[1]).Name : null;
        }

        void CommandLine(LList list)
        {
            bool start = true;
            for (int i = 1; i < list.Items.Count; i++)
            {
                Str text = list.Items[i] as Str;
                if (text == null)
                {
                    if (start && i == 1) Add(Command);  // tên lệnh nằm trong biến
                    start = false;
                    continue;
                }
                string name = text.Value.TrimStart('\'', '_', '.').ToUpperInvariant();
                string plain = name.TrimStart('-', '+');
                bool first = start || text.Value.TrimStart('_').StartsWith(".");
                string kind = Commands.Where(row => row.Value.Contains(name) || row.Value.Contains(plain)).Select(row => row.Key).FirstOrDefault();
                if (kind == null && first) kind = AtStart.Where(row => row.Value.Contains(plain)).Select(row => row.Key).FirstOrDefault();
                if (kind != null) Add(kind);
                else if (i == 1 && plain.Length > 0 && !Drawing.Contains(plain)) Add(Command);
                // Sau một lần Enter trống có thể là tên lệnh mới
                start = text.Value.Length == 0;
            }
        }
    }
}
