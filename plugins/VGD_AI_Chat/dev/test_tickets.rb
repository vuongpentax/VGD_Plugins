# encoding: UTF-8
# Kiểm tra vé xin phép: khung chat nằm trong 3ds Max, AutoCAD tự xét cấp độ quyền và luật cứng (gate.rb linked, tools.rb at_home).
#   ruby dev/test_tickets.rb        (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = File.join(ENV['LOCALAPPDATA'], 'nha')
require File.join(__dir__, 'fake_sketchup.rb')

module AiChatTicketTest
  C = VGD::AiChat
  R = C::Risk
  DRAW = 'sửa trong 3ds Max'
  @fails = []

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def gate(mode, text = '', save_open: false)
      @noted = []
      C::Gate.new(mode: mode, folder: @folder, text: text, save_open: -> { save_open }) { |what, file| @noted << [what, File.basename(file)] }
    end

    def ticket(ids, more = {})
      { 've' => 'v1', 'viec' => ids, 'xoa' => [], 'ghi_de' => [], 'ro' => true, 'chi_tep' => false, 'tep' => @open, 'chua_luu' => false, 'chi_tiet' => 'code' }.merge(more)
    end

    # nil là chạy luôn, :refuse là từ chối, còn lại là các loại việc phải hỏi
    def asks(mode, ids, more = {}, text = '', **options)
      verdict = gate(mode, text, **options).linked('max', ticket(ids, more))
      { run: nil, refuse: :refuse, ask: verdict.kinds }[verdict.answer]
    end

    def run
      @folder = File.join(ENV['LOCALAPPDATA'], 'du_an').tap { |d| FileUtils.mkdir_p(d) }
      @open, @old, @far = File.join(@folder, 'canh.max'), File.join(@folder, 'cu.max'), File.join(ENV['LOCALAPPDATA'], 'noi_khac', 'x.fbx')
      @new = File.join(@folder, 'moi.fbx')
      [@open, @old].each { |f| File.write(f, 'x') }
      levels
      files
      asked_for
      calls
      @fails
    ensure
      FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    end

    def levels
      check 'vẽ, sửa: Manual hỏi, Accept edits, Auto, Bypass tự làm, Plan từ chối', %w[default acceptEdits auto bypassPermissions plan].map { |m| asks(m, ['ve']) } == [[DRAW], nil, nil, nil, :refuse]
      check 'chạy chương trình: chỉ Bypass không hỏi', %w[default acceptEdits auto bypassPermissions].map { |m| asks(m, ['chay']) } == [[R::RUN], [R::RUN], [R::RUN], nil]
      check 'lệnh chưa rõ, gọi ra ngoài: cấp nào cũng hỏi', %w[acceptEdits auto bypassPermissions].all? { |m| asks(m, %w[lenh thap]) == [R::COMMAND, R::LOWLEVEL] }
      check 'loại việc lạ thì cũng hỏi', asks('bypassPermissions', ['la']) == [R::COMMAND]
      check 'mở file khác khi chưa lưu: cấp nào cũng hỏi; đã lưu rồi thì Bypass khỏi hỏi', asks('bypassPermissions', ['canh'], { 'chua_luu' => true }) == [R::CLOSE] && asks('bypassPermissions', ['canh']).nil? && asks('acceptEdits', ['canh']) == [R::MODEL]
      check 'đổi cài đặt: Auto vẫn hỏi', asks('auto', ['cai']) == [R::APP_SETTINGS]
    end

    def files
      check 'lưu đè file đang có: cấp nào cũng hỏi', %w[acceptEdits auto bypassPermissions].all? { |m| asks(m, ['luu'], { 'ghi_de' => [@old] }) == [R::OVERWRITE] }
      check 'xuất file mới trong thư mục dự án: tự làm', asks('acceptEdits', ['luu'], { 'ghi_de' => [@new] }).nil?
      check 'xuất ra ngoài thư mục dự án: Accept edits hỏi, Auto tự làm', asks('acceptEdits', ['luu'], { 'ghi_de' => [@far] }) == [R::OUTSIDE] && asks('auto', ['luu'], { 'ghi_de' => [@far] }).nil?
      check 'Manual thì file mới cũng hỏi', asks('default', ['luu'], { 'ghi_de' => [@new] }) == [R::SAVE]
      check 'xoá file: cấp nào cũng hỏi', asks('bypassPermissions', ['xoa'], { 'xoa' => [@old] }) == [R::DELETE]
      check 'trong lệnh có đường dẫn chưa khai thì hỏi, dù ở Bypass', asks('bypassPermissions', ['ghi'], { 'ghi_de' => [@new], 'ro' => false }) == [R::WRITE] && asks('bypassPermissions', ['luu'], { 'ghi_de' => [@new], 'ro' => false }) == [R::SAVE]
      verdict = gate('acceptEdits').linked('max', ticket(['xoa'], 'xoa' => [@old]))
      check 'câu hỏi có tên file', verdict.files == [@old]
    end

    def asked_for
      check 'tin nhắn nói rõ tên file cần xoá thì khỏi hỏi, có ghi lại', asks('acceptEdits', ['xoa'], { 'xoa' => [@old] }, 'xoá file cu.max đi').nil? && @noted == [[:delete, 'cu.max']]
      check 'nói file khác thì vẫn hỏi', asks('acceptEdits', ['xoa'], { 'xoa' => [@old] }, 'xoá file khac.max đi') == [R::DELETE]
      check 'nhờ lưu thì lưu đúng file đang mở, khỏi hỏi', asks('acceptEdits', ['luu'], { 'ghi_de' => [@open] }, 'lưu lại đi').nil?
      check 'nhờ lưu mà bot ghi đè file khác thì hỏi', asks('acceptEdits', ['luu'], { 'ghi_de' => [@old] }, 'lưu lại đi') == [R::OVERWRITE]
      check 'Manual: lệnh chỉ làm đúng việc đã nhờ thì khỏi hỏi, có làm thêm việc khác thì hỏi', asks('default', ['luu'], { 'ghi_de' => [@open], 'chi_tep' => true }, 'lưu file').nil? && !asks('default', ['luu'], { 'ghi_de' => [@open] }, 'lưu file').nil?
      check 'nhờ rồi mà đường dẫn không rõ thì vẫn hỏi', asks('acceptEdits', ['xoa'], { 'xoa' => [@old], 'ro' => false }, 'xoá file cu.max đi') == [R::DELETE]
      check 'bật ô "Được lưu file đang mở": lưu đúng chỗ cũ khỏi hỏi, việc khác vẫn hỏi', asks('acceptEdits', ['luu'], { 'ghi_de' => [@open] }, save_open: true).nil? && @noted == [[:save, 'canh.max']] &&
                                                                                    asks('acceptEdits', ['luu'], { 'ghi_de' => [@old] }, save_open: true) == [R::OVERWRITE] && asks('acceptEdits', %w[ghi luu], { 'ghi_de' => [@open] }, save_open: true) == [R::OVERWRITE]
      check 'không tắt được luật cứng với thư mục dự án', asks('bypassPermissions', ['xoa'], { 'xoa' => [@folder] }, "xoá thư mục #{@folder}") == [R::DELETE]
    end

    # Phần nối giả: lần đầu trả vé, gọi lại đúng vé thì làm
    class Home < C::Links::Link
      attr_accessor :ids, :ghi, :calls, :late

      def id; 'max'; end
      def label; '3ds Max'; end
      def home?; true; end
      def problem; end
      def free?; end
      def close; end
      def drop(_job); end
      def tools; [{ 'name' => 'run', 'description' => 'x', 'inputSchema' => { 'type' => 'object', 'properties' => { 'code' => { 'type' => 'string' } } } }]; end

      def start(job, method, params, _session)
        (@calls ||= []) << params
        given = params.dig('_meta', C::Links::TICKET)
        job.id = if method == 'tools/list' then { 'tools' => tools }
                 elsif given || ids.empty?
                   ghi.to_a.each { |f| File.write(f, 'moi') } if given
                   { 'content' => [{ 'type' => 'text', 'text' => "xong #{given}" }], 'isError' => false }
                 else
                   { 'content' => [], 'isError' => false, '_meta' => { C::Links::TICKET => { 've' => 'v7', 'viec' => ids, 'xoa' => [], 'ghi_de' => ghi.to_a, 'ro' => true, 'tep' => '', 'chi_tiet' => 'lệnh' } } }
                 end
      end

      def tick(job); job.id; end
    end

    def calls
      link = Home.new
      asked = []
      allow = true
      tools = C::Tools.new { |kinds, files, detail, &done| (asked << [kinds, files, detail]) && done.call(allow) }
      links = C::Links.new([link])
      links.begin_turn('x')
      tools.links = links
      changed = []
      tools.changed_there = ->(l, name, _) { changed << [l.id, name] }
      call = lambda do |mode, ids, ghi = nil|
        link.ids, link.ghi, link.calls = ids, ghi, []
        asked.clear
        tools.gate = @gate = mode if mode
        answer = nil
        tools.call('max_run', 'code' => 'x') { |result| answer = result }
        [answer['content'].first.to_h['text'], answer['isError']]
      end
      check 'công cụ ở nhà không cần công tắc, không hiện trong mục Kết nối', links.offered.map { |t| t['name'] } == ['max_run'] && links.value.empty? && links.line.nil?
      check 'chỉ xem thì trả lời luôn, không hỏi', call[gate('default'), []] == ['xong ', false] && asked.empty? && changed.empty?
      check 'Accept edits: tự gọi lại kèm vé, không hỏi', call[gate('acceptEdits'), ['ve']] == ['xong v7', false] && asked.empty? && link.calls.size == 2 && changed == [%w[max run]]
      check 'Manual: hỏi trong khung chat rồi mới làm', call[gate('default'), ['ve']] == ['xong v7', false] && asked == [[[DRAW], [], 'lệnh']]
      allow = false
      check 'không cho thì không gọi lại', call[gate('default'), ['ve']][1] == true && link.calls.size == 1
      check 'Plan: từ chối, không hỏi', call[gate('plan'), ['ve']][0].include?('Plan') && asked.empty? && link.calls.size == 1
      call[gate('acceptEdits'), ['luu'], [@new]]
      check 'file bot vừa tạo thì ghi tiếp khỏi hỏi', call[nil, ['luu'], [@new]] == ['xong v7', false] && asked.empty?
      check 'sang tin nhắn khác thì hỏi lại', call[gate('acceptEdits'), ['luu'], [@new]][1] == true && asked.first[0] == [R::OVERWRITE]
    end
  end
end

fails = AiChatTicketTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
