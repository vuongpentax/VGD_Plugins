# encoding: UTF-8
# Kiểm tra công cụ LayOut (layout_info, layout_edit): đọc, sửa kiểu kích thước, nhãn, khung hình, cập nhật model, xuất PDF, file gốc giữ nguyên.
#   ruby dev/test_layout.rb         (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp và LayOut giả)
require 'json'
require 'tmpdir'
require 'fileutils'
require 'digest'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

require File.join(__dir__, 'fake_hinh.rb')
%w[version store shared guides teach experience plugin_commands risk consent stash full_access gate guard ruby_runner pins solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot office layout_book mcpb tools tab].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb")
end
require File.join(__dir__, 'fake_layout.rb')

module AiChatLayoutTest
  C = VGD::AiChat
  L = ::Layout
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.run
    reading
    styling
    exporting
    labels
    frames
    updating
    guarding
    levels
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    FileUtils.rm_rf(@dir) if @dir
  end

  def self.box(x, y, width, height)
    Geom::Bounds2d.new(x / 25.4, y / 25.4, width / 25.4, height / 25.4)
  end

  def self.at(x, y)
    Geom::Point2d.new(x / 25.4, y / 25.4)
  end

  def self.skp(scenes, version = 1)
    JSON.generate('scenes' => scenes, 'ban' => version)
  end

  SCENES = ['Mặt bằng', 'Mặt đứng A', 'Phối cảnh'].freeze

  # Bộ hồ sơ 5 trang: trang 2 có nhóm khoá, layer khung tên dùng chung ở mọi trang
  def self.fresh(mode: 'acceptEdits', allow: true, inside: true, parts: nil)
    FileUtils.rm_rf(@dir) if @dir
    @dir = Dir.mktmpdir
    @file = File.join(@dir, 'Hồ sơ tủ.layout')
    drawing = L::Layer.new('Hình')
    locked = L::Layer.new('Khoá').tap { |l| l.locked = true }
    title = L::Layer.new('Khung tên', true)
    on = ->(layer, *list) { list.each { |e| e.layer = layer } }
    label = L::Label.new(L::FormattedText.new('Ván MDF 18', box(200, 50, 40, 6), L::Style.new(font_size: 8.0, font_family: 'Roboto')), at(200, 53), at(150, 80))
    pages = [
      L::Page.new('Bìa', on.call(drawing, L::FormattedText.new('<PageName>', box(10, 10, 100, 10)))),
      L::Page.new('Tủ áo', on.call(drawing, L::SketchUpModel.new('Mặt đứng A', box(20, 20, 200, 150), scale: 0.05), L::LinearDimension.new('600', box(20, 180, 60, 5)), L::LinearDimension.new('1800', box(90, 180, 60, 5)), label)),
      L::Page.new('Kệ', on.call(drawing, L::LinearDimension.new('900', box(20, 180, 60, 5)), L::SketchUpModel.new('Phối cảnh', box(20, 20, 200, 150)))),
      L::Page.new('Bếp', on.call(locked, L::LinearDimension.new('450', box(20, 180, 60, 5)))),
      L::Page.new('Chi tiết', on.call(drawing, L::Rectangle.new(box(0, 0, 10, 10)), L::Rectangle.new(box(0, 0, 10, 10))))
    ]
    group = L::Group.new([L::LinearDimension.new('300', box(20, 200, 60, 5)), L::SketchUpModel.new('Mặt bằng', box(230, 20, 50, 50), scale: 0.02, mode: L::SketchUpModel::VECTOR_RENDER)])
    on.call(drawing, *group.entities)
    group.locked = true
    pages[1].own << group
    shared = on.call(title, L::FormattedText.new('Công trình: <FileName>', box(300, 280, 80, 6)))
    doc = L::Document.new(pages, shared, [drawing, locked, title])
    File.binwrite(@file, L::Document.bundle(doc, parts || { 'document.xml' => '<ref path="C:\\Du an\\Tủ áo.skp"/>', 'ref/8E1B22.skp' => skp(SCENES) }))
    @was = Digest::MD5.file(@file).hexdigest
    L::Document.exports.clear
    L::Document.opened.clear
    $layout_file = 'Hồ sơ tủ'
    @asked = []
    @tools = C::Tools.new { |kinds, files, detail, &done| @asked << [kinds, files, detail] && done.call(allow) }
    @tools.gate = @gate = C::Gate.new(mode: mode, folder: inside ? @dir : '')
  end

  def self.call(name, args = {})
    @tools.call(name, { 'tep' => @file }.merge(args)) { |result| @result = result }
    @said = @result['content'][0]['text']
    @result['isError'] != true
  end

  def self.edit(args)
    call('layout_edit', args)
  end

  def self.files
    Dir.children(@dir, encoding: 'UTF-8').sort - [File.basename(@file)]
  end

  def self.saved(name = 'Hồ sơ tủ_V2.layout')
    L::Document.open(File.join(@dir, name))
  end

  def self.untouched?
    Digest::MD5.file(@file).hexdigest == @was
  end

  def self.overshoot(dimension)
    [L::Style::DIMENSION_START_EXTENSION_LINE, L::Style::DIMENSION_END_EXTENSION_LINE].map { |t| dimension.style.get_sub_style(t).end_arrow_size.round(2) }
  end

  def self.reading
    fresh
    check 'danh sách trang có khung hình, scene, tỉ lệ, model nhúng', call('layout_info') && @said.include?('5 trang') && @said.include?('giấy 420 x 297') && @said.include?('Trang 2: Tủ áo | 2 khung, 3 kích thước, 1 nhãn') && @said.include?('Mặt đứng A 1:20; Mặt bằng 1:50') &&
                                                                      @said.include?('Phối cảnh phối cảnh') && @said.include?('Tủ áo.skp'), @said
    check 'đọc một trang: có mã, số đo, kiểu kích thước, nhãn', call('layout_info', 'trang' => '2') && @said.include?('2.2 | kích thước | 600 | nhô 2.47 mm, chữ 10.0 pt Arial') && @said.include?('2.4 | nhãn | Ván MDF 18 | 200, 50 | 40 x 6'), @said
    check 'đối tượng trong nhóm, layer dùng chung cũng thấy', @said.include?('2.5 | kích thước | 300') && @said.match?(/2\.7 \| chữ \| Công trình: Hồ sơ tủ .*layer dùng chung/)
    check 'chữ tự động hiện như người đọc thấy', call('layout_info', 'trang' => '1') && @said.include?('1.1 | chữ | Bìa')
    check 'hình khác chỉ đếm', call('layout_info', 'trang' => '5') && @said.include?('2 Rectangle')
    check 'chỉ đọc: file gốc y nguyên, chỉ mở bản chép', untouched? && L::Document.opened.none? { |p| p == @file } && files.empty?
    check 'trang không có thì nói', !call('layout_info', 'trang' => '9') && @said.include?('5 trang')
    check 'không thấy file thì nói', !call('layout_info', 'tep' => 'khác.layout') && @said.include?('Không thấy file LayOut')
    check 'tên file không kèm đường dẫn thì tìm trong thư mục dự án', call('layout_info', 'tep' => 'Hồ sơ tủ.layout')
    File.binwrite(File.join(@dir, 'hỏng.layout'), 'rác')
    check 'file hỏng thì báo, không vỡ', !call('layout_info', 'tep' => File.join(@dir, 'hỏng.layout'))
  end

  # "Đạt khi" của ghi chú: sửa kiểu kích thước của một trang và xuất PDF, file gốc giữ nguyên
  def self.styling
    fresh
    ok = edit('kich_thuoc' => { 'trang' => '2', 'nho' => 1 }, 'pdf' => '2')
    check 'sửa kiểu kích thước một trang và xuất PDF trong một lần gọi', ok && files == ['Hồ sơ tủ_V2.layout', 'Hồ sơ tủ_V2.pdf'] && @said.include?('Đổi kiểu 3 kích thước'), [@said, files]
    check 'file gốc giữ nguyên từng byte', untouched?
    doc = saved
    walk = ->(list) { list.flat_map { |e| e.is_a?(L::Group) ? walk.call(e.entities) : [e] } }
    dims = doc.pages.map { |p| walk.call(p.own).grep(L::LinearDimension).map { |d| overshoot(d) } }
    check 'nhô 1 mm là 2.83 pt ở cả hai đường gióng, kể cả trong nhóm khoá; trang khác vẫn 7 pt', dims == [[], [[2.83, 2.83]] * 3, [[7.0, 7.0]], [[7.0, 7.0]], []], dims
    check 'nhóm khoá thì khoá lại như cũ', doc.pages[1].own.grep(L::Group)[0].locked?
    out = L::Document.exports.last
    check 'PDF đúng trang, có kiểu mới, tên trong khung tên theo file mới', out[:options] == { compress_images: false, start_page: 1, end_page: 1 } && overshoot(out[:dims][0]) == [2.83, 2.83] && out[:title].end_with?('_V2.layout'), out[:options]
    check 'khung hình trong trang xuất ra đều được render, khung ảnh đổi sang ảnh kèm nét, khung nét giữ nguyên', out[:frames].select(&:drawn).map { |f| [f.scene_name, f.render_mode] } == [['Mặt đứng A', 1], ['Mặt bằng', 2]], out[:frames].map { |f| [f.scene_name, f.render_mode, f.drawn] }
    check 'file .layout lưu ra không bị đổi kiểu vẽ', doc.frames.map(&:render_mode) == [0, 2, 0]

    fresh
    check 'cả file, kể cả layer khoá; đổi chữ, nét, mũi, khe hở', edit('kich_thuoc' => { 'nho' => 1, 'co_chu' => 8, 'font' => 'Roboto', 'net' => 0.3, 'mui_ten' => 'gach', 'co_mui' => 3, 'ho' => 2 }) && @said.include?('5 kích thước'), @said
    dim = saved.pages[3].own[0]
    part = ->(type) { dim.style.get_sub_style(type) }
    check 'mọi mục nhận đúng giá trị, layer khoá lại', part.call(L::Style::DIMENSION_TEXT).font_size == 8.0 && part.call(L::Style::DIMENSION_TEXT).font_family == 'Roboto' && part.call(L::Style::DIMENSION_LINE).stroke_width == 0.3 &&
                                                        part.call(L::Style::DIMENSION_LINE).end_arrow_type == L::Style::ARROW_SLASH_RIGHT && part.call(L::Style::DIMENSION_LINE).start_arrow_size == 3.0 && dim.offsets.map { |v| (v * 25.4).round(3) } == [2.0, 2.0] && dim.layer.locked?
    fresh
    call('layout_info', 'trang' => '2')
    check 'sửa đúng một kích thước theo mã', edit('kich_thuoc' => { 'doi_tuong' => ['2.3'], 'nho' => 0.5 }) && saved.pages[1].own.grep(L::LinearDimension).map { |d| overshoot(d)[0] } == [7.0, 1.42]
    bad = [{ 'nho' => 0 }, { 'nho' => 'to' }, {}, { 'trang' => '5', 'nho' => 1 }, { 'trang' => 'x', 'nho' => 1 }, { 'mui_ten' => 'lạ' }, { 'la' => 1 }, { 'doi_tuong' => ['2.1'], 'nho' => 1 }, { 'doi_tuong' => ['2.99'], 'nho' => 1 }]
    fresh
    call('layout_info', 'trang' => '2')
    open_ways = bad.reject { |set| !edit('kich_thuoc' => set) && files.empty? }
    check "#{bad.size} kiểu gọi sai: từ chối, không ghi file nào", open_ways.empty?, open_ways
  end

  def self.exporting
    fresh
    check 'chỉ xuất PDF: lấy tên file gốc, không sinh thêm .layout', edit('pdf' => 'tat_ca') && files == ['Hồ sơ tủ.pdf'] && L::Document.exports.last[:options] == { compress_images: false }, [@said, files]
    check 'xuất lần nữa thì không đè', edit('pdf' => '1-3') && files.include?('Hồ sơ tủ_V2.pdf') && L::Document.exports.last[:options].values_at(:start_page, :end_page) == [0, 2]
    Sketchup.define_singleton_method(:version) { '27.0.1' }
    check 'trang rời nhau từ bản 2024', edit('pdf' => '1,3-5') && L::Document.exports.last[:options][:page_range] == '1,3,4,5' && files.include?('Hồ sơ tủ_V3.pdf')
    Sketchup.define_singleton_method(:version) { '22.0.354' }
    before = files
    check 'SketchUp 2022: trang rời nhau thì nói, không ghi gì', !edit('pdf' => '1,3') && @said.include?('2024') && files == before, @said
    check 'đặt tên riêng', edit('pdf' => '1', 'ten' => 'Gửi khách') && files.include?('Gửi khách.pdf')
    check 'tên đã có hoặc có đường dẫn thì từ chối', !edit('pdf' => '1', 'ten' => 'Gửi khách') && !edit('pdf' => '1', 'ten' => '../x') && !edit('pdf' => '1', 'ten' => 'C:\\x')
    check 'không nói làm gì thì từ chối', !edit({}) && @said.include?('Chưa nói')
    File.write(File.join(@dir, 'Hồ sơ tủ_V4.layout'), '')
    check 'tên bản mới nhảy qua các bản đã có', C::LayoutBook.next_name(@file).end_with?('_V5') && C::LayoutBook.next_name(File.join(@dir, 'Kệ_V7.layout')).end_with?('Kệ_V8')
  end

  def self.labels
    fresh
    check 'chưa đọc file thì không nhận mã đối tượng', !edit('nhan' => [{ 'doi_tuong' => '2.4', 'noi_dung' => 'X' }]) && @said.include?('layout_info')
    call('layout_info', 'trang' => '2')
    check 'thay chữ và dời nhãn', edit('nhan' => [{ 'doi_tuong' => '2.4', 'noi_dung' => 'Ván MFC 17', 'doi' => [10, -5] }]), @said
    label = saved.pages[1].own.grep(L::Label)[0]
    spots = [label.leader_line.start_point, label.leader_line.end_point].map { |p| [(p.x * 25.4).round(2), (p.y * 25.4).round(2)] }
    check 'chữ đổi mà cỡ, font giữ nguyên', label.text.plain_text == 'Ván MFC 17' && label.text.style.font_size == 8.0 && label.text.style.font_family == 'Roboto'
    check 'chữ dời đi, đường dẫn theo chữ, đầu mũi tên đứng yên', (label.bounds.upper_left.x * 25.4).round(2) == 210 && spots == [[210.0, 48.0], [150.0, 80.0]], spots
    fresh
    call('layout_info', 'trang' => '2')
    edit('nhan' => [{ 'doi_tuong' => '2.4', 'doi' => [10, 0], 'ca_mui_ten' => true }])
    check 'dời cả mũi tên khi được nói', (saved.pages[1].own.grep(L::Label)[0].leader_line.end_point.x * 25.4).round(2) == 160
    fresh
    call('layout_info', 'trang' => '1-2')
    check 'thay chữ tự động thì nói, sửa layer dùng chung thì nói', edit('nhan' => [{ 'doi_tuong' => '1.1', 'noi_dung' => 'BÌA' }, { 'doi_tuong' => '1.2', 'doi' => [0, 1] }]) && @said.include?('chữ tự động') && @said.include?('mọi trang'), @said
    check 'chữ kích thước không cho thay tay', !edit('nhan' => [{ 'doi_tuong' => '2.2', 'noi_dung' => '700' }]) && @said.include?('theo số đo')
    File.binwrite(@file, File.binread(@file) + ' ')
    check 'file đổi sau khi đọc thì đòi đọc lại', !edit('nhan' => [{ 'doi_tuong' => '2.4', 'noi_dung' => 'X' }]) && @said.include?('đã đổi')
  end

  def self.frames
    fresh
    call('layout_info', 'trang' => '2-3')
    check 'đổi scene, tỉ lệ', edit('khung' => [{ 'doi_tuong' => '2.1', 'scene' => 'Mặt bằng', 'ti_le' => 25 }]) && saved.pages[1].own[0].then { |f| f.scene_name == 'Mặt bằng' && f.scale == 0.04 && f.drawn }, @said
    check 'scene không có thì liệt kê, không ghi', !edit('khung' => [{ 'doi_tuong' => '2.1', 'scene' => 'Mặt đứng Z' }]) && @said.include?('Mặt đứng A')
    check 'phối cảnh không đặt tỉ lệ', !edit('khung' => [{ 'doi_tuong' => '3.2', 'ti_le' => 10 }]) && @said.include?('phối cảnh') && files == ['Hồ sơ tủ_V2.layout']
  end

  def self.updating
    fresh
    model = Sketchup.active_model = Sketchup::Model.new
    home = @dir
    model.define_singleton_method(:path) { "#{home}/Tủ áo.skp" }
    model.define_singleton_method(:save_copy) { |to| File.write(to, AiChatLayoutTest.skp(['Phối cảnh', 'Mặt bằng'], 2)) && true }
    check 'cập nhật hình theo model đang mở', edit('cap_nhat' => 'dang_mo') && untouched?, @said
    doc = saved
    check 'các khung được vẽ lại theo model mới, giữ đúng scene theo tên', doc.frames.map { |f| [f.scene_name, f.drawn] }.values_at(1, 2) == [['Mặt bằng', 2], ['Phối cảnh', 2]], doc.frames.map { |f| [f.scene_name, f.drawn] }
    check 'scene không còn thì nói rõ', @said.include?('Mặt đứng A'), @said
    parts = C::Office::Zip.new(File.join(@dir, 'Hồ sơ tủ_V2.layout'))
    check 'các phần khác trong gói giữ nguyên', parts.xml('document.xml').include?('Tủ áo.skp') && parts.names.sort == ['doc.bin', 'document.xml', 'ref/8E1B22.skp']

    model.define_singleton_method(:path) { "#{home}/Nhà bếp.skp" }
    check 'model đang mở không phải model của file: từ chối', !edit('cap_nhat' => 'dang_mo') && @said.include?('Không chắc') && @said.include?('Tủ áo.skp'), @said
    File.write(File.join(@dir, 'Tủ áo mới.skp'), skp(SCENES, 5))
    check 'nói rõ đường dẫn .skp thì làm', edit('cap_nhat' => File.join(@dir, 'Tủ áo mới.skp')) && saved('Hồ sơ tủ_V3.layout').frames.map(&:drawn) == [5, 5, 5], @said
    check 'đường dẫn không có thì từ chối', !edit('cap_nhat' => "#{@dir}/khong.skp")
    fresh(parts: { 'document.xml' => 'a.skp b.skp', 'x/1.skp' => skp(SCENES), 'x/2.skp' => skp(SCENES) })
    File.write(File.join(@dir, 'a.skp'), skp(SCENES, 5))
    check 'file dùng nhiều model mà không rõ cái nào thì từ chối', !edit('cap_nhat' => "#{@dir}/a.skp") && @said.include?('nhiều model'), @said
    Sketchup.active_model = nil
  end

  def self.guarding
    fresh
    L::Document.drop = ->(doc) { doc.pages[4].own.pop }
    check 'đọc lại thấy trang khác bị mất hình thì bỏ, không để lại file', !edit('kich_thuoc' => { 'trang' => '2', 'nho' => 1 }, 'pdf' => '2') && @said.include?('trang 5') && files.empty? && untouched?, [@said, files]
    L::Document.drop = nil
    L::Document.class_eval { alias_method :true_export, :export; define_method(:export) { |file, _ = nil| File.write(file, 'dở') && raise(ArgumentError, 'đầy ổ đĩa') } }
    check 'xuất PDF hỏng giữa chừng thì dọn các file dở', !edit('kich_thuoc' => { 'nho' => 1 }, 'pdf' => 'tat_ca') && @said.include?('đầy ổ đĩa') && files.empty?, [@said, files]
    L::Document.class_eval { alias_method :export, :true_export }
    check 'thư mục tạm được dọn', Dir.glob(File.join(C::Store.run_dir, 'layout_*')).none? { |d| File.directory?(d) }
    schema = @tools.tools.select { |t| t['name'].start_with?('layout') }
    check 'mô tả hai công cụ gọn', JSON.generate(schema).size < 3600, JSON.generate(schema).size
    hidden = Object.send(:remove_const, :Layout)
    check 'máy không có LayOut API thì nói rõ', !call('layout_info') && @said.include?('SketchUp Pro')
    Object.const_set(:Layout, hidden)
  end

  def self.levels
    fresh(mode: 'plan')
    check 'Plan: đọc được, không ghi', call('layout_info') && !edit('pdf' => '1') && @said.include?('Plan') && files.empty?
    fresh(mode: 'default', allow: false)
    check 'Manual: hỏi, nói rõ sẽ ghi file nào; không cho thì không ghi', !edit('kich_thuoc' => { 'nho' => 1 }) && @asked.size == 1 && @asked[0][0] == [C::Risk::WRITE] && @asked[0][1] == [File.join(@dir, 'Hồ sơ tủ_V2.layout')] && files.empty?, @asked
    fresh(inside: false)
    check 'ngoài thư mục dự án thì hỏi', edit('kich_thuoc' => { 'nho' => 1 }) && @asked.map(&:first) == [[C::Risk::OUTSIDE]], @asked
    fresh(mode: 'default')
    @tools = C::Tools.new { |_kinds, files, _detail, &done| File.write(files[0], 'của người khác') && done.call(true) }
    @tools.gate = @gate
    check 'trong lúc chờ bấm có file khác trùng tên: không đè, không xoá', !edit('kich_thuoc' => { 'nho' => 1 }) && File.read(File.join(@dir, 'Hồ sơ tủ_V2.layout')) == 'của người khác', @said
    fresh(mode: 'auto', inside: false)
    check 'Auto: không hỏi khi là file mới', edit('kich_thuoc' => { 'nho' => 1 }) && @asked.empty?
  end
end

fails = AiChatLayoutTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
