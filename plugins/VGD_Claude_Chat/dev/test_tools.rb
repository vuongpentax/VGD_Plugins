# encoding: UTF-8
# Kiểm tra công cụ SketchUp trả về gọn mà không giấu gì: xem model theo trang và theo bộ lọc, kết quả dài, cỡ ảnh, hỏi cho phép.
#   ruby dev/test_tools.rb          (chạy từ plugins/VGD_Claude_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

class Numeric
  def to_mm
    self * 25.4
  end
end

module Sketchup
  Named = Struct.new(:name)
  Box = Struct.new(:min, :max)

  class << self
    attr_accessor :active_model
  end

  class Entity
    attr_reader :persistent_id, :layer, :bounds

    def initialize(id, tag, low, size)
      @persistent_id = id
      @layer = Named.new(tag)
      @bounds = Box.new(low.map { |v| v / 25.4 }, low.zip(size).map { |a, b| (a + b) / 25.4 })
    end
  end

  class Face < Entity; end

  class Group < Entity
    attr_reader :name, :definition

    def initialize(id, tag, low, size, name, definition)
      super(id, tag, low, size)
      @name = name
      @definition = Named.new(definition)
    end
  end

  class View
    attr_reader :shots

    def vpwidth
      1920
    end

    def vpheight
      1080
    end

    def write_image(options)
      (@shots ||= []) << [options[:width], options[:height]]
      File.binwrite(options[:filename], 'anh')
    end
  end

  Model = Struct.new(:path, :layers, :pages, :entities, :selection, :active_view) do
    def modified?
      true
    end
  end
end

%w[store tools].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb") }

module ClaudeChatToolsTest
  T = VGD::ClaudeChat::Tools
  @fails = []

  def self.check(name, ok)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}"
    @fails << name unless ok
  end

  # Model có count group; 3 group cuối và một mặt đang được chọn
  def self.model(count)
    groups = (1..count).map { |i| Sketchup::Group.new(1000 + i, i.even? ? 'TU' : 'VACH', [i * 10.0, 0, -0.01], [600, 17.5, 2200], "Tấm #{i}", "Đợt#{i}") }
    face = Sketchup::Face.new(9, 'Untagged', [0, 0, 0], [100, 100, 0])
    tags = (1..60).map { |i| Sketchup::Named.new("tag#{i}.") }
    Sketchup.active_model = Sketchup::Model.new('C:/du an/tu.skp', tags, [Sketchup::Named.new('MB')], groups + [face], groups.last(3) + [face], Sketchup::View.new)
  end

  def self.call(name, args = {})
    result = nil
    @tools.call(name, args) { |r| result = r }
    result
  end

  def self.text(name, args = {})
    call(name, args)['content'][0]['text']
  end

  def self.ids(text)
    text.scan(/^\*?(\d+) \|/).flatten.map(&:to_i)
  end

  def self.run
    @asked = []
    @allow = false
    @tools = T.new { |title, detail, &done| @asked << [title, detail]; done.call(@allow) }
    model_info
    long_text
    screenshot
    permission
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  def self.model_info
    model(300)
    first = text('model_info')
    check 'xem gọn: 40 đối tượng, dưới 5.000 ký tự', ids(first).size == 40 && first.size < 5000
    check 'xem gọn: phần đang chọn đứng đầu, có dấu *', first.scan(/^\*(\d+) \|/).flatten.map(&:to_i) == [1298, 1299, 1300, 9]
    check 'xem gọn: đủ loại, tên, tag, cỡ, vị trí', first.include?('*1298 | Group | Tấm 298 / Đợt298 | TU | 600x17.5x2200 | 2980, 0, 0')
    check 'xem gọn: nói còn bao nhiêu và cách xem tiếp', first.include?('Còn 261 đối tượng chưa hiện. Xem tiếp: bat_dau=41')
    check 'xem gọn: nói còn bao nhiêu tag', first.include?('Tag (60)') && first.include?('còn 20, xem đủ bằng day_du') && !first.include?('tag41.')

    seen = ids(first)
    page = first
    seen += ids(page = text('model_info', 'bat_dau' => page[/bat_dau=(\d+)/, 1].to_i)) while page[/bat_dau=(\d+)/, 1]
    check 'xem tiếp tới hết thì thấy đủ, không sót, không lặp', seen.sort == [9] + (1001..1300).to_a
    full = text('model_info', 'day_du' => true)
    check 'xem đủ: 80 đối tượng, mọi tag, không bị ngắt', ids(full).size == 80 && full.include?('tag60.') && !full.include?('read_more')
    check 'lọc theo tên, không phân biệt hoa thường', ids(text('model_info', 'ten' => 'TẤM 30')) == [1300, 1030]
    check 'lọc theo tag', text('model_info', 'tag' => 'tu').include?('trong 150:')
    check 'lọc không khớp thì nói rõ', text('model_info', 'ten' => 'không có').include?('Không có đối tượng nào khớp.')
    model(5)
    check 'model nhỏ hiện hết, không nhắc xem tiếp', ids(text('model_info')).size == 6 && !text('model_info').include?('chưa hiện')
    Sketchup.active_model = nil
    check 'chưa mở model', text('model_info') == 'Chưa mở model nào'
  end

  def self.long_text
    whole = (1..5000).map { |i| "dòng #{i}" }.join("\n")
    $claude_chat_runs = 0
    page = text('run_ruby', 'code' => '$claude_chat_runs += 1; (1..5000).map { |i| "dòng #{i}" }.join("\n")')
    check 'kết quả dài bị ngắt và nói cách xem tiếp', page.size < 8200 && page.include?("trong #{whole.size}. Cần phần sau thì gọi read_more bat_dau=8000.")
    joined = page.sub(/\n\[Mới hiện.*\z/m, '')
    while (start = page[/bat_dau=(\d+)\.\]\z/, 1])
      page = text('read_more', 'bat_dau' => start.to_i)
      joined += page.sub(/\n\[Mới hiện.*\z/m, '')
    end
    check 'xem tiếp ghép lại đúng nguyên bài, không chạy lại lệnh', joined == whole && $claude_chat_runs == 1
    check 'xem quá cuối bài thì báo lỗi', call('read_more', 'bat_dau' => 999_999)['isError']
    check 'kết quả ngắn giữ nguyên', text('run_ruby', 'code' => '1 + 1') == '2'
    failed = call('run_ruby', 'code' => 'raise "x" * 9000')
    check 'lỗi dài vẫn là lỗi, xem tiếp được', failed['isError'] && failed['content'][0]['text'].include?('read_more')
  end

  def self.screenshot
    model(1)
    call('screenshot')
    call('screenshot', 'rong' => 1400)
    call('screenshot', 'rong' => 99_999)
    call('screenshot', 'rong' => 1)
    check 'ảnh mặc định 800, xin nét hơn tới 1400', Sketchup.active_model.active_view.shots == [[800, 450], [1400, 788], [1400, 788], [200, 113]]
  end

  def self.permission
    file = File.join(ENV['LOCALAPPDATA'], 'giu.txt')
    File.write(file, 'x')
    refused = call('run_ruby', 'code' => "File.delete(#{file.inspect})")
    check 'lệnh nguy hiểm vẫn hỏi, không cho thì không chạy', refused['isError'] && @asked.size == 1 && File.file?(file)
    call('model_info')
    call('read_more', 'bat_dau' => 0)
    check 'xem model và xem tiếp không hỏi', @asked.size == 1
    @allow = true
    input = { 'file_path' => 'a.txt', 'content' => 'á' * 50_000 }
    answer = JSON.parse(text('approve', 'tool_name' => 'Write', 'input' => input))
    check 'cho phép ghi file dài thì nội dung không bị ngắt', answer == { 'behavior' => 'allow', 'updatedInput' => input }
  end
end

fails = ClaudeChatToolsTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
