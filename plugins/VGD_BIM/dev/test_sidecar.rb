# Save As sang tên khác: thư mục cạnh file SketchUp (bep_VGD_BIM) phải theo sang tên mới cùng ảnh (core/sidecar.rb, qua ModelSettings.folder).
# Lỗi gốc: thư mục mới chỉ có settings.json, thư mục ảnh con ở lại thư mục cũ nên món mất ảnh.
# Chạy: ruby dev/test_sidecar.rb
require 'tmpdir'
require 'json'
require 'fileutils'
Dir.mktmpdir do |dir|
  ENV['VGD_BIM_DATA_DIR'] = File.join(dir, 'may')
  module VGD; module BIM; def self.log(text); (@logs ||= []) << text; end; def self.logs; @logs ||= []; end; end; end
  %w[storage measure settings model_settings images].each { |f| require File.expand_path("../runtime/vgd_bim/core/#{f}", __dir__) }
  $fails = 0
  def ok(name, cond, detail = nil); puts "#{cond ? "PASS" : "FAIL"}  #{name}#{detail && !cond ? "  [#{detail}]" : ""}"; $fails += 1 unless cond; end
  MS = VGD::BIM::ModelSettings
  SK = File.join(dir, 'skp')
  FileUtils.mkdir_p(SK)
  class FakeModel
    attr_accessor :path
    def initialize(path = ''); @path = path; end
  end
  def put(path, text = 'x'); FileUtils.mkdir_p(File.dirname(path)); File.write(path, text); path; end
  def files_in(root)
    Dir.glob(File.join(root, '**', '*'), File::FNM_DOTMATCH).select { |p| File.file?(p) }.map { |p| p.sub("#{root}/", '') }.sort
  end
  ID = '11111111-2222-3333-4444-555555555555'

  # Thư mục của file bep.skp: cài đặt, ảnh chính, ảnh vị trí, ảnh phụ; kèm file tạm / sao lưu / xem trước không được chép
  def make_source(name)
    base = File.join(SK, "#{name}_VGD_BIM")
    put(File.join(base, 'settings.json'), '{"schema":1,"exclude_tags":["A"]}')
    put(File.join(base, ID, '101.png'), 'PNG-full')
    put(File.join(base, ID, '101_loc.png'), 'PNG-loc')
    put(File.join(base, ID, '101_x1.png'), 'PNG-x1')
    put(File.join(base, ID, '.preview_101.png'), 'tmp')
    put(File.join(base, ID, '101.tmp.png'), 'tmp')
    put(File.join(base, 'settings.json.bak'), 'bak')
    base
  end
  COPIED = %W[#{ID}/101.png #{ID}/101_loc.png #{ID}/101_x1.png settings.json].sort

  # ---- Save As: đường dẫn model đổi, lần truy cập kế tiếp phải chép thư mục sang tên mới ----
  old = make_source('bep')
  model = FakeModel.new(File.join(SK, 'bep.skp'))
  ok('mở file: ghi nhớ thư mục, chưa chép gì', MS.folder(model) == old && !File.exist?(File.join(SK, 'bep2_VGD_BIM')))
  model.path = File.join(SK, 'bep2.skp') # Save As
  new_dir = File.join(SK, 'bep2_VGD_BIM')
  ok('Save As: thư mục trả về là thư mục theo tên mới', MS.folder(model) == new_dir)
  ok('Save As: ảnh (chính, vị trí, phụ) và settings.json được chép sang thư mục mới', files_in(new_dir) == COPIED, files_in(new_dir).inspect)
  ok('Save As: nội dung ảnh giữ nguyên', File.read(File.join(new_dir, ID, '101.png')) == 'PNG-full' && File.read(File.join(new_dir, 'settings.json')).include?('"A"'))
  ok('Save As: không chép file tạm, bản sao lưu, ảnh xem trước', !File.exist?(File.join(new_dir, ID, '.preview_101.png')) && !File.exist?(File.join(new_dir, ID, '101.tmp.png')) && !File.exist?(File.join(new_dir, 'settings.json.bak')))
  ok('Save As: thư mục cũ còn nguyên (không xóa, không di chuyển)', files_in(old).size == 7, files_in(old).inspect)
  ok('Save As: ảnh đọc được bằng đường dẫn của Images (món vẫn có ảnh)', VGD::BIM::Images.info(nil, 101, File.join(new_dir, ID))[:has])

  # ---- Chỉ chép một lần: xóa ảnh ở thư mục mới rồi truy cập lại thì không chép lại ----
  File.delete(File.join(new_dir, ID, '101_x1.png'))
  MS.folder(model); MS.folder(model)
  ok('chép một lần: truy cập tiếp theo không chép lại ảnh người dùng đã xóa', !File.exist?(File.join(new_dir, ID, '101_x1.png')))

  # ---- Chuỗi Save As: bep2 (có ảnh mới thêm) -> bep3 ----
  put(File.join(new_dir, ID, '202.png'), 'PNG-new')
  model.path = File.join(SK, 'bep3.skp')
  third = MS.folder(model)
  ok('Save As lần hai: ảnh mới thêm ở bản trước cũng được chép', third == File.join(SK, 'bep3_VGD_BIM') && File.read(File.join(third, ID, '202.png')) == 'PNG-new' && File.exist?(File.join(third, ID, '101.png')))

  # ---- Không đè file đã có ở thư mục mới ----
  src = make_source('goc')
  existing = put(File.join(SK, 'dich_VGD_BIM', 'settings.json'), '{"schema":1,"exclude_tags":["MOI"]}')
  m = FakeModel.new(File.join(SK, 'goc.skp')); MS.folder(m)
  m.path = File.join(SK, 'dich.skp'); MS.folder(m)
  ok('không đè: settings.json đã có ở thư mục mới giữ nguyên', File.read(existing).include?('MOI'))
  ok('không đè: ảnh còn thiếu vẫn được chép bổ sung', File.exist?(File.join(SK, 'dich_VGD_BIM', ID, '101.png')))

  # ---- Các trường hợp không chép / không lỗi ----
  fresh = FakeModel.new(''); MS.folder(fresh)
  fresh.path = File.join(SK, 'moi.skp')
  ok('file chưa lưu rồi lưu lần đầu: không chép gì, không lỗi, không tạo thư mục thừa', MS.folder(fresh) == File.join(SK, 'moi_VGD_BIM') && !File.exist?(File.join(SK, 'moi_VGD_BIM')))
  lone = FakeModel.new(File.join(SK, 'khongcothumuc.skp')); MS.folder(lone)
  lone.path = File.join(SK, 'khongcothumuc2.skp')
  ok('thư mục cũ không tồn tại: không lỗi, không tạo thư mục mới rỗng', MS.folder(lone) && !File.exist?(File.join(SK, 'khongcothumuc2_VGD_BIM')))
  case_model = FakeModel.new(File.join(SK, 'Hoa.skp')); put(File.join(SK, 'Hoa_VGD_BIM', 'settings.json')); MS.folder(case_model)
  case_model.path = File.join(SK, 'HOA.skp')
  before = Dir.glob(File.join(SK, '*_VGD_BIM')).sort
  MS.folder(case_model)
  ok('chỉ đổi hoa / thường của tên: coi là cùng thư mục, không chép', Dir.glob(File.join(SK, '*_VGD_BIM')).sort == before)
  ok('model không hỗ trợ (nil, Object): không lỗi', MS.folder(nil).nil? && MS.folder(Object.new).nil?)
  other = FakeModel.new(File.join(SK, 'bep2.skp'))
  ok('model khác cùng đường dẫn không bị ảnh hưởng bởi model đã Save As', MS.folder(other) == File.join(SK, 'bep2_VGD_BIM'))

  # ---- Lỗi khi chép: không ném lỗi ra ngoài, ghi nhật ký ----
  err = make_source('loi')
  mm = FakeModel.new(File.join(SK, 'loi.skp')); MS.folder(mm)
  put(File.join(SK, 'loi2_VGD_BIM'), 'đây là FILE chứ không phải thư mục') # chặn tạo thư mục đích
  mm.path = File.join(SK, 'loi2.skp')
  raised = begin; MS.folder(mm); false; rescue StandardError; true; end
  ok('lỗi khi chép: không ném lỗi, có ghi nhật ký', !raised && VGD::BIM.logs.any? { |t| t.include?('Sidecar') || t.include?('thư mục') })

  # ---- Báo cho bảng đang mở đọc lại ảnh ----
  notified = 0
  VGD::BIM.define_singleton_method(:model_edited) { notified += 1 }
  src = make_source('tb')
  nm = FakeModel.new(File.join(SK, 'tb.skp')); MS.folder(nm)
  nm.path = File.join(SK, 'tb2.skp'); MS.folder(nm); MS.folder(nm)
  ok('chép xong báo một lần để bảng đang mở đọc lại ảnh', notified == 1, notified.to_s)

  # ---- Observer lúc lưu (ui/save_watcher.rb), SketchUp giả: sự kiện lưu bắn thì chép ngay, không cần ai đọc ảnh ----
  module Sketchup
    class ModelObserver; end
    class AppObserver; end
    @apps = []
    def self.add_observer(o); @apps << o; end
    def self.apps; @apps; end
    def self.active_model; $active; end
  end
  class WatchedModel < FakeModel
    attr_reader :observers
    def initialize(path); super; @observers = []; end
    def add_observer(o); @observers << o; end
  end
  require File.expand_path('../runtime/vgd_bim/ui/save_watcher', __dir__)
  SW = VGD::BIM::UI::SaveWatcher
  make_source('w')
  watched = WatchedModel.new(File.join(SK, 'w.skp')); $active = watched
  ok('start: gắn theo dõi cho model đang mở và đăng ký theo dõi model mở sau', SW.start && Sketchup.apps.size == 1 && watched.observers.size == 1)
  ok('attach hai lần cùng model: chỉ gắn một observer', !SW.attach(watched) && watched.observers.size == 1)
  watched.path = File.join(SK, 'w2.skp') # Save As
  ok('chưa có sự kiện lưu thì chưa chép', !File.exist?(File.join(SK, 'w2_VGD_BIM')))
  watched.observers.first.onPostSaveModel(watched)
  ok('sự kiện lưu (onPostSaveModel): chép ngay ảnh và cài đặt sang tên mới', files_in(File.join(SK, 'w2_VGD_BIM')) == COPIED)
  other = WatchedModel.new(File.join(SK, 'x.skp')); make_source('x')
  Sketchup.apps.first.onOpenModel(other)
  ok('mở file khác (onOpenModel): gắn theo dõi cho file đó', other.observers.size == 1)
  other.path = File.join(SK, 'x2.skp')
  other.observers.first.onSaveModel(other)
  ok('sự kiện onSaveModel cũng chép (an toàn khi gọi trùng với onPostSaveModel)', files_in(File.join(SK, 'x2_VGD_BIM')) == COPIED)
  broken = Object.new
  def broken.respond_to?(*); true; end
  def broken.add_observer(*); raise 'hỏng'; end
  def broken.path; ''; end
  ok('observer lỗi khi gắn: không ném lỗi ra ngoài SketchUp', SW.attach(broken) == false)

  puts
  puts $fails.zero? ? "TẤT CẢ ĐẠT" : "CÓ #{$fails} LỖI"
  exit($fails.zero? ? 0 : 1)
end
