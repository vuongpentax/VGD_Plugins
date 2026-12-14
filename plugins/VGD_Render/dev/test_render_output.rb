# encoding: UTF-8
# Xuất từ khung Render (core/render_output.rb + Dialog): ghép từng đoạn base64 vào file tạm, đổi tên khi đủ, hủy / lỗi
# không để lại file dở; hộp lưu (giả), trả lời từng đoạn, báo xong / lỗi cho giao diện.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_output.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require 'tmpdir'
require 'base64'
require_relative 'render_sample_model'

module UI
  class << self
    attr_accessor :save_answer, :save_asked
  end

  def self.savepanel(title, _dir, name)
    @save_asked = [title, name]
    @save_answer
  end

  def self.start_timer(*); end
  def self.stop_timer(*); end
end

module Sketchup
  FakeModel = Struct.new(:path)
  @model = FakeModel.new('')
  class << self
    attr_accessor :model
  end

  def self.active_model
    @model
  end
end

require 'dialog'

$pass = 0
$fail = []
def check(name, ok)
  if ok
    $pass += 1
    puts "OK   #{name}"
  else
    $fail << name
    puts "FAIL #{name}"
  end
end

class FakeDialog
  attr_reader :sent

  def initialize
    @sent = []
  end

  def visible?; true; end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

RO = VGD::Render::RenderOutput
D = VGD::Render::Dialog
data = (0..255).map(&:chr).join * 40 # 10 240 byte
b64 = Base64.strict_encode64(data)
parts = b64.scan(/.{1,4000}/m)

Dir.mktmpdir do |dir|
  # --- Job
  job = RO::Job.new(File.join(dir, 'nha-render.png'))
  parts.each_with_index { |part, i| job.write('', 'png', i, part, i == parts.size - 1) }
  main = File.join(dir, 'nha-render.png')
  check 'ghép đủ các đoạn thành file chính, đúng từng byte', File.binread(main) == data && job.files == [main]
  check 'không để lại file tạm .part', Dir.glob(File.join(dir, '*.part')).empty?
  job.write('do-sau', 'png', 0, Base64.strict_encode64('abc'), true)
  check 'file phụ nằm cạnh: <tên>-<khóa>.<đuôi>', File.binread(File.join(dir, 'nha-render-do-sau.png')) == 'abc' && job.files.size == 2
  job.write('', 'png', 0, Base64.strict_encode64('mới'), true)
  check 'ghi lại cùng tên: đè file cũ, không trùng trong danh sách', File.binread(main).force_encoding('UTF-8') == 'mới' && job.files.size == 2

  errors = []
  [['Có Dấu', 'png'], ['../x', 'png'], ['a--b', 'png'], ['', 'exe'], ['', '../png']].each do |key, ext|
    begin
      job.write(key, ext, 0, 'QQ==', true)
    rescue ArgumentError
      errors << key
    end
  end
  check 'từ chối tên phụ sai và đuôi lạ (không ghi ra ngoài thư mục)', errors.size == 5 && Dir.children(dir).sort ==
                                                                    %w[nha-render-do-sau.png nha-render.png]

  job.write('dang-do', 'png', 0, 'QUJD', false)
  out_of_order = begin
    job.write('dang-do', 'png', 2, 'QUJD', false)
    false
  rescue ArgumentError
    true
  end
  other_file = begin
    job.write('khac', 'png', 1, 'QUJD', false)
    false
  rescue ArgumentError
    true
  end
  check 'đoạn sai thứ tự hoặc sang file khác giữa chừng: từ chối', out_of_order && other_file
  job.discard
  check 'bỏ file đang ghi dở: xóa .part, không có file thật', !File.exist?(File.join(dir, 'nha-render-dang-do.png')) &&
                                                             Dir.glob(File.join(dir, '*.part')).empty?

  src = File.join(dir, 'tam-out.mp4')
  File.write(src, 'video-moi')
  vjob = RO::Job.new(File.join(dir, 'nha-render.mp4'))
  File.write(File.join(dir, 'nha-render.mp4'), 'cu')
  placed = vjob.place(src, '', 'mp4')
  check 'file có sẵn (video ghép bằng ffmpeg): chuyển về tên đã chọn, đè file cũ, vào danh sách', placed == File.join(dir, 'nha-render.mp4') &&
                                                                                       File.read(placed) == 'video-moi' && !File.exist?(src) && vjob.files == [placed]
  bad_place = begin
    vjob.place(src, '../x', 'mp4')
    false
  rescue ArgumentError
    true
  end
  check 'chuyển file có sẵn: tên phụ sai bị từ chối', bad_place
  check 'tên gợi ý: theo tên model; model chưa lưu là vgd', RO.default_name('C:/a/Nha pho.skp', 'image', 'png') == 'Nha pho-render.png' &&
                                                         RO.default_name('', 'image', 'jpg') == 'vgd-render.jpg'

  # --- Dialog
  dlg = FakeDialog.new
  D.instance_variable_set(:@dlg, dlg)
  UI.save_answer = nil
  D.render_out_begin('kind' => 'image', 'format' => 'jpg')
  check 'bỏ hộp lưu: báo giao diện thôi chờ', dlg.calls('onRenderOut') == [{ 'cancelled' => true }] &&
                                            UI.save_asked == ['Lưu ảnh render', 'vgd-render.jpg']
  bad_kind = begin
    D.render_out_begin('kind' => 'virus')
    false
  rescue ArgumentError
    true
  end
  check 'loại xuất lạ: từ chối', bad_kind
  UI.save_answer = nil
  D.render_out_begin('kind' => 'video', 'format' => 'png')
  check 'video: hộp lưu riêng, chỉ MP4', UI.save_asked == ['Lưu video render', 'vgd-render.mp4']
  D.render_out_begin('kind' => 'panorama', 'format' => 'jpg')
  check 'ảnh 360°: hộp lưu riêng, tên đuôi -360', UI.save_asked == ['Lưu ảnh 360°', 'vgd-360.jpg']

  UI.save_answer = File.join(dir, 'anh')
  D.render_out_begin('kind' => 'image', 'format' => 'png')
  check 'không gõ đuôi: thêm .png, báo tên file', dlg.calls('onRenderOut').last == { 'ok' => true, 'format' => 'png', 'name' => 'anh.png' }
  parts.each_with_index do |part, i|
    D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'png', 'index' => i, 'data' => part, 'done' => i == parts.size - 1) }
  end
  check 'mỗi đoạn trả lời một lần (giao diện gửi đoạn kế)', dlg.calls('onRenderOutAck').size == parts.size &&
                                                         dlg.calls('onRenderOutAck').last == { 'key' => '', 'index' => parts.size - 1 }
  D.render_out_end
  check 'xong: file đúng, báo thư mục và tên file', File.binread(File.join(dir, 'anh.png')) == data &&
                                                   dlg.calls('onRenderOutDone') == [{ 'folder' => dir, 'files' => ['anh.png'] }]
  check 'xong rồi: không còn lần xuất đang mở', D.instance_variable_get(:@render_out).nil?

  UI.save_answer = File.join(dir, 'anh2.jpg')
  D.render_out_begin('kind' => 'image', 'format' => 'png')
  check 'gõ đuôi .jpg: lưu JPG', dlg.calls('onRenderOut').last['format'] == 'jpg'
  D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'jpg', 'index' => 0, 'data' => 'QUJD', 'done' => false) }
  D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'jpg', 'index' => 5, 'data' => 'QUJD', 'done' => true) }
  failed = dlg.calls('onRenderOutFailed')
  check 'đoạn sai: báo lỗi để giao diện thôi chờ, bỏ file dở', failed.size == 1 && failed[0]['message'].include?('thứ tự') &&
                                                            Dir.glob(File.join(dir, 'anh2*')).empty? &&
                                                            D.instance_variable_get(:@render_out).nil?
  D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'jpg', 'index' => 0, 'data' => 'QUJD', 'done' => true) }
  check 'gửi đoạn khi chưa chọn nơi lưu: báo lỗi', dlg.calls('onRenderOutFailed').last['message'].include?('Chưa chọn nơi lưu')

  UI.save_answer = File.join(dir, 'anh3.png')
  D.render_out_begin('kind' => 'image', 'format' => 'png')
  D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'png', 'index' => 0, 'data' => 'QUJD', 'done' => false) }
  D.render_out_discard
  check 'Hủy giữa chừng: xóa file dở', Dir.glob(File.join(dir, 'anh3*')).empty? && D.instance_variable_get(:@render_out).nil?
  D.render_out_end
  check 'báo xong khi không có lần xuất: bỏ qua', dlg.calls('onRenderOutDone').size == 1

  UI.save_answer = File.join(dir, 'anh4.gif')
  wrong_ext = begin
    D.render_out_begin('kind' => 'image', 'format' => 'png')
    false
  rescue ArgumentError => e
    e.message.include?('.gif')
  end
  check 'gõ đuôi không hỗ trợ: báo rõ', wrong_ext
  # --- Hàng chờ render (0.20.0-beta.30): chọn nơi lưu lúc thêm việc; lúc chạy giao diện gửi lại đường dẫn, không hỏi lại.
  UI.save_answer = nil
  D.render_out_pick('kind' => 'image', 'format' => 'png', 'id' => 3)
  check 'hàng chờ: bỏ hộp lưu khi thêm việc thì báo đúng việc', dlg.calls('onRenderQueuePick') == [{ 'id' => 3, 'cancelled' => true }] &&
                                                             UI.save_asked == ['Lưu ảnh render', 'vgd-render.png']
  UI.save_answer = File.join(dir, 'hang-cho')
  D.render_out_pick('kind' => 'panorama', 'format' => 'jpg', 'id' => 4)
  queued = File.join(dir, 'hang-cho.jpg')
  check 'hàng chờ: chọn nơi lưu, trả đường dẫn đủ đuôi, chưa mở lần xuất', dlg.calls('onRenderQueuePick').last ==
                                                                         { 'id' => 4, 'ok' => true, 'path' => queued, 'format' => 'jpg', 'name' => 'hang-cho.jpg' } &&
                                                                         D.instance_variable_get(:@render_out).nil?
  UI.save_answer = File.join(dir, 'hang-cho.gif')
  D.render_out_pick('kind' => 'image', 'format' => 'png', 'id' => 5)
  check 'hàng chờ: gõ đuôi không hỗ trợ khi thêm việc thì báo lỗi cho đúng việc', dlg.calls('onRenderQueuePick').last['id'] == 5 &&
                                                                               dlg.calls('onRenderQueuePick').last['error'].to_s.include?('.gif')
  UI.save_asked = nil
  D.render_out_begin('kind' => 'panorama', 'format' => 'jpg', 'path' => queued)
  D.render_out_guard { D.render_out_part('key' => '', 'ext' => 'jpg', 'index' => 0, 'data' => 'QUJD', 'done' => true) }
  D.render_out_end
  check 'hàng chờ chạy: không hỏi lại nơi lưu, ghi đúng file đã chọn', UI.save_asked.nil? &&
                                                                    dlg.calls('onRenderOut').last == { 'ok' => true, 'format' => 'jpg', 'name' => 'hang-cho.jpg' } &&
                                                                    File.binread(queued) == 'ABC'
  D.render_out_begin('kind' => 'image', 'format' => 'png', 'path' => File.join(dir, 'da-xoa', 'anh.png'))
  missing = dlg.calls('onRenderOut').last
  check 'hàng chờ: thư mục lưu không còn thì báo lỗi, không mở lần xuất', missing['error'].to_s.include?('da-xoa') && !missing['ok'] &&
                                                                       D.instance_variable_get(:@render_out).nil? && UI.save_asked.nil?
  D.render_out_begin('kind' => 'image', 'format' => 'png', 'path' => 'anh.png')
  check 'hàng chờ: đường dẫn không đầy đủ bị từ chối', dlg.calls('onRenderOut').last['error'].to_s != '' && D.instance_variable_get(:@render_out).nil?
  bad_ext = begin
    D.render_out_begin('kind' => 'video', 'format' => 'mp4', 'path' => File.join(dir, 'v.png'))
    false
  rescue ArgumentError
    true
  end
  check 'hàng chờ: đuôi file sai loại bị từ chối', bad_ext && D.instance_variable_get(:@render_out).nil?
end

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
