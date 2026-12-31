# encoding: UTF-8
# Nạp trước khung.rb: khung chat thấy CorelDRAW, Photoshop có trên máy, nhưng chương trình con nói chuyện với phần mềm giả (corel_gia.rb, adobe_gia.rb, cần Node).
# Trên Windows dùng Ruby của máy test, vì Ruby trong gói đã bỏ bớt thư viện mà phần mềm giả cần.
# VGD_TEST_COREL, VGD_TEST_PS: file đang mở sẵn trong từng phần mềm.
require 'rbconfig'
TracePoint.new(:class) do |trace|
  next unless trace.self.name == 'VGD::AiChat::Host'

  trace.disable
  # Khỏi chờ ba phút
  VGD::AiChat::Phone.send(:remove_const, :PATIENCE)
  VGD::AiChat::Phone.const_set(:PATIENCE, 5)
  VGD::AiChat::OfficeApps::App.class_eval do
    def found?
      %w[corel ps].include?(id)
    end

    def launch(file)
      ENV['VGD_GIA_FILE'] = ENV["VGD_TEST_#{id.upcase}"]
      fake, program = [File.join(__dir__, 'adobe_gia.rb'), File.expand_path('../app/office/noi.rb', __dir__)].map { |path| path.dup.force_encoding('UTF-8') }
      VGD::AiChat::WinProcess.new(%(cmd.exe /d /s /c ""#{WINDOWS ? 'ruby' : RbConfig.ruby}" -r "#{shown(fake)}" "#{shown(program)}" #{id} > "#{shown(file)}" 2> nul"), VGD::AiChat::Store.run_dir, true)
    end
  end
end.enable
