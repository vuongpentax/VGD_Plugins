# encoding: UTF-8
# Kiểm tra mục menu "Tải lại code": không nhân đôi giao diện, lỗi file thì giữ bản đang chạy.
#   ruby dev/test_reload.rb         (chạy từ plugins/VGD_AI_Chat)
# Chép mã vào thư mục tạm, đổi tên module VGD thành ReloadBox và dùng SketchUp giả,
# nên chạy được cả bằng Ruby thường lẫn trong SketchUp mà không đụng plugin đang mở.
require 'tmpdir'
require 'fileutils'
ENV['LOCALAPPDATA'] = Dir.mktmpdir unless defined?(Sketchup)

module ReloadBox
  FAKE = { menus: [], bars: [], shown: [], messages: [], observers: 0, loaded: [] }
  TB_NEVER_SHOWN = -1

  module UI
    class Menu
      attr_reader :name, :items

      def initialize(name)
        @name = name
        @items = []
        FAKE[:menus] << self
      end

      def add_submenu(name)
        Menu.new(name).tap { |menu| @items << menu }
      end

      def add_item(item, &block)
        @items << (block ? [item, block] : item)
      end
    end

    class Command
      attr_accessor :tooltip, :status_bar_text, :small_icon, :large_icon

      def initialize(_name, &block)
        @block = block
      end

      def press
        @block.call
      end
    end

    class Toolbar
      def initialize(name)
        FAKE[:bars] << name
      end

      def add_item(_item); end

      def get_last_state
        TB_NEVER_SHOWN
      end

      def show
        FAKE[:shown] << :show
      end

      def restore
        FAKE[:shown] << :restore
      end
    end

    def self.start_timer(*_)
      yield
    end

    def self.stop_timer(_); end

    def self.menu(name)
      Menu.new(name)
    end

    def self.messagebox(text)
      FAKE[:messages] << text
    end
  end

  module Sketchup
    # Mạng không bao giờ trả lời
    module Http
      GET = 'GET'
      class Request
        attr_accessor :headers

        def initialize(*_); end

        def start; end

        def cancel; end
      end
    end

    class AppObserver; end
    class ModelObserver; end

    class Model
      attr_reader :path, :watchers

      def initialize(path)
        @path = path
        @watchers = []
      end

      def add_observer(watcher)
        @watchers << watcher
      end

      def valid?
        true
      end

      def remove_observer(watcher)
        @watchers.delete(watcher)
      end
    end

    class << self
      attr_accessor :active_model, :app_watcher
    end

    def self.add_observer(observer)
      FAKE[:observers] += 1
      self.app_watcher = observer
    end
  end

  module AiChat
    def self.file_loaded?(file)
      FAKE[:loaded].include?(file)
    end

    def self.file_loaded(file)
      FAKE[:loaded] << file
    end
  end

  @fails = []

  def self.check(name, ok)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}"
    @fails << name unless ok
  end

  def self.copy_code(folder)
    FileUtils.cp_r(File.join(__dir__, '..', 'runtime', 'vgd_ai_chat'), folder)
    Dir[File.join(folder, 'vgd_ai_chat', '*.rb')].each do |file|
      code = File.read(file, encoding: 'UTF-8').gsub(/^module VGD$/, 'module ReloadBox').gsub('::VGD.menu', '::ReloadBox.menu')
      File.write(file, code.gsub('::UI.menu', 'UI.menu'))
    end
  end

  def self.reload
    FAKE[:menus].flat_map(&:items).grep(Array).find { |name, _| name == 'Tải lại code' }[1].call
    FAKE[:messages].last
  end

  def self.edit(file)
    old = File.read(file, encoding: 'UTF-8')
    File.write(file, yield(old))
    message = reload
    File.write(file, old)
    message
  end

  # Theo dõi mở file, tạo file mới và lưu file
  def self.watching
    model = Sketchup.active_model = Sketchup::Model.new('')
    app = Sketchup.app_watcher
    app.onNewModel(model)
    app.onOpenModel(model)
    check 'mỗi model chỉ gắn một bộ theo dõi lưu file', model.watchers.size == 1
    model.watchers[0].onPostSaveModel(model)
    app.onQuit
    check 'chưa mở khung chat thì các sự kiện của SketchUp không tạo khung chat', AiChat.current_chat.nil?
    calls = []
    chat = AiChat.chat
    %i[switch_model model_saved model_changed].each { |name| chat.define_singleton_method(name) { |*args| calls << [name, *args] } }
    app.onNewModel(model)
    app.onOpenModel(model)
    model.watchers[0].onPostSaveModel(model)
    check 'file mới, mở file, lưu file đều báo cho khung chat', calls == [[:switch_model, true, model], [:switch_model, false, model], [:model_saved, model]]
    calls.clear
    %i[onTransactionCommit onTransactionUndo onTransactionRedo onTransactionAbort].each { |name| model.watchers[0].public_send(name, model) }
    check 'thao tác xong, Undo, Redo thì khung chat đọc lại comment', calls == [[:model_changed, :committed, model], [:model_changed, :undone, model], [:model_changed, :redone, model], [:model_changed, nil, model]]
    calls.clear
    %i[sync tab_closing].each { |name| chat.define_singleton_method(name) { |*args| calls << [name, *args] } }
    other = Sketchup::Model.new('')
    app.onActivateModel(other)
    app.onActivateModel(other)
    app.onCloseModel(other)
    check 'đổi tab, đóng tab đều báo cho khung chat; tab mới thấy lần đầu thì gắn bộ theo dõi một lần', calls == [[:sync], [:sync], [:tab_closing, other]] && other.watchers.size == 1
    AiChat.instance_variable_set(:@chat, nil)
    Sketchup.active_model = nil
  end

  # Đường nối cho Claude bên ngoài: tải lại thì nhả cổng rồi nối lại bằng mã mới, đang hỏi dở thì không tải lại
  def self.connection
    old = AiChat::Outside.current
    check 'đường nối đang tắt thì tải lại vẫn tắt', old.where == 'off'
    old.turn_on
    port = AiChat::Store.settings['outside']['port']
    old.instance_variable_get(:@questions)[1] = Struct.new(:call, :kinds, :files, :detail).new(nil, [], [], '')
    check 'Claude bên ngoài đang chờ bấm thì không tải lại', reload == 'Claude bên ngoài đang chờ anh/chị bấm cho phép. Hãy chờ xong rồi tải lại code.'
    old.instance_variable_get(:@questions).clear
    reload
    now = AiChat::Outside.current
    check 'tải lại thì nối lại bằng mã mới, cùng cổng', !now.equal?(old) && old.where == 'off' && now.where == 'here' && AiChat::Store.settings['outside']['port'] == port
    Sketchup.app_watcher.onQuit
    check 'đóng SketchUp thì nhả cổng', now.where == 'off' && AiChat::Store.settings['outside']['pid'].nil?
    now.turn_off
  end

  # Bản tên cũ còn cài: hiện nút nhưng không chạy gì, bấm thì chỉ cách gỡ
  def self.beside_old
    folder = Dir.mktmpdir
    copy_code(folder)
    File.write(File.join(folder, 'vgd_claude_chat.rb'), '')
    observers = FAKE[:observers]
    AiChat.instance_variable_set(:@old_version, nil)
    chat = AiChat.instance_variable_get(:@chat)
    AiChat.instance_variable_set(:@chat, nil)
    verbose, $VERBOSE = $VERBOSE, nil
    load File.join(folder, 'vgd_ai_chat', 'main.rb')
    $VERBOSE = verbose
    check 'bản tên cũ còn cài thì không theo dõi model, không mở cổng', FAKE[:observers] == observers && AiChat::Outside.current.where == 'off'
    button = FAKE[:menus].last.items.first
    [-> { button.press }, -> { FAKE[:menus].last.items.last.last.call }].each { |press| press.call }
    check 'bấm nút hay tải lại đều chỉ cách gỡ bản cũ, không mở khung chat', FAKE[:messages].last(2).all? { |m| m.include?('gỡ VGD Claude Chat') } && AiChat.current_chat.nil?
  ensure
    AiChat.instance_variable_set(:@old_version, nil)
    AiChat.instance_variable_set(:@chat, chat)
    FileUtils.rm_rf(folder)
  end

  def self.run
    folder = Dir.mktmpdir
    copy_code(folder)
    code = File.join(folder, 'vgd_ai_chat')
    load File.join(code, 'main.rb')
    before = FAKE.values_at(:menus, :bars).map(&:size) + [FAKE[:observers]]
    check 'khởi động tạo một toolbar, một bộ theo dõi', before[1..2] == [1, 1]
    check 'lần đầu cài thì toolbar hiện ngay', FAKE[:shown] == [:show]

    watching
    first = AiChat.chat
    check 'tải lại báo đúng số phiên bản mới',
          edit(File.join(code, 'version.rb')) { |t| t.sub(/'\d[^']*'/, "'9.9.9'") } == 'Đã tải lại VGD AI Chat 9.9.9.'
    check 'khung chat được tạo mới từ mã mới', !AiChat.chat.equal?(first)
    check 'không thêm menu, toolbar, bộ theo dõi', FAKE.values_at(:menus, :bars).map(&:size) + [FAKE[:observers]] == before

    check 'tải lại nạp đủ mọi file mã', Dir.children(code).grep(/\.rb\z/).map { |f| f[0..-4] }.sort == (AiChat::CODE_FILES + ['main']).sort
    first = AiChat.chat
    message = edit(File.join(code, 'chat.rb')) { |t| "#{t}\nend end" }
    check 'sai cú pháp thì giữ bản đang chạy', message.start_with?('Tải lại thất bại:') && message.end_with?('Bản đang chạy được giữ nguyên.')
    check 'bản đang chạy còn nguyên', AiChat.chat.equal?(first)

    message = edit(File.join(code, 'chat.rb')) { |t| "#{t}\nraise 'hỏng'" }
    check 'lỗi lúc nạp thì khuyên mở lại SketchUp', message.include?('hỏng') && message.end_with?('Hãy mở lại SketchUp nếu giao diện báo lỗi.')

    reload
    AiChat.chat.instance_variable_set(:@turn, Object.new)
    check 'đang trả lời thì không tải lại', reload == 'Đang trả lời trong khung chat. Hãy chờ xong rồi tải lại code.'

    AiChat.chat.instance_variable_set(:@turn, nil)
    setup = AiChat.chat.instance_variable_get(:@setup)
    { 'installing' => 'Đang cài Claude.', 'logging_in' => 'Đang chờ đăng nhập Claude.' }.each do |state, reason|
      setup.instance_variable_set(:@state, state)
      check "#{reason[0..-2].downcase} thì không tải lại", reload == "#{reason} Hãy chờ xong rồi tải lại code."
    end
    setup.instance_variable_set(:@state, 'ready')
    check 'rảnh thì tải lại được', reload.start_with?('Đã tải lại VGD AI Chat ')
    connection
    beside_old
    @fails
  ensure
    FileUtils.rm_rf(folder)
  end
end

fails = ReloadBox.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1) unless defined?(::Sketchup)
