# encoding: UTF-8
# Kiểm tra chỗ SketchUp nhận việc từ bong bóng chung (desk.rb): chỉ nhận đúng chương trình, xét quyền như khung chat riêng, câu hỏi về bong bóng, hoàn tác.
#   ruby dev/test_desk.rb        (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Kết nối là socket thật trên máy này; SketchUp và bong bóng là giả. Bong bóng thật: mcp/VGD_AI_Chat_Panel/dev/test_chung.py.
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = File.join(ENV['LOCALAPPDATA'], 'nha')
require File.join(__dir__, 'fake_sketchup.rb')

module VGD
  module AiChat
    class << self
      attr_accessor :current_chat
    end
  end
end

module AiChatDeskTest
  C = VGD::AiChat
  R = C::Risk
  ADD = "m = Sketchup.active_model; m.start_operation('Vẽ', true); m.entities.add_item('%s'); m.commit_operation"
  @fails = []
  @turn = 0
  @level = 'acceptEdits'

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def desk
      C::Desk.current
    end

    def model(path)
      Sketchup::Model.new(path).tap { |m| m.listener = ->(what) { desk.model_changed(what, m) } }
    end

    def file
      File.join(C::Store.root, C::Links::KEYS, "#{Process.pid}.json")
    end

    def send_to(method, params = {}, session: 'p1', key: desk.key, **more)
      relay = C::Relay.new(desk.port, key, session, method, params.merge(more))
      500.times do
        relay.tick
        return relay.answer if relay.answer

        desk.send(:tick)
        sleep 0.001
      end
      raise "#{method} không trả lời"
    end

    def new_turn(words = '', level = @level)
      @turn += 1
      @level = level
      @info = { 'so' => "l#{@turn}", 'cap' => level, 'thu_muc' => @folder, 'loi' => words, 'luu' => false }
    end

    def tool(name, args = {}, **more)
      send_to('tools/call', { 'name' => name, 'arguments' => args, '_meta' => { 'luot' => @info } }, **more)
    end

    def ruby(code, **args)
      tool('run_ruby', { 'code' => code }.merge(args.transform_keys(&:to_s)))
    end

    def words(result)
      result['content'].map { |part| part['text'] }.join(' | ')
    end

    def asked(result)
      result.dig('_meta', 'hoi')
    end

    def answer(result, allowed, again = false)
      send_to('vgd/tra_loi', 'so' => asked(result)['so'], 'duoc' => allowed, 'lai' => again)
    end

    def names
      Sketchup.active_model.entities.map(&:name)
    end

    def run
      @folder = File.join(ENV['LOCALAPPDATA'], 'du an').tap { |d| FileUtils.mkdir_p(d) }
      Sketchup.active_model = model("#{@folder}/tu.skp")
      installing
      strangers
      look_first
      levels
      asking
      files
      undoing
      other_file
      quitting
      @fails
    ensure
      FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    end

    def installing
      desk.start
      check 'chưa cài bong bóng thì không mở cổng', desk.port.nil? && !File.exist?(file)
      FileUtils.mkdir_p(C::Peer.folder)
      File.write(C::Peer.window_program, '')
      desk.start
      now = JSON.parse(File.read(file, encoding: 'UTF-8'))
      check 'cài rồi thì mở cổng, ghi file đang mở để bong bóng tìm ra', now['port'] == desk.port && now['tep'] == "#{@folder}/tu.skp".tr('\\', '/') && now['key'] =~ /\A\h{64}\z/, now
      gate = C::Gate.new(mode: 'bypassPermissions', folder: @folder)
      check 'bot không được đọc tệp có khoá đó', gate.native('Read', 'file_path' => file).answer == :refuse && gate.native('Bash', 'command' => "type #{file}").answer == :refuse
    end

    def strangers
      good = C::Peer.panel?(TCPSocket.new('127.0.0.1', desk.port), desk.port)
      check 'chương trình khác thì từ chối dù đúng khoá', good == false && words(send_to('tools/list', {})).include?('ngắt giữa chừng')
      C::Peer.define_singleton_method(:panel?) { |*| true }
      check 'đúng chương trình mà sai khoá cũng không', words(send_to('tools/list', {}, key: 'x' * 64)).include?('khoá')
      list = send_to('tools/list', {})['tools'].map { |t| t['name'] }
      check 'đủ công cụ dựng hình, không có phần của khung chat', (%w[model_info build modify run_ruby undo_last read_pins] - list).empty? && (list & %w[user_file suggest_rule read_skill approve guide windows]).empty?, list
    end

    def look_first
      new_turn
      check 'chưa xem model thì chưa được đụng', words(ruby(format(ADD, 'a'))).include?('Gọi model_info') && names.empty?
      check 'xem rồi thì nói đang mở file nào', words(tool('model_info')).include?('SketchUp đang mở: tu.skp')
      check 'khoá không lọt ra qua lệnh Ruby', ruby("File.read(#{file.inspect})")['isError'] && !words(ruby("File.read(#{file.inspect})")).include?(desk.key)
      check 'thiếu thông tin lượt thì không làm', send_to('tools/call', 'name' => 'model_info', 'arguments' => {})['isError']
    end

    def levels
      result = ruby(format(ADD, 'một'))
      check 'Accept edits: vẽ luôn, báo là lùi được', names == ['một'] && asked(result).nil? && result.dig('_meta', 'hoan_tac') == true, result
      new_turn('', 'plan')
      check 'Plan: từ chối', words(ruby(format(ADD, 'x'))).include?('Plan') && names == ['một']
      new_turn('', 'default')
      result = tool('model_info')
      check 'lượt mới chưa sửa gì thì chưa có gì để lùi', result.dig('_meta', 'hoan_tac') == false
    end

    def asking
      result = ruby(format(ADD, 'hai'))
      question = asked(result)
      check 'Manual: trả câu hỏi về bong bóng, chưa vẽ', question['viec'] == [R::DRAW] && question['chi_tiet'].include?('add_item') && names == ['một'], result
      check 'không cho thì thôi', answer(result, false)['isError'] && names == ['một']
      check 'câu hỏi chỉ trả lời được một lần', words(send_to('vgd/tra_loi', 'so' => question['so'], 'duoc' => true)).include?('không còn') && names == ['một']
      done = answer(ruby(format(ADD, 'hai')), true)
      check 'cho thì vẽ', !done['isError'] && names == %w[một hai] && done.dig('_meta', 'hoan_tac') == true, done
      old = ruby(format(ADD, 'ba'))
      new_turn
      tool('model_info')
      check 'qua lượt khác thì câu hỏi cũ hết hiệu lực', words(answer(old, true)).include?('không còn') && names == %w[một hai]
    end

    def files
      old = File.join(@folder, 'cu.txt')
      File.write(old, 'x')
      delete = -> { ruby("File.delete(#{old.inspect})", xoa: [old]) }
      new_turn('dọn giúp anh', 'bypassPermissions')
      result = delete.call
      check 'xoá file: cấp nào cũng hỏi, có tên file', asked(result)['viec'] == [R::DELETE] && asked(result)['tep'].join.include?('cu.txt') && File.exist?(old), result
      new_turn('xoá file cu.txt đi', 'acceptEdits')
      result = delete.call
      check 'chính người dùng nhờ trong bong bóng thì khỏi hỏi, có ghi vào đoạn chat', asked(result).nil? && !File.exist?(old) && result.dig('_meta', 'ghi').any? { |line| line.include?('theo tin nhắn vừa gửi') }, result
    end

    def undoing
      new_turn
      ruby(format(ADD, 'ba'))
      ruby(format(ADD, 'bốn'))
      result = send_to('vgd/hoan_tac', {})
      check 'hoàn tác cả lượt', names == %w[một hai] && result.dig('_meta', 'buoc') == 2, result
      check 'hết rồi thì nói', send_to('vgd/hoan_tac', {})['isError']
      new_turn
      ruby(format(ADD, 'ba'))
      Sketchup.active_model.add('tự vẽ')
      result = send_to('vgd/hoan_tac', {})
      check 'có thao tác của người dùng xen vào thì hỏi lại đã', result.dig('_meta', 'khac') == 1 && names == ['một', 'hai', 'ba', 'tự vẽ'], result
      check 'người dùng vẫn muốn thì lùi', send_to('vgd/hoan_tac', 'chac' => true).dig('_meta', 'buoc') == 2 && names == %w[một hai]
      ruby(format(ADD, 'ba'))
      send_to('vgd/xong', 'so' => @info['so'])
      Sketchup.active_model.add('tự thêm')
      new_turn
      check 'lượt sau bot biết người dùng vừa tự sửa', words(tool('model_info')).include?('Người dùng vừa tự sửa: thêm')
      check 'và chỉ nhắc một lần', !words(tool('model_info')).include?('vừa tự sửa')
    end

    def other_file
      first = Sketchup.active_model
      Sketchup.active_model = other = model("#{@folder}/bep.skp")
      check 'đổi file thì phải xem lại, không sửa nhầm', words(ruby(format(ADD, 'x'))).include?('đang mở bep.skp') && other.entities.empty?
      tool('model_info')
      ruby(format(ADD, 'x'))
      check 'xem lại rồi thì làm ở file mới', other.entities.map(&:name) == ['x']
      check 'cuộc trò chuyện khác thì cũng phải xem', words(tool('run_ruby', { 'code' => format(ADD, 'y') }, session: 'p2')).include?('Gọi model_info')
      Sketchup.active_model = first
      busy = Object.new.tap { |chat| chat.define_singleton_method(:working?) { true } }
      C.current_chat = busy
      check 'khung chat riêng đang làm thì chờ', words(tool('model_info')).include?('Khung chat riêng')
      C.current_chat = nil
    end

    def quitting
      port = desk.port
      desk.shutdown
      gone = begin
        TCPSocket.new('127.0.0.1', port).close
        false
      rescue SystemCallError
        true
      end
      check 'đóng SketchUp thì đóng cổng, dọn tệp', gone && !File.exist?(file)
    end
  end
end

fails = AiChatDeskTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
