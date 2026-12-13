# encoding: UTF-8
require 'sketchup.rb'
dir = __dir__.dup.force_encoding(Encoding::UTF_8)
list_file = File.join(dir, 'code_files.rb')
# Kiểm tra cú pháp cả bộ file trước: lỗi ở đây thì không file nào được nạp. Danh sách file đọc lại từ đĩa (bản mới có
# thể thêm file); nếu bước kiểm tra lỗi thì trả danh sách cũ để bản đang chạy giữ nguyên.
RubyVM::InstructionSequence.compile_file(list_file)
old_list = VGD::Diagram::CODE_FILES
VGD::Diagram.send(:remove_const, :CODE_FILES)
begin
  load list_file
  files = VGD::Diagram::CODE_FILES.map { |name| File.join(dir, name + '.rb') }
  files.each { |path| RubyVM::InstructionSequence.compile_file(path) }
rescue ScriptError, StandardError
  VGD::Diagram.send(:remove_const, :CODE_FILES) if VGD::Diagram.const_defined?(:CODE_FILES, false)
  VGD::Diagram.const_set(:CODE_FILES, old_list)
  raise
end
reopen = defined?(VGD::Diagram::Dialog) && VGD::Diagram::Dialog.visible?
VGD::Diagram::Dialog.close if defined?(VGD::Diagram::Dialog)
# Bỏ hằng số cũ để nạp lại đúng giá trị mới (tránh cảnh báo khi định nghĩa lại).
VGD::Diagram.send(:remove_const, :VERSION) if VGD::Diagram.const_defined?(:VERSION, false)
# Mp4Export có thể chưa tồn tại khi tải lại từ bản cũ hơn (chưa có file này): bỏ qua nếu chưa có.
%i[Tree ModelIO Scene Phasing Mp4Export GlbWriter ModelExport Dialog].each do |name|
  next unless VGD::Diagram.const_defined?(name, false)
  mod = VGD::Diagram.const_get(name, false)
  mod.constants(false).each { |constant| mod.send(:remove_const, constant) }
end
files[0..-2].each { |path| load path }
load files.last # main: không đăng ký lại menu, toolbar (có cờ @registered)
VGD::Diagram.show_dialog if reopen
