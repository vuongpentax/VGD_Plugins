# encoding: UTF-8
# Menu, toolbar và nút Tải lại code (giả lập SketchUp, nạp mã thật từ runtime/).
# Chạy từ plugins/VGD_Render: ruby dev/test_reload.rb
require 'json'
require_relative 'fake_observers'
require 'tmpdir'
require 'fileutils'

$LOADED_FEATURES << 'sketchup.rb' << 'extensions.rb'
$items = []
$boxes = []
$dialogs = []
$toolbars = 0
$toolbar_items = []
::TB_NEVER_SHOWN = 0
::MB_YESNO = 4
::IDYES = 6
::IDNO = 7
::MF_CHECKED = 8
::MF_UNCHECKED = 0
$answer = nil

module Sketchup
  @defaults = {}
  def self.active_model
    nil
  end

  def self.read_default(section, key, default = nil)
    @defaults.fetch([section, key], default)
  end

  def self.write_default(section, key, value)
    @defaults[[section, key]] = value
  end

  def self.app_observers
    @app_observers ||= []
  end

  def self.add_observer(observer)
    app_observers << observer
    true
  end

  def self.remove_observer(observer)
    app_observers.delete(observer)
    true
  end
end

module UI
  class Command
    attr_accessor :tooltip, :status_bar_text, :small_icon, :large_icon
    attr_reader :block

    attr_reader :title, :validation

    def initialize(title, &block)
      @title = title
      @block = block
    end

    def set_validation_proc(&block)
      @validation = block
    end
  end

  class Toolbar
    def initialize(_name)
      $toolbars += 1
    end

    def add_item(item)
      $toolbar_items << item
    end

    def get_last_state; TB_NEVER_SHOWN; end
    def show; end
    def restore; end
  end

  class Menu
    def initialize(path)
      @path = path
    end

    def add_submenu(name)
      Menu.new(@path + [name])
    end

    def add_item(item, &block)
      label = item.is_a?(String) ? item : item.instance_variable_get(:@title)
      $items << [@path.join(' > '), label, block || item.block]
    end
  end

  class HtmlDialog
    STYLE_DIALOG = 0

    def initialize(*)
      @visible = false
      $dialogs << self
    end

    def set_file(*); end
    def add_action_callback(*); end
    def set_on_closed(*); end
    def set_can_close(&block); @can_close = block; end
    def can_close; @can_close ? @can_close.call : true; end
    def execute_script(*); end
    def visible?; @visible; end
    def show; @visible = true; end
    def bring_to_front; end

    def close
      @visible = false
    end
  end

  def self.menu(name)
    Menu.new([name])
  end

  def self.messagebox(text, *)
    $boxes << text
    $answer
  end
end

$pass = 0
$fail = []
def check(name, condition)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'FAIL'} #{name}"
end

def file_loaded?(file)
  ($loaded ||= {})[file]
end

def file_loaded(file)
  ($loaded ||= {})[file] = true
end

root = File.expand_path('../runtime/vgd_render', __dir__)
# require (không phải load) để require_relative trong main.rb nhận ra các file đã nạp.
%w[version core/tree core/model_io ui/dialog main].each { |name| require File.join(root, name + '.rb') }

# Danh sách file nạp nằm ở MỘT nơi (code_files.rb), dùng cho cả lúc mở SketchUp (main.rb) và "Tải lại code" (reload.rb).
# Thêm file mới mà quên một nơi thì tải lại sẽ thiếu file: các kiểm tra tĩnh dưới đây chặn lỗi đó.
list = VGD::Render::CODE_FILES
code_files = Dir[File.join(root, '**', '*.rb')].reject { |path| File.basename(path) == 'reload.rb' || path.start_with?(File.join(root, 'vendor')) }
# require_relative có thể trỏ '../x': đưa về tên tính từ thư mục mã (cùng dạng với CODE_FILES).
required = code_files.flat_map { |path| File.read(path, encoding: 'UTF-8').scan(/^\s*require_relative '([^']+)'/).flatten.map { |rel| File.expand_path(rel, File.dirname(path)).delete_prefix(root + '/').delete_suffix('.rb') } }.uniq - ['code_files']
check 'danh sách file nạp: mọi file được require_relative đều có trong CODE_FILES', (required - list).empty?
check 'danh sách file nạp: mọi tên trong CODE_FILES có file thật', list.all? { |name| File.file?(File.join(root, name + '.rb')) }
check 'danh sách file nạp: main nạp cuối', list.last == 'main'
check 'danh sách file nạp: reload.rb không tự giữ danh sách riêng', !File.read(File.join(root, 'reload.rb'), encoding: 'UTF-8').include?('%w[')
check 'danh sách file nạp: main.rb chỉ require_relative danh sách chung',
      File.read(File.join(root, 'main.rb'), encoding: 'UTF-8').scan(/^\s*require_relative '([^']+)'/).flatten == ['code_files']
package = File.read(File.expand_path('package.py', __dir__), encoding: 'UTF-8')
check 'đóng gói: package.py có đủ file trong CODE_FILES và code_files.rb',
      (list + ['code_files']).all? { |name| package.include?("'vgd_render/#{name}.rb'") }

top_level = $items.select { |path, _label, _block| path == 'Extensions' }
check 'không có mục lẻ nằm thẳng trong menu Extensions', top_level.empty?
check 'mọi mục nằm trong Extensions > VGD > VGD Render', $items.all? { |path, _l, _b| path == 'Extensions > VGD > VGD Render' }
labels = $items.map { |_p, label, _b| label }
check "có mục 'Tải lại code'", labels.include?('Tải lại code')
check 'không có mục kiểm tra cập nhật', labels.none? { |label| label.to_s.include?('cập nhật') }
check 'toolbar được tạo đúng một lần', $toolbars == 1

# Nút toolbar mở hộp thoại là nút bật / tắt (quy tắc chung của repo); mục menu chỉ mở.
check 'toolbar có 5 nút: cửa sổ, Đồng bộ, LiveSync, Đồng bộ góc nhìn, Đặt đèn',
      $toolbar_items.map(&:title) == ['VGD Render', 'Đồng bộ sang Render', 'LiveSync', 'Đồng bộ góc nhìn', 'Đặt đèn'] &&
      $items.any? { |_p, label, _b| label == 'Đặt đèn' }
live_cmd = $toolbar_items[2]
view_cmd = $toolbar_items[3]
check 'LiveSync mặc định bật (nút hiện đã chọn), Đồng bộ góc nhìn mặc định tắt',
      live_cmd.validation.call == MF_CHECKED && view_cmd.validation.call == MF_UNCHECKED
live_cmd.block.call
view_cmd.block.call
check 'bấm LiveSync / Đồng bộ góc nhìn thì đổi trạng thái và nhớ lại',
      live_cmd.validation.call == MF_UNCHECKED && view_cmd.validation.call == MF_CHECKED &&
      Sketchup.read_default('VGD_Render', 'live_sync') == false && Sketchup.read_default('VGD_Render', 'view_sync') == true
live_cmd.block.call
view_cmd.block.call
check 'menu VGD Render có các lệnh đồng bộ', %w[LiveSync].all? { |t| $items.any? { |_p, label, _b| label == t } } &&
      $items.any? { |_p, label, _b| label == 'Đồng bộ sang Render' } && $items.any? { |_p, label, _b| label == 'Đồng bộ góc nhìn' }
toolbar_click = $toolbar_items.first.block
menu_open = $items.find { |_p, label, _b| label == 'VGD Render' }[2]
dialog = VGD::Render::Dialog
toolbar_click.call
check 'nút toolbar: bấm khi đang đóng thì mở hộp thoại', dialog.visible?
toolbar_click.call
check 'nút toolbar: bấm lần nữa khi đang mở thì đóng hộp thoại', !dialog.visible?
toolbar_click.call
check 'nút toolbar: bấm lần ba thì mở lại', dialog.visible?
menu_open.call
check 'mục menu: đang mở thì giữ mở, không đóng', dialog.visible?
$dialogs.last.close # người dùng tự đóng bằng nút X của cửa sổ
toolbar_click.call
check 'nút toolbar: cửa sổ đã bị đóng bằng nút X thì bấm sẽ mở lại, không bị coi là đang mở', dialog.visible?
toolbar_click.call
dialog.close
check 'sau thử bật / tắt hộp thoại đang đóng', !dialog.visible?

reload = $items.find { |_p, label, _b| label == 'Tải lại code' }[2]
# Tải lại không được sinh cảnh báo "already initialized constant" (mọi module có hằng số phải được dọn trong reload.rb).
require 'stringio'
captured = StringIO.new
saved_stderr = $stderr
$stderr = captured
begin
  reload.call
ensure
  $stderr = saved_stderr
end
check 'tải lại không sinh cảnh báo hằng số bị định nghĩa lại', !captured.string.include?('already initialized constant')
check 'tải lại khi chưa mở cửa sổ: không tự mở cửa sổ', $dialogs.none?(&:visible?)
check 'tải lại thành công báo đúng chữ chuẩn', $boxes.last == "Đã tải lại VGD Render #{VGD::Render::VERSION}."

VGD::Render.show_dialog
open_dialog = $dialogs.last
check 'mở cửa sổ', open_dialog.visible?
reload.call
check 'tải lại khi đang mở: đóng cửa sổ cũ và mở lại cửa sổ mới',
      !open_dialog.visible? && $dialogs.last.visible? && !$dialogs.last.equal?(open_dialog)

reload.call
reload.call
check 'tải lại nhiều lần không nhân đôi mục menu', $items.size == labels.size
check 'tải lại nhiều lần không tạo thêm toolbar', $toolbars == 1
check 'tải lại nhiều lần: chỉ một observer theo dõi mở file (0.20.0-beta.43)', Sketchup.app_observers.size == 1

VGD::Render::Dialog.instance_variable_set(:@busy, true)
boxes_before = $boxes.size
result = reload.call
check 'đang ghi model: không tải lại và báo chờ xong',
      result == false && $boxes.size == boxes_before + 1 && $boxes.last.end_with?('Hãy chờ xong rồi tải lại code.')
VGD::Render::Dialog.instance_variable_set(:@busy, false)

# Lỗi cú pháp: làm trên bản sao để không đụng file thật. Nạp bản sao trước (khi file còn đúng),
# rồi làm hỏng một file như khi cài bản lỗi; bản đang chạy phải giữ nguyên.
Dir.mktmpdir do |dir|
  copy = File.join(dir, 'vgd_render')
  FileUtils.cp_r(root, copy)
  verbose = $VERBOSE
  $VERBOSE = nil # tắt cảnh báo định nghĩa lại hằng số của lần nạp bản sao
  begin
    load File.join(copy, 'main.rb')
  ensure
    $VERBOSE = verbose
  end
  File.write(File.join(copy, 'ui', 'dialog.rb'), "module VGD\n  def broken(\nend\n")
  boxes_before = $boxes.size
  reload.call
  check 'lỗi cú pháp: báo lỗi rõ và giữ nguyên bản đang chạy',
        $boxes.size == boxes_before + 1 && $boxes.last.start_with?('Tải lại thất bại') && $boxes.last.include?('giữ nguyên')
  check 'lỗi cú pháp: hàm của bản đang chạy vẫn dùng được', VGD::Render.respond_to?(:show_dialog)
end

# Đóng hộp thoại khi còn segment / scene chưa lưu: hỏi, trả lời Có thì lưu rồi đóng, Không thì đóng luôn.
dlg_mod = VGD::Render::Dialog
saved = []
saved_orders = []
dlg_mod.define_singleton_method(:save_segments) { |list, orders = nil| saved << [:segments, list]; saved_orders << orders }
dlg_mod.define_singleton_method(:save_scenes) { |list, shots, clips| saved << [:scenes, list, shots, clips] }
VGD::Render.show_dialog
win = $dialogs.last
boxes_before = $boxes.size
check 'đóng khi không có gì chưa lưu: không hỏi', win.can_close == true && $boxes.size == boxes_before
dlg_mod.instance_variable_set(:@unsaved, { 'segments' => [{ 'id' => 's1' }], 'scenes' => nil })
$answer = IDNO
check 'chưa lưu, chọn Không: vẫn đóng, không lưu', win.can_close == true && saved.empty? && $boxes.last.include?('chưa lưu')
dlg_mod.instance_variable_set(:@unsaved, { 'segments' => [{ 'id' => 's1' }], 'orders' => [{ 'key' => 7, 'order' => 1 }], 'scenes' => { 'scenes' => [{ 'id' => 'a' }], 'shots' => [], 'clips' => [{ 'id' => 'c1', 'name' => 'Clip 1' }] } })
$answer = IDYES
check 'chưa lưu, chọn Có: lưu cả segment và scene (kèm danh sách clip) rồi đóng',
      win.can_close == true && saved == [[:segments, [{ 'id' => 's1' }]], [:scenes, [{ 'id' => 'a' }], [], [{ 'id' => 'c1', 'name' => 'Clip 1' }]]]
check 'chưa lưu, chọn Có: số thứ tự theo timeline lưu cùng segment', saved_orders.last == [{ 'key' => 7, 'order' => 1 }]
dlg_mod.define_singleton_method(:save_env) { |env, images = nil| saved << [:env, env, images] }
saved.clear
dlg_mod.instance_variable_set(:@unsaved, { 'env' => { 'sun' => 1.2 }, 'env_images' => { 'b1' => 'data:image/jpeg;base64,AA==' } })
check 'chỉ môi trường chưa lưu: vẫn hỏi (nhắc ánh sáng, vật liệu), chọn Có thì lưu môi trường kèm ảnh bump',
      win.can_close == true && saved == [[:env, { 'sun' => 1.2 }, { 'b1' => 'data:image/jpeg;base64,AA==' }]] && $boxes.last.include?('môi trường')
dlg_mod.instance_variable_set(:@unsaved, { 'segments' => [{ 'id' => 's2' }], 'scenes' => nil })
dlg_mod.define_singleton_method(:save_segments) { |_list, _orders = nil| raise 'hỏng' }
check 'lưu bị lỗi: giữ hộp thoại mở (không đóng) và báo lỗi', win.can_close == false && $boxes.last.start_with?('Lưu thất bại')
dlg_mod.define_singleton_method(:save_segments) { |list, _orders = nil| saved << [:segments, list] }
saved.clear
boxes_before = $boxes.size
VGD::Render::Dialog.close
check 'đóng bằng nút toolbar: hỏi một lần (khối đóng cửa sổ không hỏi lại) và lưu',
      $boxes.size == boxes_before + 1 && saved == [[:segments, [{ 'id' => 's2' }]]] && win.can_close == true && $boxes.size == boxes_before + 1
$answer = nil

puts
puts $fail.empty? ? "TẤT CẢ ĐẠT (#{$pass})" : "CÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
