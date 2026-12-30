# encoding: UTF-8
# Phần Windows của điện thoại: WinHTTP và DPAPI thật, bằng Ruby trong gói. test_windows.py gọi trên GitHub Actions:
#   rubyw test_dien_thoai_windows.rb <thư mục app đã cài> <địa chỉ Telegram giả> <mã bot giả> <tệp ghi kết quả>
app, base, token, result = ARGV.map { |one| one.dup.force_encoding('UTF-8').tr('\\', '/') }
%w[web telegram words].each { |name| require File.join(app, 'phone', "#{name}.rb") }
include VGD::AiChat::PhoneLink
@bad = []
def check(name)
  got = yield
  @bad << "#{name}: #{got.inspect}" unless got == true
rescue StandardError, LoadError => e
  @bad << "#{name}: #{e.class} #{e.message} #{e.backtrace.first(3).join(' | ')}"
end

def now
  Process.clock_gettime(Process::CLOCK_MONOTONIC)
end

text = "Mã bí mật ơ ộ #{'x' * 3000}"
kept = Secret.lock(text)
check('khoá rồi mở lại đúng') { Secret.unlock(kept).force_encoding('UTF-8') == text }
check('trong tệp không thấy chữ gốc') { !kept.unpack1('m').include?('xxxx') }
check('tệp bị sửa thì không mở được') { Secret.unlock(kept.sub(/.{8}\z/, 'AAAAAAA=')).nil? && Secret.unlock('').nil? && Secret.unlock(nil).nil? }

# Bao lâu không ai đụng máy: đứng yên thì tăng dần, nhích chuột thì về 0
mouse = Fiddle::Function.new(Fiddle.dlopen('user32')['mouse_event'], [Fiddle::TYPE_INT] * 4 + [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)
check('biết máy có ai đụng không') do
  mouse.call(1, 1, 1, 0, nil)
  sleep 0.1
  first = Idle.seconds
  sleep 1.5
  still = Idle.seconds
  mouse.call(1, -1, -1, 0, nil)
  sleep 0.1
  back = Idle.seconds
  first < 0.6 && still.between?(1.4, 2.5) && back < 0.6 ? true : [first, still, back]
end

# Máy chủ thật của Telegram, mã bịa: tới nơi, đúng chứng chỉ, bị từ chối
check('tới được Telegram thật qua HTTPS') do
  Telegram.new('1:x').call('getMe')
  'mã bịa mà được nhận'
rescue Telegram::Refused => e
  [401, 404].include?(e.code) || e.code
end

Telegram.base = base
bot = Telegram.new(token)
check('gọi được') { bot.call('getMe')['username'] == 'vgd_thu_bot' }
check('gửi chữ có dấu') { bot.call('sendMessage', { 'chat_id' => 5, 'text' => 'Đã dựng tủ bếp ạ' })['message_id'].is_a?(Integer) }
check('gửi ảnh') { bot.call('sendPhoto', { 'chat_id' => '5' }, { 'photo' => ['anh.png', 'image/png', "\x89PNG".b + Random.bytes(300_000)] })['message_id'].is_a?(Integer) }
check('tải ảnh') { bot.download('a.png').bytesize == 200_000 }
check('mã sai thì báo từ chối') do
  Telegram.new('9:saisaisai').call('getMe')
rescue Telegram::Refused => e
  e.code == 401 && !e.message.include?('saisaisai')
end
check('không tới được thì báo mất mạng, không lộ mã') do
  Telegram.base = 'http://127.0.0.1:9'
  Telegram.new(token).call('getMe')
rescue Web::Unreachable => e
  !e.message.include?(token)
ensure
  Telegram.base = base
end

# Đang chờ tin thì khung chat vẫn phải chạy: Fiddle có nhả khoá của Ruby không
check('chờ tin không làm đứng luồng chính') do
  waiter = Thread.new { bot.call('getUpdates', { 'timeout' => 3, 'limit' => 100 }, wait: 20) }
  steps, start = 0, now
  while now - start < 2
    sleep 0.01
    steps += 1
  end
  waiter.alive? && steps > 50 && waiter.value == [] ? true : [steps, waiter.alive?]
end
File.write(result, @bad.empty? ? 'xong' : @bad.join("\n"), encoding: 'UTF-8')
# Tắt lúc còn đang chờ: phải thoát ngay
Thread.new { bot.call('getUpdates', { 'timeout' => 25, 'limit' => 100 }, wait: 40) }
sleep 0.5
exit!
