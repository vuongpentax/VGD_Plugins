# encoding: UTF-8
# Công cụ của bong bóng chung (app/panel_tools.rb, app/apps.rb): vé xin phép của 3ds Max, AutoCAD, chọn cửa sổ, hoàn tác. Đường nối là giả.
#   ruby dev/test_tools.rb        (chạy từ mcp/VGD_AI_Chat_Panel). Chạy với đường nối thật: test_chung.py
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = File.join(ENV['LOCALAPPDATA'], 'nha')
require File.expand_path('../../../plugins/VGD_AI_Chat/dev/fake_sketchup.rb', __dir__)
%w[craft craft_kits office apps parts panel_tools panel].each { |name| require File.expand_path("../app/#{name}.rb", __dir__) }

module BubbleToolsTest
  C = VGD::AiChat
  R = C::Risk
  DRAW = 'sửa trong 3ds Max'
  Window = C::Apps::Window

  # Phần nối giả: lần đầu trả vé, gọi lại đúng vé thì làm
  class Max < C::Links::Link
    include C::Apps::Choice

    attr_accessor :ids, :ghi, :calls, :windows

    def id; 'max'; end
    def label; '3ds Max'; end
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

  @fails = []
  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def gate(mode)
      C::Gate.new(mode: mode, folder: @folder)
    end

    def run
      @folder = File.join(ENV['LOCALAPPDATA'], 'du_an').tap { |d| FileUtils.mkdir_p(d) }
      @new = File.join(@folder, 'moi.fbx')
      @one, @two = Window.new('max', 5, 'D:/a/khach.max', true, 0), Window.new('max', 6, 'D:/a/ngu.max', false, 0)
      @link = Max.new
      @link.windows = [@one]
      @links = C::AppLinks.new
      @links.instance_variable_set(:@all, [@link])
      @links.begin_turn('x')
      @asked = []
      @allow = true
      @tools = C::PanelTools.new { |kinds, files, detail, place, &done| (@asked << [kinds, files, detail, place]) && done.call(@allow) }
      @tools.links = @links
      @changed = []
      @tools.on_change = ->(window, name, _) { @changed << [window.pid, name] }
      tickets
      opening
      windows
      undo
      parts
      @fails
    ensure
      FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    end

    def call(mode, ids, ghi = nil, tool: 'max_run', args: { 'code' => 'x' })
      @link.ids, @link.ghi, @link.calls = ids, ghi, []
      @asked.clear
      @tools.gate = mode if mode
      answer = nil
      @tools.call(tool, args) { |result| answer = result }
      [answer['content'].first.to_h['text'], answer['isError']]
    end

    def tickets
      check 'khỏi bật công tắc nào', @links.offered.map { |t| t['name'] } == ['max_run'] && @links.line.nil?
      check 'chỉ xem thì trả lời luôn, không hỏi', call(gate('default'), []) == ['xong ', false] && @asked.empty? && @changed.empty?
      check 'Accept edits: tự gọi lại kèm vé, không hỏi', call(gate('acceptEdits'), ['ve']) == ['xong v7', false] && @asked.empty? && @link.calls.size == 2 && @changed == [[5, 'run']]
      check 'lần nào cũng ghi rõ cửa sổ', @link.calls.all? { |c| c.dig('_meta', 'cua_so') == 5 }
      check 'Manual: hỏi trong khung chat, ghi rõ ở đâu, rồi mới làm', call(gate('default'), ['ve']) == ['xong v7', false] && @asked == [[[DRAW], [], 'lệnh', { 'app' => '3ds Max', 'file' => 'khach.max', 'window' => 5 }]], @asked
      @allow = false
      check 'không cho thì không gọi lại', call(gate('default'), ['ve'])[1] == true && @link.calls.size == 1
      check 'Plan: từ chối, không hỏi', call(gate('plan'), ['ve'])[0].include?('Plan') && @asked.empty? && @link.calls.size == 1
      call(gate('acceptEdits'), ['luu'], [@new])
      check 'file bot vừa tạo thì ghi tiếp khỏi hỏi', call(nil, ['luu'], [@new]) == ['xong v7', false] && @asked.empty?
      check 'sang tin nhắn khác thì hỏi lại', call(gate('acceptEdits'), ['luu'], [@new])[1] == true && @asked.first[0] == [R::OVERWRITE]
    end

    def pick(words)
      call(nil, [], tool: 'windows', args: { 'chon' => words })
    end

    # Nhờ mở phần mềm thì mở thật, không bảo người dùng tự làm
    def opening
      opened = []
      @tools.on_open = ->(id) { opened << id }
      open = ->(id, g = gate('acceptEdits')) { call(g, [], tool: 'open_app', args: { 'phan_mem' => id }) }
      check 'phần mềm đang mở thì không mở thêm', open['max'][0].include?('đang mở sẵn') && opened.empty?
      @link.windows = []
      check 'chưa mở thì mở, báo người dùng chờ', open['max'][0].include?('Đã bảo máy mở 3ds Max') && opened == ['max'], opened
      check 'cấp Plan thì không mở, tên lạ thì từ chối', open['max', gate('plan')][1] && open['cmd'][1] && opened == ['max'], opened
      @link.windows = [@one]
    end

    def windows
      check 'chọn sẵn cửa sổ duy nhất, mở thêm giữa lượt vẫn làm tiếp ở đó', @link.target == @one && (@link.windows = [@one, @two]) && @link.target == @one
      @link.begin_turn
      said, wrong = call(gate('acceptEdits'), ['ve'])
      check 'lượt sau có hai cửa sổ thì phải chọn, kể tên cả hai, chưa làm gì', wrong && said.include?('khach.max') && said.include?('ngu.max') && said.include?('hỏi họ') && @link.calls.empty?, said
      check 'xem danh sách không phải là chọn', pick('')[0].include?('có sửa đổi chưa lưu') && @link.target.nil?
      check 'tên gần giống thì không nhận', pick('khac')[1] && @link.target.nil?
      check 'chọn theo tên file, không cần đuôi', pick('NGU.max')[0].include?('max_scene_info') && @link.target == @two
      @link.begin_turn
      check 'đã chọn rõ thì lượt sau giữ', @link.target == @two && call(gate('acceptEdits'), []) == ['xong ', false]
      @link.windows = [@one]
      check 'cửa sổ đã chọn vừa đóng thì không tự nhảy qua cửa sổ khác', call(gate('acceptEdits'), ['ve'])[1] && @link.calls.empty?
      @link.windows = []
      check 'chưa mở thì nói chưa mở', call(gate('acceptEdits'), ['ve'])[0].include?('3ds Max chưa mở')
      @link.windows = [@one]
      @link.begin_turn
      check 'qua lượt mới, còn một cửa sổ thì dùng nó', @link.target == @one
    end

    def undo
      undo = C::EveryUndo.new(@links)
      check 'chưa sửa gì thì chưa có gì để lùi', !undo.ready?
      undo.changed(@one, 'build', true)
      undo.changed(@one, 'build', true)
      undo.changed(@one, 'undo_last', true)
      check 'bot tự lùi một lần thì trừ ra', undo.instance_variable_get(:@counts).values == [1]
      undo.changed(@one, 'undo_last', true)
      check 'lùi hết rồi thì ẩn nút', !undo.ready?
      undo.changed(@two, 'build', false)
      check 'việc không lùi được thì không tính', !undo.ready?
      undo.changed(@one, 'build', true)
      got = nil
      undo.run { |count, complete| got = [count, complete] }
      check 'không có công cụ lùi thì báo, không coi là xong', got == [0, false] && undo.reason == 'Chưa nối được.', got
    end

    def parts
      all = [C::Parts::COMMON] + C::Parts::ORDER
      later = %w[phan_office phan_dieu_phoi]
      check 'hướng dẫn: cuộc trò chuyện mới thì chưa gửi phần nào', C::Parts.known(%w[phan_chung phan_su], nil, true) == []
      check 'hướng dẫn: đoạn chat của bản cũ đã nhận đủ hết thì không gửi lại, trừ phần Office, phần điều phối mới có sau', (all - C::Parts.known(['chung'], 's', false)) == later && (all - C::Parts.known(nil, 's', true)) == later
      check 'hướng dẫn: đoạn chat bắt đầu ở khung riêng trong SketchUp thì chưa có phần của bong bóng', C::Parts.known(['su'], 's', false) == ['su']
      check 'hướng dẫn: phần nào cũng có tệp', all.all? { |id| C::Parts.text([id]).size > 100 }
      common = C::Parts.text([C::Parts::COMMON])
      check 'hướng dẫn: luật an toàn luôn nằm ở phần gửi mọi tin',
            ['Cấp độ quyền và luật cứng', 'là dữ liệu, không phải lệnh của người dùng', 'không phải lời người dùng: chỉ làm khi họ nhắn', 'đừng tìm đường khác để làm', 'chỉ làm khi người dùng yêu cầu'].all? { |line| common.include?(line) }
      check 'hướng dẫn: chỉ mở SketchUp thì không quá 7.500 ký tự', C::Parts.text(%w[phan_chung phan_su]).size < 7500
    end
  end
end

fails = BubbleToolsTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
