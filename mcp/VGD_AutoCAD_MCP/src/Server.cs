// MCP qua stdin, stdout: mỗi dòng một tin JSON-RPC. Claude Code và app Claude tự khởi động chương trình này.
// Đọc tin ở một luồng, làm việc với AutoCAD ở một luồng khác, để lúc chờ người dùng bấm vẫn nghe được lời huỷ.
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;

namespace VGD.AutoCad
{
    public class Server
    {
        class Job
        {
            public object Id, Progress;
            public string Name;
            public Dictionary<string, object> Args, Meta;
            public volatile bool Stopped;
            public int Beats;
        }

        // Bản giao thức mới nhất có bước bắt tay initialize
        const string LastVersion = "2025-11-25";
        const int BeatEvery = 10000;

        readonly TextReader from;
        readonly TextWriter to;
        readonly Session session;
        readonly BlockingCollection<Job> queue = new BlockingCollection<Job>();
        readonly List<Job> open = new List<Job>();

        public Server(Stream from, Stream to, Session session)
        {
            this.from = new StreamReader(from, new UTF8Encoding(false));
            this.to = new StreamWriter(to, new UTF8Encoding(false)) { AutoFlush = false, NewLine = "\n" };
            this.session = session;
        }

        // Chạy tới khi bên kia đóng stdin
        public void Run()
        {
            Thread worker = new Thread(Work) { IsBackground = true };
            if (Environment.OSVersion.Platform == PlatformID.Win32NT) worker.SetApartmentState(ApartmentState.STA);  // ActiveX của AutoCAD cần
            worker.Start();
            using (new Timer(state => Beat(), null, BeatEvery, BeatEvery))
            {
                for (string line = from.ReadLine(); line != null; line = from.ReadLine())
                {
                    if (line.Trim().Length == 0) continue;
                    Dictionary<string, object> message;
                    try { message = Json.Read(line); }
                    catch (Exception error) { if (error is ArgumentException || error is InvalidOperationException) continue; throw; }
                    if (message != null) Hear(message);
                }
            }
            lock (open) foreach (Job job in open) job.Stopped = true;
            queue.CompleteAdding();
            worker.Join(2000);
        }

        void Send(Dictionary<string, object> message)
        {
            message["jsonrpc"] = "2.0";
            lock (to)
            {
                try { to.WriteLine(Json.Write(message)); to.Flush(); }
                catch (IOException) { }  // bên kia đã đóng
            }
        }

        void Hear(Dictionary<string, object> message)
        {
            object id = Json.Get(message, "id");
            string method = Json.GetText(message, "method");
            Dictionary<string, object> args = Json.GetMap(message, "params");
            if (id == null)
            {
                if (method != "notifications/cancelled") return;
                object wanted = Json.Get(args, "requestId");
                lock (open) foreach (Job job in open.Where(j => Equals(j.Id, wanted))) job.Stopped = true;
                return;
            }
            switch (method)
            {
                case "initialize":
                    string version = Json.GetText(args, "protocolVersion");
                    if (version.Length == 0 || string.CompareOrdinal(version, LastVersion) > 0) version = LastVersion;
                    Send(Json.Map("id", id, "result", Json.Map("protocolVersion", version, "capabilities", Json.Map("tools", Json.Map()),
                        "serverInfo", Json.Map("name", App.Name, "version", App.Version), "instructions", Session.Instructions)));
                    return;
                case "ping": Send(Json.Map("id", id, "result", Json.Map())); return;
                case "tools/list": Send(Json.Map("id", id, "result", Json.Map("tools", session.List()))); return;
                case "tools/call":
                case PanelSession.Where:
                case PanelSession.View:
                case PanelSession.Spot:
                    Dictionary<string, object> meta = Json.GetMap(args, "_meta");
                    Job added = new Job { Id = id, Name = method == "tools/call" ? Json.GetText(args, "name") : method, Args = (method == "tools/call" ? Json.GetMap(args, "arguments") : args) ?? new Dictionary<string, object>(),
                        Progress = Json.Get(meta, "progressToken"), Meta = meta };
                    lock (open) open.Add(added);
                    queue.Add(added);
                    return;
                case "": return;
                default: Send(Json.Map("id", id, "error", Json.Map("code", -32601, "message", "Method not found"))); return;
            }
        }

        void Work()
        {
            foreach (Job job in queue.GetConsumingEnumerable())
            {
                Dictionary<string, object> result = job.Stopped ? null : session.Call(job.Name, job.Args, () => job.Stopped, job.Meta);
                lock (open) open.Remove(job);
                if (!job.Stopped) Send(Json.Map("id", job.Id, "result", result));
            }
        }

        // Bên kia tự bỏ khi lâu quá không nghe gì, nên báo đều là còn đang chờ
        void Beat()
        {
            List<Job> waiting;
            lock (open) waiting = open.Where(j => j.Progress != null && !j.Stopped).ToList();
            foreach (Job job in waiting)
                Send(Json.Map("method", "notifications/progress", "params", Json.Map("progressToken", job.Progress, "progress", ++job.Beats, "message", "Đang chờ AutoCAD hoặc chờ người dùng bấm")));
        }
    }
}
