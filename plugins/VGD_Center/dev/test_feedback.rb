# encoding: UTF-8
# Test hòm thư góp ý của VGD Center (chạy từ plugins/VGD_Center: ruby dev/test_feedback.rb).
# Dùng giả lập SketchUp; chưa gửi thật lên VGD Web.
require 'json'
$LOAD_PATH.unshift(File.join(__dir__, 'stub'))
require 'sketchup.rb'

module Sketchup
  module Http
    POST = 'POST'
    class Request
      class << self; attr_accessor :last, :status; end
      Response = Struct.new(:status_code, :body)
      attr_accessor :headers, :body
      attr_reader :url, :verb
      def initialize(url, verb = 'GET'); @url = url; @verb = verb; self.class.last = self; end
      def start(&block); block.call(self, self.class.status ? Response.new(self.class.status, '') : nil); true; end
    end
  end
end
require File.join(__dir__, '..', 'vgd_center', 'feedback')

$pass = 0; $fail = []
def check(name, cond); cond ? ($pass += 1) : ($fail << name); puts "#{cond ? 'OK  ' : 'FAIL'} #{name}"; end
F = VGD::Center::Feedback
app = { 'center_version' => '1.2.7' }
good = { 'type' => 'bug', 'title' => ' Lỗi A ', 'message' => 'Mô tả', 'contact' => '', 'plugin' => 'dim' }

payload, err = F.build_payload(good, app)
check 'hợp lệ: cắt khoảng trắng, bỏ liên hệ trống, giữ plugin', err.nil? && payload['title'] == 'Lỗi A' && !payload.key?('contact') && payload['plugin'] == 'dim'
check 'chỉ nhận đúng các trường khai báo', F.build_payload(good.merge('evil' => 1), app)[0].keys.sort == %w[app message plugin title type]
check 'loại sai bị từ chối', F.build_payload(good.merge('type' => 'x'), app)[0].nil?
check 'tiêu đề trống bị từ chối', F.build_payload(good.merge('title' => '  '), app)[0].nil?
check 'nội dung trống bị từ chối', F.build_payload(good.merge('message' => ''), app)[0].nil?
check 'tiêu đề quá dài bị từ chối', F.build_payload(good.merge('title' => 'a' * 121), app)[0].nil?
check 'nội dung quá dài bị từ chối', F.build_payload(good.merge('message' => 'a' * 4001), app)[0].nil?
check 'plugin id lạ bị từ chối', F.build_payload(good.merge('plugin' => '../x'), app)[0].nil?
check 'dữ liệu không phải Hash bị từ chối', F.build_payload('rác', app)[0].nil?

results = []
F.submit(payload) { |ok, reason| results << [ok, reason] }
req = Sketchup::Http::Request.last
check 'POST JSON tới đúng địa chỉ VGD Web', req.url == F::ENDPOINT && req.verb == 'POST' && req.headers['Content-Type'] == 'application/json' && JSON.parse(req.body)['title'] == 'Lỗi A'
check 'không có phản hồi: báo lỗi kết nối', results.last == [false, 'Không kết nối được máy chủ.']
Sketchup::Http::Request.status = 201
F.submit(payload) { |ok, _| results << ok }
check 'mã 2xx: thành công', results.last == true
Sketchup::Http::Request.status = 500
F.submit(payload) { |ok, reason| results << [ok, reason] }
check 'mã 500: báo lỗi kèm mã', results.last == [false, 'Máy chủ trả về mã 500.']

require 'tmpdir'
Dir.mktmpdir do |dir|
  png = File.join(dir, 'a.png'); File.binwrite(png, "\x89PNG\r\n\x1a\nabc".b)
  fake = File.join(dir, 'b.png'); File.binwrite(fake, 'không phải ảnh')
  exe = File.join(dir, 'c.exe'); File.binwrite(exe, 'x')
  big = File.join(dir, 'd.jpg'); File.binwrite(big, "\xFF\xD8\xFF".b + 'a'.b * (3 * 1024 * 1024))
  image, err = F.read_image(png)
  check 'ảnh PNG hợp lệ: base64, đúng loại', err.nil? && image['type'] == 'image/png' && image['data'].unpack1('m0').start_with?("\x89PNG".b)
  check 'đuôi png nhưng nội dung giả bị từ chối', F.read_image(fake)[0].nil?
  check 'đuôi lạ bị từ chối', F.read_image(exe)[0].nil?
  check 'file không tồn tại bị từ chối', F.read_image(File.join(dir, 'z.png'))[0].nil?
  check 'vượt tổng 3 MB bị từ chối', F.read_image(big, [image])[0].nil?
  check 'quá 3 ảnh bị từ chối', F.read_image(png, [image, image, image])[0].nil?
  pasted, perr = F.image_from_bytes("\x89PNG\r\nxyz".b, 'anh-dan-1')
  check 'ảnh dán: nhận theo nội dung PNG', perr.nil? && pasted['type'] == 'image/png'
  check 'ảnh dán sai nội dung bị từ chối', F.image_from_bytes('abc', 'x')[0].nil?
  check 'ảnh dán rỗng bị từ chối', F.image_from_bytes('', 'x')[0].nil?
  with, = F.build_payload(good, app, [image])
  check 'payload có images, không lộ trường size', with['images'].size == 1 && !with['images'][0].key?('size')
  check 'payload không ảnh thì không có images', !payload.key?('images')
end

Sketchup::Http::Request.status = 200
list_body = JSON.generate('items' => [{ 'id' => 'a1', 'type' => 'bug', 'title' => 'T', 'message' => 'M' * 5000, 'contact' => 'x', 'status' => 'new',
                                         'app' => { 'center_version' => '1.2.7' }, 'images' => [{ 'data' => 'AAAA' }], 'evil' => 1 }, 'rác'])
parsed = F.parse_list(list_body)
check 'danh sách: chỉ giữ trường biết, cắt độ dài, bỏ mục rác, chỉ đếm ảnh',
      parsed.size == 1 && parsed[0]['message'].size == 4000 && parsed[0]['images'] == 1 && !parsed[0].key?('evil') && parsed[0]['center_version'] == '1.2.7'
check 'danh sách: phản hồi sai định dạng bị từ chối', F.parse_list('không phải json').nil? && F.parse_list('{"items":5}').nil?
res = nil
F.fetch_list('') { |i, r| res = [i, r] }
check 'danh sách: thiếu mã quản trị thì không gọi mạng', res[0].nil? && res[1].include?('mã quản trị')
{ 401 => 'không đúng', 404 => 'chưa có chức năng', 500 => 'mã 500' }.each do |code, text|
  Sketchup::Http::Request.status = code
  F.fetch_list('abc') { |i, r| res = [i, r] }
  check "danh sách: mã #{code} báo đúng lý do", res[0].nil? && res[1].include?(text)
end
Sketchup::Http::Request.status = 200
Sketchup::Http::Request.last = nil
F.fetch_list('abc') { |i, r| res = [i, r] }
check 'danh sách: mã gửi trong header Authorization, không nằm trong địa chỉ', Sketchup::Http::Request.last.headers['Authorization'] == 'Bearer abc' && !Sketchup::Http::Request.last.url.include?('abc')

html = File.read(File.join(__dir__, '..', 'vgd_center', 'dialog.html'), encoding: 'UTF-8')
check 'giao diện có trang Góp ý, gọi submit_feedback, nhận feedbackResult',
      html.include?('id="page-feedback"') && html.include?('window.sketchup.submit_feedback') && html.include?('window.VGD.feedbackResult') && html.include?('pick_feedback_image') && html.include?('load_feedback_list') && html.include?('paste_feedback_image') && html.include?('addEventListener(\'paste\'')
check 'giao diện Góp ý có tiếng Anh', html.include?("'Gửi góp ý':'Send feedback'")

puts "\nĐạt: #{$pass}   Không đạt: #{$fail.size}"
exit($fail.empty? ? 0 : 1)
