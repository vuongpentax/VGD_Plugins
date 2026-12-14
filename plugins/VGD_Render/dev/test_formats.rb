# encoding: UTF-8
# Kiểm tra chọn định dạng khi lưu (dialog.rb: resolve_format). Chạy từ plugins/VGD_Render: ruby dev/test_formats.rb
require 'json'
require_relative 'fake_observers'
require 'base64'
$LOADED_FEATURES << 'sketchup.rb'
module Sketchup; def self.active_model; nil; end; end
module UI; def self.messagebox(*); end; end
require File.expand_path('../runtime/vgd_render/ui/dialog', __dir__)

D = VGD::Render::Dialog
$pass = 0
$fail = []
def check(name, condition)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'FAIL'} #{name}"
end

def raises?(message_part)
  yield
  false
rescue ArgumentError => error
  error.message.include?(message_part)
end

check 'đuôi mp4 được giữ nguyên', D.resolve_format('/tmp/a/video.mp4', %w[mp4 webm], 'webm') == ['/tmp/a/video.mp4', 'mp4']
check 'đuôi viết hoa được chấp nhận, định dạng trả về là chữ thường', D.resolve_format('/tmp/a/anh.JPG', %w[png jpg], 'png') == ['/tmp/a/anh.JPG', 'jpg']
check 'không có đuôi thì dùng định dạng đã chọn', D.resolve_format('/tmp/a/tu-bep', %w[png jpg], 'jpg') == ['/tmp/a/tu-bep.jpg', 'jpg']
check 'đuôi không hỗ trợ thì báo rõ các định dạng được phép', raises?('Chọn: png, jpg') { D.resolve_format('/tmp/a/anh.gif', %w[png jpg], 'png') }
check 'đuôi video sai với nhóm ảnh thì báo lỗi', raises?('không được hỗ trợ') { D.resolve_format('/tmp/a/x.mp4', %w[png jpg], 'png') }

check 'video: đuôi mp4 và webm được giữ, không đuôi thì dùng định dạng đã chọn',
      D.resolve_format('/tmp/a/v.MP4', D::VIDEO_FORMATS, 'webm') == ['/tmp/a/v.MP4', 'mp4'] &&
      D.resolve_format('/tmp/a/v', D::VIDEO_FORMATS, 'mp4') == ['/tmp/a/v.mp4', 'mp4']
check 'video: chỉ còn webm và mp4 (không còn png chuỗi khung hình)', D::VIDEO_FORMATS == %w[webm mp4]
check 'video: đuôi png bị từ chối, báo rõ các định dạng được phép', raises?('Chọn: webm, mp4') { D.resolve_format('/tmp/a/khung.png', D::VIDEO_FORMATS, 'webm') }

# save_video: ghi đúng file, chỉ nhận đuôi trùng định dạng đã chọn
require 'tmpdir'
Dir.mktmpdir do |dir|
  path = File.join(dir, 'v.mp4')
  D.instance_variable_set(:@video, { 'path' => path, 'format' => 'mp4' })
  D.save_video('ext' => 'mp4', 'data' => 'data:video/mp4;base64,' + Base64.strict_encode64('abc'))
  check 'save_video: ghi file mp4 đúng nội dung', File.binread(path) == 'abc'
  D.instance_variable_set(:@video, { 'path' => path, 'format' => 'mp4' })
  check 'save_video: đuôi khác định dạng đã chọn thì từ chối', raises?('không khớp') { D.save_video('ext' => 'webm', 'data' => 'data:video/webm;base64,AA==') }
  check 'save_video: đuôi png (chuỗi khung hình cũ) bị từ chối', raises?('không khớp') { D.save_video('ext' => 'png', 'data' => 'data:image/png;base64,AA==') }
end

puts
puts $fail.empty? ? "TẤT CẢ ĐẠT (#{$pass})" : "CÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
