# encoding: UTF-8
# Kiểm tra phần ghép MP4 bằng ffmpeg (mp4_export.rb). Chạy từ plugins/VGD_Render: ruby dev/test_mp4.rb
# Chạy thật ffmpeg chỉ khi đặt biến VGD_TEST_FFMPEG (đường dẫn bản ffmpeg có bộ mã hóa mpeg4); không thì dùng file giả.
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'fake_observers'
require 'base64'
require 'tmpdir'
require 'zlib'
require 'fileutils'
require 'mp4_export'

$failed = 0
$passed = 0
def check(name)
  yield
  $passed += 1
  puts "OK   #{name}"
rescue StandardError => error
  $failed += 1
  puts "FAIL #{name}\n     #{error.class}: #{error.message}"
end

def expect(condition, message = 'điều kiện sai')
  raise message unless condition
end

Mp4 = VGD::Render::Mp4Export
PNG_1X1 = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='.freeze

check('nền tảng: nhận ra Windows, macOS và hệ khác') do
  expect(Mp4.platform('mingw32') == :windows && Mp4.platform('mswin64') == :windows)
  expect(Mp4.platform('darwin23') == :mac)
  expect(Mp4.platform('linux-gnu') == :other)
end

check('bộ mã hóa: Windows dùng h264_mf, macOS dùng h264_videotoolbox, hệ khác không có') do
  expect(Mp4.encoder(:windows) == 'h264_mf' && Mp4.encoder(:mac) == 'h264_videotoolbox' && Mp4.encoder(:other).nil?)
end

check('đường dẫn file ffmpeg: theo nền tảng, thiếu file thì không khả dụng') do
  Dir.mktmpdir do |root|
    expect(Mp4.binary(:windows, root).end_with?('ffmpeg/win/ffmpeg.exe'), Mp4.binary(:windows, root))
    expect(Mp4.binary(:mac, root).end_with?('ffmpeg/mac/ffmpeg'))
    expect(!Mp4.available?(:windows, root), 'báo có khi chưa có file')
    FileUtils.mkdir_p(File.join(root, 'ffmpeg', 'win'))
    File.binwrite(File.join(root, 'ffmpeg', 'win', 'ffmpeg.exe'), 'x')
    expect(Mp4.available?(:windows, root) && !Mp4.available?(:mac, root) && !Mp4.available?(:other, root))
  end
end

check('thư mục làm việc: chọn thư mục đầu tiên chỉ có ký tự ASCII và ghi được') do
  Dir.mktmpdir do |ok|
    expect(Mp4.work_root(['/không/có/đâu', File.join(ok, 'tiếng-việt'), ok]) == ok)
    expect(Mp4.work_root(['/không/có/đâu']).nil?)
  end
end

check('dòng lệnh ffmpeg: đủ tham số, mỗi tham số một phần tử (không qua shell)') do
  cmd = Mp4.command('/x/ffmpeg', fps: 30, bps: 8_000_000, encoder: 'h264_mf')
  expect(cmd.first == '/x/ffmpeg' && cmd.all? { |part| part.is_a?(String) }, cmd.inspect)
  expect(cmd.each_cons(2).include?(['-framerate', '30']), cmd.inspect)
  expect(cmd.each_cons(2).include?(['-i', 'f%05d.png']), cmd.inspect)
  expect(cmd.each_cons(2).include?(['-c:v', 'h264_mf']), cmd.inspect)
  expect(cmd.each_cons(2).include?(['-b:v', '8000000']), cmd.inspect)
  expect(cmd.include?('-nostdin') && cmd.include?('-y') && cmd.last == 'out.mp4', cmd.inspect)
  expect(cmd.join(' ').include?('format=yuv420p') && cmd.join(' ').include?('trunc(iw/2)*2'), 'thiếu bộ lọc làm chẵn kích thước / yuv420p')
end

check('tiến độ: lấy số khung cuối cùng trong file progress, không quá 1, rỗng thì 0') do
  expect(Mp4.progress("frame=3\nfps=0\nprogress=continue\nframe=12\nprogress=continue\n", 30) == 0.4)
  expect(Mp4.progress("frame=99\n", 30) == 1.0)
  expect(Mp4.progress('', 30) == 0.0 && Mp4.progress(nil, 30) == 0.0 && Mp4.progress("frame=5\n", 0) == 0.0)
end

check('lời gợi ý khi lỗi: nói đúng nguyên nhân thường gặp theo nền tảng') do
  expect(Mp4.hint(:windows, "Unknown encoder 'h264_mf'").include?('WebM'))
  expect(Mp4.hint(:windows, 'MFT: no encoder found').include?('Media Feature Pack'))
  expect(Mp4.hint(:mac, 'Error while opening encoder').include?('WebM'))
  expect(Mp4.hint(:windows, 'gì đó lạ').include?('WebM'))
end

check('Job: nhận khung, từ chối chỉ số sai và dữ liệu không phải PNG') do
  Dir.mktmpdir do |base|
    job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 3, exe: __FILE__, platform: :mac, base: base)
    job.write_frame(0, PNG_1X1)
    expect(File.exist?(File.join(job.dir, 'f00000.png')))
    expect(File.binread(File.join(job.dir, 'f00000.png')).start_with?("\x89PNG".b))
    [[3, PNG_1X1], [-1, PNG_1X1], [0.5, PNG_1X1], [1, 'data:text/plain;base64,QQ=='], [1, 'rác']].each do |index, data|
      begin
        job.write_frame(index, data)
        raise "không từ chối #{index.inspect} / #{data[0, 20]}"
      rescue ArgumentError
        nil
      end
    end
    job.cleanup
    expect(!File.exist?(job.dir), 'chưa xóa thư mục tạm')
  end
end

check('Job: chưa đủ khung thì không cho ghép') do
  Dir.mktmpdir do |base|
    job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 2, exe: __FILE__, platform: :mac, base: base)
    job.write_frame(0, PNG_1X1)
    begin
      job.start
      raise 'vẫn chạy'
    rescue ArgumentError => error
      expect(error.message.include?('Thiếu'), error.message)
    ensure
      job.cleanup
    end
  end
end

# File ffmpeg giả (shell script): ghi progress rồi tạo out.mp4, hoặc thất bại, hoặc chạy lâu để thử Hủy.
def fake_ffmpeg(dir, body)
  path = File.join(dir, 'fake_ffmpeg.sh')
  File.write(path, "#!/bin/sh\n#{body}\n")
  File.chmod(0o755, path)
  path
end

def run_job(job)
  job.start
  state = nil
  200.times do
    state = job.poll
    break unless state[:status] == :running
    sleep 0.05
  end
  state
end

# PNG màu đặc 64x48 (tự dựng bằng zlib) cho phép thử ffmpeg thật.
def png_data(width, height, shade)
  raw = ("\x00".b + [shade * 20 % 256, 100, 200].pack('C*') * width) * height
  chunk = lambda do |kind, data|
    [data.bytesize].pack('N') + kind + data + [Zlib.crc32(kind + data)].pack('N')
  end
  png = "\x89PNG\r\n\x1a\n".b + chunk.call('IHDR', [width, height, 8, 2, 0, 0, 0].pack('NNCCCCC')) +
        chunk.call('IDAT', Zlib::Deflate.deflate(raw)) + chunk.call('IEND', '')
  'data:image/png;base64,' + Base64.strict_encode64(png)
end

unless Gem.win_platform?
  check('Job: ghép thành công với file giả, báo xong và để lại out.mp4') do
    Dir.mktmpdir do |base|
      exe = fake_ffmpeg(base, 'while [ $# -gt 0 ]; do [ "$1" = "-progress" ] && p="$2"; shift; done; printf "frame=2\\nprogress=end\\n" > "$p"; echo mp4data > out.mp4')
      job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 2, exe: exe, platform: :mac, base: base)
      2.times { |i| job.write_frame(i, PNG_1X1) }
      state = run_job(job)
      expect(state[:status] == :done, state.inspect)
      expect(File.read(job.output).strip == 'mp4data', 'không có file ra')
      job.cleanup
    end
  end

  check('Job: ffmpeg thất bại thì báo lỗi kèm đuôi nhật ký và gợi ý, mã thoát khác 0') do
    Dir.mktmpdir do |base|
      exe = fake_ffmpeg(base, "echo \"Unknown encoder 'h264_mf'\" >&2; exit 1")
      job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 1, exe: exe, platform: :windows, base: base)
      job.write_frame(0, PNG_1X1)
      state = run_job(job)
      expect(state[:status] == :failed, state.inspect)
      expect(state[:message].include?('h264_mf') && state[:message].include?('WebM'), state[:message])
      job.cleanup
    end
  end

  check('Job: thoát mã 0 nhưng không có file ra vẫn là lỗi') do
    Dir.mktmpdir do |base|
      exe = fake_ffmpeg(base, 'exit 0')
      job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 1, exe: exe, platform: :mac, base: base)
      job.write_frame(0, PNG_1X1)
      state = run_job(job)
      expect(state[:status] == :failed, state.inspect)
      job.cleanup
    end
  end

  check('Job: Hủy dừng ffmpeg đang chạy và xóa thư mục tạm') do
    Dir.mktmpdir do |base|
      exe = fake_ffmpeg(base, 'sleep 30')
      job = Mp4.new_job(width: 100, height: 60, fps: 30, bps: 4_000_000, total: 1, exe: exe, platform: :mac, base: base)
      job.write_frame(0, PNG_1X1)
      job.start
      expect(job.poll[:status] == :running, 'không chạy')
      started = Time.now
      job.cancel
      expect(Time.now - started < 5, 'Hủy chậm')
      expect(!File.exist?(job.dir), 'chưa xóa thư mục tạm')
      expect(job.poll[:status] == :cancelled, job.poll.inspect)
    end
  end

  if ENV['VGD_TEST_FFMPEG'] && File.exist?(ENV['VGD_TEST_FFMPEG'])
    check('ffmpeg thật: 12 khung PNG thành MP4 (bộ mã hóa mpeg4 để thử trên Linux)') do
      Dir.mktmpdir do |base|
        job = Mp4.new_job(width: 64, height: 48, fps: 12, bps: 1_000_000, total: 12, exe: ENV['VGD_TEST_FFMPEG'], platform: :mac, base: base, encoder: 'mpeg4')
        12.times { |i| job.write_frame(i, png_data(64, 48, i)) }
        state = run_job(job)
        expect(state[:status] == :done, state.inspect)
        expect(File.binread(job.output)[4, 4] == 'ftyp', 'không phải MP4')
        job.cleanup
      end
    end
  end
end

# ---- Lớp hộp thoại: nhận khung từ giao diện, ghép, báo kết quả (UI, hộp thoại và ffmpeg đều giả) ----
module UI
  @timers = []
  class << self
    attr_reader :timers
    def start_timer(_seconds, _repeat, &block)
      @timers << block
      @timers.size
    end

    def stop_timer(id)
      @timers[id - 1] = nil if id
    end

    def fire_timers
      @timers.compact.each(&:call)
    end
  end
end
module Sketchup; end
require 'dialog'

class FakeDialog
  attr_reader :sent
  def initialize
    @sent = []
  end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end
end

def sent_names(dlg)
  dlg.sent.map { |line| line[/\A\w+/] }
end

DialogMod = VGD::Render::Dialog
unless Gem.win_platform?
  check('hộp thoại: chưa chọn nơi lưu MP4 thì từ chối, giao diện được báo lỗi để thôi chờ') do
    dlg = FakeDialog.new
    DialogMod.instance_variable_set(:@dlg, dlg)
    DialogMod.instance_variable_set(:@video, nil)
    DialogMod.mp4_guard { DialogMod.mp4_begin('width' => 100, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 2) }
    expect(sent_names(dlg) == ['onMp4Failed'], dlg.sent.inspect)
    expect(dlg.sent.first.include?('Chưa chọn nơi lưu'), dlg.sent.first)
  end

  check('hộp thoại: thông số video ngoài giới hạn bị từ chối (độ rộng, khung/giây, số khung)') do
    Dir.mktmpdir do |dir|
      DialogMod.instance_variable_set(:@video, { 'path' => File.join(dir, 'a.mp4'), 'format' => 'mp4' })
      fake_root = File.join(dir, 'code')
      FileUtils.mkdir_p(File.join(fake_root, 'ffmpeg', 'mac'))
      File.write(File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'), "#!/bin/sh\nexit 0\n")
      DialogMod.define_singleton_method(:code_dir) { fake_root }
      Mp4.define_singleton_method(:platform) { |*| :mac }
      [{ 'width' => 100, 'height' => 60, 'fps' => 500, 'bps' => 4_000_000, 'total' => 2 },
       { 'width' => 100, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 0 },
       { 'width' => 99_999, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 2 },
       { 'width' => 'abc', 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 2 }].each do |bad|
        dlg = FakeDialog.new
        DialogMod.instance_variable_set(:@dlg, dlg)
        DialogMod.mp4_guard { DialogMod.mp4_begin(bad) }
        expect(sent_names(dlg) == ['onMp4Failed'], "#{bad.inspect} -> #{dlg.sent.inspect}")
      end
    end
  end

  check('hộp thoại: trọn quy trình giả (bắt đầu, nhận khung, ghép, chuyển file về nơi đã chọn, dọn thư mục tạm)') do
    Dir.mktmpdir do |dir|
      target = File.join(dir, 'ket-qua.mp4')
      fake_root = File.join(dir, 'code')
      FileUtils.mkdir_p(File.join(fake_root, 'ffmpeg', 'mac'))
      File.write(File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'),
                 "#!/bin/sh\nwhile [ $# -gt 0 ]; do [ \"$1\" = \"-progress\" ] && p=\"$2\"; shift; done\nprintf 'frame=2\\n' > \"$p\"\necho mp4data > out.mp4\n")
      File.chmod(0o755, File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'))
      DialogMod.define_singleton_method(:code_dir) { fake_root }
      Mp4.define_singleton_method(:platform) { |*| :mac }
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@video, { 'path' => target, 'format' => 'mp4' })
      DialogMod.mp4_guard { DialogMod.mp4_begin('width' => 100, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 2) }
      2.times { |i| DialogMod.mp4_guard { DialogMod.mp4_frame('index' => i, 'data' => PNG_1X1) } }
      job_dir = DialogMod.instance_variable_get(:@mp4).dir
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      100.times do
        break if sent_names(dlg).include?('onMp4Done')
        UI.fire_timers
        sleep 0.05
      end
      expect(sent_names(dlg).first(3) == %w[onMp4Ready onMp4Ack onMp4Ack], dlg.sent.inspect)
      expect(sent_names(dlg).include?('onMp4Done'), dlg.sent.inspect)
      expect(File.read(target).strip == 'mp4data', 'file chưa về đúng nơi')
      expect(!File.exist?(job_dir), 'thư mục tạm chưa được xóa')
      expect(DialogMod.instance_variable_get(:@mp4).nil? && DialogMod.instance_variable_get(:@video).nil?)
    end
  end

  check('hộp thoại: Hủy giữa chừng dọn thư mục tạm và báo đã hủy') do
    Dir.mktmpdir do |dir|
      fake_root = File.join(dir, 'code')
      FileUtils.mkdir_p(File.join(fake_root, 'ffmpeg', 'mac'))
      File.write(File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'), "#!/bin/sh\nsleep 30\n")
      DialogMod.define_singleton_method(:code_dir) { fake_root }
      Mp4.define_singleton_method(:platform) { |*| :mac }
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@video, { 'path' => File.join(dir, 'x.mp4'), 'format' => 'mp4' })
      DialogMod.mp4_guard { DialogMod.mp4_begin('width' => 100, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 1) }
      DialogMod.mp4_guard { DialogMod.mp4_frame('index' => 0, 'data' => PNG_1X1) }
      job_dir = DialogMod.instance_variable_get(:@mp4).dir
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      DialogMod.mp4_cancel
      expect(sent_names(dlg).last == 'onMp4Failed' && dlg.sent.last.include?('"cancelled":true'), dlg.sent.last)
      expect(!File.exist?(job_dir) && !File.exist?(File.join(dir, 'x.mp4')))
    end
  end

  check('hộp thoại: ffmpeg lỗi thì báo lỗi rõ, không tạo file đích') do
    Dir.mktmpdir do |dir|
      fake_root = File.join(dir, 'code')
      FileUtils.mkdir_p(File.join(fake_root, 'ffmpeg', 'mac'))
      File.write(File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'), "#!/bin/sh\necho 'Error while opening encoder' >&2\nexit 1\n")
      File.chmod(0o755, File.join(fake_root, 'ffmpeg', 'mac', 'ffmpeg'))
      DialogMod.define_singleton_method(:code_dir) { fake_root }
      Mp4.define_singleton_method(:platform) { |*| :mac }
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      target = File.join(dir, 'y.mp4')
      DialogMod.instance_variable_set(:@video, { 'path' => target, 'format' => 'mp4' })
      DialogMod.mp4_guard { DialogMod.mp4_begin('width' => 100, 'height' => 60, 'fps' => 30, 'bps' => 4_000_000, 'total' => 1) }
      DialogMod.mp4_guard { DialogMod.mp4_frame('index' => 0, 'data' => PNG_1X1) }
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      100.times do
        break if sent_names(dlg).include?('onMp4Failed')
        UI.fire_timers
        sleep 0.05
      end
      expect(sent_names(dlg).last == 'onMp4Failed' && dlg.sent.last.include?('Error while opening encoder'), dlg.sent.last)
      expect(!File.exist?(target), 'đã tạo file đích dù lỗi')
    end
  end
end

# ---- Video của khung Render (0.20.0-beta.28): máy không mã hóa được H.264 trong trình duyệt thì dùng chung ffmpeg của Sơ đồ.
# Giao diện gửi owner 'render': file về nơi đã chọn trong tab Xuất (render_out_begin), trả lời onRenderMp4*.
unless Gem.win_platform?
  def render_ffmpeg_root(dir, script)
    root = File.join(dir, 'code')
    FileUtils.mkdir_p(File.join(root, 'ffmpeg', 'mac'))
    File.write(File.join(root, 'ffmpeg', 'mac', 'ffmpeg'), script)
    File.chmod(0o755, File.join(root, 'ffmpeg', 'mac', 'ffmpeg'))
    DialogMod.define_singleton_method(:code_dir) { root }
    Mp4.define_singleton_method(:platform) { |*| :mac }
  end

  RENDER_MP4 = { 'owner' => 'render', 'width' => 100, 'height' => 60, 'fps' => 24, 'bps' => 4_000_000, 'total' => 2 }.freeze

  check('Render: chưa chọn nơi lưu trong tab Xuất thì từ chối, báo onRenderMp4Failed (không báo nhầm sang Sơ đồ)') do
    Dir.mktmpdir do |dir|
      render_ffmpeg_root(dir, "#!/bin/sh\nexit 0\n")
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@render_out, nil)
      DialogMod.instance_variable_set(:@video, { 'path' => File.join(dir, 'so-do.mp4'), 'format' => 'mp4' })
      DialogMod.mp4_guard { DialogMod.mp4_begin(RENDER_MP4) }
      expect(sent_names(dlg) == ['onRenderMp4Failed'], dlg.sent.inspect)
      expect(dlg.sent.first.include?('Chưa chọn nơi lưu'), dlg.sent.first)
      DialogMod.instance_variable_set(:@video, nil)
    end
  end

  check('Render: trọn quy trình giả (ffmpeg chung, file về nơi chọn ở tab Xuất, báo onRenderMp4*, xong mới báo OutDone)') do
    Dir.mktmpdir do |dir|
      render_ffmpeg_root(dir, "#!/bin/sh\nwhile [ $# -gt 0 ]; do [ \"$1\" = \"-progress\" ] && p=\"$2\"; shift; done\nprintf 'frame=2\\n' > \"$p\"\necho mp4data > out.mp4\n")
      target = File.join(dir, 'nha-render.mp4')
      File.write(target, 'cu') # file cũ cùng tên: ghi đè
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@render_out, VGD::Render::RenderOutput::Job.new(target))
      DialogMod.mp4_guard { DialogMod.mp4_begin(RENDER_MP4) }
      2.times { |i| DialogMod.mp4_guard { DialogMod.mp4_frame('index' => i, 'data' => PNG_1X1) } }
      job_dir = DialogMod.instance_variable_get(:@mp4).dir
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      100.times do
        break if sent_names(dlg).include?('onRenderMp4Done')
        UI.fire_timers
        sleep 0.05
      end
      names = sent_names(dlg)
      expect(names.first(3) == %w[onRenderMp4Ready onRenderMp4Ack onRenderMp4Ack], dlg.sent.inspect)
      expect(names.include?('onRenderMp4Done') && names.none? { |n| n.start_with?('onMp4') }, dlg.sent.inspect)
      expect(File.read(target).strip == 'mp4data', 'file chưa về đúng nơi')
      expect(!File.exist?(job_dir), 'thư mục tạm chưa được xóa')
      expect(DialogMod.instance_variable_get(:@mp4).nil?, 'phiên ghép còn mở')
      DialogMod.render_out_end
      done = dlg.sent.find { |line| line.start_with?('onRenderOutDone(') }
      expect(done && done.include?('nha-render.mp4'), dlg.sent.inspect)
    end
  end

  check('Render: Hủy ở tab Xuất (render_out_cancel) dừng ffmpeg chung, xóa thư mục tạm, không tạo file') do
    Dir.mktmpdir do |dir|
      render_ffmpeg_root(dir, "#!/bin/sh\nsleep 30\n")
      target = File.join(dir, 'huy.mp4')
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@render_out, VGD::Render::RenderOutput::Job.new(target))
      DialogMod.mp4_guard { DialogMod.mp4_begin(RENDER_MP4.merge('total' => 1)) }
      DialogMod.mp4_guard { DialogMod.mp4_frame('index' => 0, 'data' => PNG_1X1) }
      job_dir = DialogMod.instance_variable_get(:@mp4).dir
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      DialogMod.render_out_discard
      expect(DialogMod.instance_variable_get(:@mp4).nil?, 'phiên ghép còn mở')
      expect(!File.exist?(job_dir) && !File.exist?(target))
    end
  end

  check('Render: ffmpeg lỗi thì báo onRenderMp4Failed kèm lời nhắc, không tạo file đích') do
    Dir.mktmpdir do |dir|
      render_ffmpeg_root(dir, "#!/bin/sh\necho 'Error while opening encoder' >&2\nexit 1\n")
      target = File.join(dir, 'loi.mp4')
      dlg = FakeDialog.new
      DialogMod.instance_variable_set(:@dlg, dlg)
      DialogMod.instance_variable_set(:@render_out, VGD::Render::RenderOutput::Job.new(target))
      DialogMod.mp4_guard { DialogMod.mp4_begin(RENDER_MP4.merge('total' => 1)) }
      DialogMod.mp4_guard { DialogMod.mp4_frame('index' => 0, 'data' => PNG_1X1) }
      DialogMod.mp4_guard { DialogMod.mp4_encode }
      100.times do
        break if sent_names(dlg).include?('onRenderMp4Failed')
        UI.fire_timers
        sleep 0.05
      end
      expect(sent_names(dlg).last == 'onRenderMp4Failed' && dlg.sent.last.include?('Error while opening encoder') &&
             dlg.sent.last.include?('SketchUp 2024') && !dlg.sent.last.include?('WebM'), dlg.sent.last)
      expect(!File.exist?(target), 'đã tạo file đích dù lỗi')
      DialogMod.render_out_discard
    end
  end
end

puts "\n#{$passed} đạt, #{$failed} lỗi"
exit(1) if $failed.positive?
puts "TẤT CẢ ĐẠT (#{$passed})"
