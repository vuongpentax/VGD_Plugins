# encoding: UTF-8
# Kiểm tra công cụ Megasu trong khung chat (megasu_tools.rb, desk.rb): cấp độ quyền, hỏi phép, hoàn tác, lệnh làm treo, chọn đúng cửa sổ.
#   ruby dev/test_megasu.rb        (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# megasu_mcp.exe ở đây là giả, viết theo lời mô tả 18 công cụ của bản 2.1.3: tên tham số là phỏng đoán. Đạt không có nghĩa là chạy được với Megasu thật.
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = File.join(ENV['LOCALAPPDATA'], 'nha')
require File.join(__dir__, 'fake_sketchup.rb')

class Numeric
  def to_mm
    self * 25.4
  end
end

module Megasu; end

# Chương trình MCP giả: sửa thẳng model giả, như Megasu thật sửa qua cửa sổ SketchUp
class MegasuGia
  class << self
    attr_accessor :heard, :last, :pid_key, :fail_window, :opened
  end
  self.heard = []
  self.pid_key = 'pid'
  self.opened = 0

  PROPS = { 'run_command' => { 'command' => { 'type' => 'string' }, 'params' => { 'type' => 'object' } }, 'build' => { 'objects' => { 'type' => 'array', 'title' => 'Objects' } }, 'measure_photo' => { 'path' => { 'type' => 'string' } } }.freeze
  NAMES = VGD::AiChat::MegasuTools::LOOKS + VGD::AiChat::MegasuTools::PICKS + VGD::AiChat::MegasuTools::EDITS + %w[run_command undo sketchup_windows]

  def initialize(file)
    @file = file
    @alive = true
    self.class.opened += 1
    self.class.last = self
  end

  def running?
    @alive
  end

  def close
    @alive = false
  end

  def write(text)
    message = JSON.parse(text)
    return unless message['id']

    result = message['method'] == 'tools/call' ? work(message['params']['name'], message['params']['arguments']) : answer(message['method'])
    File.open(@file, 'ab') { |f| f << "#{JSON.generate('jsonrpc' => '2.0', 'id' => message['id'], 'result' => result)}\n" }
  end

  def answer(method)
    return { 'instructions' => 'Gọi get_model trước.' } if method == 'initialize'

    windows = { 'sketchup_windows' => { self.class.pid_key => { 'type' => 'integer' } } }
    { 'tools' => NAMES.map { |name| { 'name' => name, 'description' => "Công cụ #{name}", 'inputSchema' => { '$schema' => 'x', 'type' => 'object', 'additionalProperties' => false, 'properties' => PROPS.merge(windows).fetch(name, {}), 'required' => name == 'run_command' ? ['command'] : [] } } } }
  end

  def said(words, bad = false)
    { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => bad }
  end

  def work(name, args)
    self.class.heard << [name, args]
    model = Sketchup.active_model
    case name
    when 'sketchup_windows' then said(self.class.fail_window ? 'no such window' : 'ok', self.class.fail_window == true)
    when 'build'
      return said('missing field `objects`', true) unless args['objects']

      args['objects'].each { |one| model.start_operation('Megasu', true) && model.entities.add_item(one) && model.commit_operation }
      said('{"model_changed":true}')
    when 'run_command' then model.entities.add_item(args['command']) if args['command'] == 'thicken'
                            said('{"model_changed":true}')
    when 'view' then { 'content' => [{ 'type' => 'image', 'mimeType' => 'image/png', 'data' => 'QQ==' }] }
    else said("xong #{name}")
    end
  end
end

module AiChatMegasuTest
  C = VGD::AiChat
  R = C::Risk
  @fails = []
  @turn = 0

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def desk
      C::Desk.current
    end

    def model(path)
      Sketchup::Model.new(path).tap do |m|
        m.listener = lambda do |what|
          C::Pins.refresh
          [C::Outside.current, desk].each { |door| door.model_changed(what, m) }
        end
      end
    end

    def send_to(method, params = {})
      relay = C::Relay.new(desk.port, desk.key, 'p1', method, params)
      800.times do
        relay.tick
        return relay.answer if relay.answer

        desk.send(:tick)
        UI.timer&.call
        sleep 0.001
      end
      raise "#{method} không trả lời"
    end

    def new_turn(level = 'acceptEdits', words = '')
      @turn += 1
      @info = { 'so' => "l#{@turn}", 'cap' => level, 'thu_muc' => @folder, 'loi' => words, 'luu' => false }
      tool('model_info')
      MegasuGia.heard.clear
    end

    def tool(name, args = {})
      send_to('tools/call', { 'name' => name, 'arguments' => args, '_meta' => { 'luot' => @info } })
    end

    def megasu(name, args = {})
      tool('megasu', 'cong_cu' => name, 'tham_so' => JSON.generate(args))
    end

    def words(result)
      result['content'].map { |part| part['text'] }.join(' | ')
    end

    def asked(result)
      result.dig('_meta', 'hoi')
    end

    def answer(result, allowed)
      send_to('vgd/tra_loi', 'so' => asked(result)['so'], 'duoc' => allowed, 'lai' => false)
    end

    def names
      Sketchup.active_model.entities.map(&:name)
    end

    def heard
      MegasuGia.heard.map(&:first) - ['sketchup_windows']
    end

    def run
      @folder = File.join(ENV['LOCALAPPDATA'], 'du an').tap { |d| FileUtils.mkdir_p(d) }
      Sketchup.active_model = model("#{@folder}/tu.skp")
      FileUtils.mkdir_p(C::Peer.folder)
      File.write(C::Peer.window_program, '')
      C::Peer.define_singleton_method(:panel?) { |*| true }
      desk.start
      offered
      looking
      levels
      commands
      undoing
      trouble
      desk.shutdown
      check 'đóng SketchUp thì tắt chương trình của Megasu', !MegasuGia.last.running?
      @fails
    ensure
      FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    end

    def offered
      list = -> { send_to('tools/list')['tools'] }
      check 'chưa có megasu_mcp.exe thì không đưa công cụ', (list.call.map { |t| t['name'] } & %w[megasu megasu_doc]).empty?
      exe = "#{ENV['LOCALAPPDATA']}/Megasu/mcp/megasu_mcp.exe"
      FileUtils.mkdir_p(File.dirname(exe))
      File.write(exe, '')
      C::MegasuTools::Program.define_method(:launch) { |file| MegasuGia.new(file) }
      mine = list.call.select { |t| t['name'].start_with?('megasu') }
      size = JSON.generate(mine).size
      check 'có rồi thì chỉ thêm hai công cụ, dưới 1.800 ký tự', mine.size == 2 && size < 1800, size
      puts "     hai công cụ Megasu nặng #{size} ký tự mỗi tin"
      check 'Claude bên ngoài không được đưa', C::Outside.current.tools.none? { |t| t['name'].start_with?('megasu') }
      check 'chưa gọi thì chưa mở chương trình', MegasuGia.opened.zero?
    end

    def looking
      @info = { 'so' => 'l0', 'cap' => 'plan', 'thu_muc' => @folder, 'loi' => '', 'luu' => false }
      check 'chưa xem model thì chưa được đụng', words(megasu('get_model')).include?('Gọi model_info')
      new_turn('plan')
      check 'xem được ở cấp Plan', words(megasu('get_model')).include?('xong get_model') && heard == ['get_model']
      check 'đã chỉ cho Megasu đúng cửa sổ này', MegasuGia.heard.first == ['sketchup_windows', { 'pid' => Process.pid }], MegasuGia.heard
      doc = words(tool('megasu_doc', 'ten' => ['run_command']))
      check 'xem cách dùng: có tham số thật, bỏ phần thừa', doc.include?('"command"') && !doc.include?('$schema') && !doc.include?('get_model'), doc
      all = words(tool('megasu_doc'))
      check 'danh sách kèm lời dẫn của Megasu, không có undo', all.include?('describe_types') && all.include?('Gọi get_model trước') && !all.include?('undo') && !all.include?('sketchup_windows'), all
      check 'ảnh đi qua được', megasu('view')['content'].any? { |part| part['type'] == 'image' }
      check 'vẫn dùng một chương trình', MegasuGia.opened == 1
    end

    def levels
      new_turn('plan')
      blocked = [['select_objects', {}], ['build', { 'objects' => ['a'] }], ['delete_objects', {}], ['run_command', { 'command' => 'thicken' }], ['view', { 'path' => "#{@folder}/anh.png" }]]
      loose = blocked.reject { |name, args| words(megasu(name, args)).include?('Plan') }
      check 'Plan: chọn, vẽ, sửa, xoá, chạy lệnh, ghi ảnh ra file đều từ chối', loose.empty? && heard.empty? && names.empty?, loose
      new_turn('default')
      result = megasu('build', 'objects' => ['tường'])
      check 'Manual: vẽ thì hỏi, câu hỏi có nội dung', asked(result)['viec'] == [R::DRAW] && asked(result)['chi_tiet'].include?('tường') && names.empty?, result
      check 'không cho thì thôi', answer(result, false)['isError'] && names.empty? && heard.empty?
      check 'cho thì vẽ', !answer(megasu('build', 'objects' => ['tường']), true)['isError'] && names == ['tường']
      check 'Manual: chọn món thì không hỏi', asked(megasu('select_objects')).nil? && heard.last == 'select_objects'
      new_turn
      result = megasu('build', 'objects' => ['cửa'])
      check 'Accept edits: vẽ luôn, nút hoàn tác biết, đếm được', asked(result).nil? && names.last == 'cửa' && result.dig('_meta', 'hoan_tac') == true && words(result).include?('đối tượng cấp ngoài 1 thành 2') && words(result).include?('1 thao tác'), result
      check 'có sao lưu trước khi sửa', Dir.glob("#{C::Store.root}/sao_luu/**/*.skp").any?
      own = "#{C::Store.root}/settings.json"
      loose = C::Gate::MODES.map(&:first).reject { |mode| new_turn(mode); megasu('measure_photo', 'path' => own)['isError'] && megasu('build', 'objects' => [own])['isError'] && heard.empty? }
      check 'không cấp nào đưa file của khung chat cho Megasu', loose.empty?, loose
    end

    def commands
      new_turn('bypassPermissions')
      result = megasu('run_command', 'command' => 'export_tags')
      check 'lệnh ngoài danh sách: Bypass cũng hỏi như khi gọi bằng Ruby', asked(result)['viec'] == [R::PLUGIN] && heard.empty?, result
      check 'cho thì chạy', !answer(result, true)['isError'] && heard == ['run_command']
      check 'lệnh vẽ thì chạy luôn', asked(megasu('run_command', 'command' => 'thicken')).nil? && names.last == 'thicken'
      check 'không đọc ra mã lệnh thì hỏi', asked(megasu('run_command', 'lenh' => 'thicken'))['viec'] == [R::PLUGIN]
      check 'có đường dẫn file thì hỏi, kèm tên file', asked(megasu('build', 'objects' => ['a'], 'path' => "#{@folder}/ra.dwg"))['tep'].join.include?('ra.dwg')
      loose = C::Gate::MODES.map(&:first).reject { |mode| new_turn(mode); r = megasu('run_command', 'command' => 'quick_purge'); r['isError'] && asked(r).nil? && heard.empty? }
      check 'quick_purge: không cấp nào chạy, không hỏi', loose.empty?, loose
      new_turn(C::FullAccess::MODE)
      File.write("#{@folder}/tu.skp", 'cũ')
      result = megasu('run_command', 'command' => 'export_tags')
      check 'Toàn quyền: không hỏi, cất bản cũ của file đang mở trước', asked(result).nil? && heard == ['run_command'] && C::Stash.respond_to?(:keep) && Dir.glob("#{C::Store.root}/**/*").any? { |f| File.file?(f) && File.binread(f) == 'cũ'.b }, result
    end

    def undoing
      Sketchup.active_model = model("#{@folder}/lui.skp")
      Sketchup.active_model.add('có sẵn')
      new_turn
      megasu('build', 'objects' => %w[a b c])
      result = send_to('vgd/hoan_tac', {})
      check 'nút hoàn tác lùi hết ba thao tác của một lần gọi', result.dig('_meta', 'buoc') == 4 && names == ['có sẵn'], [names, result, Sketchup.active_model.log]
      new_turn
      megasu('build', 'objects' => ['a'])
      megasu('build', 'objects' => %w[b c])
      result = tool('undo_last')
      check 'undo_last lùi đúng lần gọi gần nhất', !result['isError'] && names == ['có sẵn', 'a'], [names, result]
      check 'lùi tiếp lần trước nữa', !tool('undo_last')['isError'] && names == ['có sẵn'], names
      check 'hết phần của mình thì từ chối, không lùi lố', tool('undo_last')['isError'] && names == ['có sẵn']
      megasu('build', 'objects' => ['a'])
      Sketchup.active_model.add('tay')
      check 'người dùng vẽ xen vào thì bot không tự lùi, nút hoàn tác hỏi lại', tool('undo_last')['isError'] && names == ['có sẵn', 'a', 'tay'] && send_to('vgd/hoan_tac', {}).dig('_meta', 'khac') == 1
      send_to('vgd/hoan_tac', 'chac' => true)
      check 'đồng ý thì lùi hết phần của lượt', names == ['có sẵn'], names

      new_turn
      steps = -> { Sketchup.active_model.instance_variable_get(:@stack).size }
      before = steps.call
      3.times { megasu('edit_objects') }
      result = megasu('edit_objects')
      check 'lệnh không đổi gì (Megasu vẫn báo model_changed): nói rõ, chỉ để lại một bước Undo trống', steps.call == before + 1 && words(result).include?('số đối tượng không đổi; không có thao tác nào'), [steps.call - before, result]
      megasu('build', 'objects' => ['d'])
      check 'sau đó vẽ thì vẫn lùi đúng', !tool('undo_last')['isError'] && names == ['có sẵn'], names
      new_turn
      tool('run_ruby', 'code' => "m = Sketchup.active_model; m.start_operation('Vẽ', true); m.entities.add_item('r'); m.commit_operation")
      megasu('build', 'objects' => ['e'])
      check 'xen kẽ với run_ruby vẫn lùi từng lần', !tool('undo_last')['isError'] && names == ['có sẵn', 'r'] && !tool('undo_last')['isError'] && names == ['có sẵn'], names
      megasu('build', 'objects' => %w[g h])
      Sketchup.undo
      send_to('vgd/xong', 'so' => @info['so'])
      new_turn
      check 'người dùng tự Ctrl+Z một bước thì bot không lùi thêm', tool('undo_last')['isError'] && names == ['có sẵn', 'g'], names
    end

    def trouble
      new_turn
      check 'sai tham số thì kèm luôn cách dùng', words(megasu('build', {})).include?('Cách dùng build')
      check 'tham_so không phải JSON thì nói rõ', words(tool('megasu', 'cong_cu' => 'build', 'tham_so' => '{x')).include?('object JSON')
      check 'undo, sketchup_windows của Megasu: không cho bot gọi', %w[undo sketchup_windows].all? { |name| words(megasu(name)).include?('undo_last') } && heard == ['build']
      MegasuGia.last.close
      result = megasu('get_model')
      check 'chương trình tắt giữa chừng thì mở lại', !result['isError'] && MegasuGia.opened == 2, result
      MegasuGia.last.close
      MegasuGia.fail_window = true
      check 'không chỉ được đúng cửa sổ thì không làm gì', megasu('build', 'objects' => ['z'])['isError'] && !names.include?('z')
      MegasuGia.fail_window = false
      MegasuGia.last.close
      MegasuGia.pid_key = 'title'
      check 'bản không chọn được theo số tiến trình: chỉ một cửa sổ thì làm', !megasu('get_model')['isError']
      MegasuGia.last.close
      others = C::Windows.instance_method(:others)
      C::Windows.define_method(:others) { [1] }
      check 'mở nhiều cửa sổ thì từ chối, không đoán', words(megasu('get_model')).include?('nhiều cửa sổ')
      C::Windows.define_method(:others, others)
      megasu('get_model')
      UI.late.to_a.last&.call
      check 'nghỉ lâu thì tắt chương trình', !MegasuGia.last.running?
    end
  end
end

fails = AiChatMegasuTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
