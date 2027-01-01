# encoding: UTF-8
# Mở trình cài: rubyw --disable=gems chay.rb, với rubyw và tệp này nằm trong cap_nhat/goi_<bản>. Chỗ làm việc suy ra từ chỗ của tệp, không nhận đường dẫn từ ngoài
here = __dir__.dup.force_encoding('UTF-8')
%w[store win_process].each { |name| require File.expand_path("../../chat/#{name}.rb", here) }
%w[may cai].each { |name| require File.join(here, "#{name}.rb") }
folder = File.expand_path('../../../../..', here)
local, roaming = %w[LOCALAPPDATA APPDATA].map { |name| ENV[name].to_s.dup.force_encoding('UTF-8').tr('\\', '/') }
updates = VGD::AiChat::Updates
box = updates::WindowsBox.new(File.expand_path('../../../..', here), File.join(local, 'Programs/VGD_AI_Chat'))
updates::Installer.new(folder, box, updates::Keeper.new(File.join(folder, 'ban_cu'), local, roaming)).run
