# encoding: UTF-8
# Kiểm tra chụp theo scene, theo món, theo góc chuẩn: ảnh đúng góc, xong thì màn hình của người dùng trở lại y như cũ.
#   ruby dev/test_shots.rb          (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

require File.join(__dir__, 'fake_hinh.rb')
module Sketchup
  class Camera
    attr_accessor :flat

    def is_2d?
      flat == true
    end

    def direction
      Geom::Vector3d.new(*VGD::AiChat::Solids.unit(VGD::AiChat::Solids.minus(target.to_a, eye.to_a)))
    end
  end

  class Bounds
    def min; Geom::Point3d.new(*@low); end
    def max; Geom::Point3d.new(*@high); end
    def empty?; false; end
  end

  class Instance
    def bounds
      Bounds.new(definition.points.map { |p| transformation.apply(p) })
    end
  end

  class View
    attr_reader :shots

    # Ghi lại đúng những gì đang hiện lúc chụp
    def write_image(options)
      model = Sketchup.active_model
      (@shots ||= []) << { size: options.values_at(:width, :height), scale: options[:scale_factor], camera: camera, state: model.seen, pins: !VGD::AiChat::PinView.quiet? }
      raise 'hỏng ổ đĩa' if model.broken

      File.binwrite(options[:filename], 'anh')
    end
  end

  # Scene nhớ thêm món ẩn, bóng đổ, kiểu
  class Page
    attr_accessor :hides, :sun, :look

    def use_camera?
      true
    end
  end

  class Pages
    alias plain_select selected_page=
    def selected_page=(page)
      model.moved = true if model.options['PageOptions']['ShowTransition']
      plain_select(page)
      model.entities.grep(Instance).each { |i| i.hidden = page.hides.to_a.include?(i) }
      model.shadow_info['DisplayShadows'] = page.sun == true
      model.styles.selected_style = page.look || 'Kiểu thường'
    end
  end

  class Model
    attr_accessor :moved, :broken, :abort_reverts
    Styles = Struct.new(:selected_style)

    def styles
      @styles ||= Styles.new('Kiểu thường')
    end

    def shadow_info
      @shadow_info ||= { 'DisplayShadows' => false, 'ShadowTime' => 5, 'UseSunForAllShading' => false, 'Light' => 80, 'Dark' => 45 }
    end

    def seen
      { camera: active_view.camera.state, page: pages.selected_page&.name, tags: layers.map(&:visible?), hidden: entities.grep(Instance).map(&:hidden?), section: entities.active_section_plane,
        render: rendering_options.dup, sun: shadow_info.dup, style: styles.selected_style, moves: options['PageOptions']['ShowTransition'], items: entities.size }
    end

    # Tài liệu không nói huỷ thao tác có trả lại tag, món ẩn, scene đang chọn không, nên thử cả hai kiểu
    alias plain_start start_operation
    def start_operation(*args)
      plain_start(*args)
      @view_before = [layers.map(&:visible?), entities.grep(Instance).map(&:hidden?), rendering_options.dup, shadow_info.dup]
    end

    alias plain_abort abort_operation
    def abort_operation
      plain_abort
      return unless abort_reverts

      layers.zip(@view_before[0]) { |l, v| l.visible = v }
      entities.grep(Instance).zip(@view_before[1]) { |i, v| i.hidden = v }
      rendering_options.replace(@view_before[2])
      shadow_info.replace(@view_before[3])
    end
  end
end

%w[version store shared guides teach experience plugin_commands risk consent stash full_access gate guard ruby_runner pins pin_view solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot office layout_book tools tab].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb")
end

module AiChatShotsTest
  C = VGD::AiChat
  M = C::Solids
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.run
    scenes
    items
    looks
    refusing
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  # Phòng có tủ, giường, đèn; hai scene khác nhau về góc nhìn, tag, món ẩn, bóng, kiểu
  def self.fresh(reverts: false)
    @model = Sketchup.active_model = Sketchup::Model.new
    @model.abort_reverts = reverts
    pins = C::Pins.allocate
    pins.instance_variable_set(:@model, @model)
    C::Pins.define_singleton_method(:current) { pins }
    @tools = C::Tools.new { |*_a, &done| done.call(true) }
    @tools.gate = C::Gate.new(mode: 'plan', folder: '')
    list = [['Tủ', [1200, 600, 2400], [[0, 0, 0]]], ['Giường', [1800, 2000, 400], [[3000, 0, 0]]], ['Đèn', [100, 100, 50], [[2000, 2000, 2600]]]]
    C::Builder.new(@model).run('Sẵn', C::Builder.read(list.map { |n, s, o| { 'ten' => n, 'co' => s, 'o' => o } }), @model.entities, '')
    @cabinet, @bed, @lamp = @model.entities.grep(Sketchup::Instance)
    tag = @model.layers.add('Đèn')
    @lamp.layer = tag
    aim([-100, -100, 100], [0, 0, 0])
    tag.visible = false
    @plan = @model.pages.add('Mặt bằng')
    @plan.hides = [@bed]
    @plan.sun = true
    @plan.look = 'Kiểu nét'
    @model.rendering_options['RenderMode'] = 5
    tag.visible = true
    aim([300, 300, 50], [0, 0, 0])
    @main = @model.pages.add('Chính')
    @model.pages.selected_page = @main
    # Người dùng xoay đi chỗ khác, tắt bớt, đổi kiểu so với scene đang chọn
    aim([77, -200, 60], [10, 20, 30])
    @lamp.hidden = true
    @model.layers.add('Mới').visible = false
    @model.rendering_options['RenderMode'] = 1
    @model.shadow_info['ShadowTime'] = 9
    @model.styles.selected_style = 'Kiểu của anh'
    @model.options['PageOptions']['ShowTransition'] = true
    @model.moved = false
    @model.log.clear
    @was = @model.seen
  end

  def self.aim(eye, target)
    @model.active_view.camera = Sketchup::Camera.new(Geom::Point3d.new(*eye), Geom::Point3d.new(*target), Geom::Vector3d.new(0, 0, 1))
  end

  def self.shoot(args)
    @tools.call('screenshot', args) { |result| @result = result }
    @said = @result['content'][0]['text']
    @result['isError'] != true
  end

  def self.shot
    @model.active_view.shots.last
  end

  def self.same?
    @model.seen == @was
  end

  # Các góc của món nằm ở đâu trong ảnh: 1 là chạm mép
  def self.fill(item, camera)
    way = camera.direction.to_a
    right = M.unit(M.cross(way, camera.up.to_a))
    up = M.cross(right, way)
    box = item.is_a?(Array) ? item : C::Solids.new(@model, C::Pins.current).reach([item])
    spots = [0, 1].product([0, 1], [0, 1]).map { |k| M.minus(k.each_with_index.map { |pick, i| box[pick][i] }, camera.eye.to_a) }
    aspect = 1600 / 900.0
    spots.map do |s|
      tall = camera.perspective? ? M.dot(s, way) * Math.tan(camera.fov * Math::PI / 360) : camera.height / 2.0
      [M.dot(s, right).abs / (tall * aspect), M.dot(s, up).abs / tall].max
    end.max
  end

  def self.scenes
    [false, true].each do |reverts|
      note = reverts ? 'huỷ thao tác có trả lại tag' : 'huỷ thao tác không trả lại gì'
      fresh(reverts: reverts)
      ok = shoot('scene' => 'Mặt bằng')
      got = shot[:state]
      check "chụp theo scene (#{note}): ảnh đúng scene đó", ok && got[:page] == 'Mặt bằng' && got[:camera] == @plan.camera.state && got[:tags][1] == false && got[:hidden] == [false, true, false] && got[:sun]['DisplayShadows'] && got[:style] == 'Kiểu nét', [@said, got]
      check "xong thì góc nhìn, scene, tag, món ẩn, kiểu, bóng y như cũ (#{note})", same?, @model.seen.reject { |k, v| @was[k] == v }
      check "không chạy hiệu ứng đổi scene, không để lại bước Undo nào của việc chụp (#{note})", @model.moved == false && (reverts ? @model.log == ['Chụp ảnh', :abort] : @model.log.first(2) == ['Chụp ảnh', :abort]), @model.log
    end
    fresh
    check 'tên scene khác hoa thường vẫn hiểu', shoot('scene' => 'mặt BẰNG') && shot[:state][:page] == 'Mặt bằng'
    check 'chụp chính scene đang chọn khi đã xoay đi', shoot('scene' => 'Chính') && shot[:state][:camera] == @main.camera.state && same?
    @model.broken = true
    shoot('scene' => 'Mặt bằng')
    check 'chụp hỏng giữa chừng vẫn trả lại màn hình', @result['isError'] && same?
    @model.broken = false
    check 'scene không có thì liệt kê, màn hình không đổi', !shoot('scene' => 'Trần') && @said.include?('Mặt bằng, Chính') && same? && @model.log.count('Chụp ảnh') == 3, [@said, @model.log]
    check 'ghim comment không dính vào ảnh', @model.active_view.shots.none? { |s| s[:pins] }
  end

  def self.items
    fresh
    check 'phóng vừa một món, giữ hướng đang nhìn', shoot('mon' => [@bed.persistent_id.to_s]) && fill(@bed, shot[:camera]).between?(0.8, 1.0) &&
                                                    M.dot(shot[:camera].direction.to_a, M.unit([-67, 220, -30])) > 0.9999, [@said, fill(@bed, shot[:camera])]
    check 'xong thì góc nhìn như cũ, không đụng tới model', same? && @model.log.empty?
    shoot('mon' => [@bed.persistent_id.to_s, @cabinet.persistent_id.to_s])
    all = [[0, 0, 0], [4800 / 25.4, 2000 / 25.4, 2400 / 25.4]]
    check 'nhiều món thì vừa hết', fill(all, shot[:camera]).between?(0.6, 1.0), fill(all, shot[:camera])
    check 'món theo scene: scene ẩn món đó thì nói', !shoot('scene' => 'Mặt bằng', 'mon' => [@bed.persistent_id.to_s]) && @said.include?('trong scene này') && same?, @said
    check 'món trong scene', shoot('scene' => 'Mặt bằng', 'mon' => [@cabinet.persistent_id.to_s]) && fill(@cabinet, shot[:camera]).between?(0.6, 1.0) && shot[:state][:page] == 'Mặt bằng' && same?
    check 'id lạ thì nói', !shoot('mon' => ['9999']) && @said.include?('9999') && same?
  end

  def self.looks
    fresh
    wants = { 'truoc' => [0, 1, 0], 'sau' => [0, -1, 0], 'trai' => [1, 0, 0], 'phai' => [-1, 0, 0], 'tren' => [0, 0, -1], 'duoi' => [0, 0, 1] }
    seen = [[0, 0, 0], [4800 / 25.4, 2000 / 25.4, 2400 / 25.4]]
    wrong = wants.reject { |look, way| shoot('goc' => look) && M.dot(shot[:camera].direction.to_a, way) > 0.9999 && !shot[:camera].perspective? && fill(seen, shot[:camera]).between?(0.85, 0.95) && same? }
    check 'sáu góc chuẩn: đúng hướng, chiếu song song, vừa mọi thứ đang hiện', wrong.empty?, [wrong.keys, @said]
    check 'nhìn từ trên thì hướng Y lên trên ảnh', shoot('goc' => 'tren') && shot[:camera].up.to_a.map(&:round) == [0, 1, 0]
    shoot('goc' => 'phoi_canh', 'mon' => [@cabinet.persistent_id.to_s])
    eye = shot[:camera].eye.to_a
    check 'phối cảnh: nhìn từ trước, bên phải, trên cao, vừa món', shot[:camera].perspective? && eye[1].negative? && eye[0] > 1200 / 25.4 && eye[2] > 2400 / 50.8 && fill(@cabinet, shot[:camera]).between?(0.6, 1.0), [eye, fill(@cabinet, shot[:camera])]
    check 'ảnh rộng hơn khung nhìn, nét và chữ phóng theo', shoot('rong' => 1600) && shot[:size] == [1600, 900] && shot[:scale] == 1.0
    @model.active_view.define_singleton_method(:vpwidth) { 640 }
    @model.active_view.define_singleton_method(:vpheight) { 480 }
    check 'khung nhìn hẹp 640 vẫn chụp được 1600', shoot('rong' => 1600) && shot[:size] == [1600, 1200] && shot[:scale] == 2.5
    check 'góc lạ thì từ chối', !shoot('goc' => 'xiên') && @said.include?('phoi_canh')
  end

  def self.refusing
    fresh
    @model.active_view.camera.flat = true
    keep = @model.active_view.camera
    check 'đang nhìn 2 điểm tụ: không đổi góc, vẫn chụp được góc hiện tại', %w[scene goc].zip(['Chính', 'tren']).all? { |k, v| !shoot(k => v) && @said.include?('2 điểm tụ') } && shoot({}) && @model.active_view.camera.equal?(keep)
    fresh
    @model.active_path = [@cabinet]
    check 'đang mở sửa một nhóm: không đổi scene, vẫn chụp được góc hiện tại', !shoot('scene' => 'Chính') && @said.include?('active_path') && shoot({}) && same?
    schema = @tools.tools.find { |t| t['name'] == 'screenshot' }
    check 'mô tả gọn, cấp Plan vẫn chụp được', JSON.generate(schema).size < 1000, JSON.generate(schema).size
  end
end

fails = AiChatShotsTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
