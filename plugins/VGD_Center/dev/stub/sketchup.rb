# Stub tối thiểu thay cho SketchUp khi chạy test ngoài SketchUp (chỉ đủ cho test_center.rb).
def file_loaded?(_file) false end
def file_loaded(_file) end
MB_YESNO = 4
IDYES = 6
IDNO = 7

$stub_messages = []
$stub_opened_urls = []
$stub_answer = IDYES
$stub_installs = []
$stub_install = nil
$stub_plugins_dir = nil
$stub_save_path = nil
$stub_open_path = nil

module Sketchup
  def self.version; '24.0.553'; end
  def self.platform; :platform_osx; end
  def self.read_default(_section, _key, default = nil); default; end
  def self.write_default(*_args); end
  def self.extensions; {}; end
  def self.find_support_file(_name); $stub_plugins_dir; end
  # Như thật: giải nén vào Plugins. $stub_install (nếu có) thay phần giải nén, để giả lập cài lỗi hoặc dở dang.
  def self.install_from_archive(path, _overwrite)
    $stub_installs << path
    return $stub_install.call(path) if $stub_install
    stub_unzip(path).each { |name, data| stub_write(name, data) }
    true
  end
  def self.stub_write(name, data)
    target = File.join($stub_plugins_dir, name)
    FileUtils.mkdir_p(File.dirname(target))
    File.binwrite(target, data)
  end
  def self.stub_unzip(path)
    bytes = File.binread(path)
    count, _size, position = bytes.byteslice(bytes.rindex("PK\x05\x06".b) + 10, 10).unpack('vVV')
    Array.new(count) do
      fields = bytes.byteslice(position, 46).unpack('VvvvvvvVVVvvvvvVV')
      name = bytes.byteslice(position + 46, fields[10])
      local = fields[16]
      start = local + 30 + bytes.byteslice(local + 26, 4).unpack('vv').sum
      data = bytes.byteslice(start, fields[8])
      data = Zlib::Inflate.new(-Zlib::MAX_WBITS).inflate(data) if fields[4] == 8
      position += 46 + fields[10] + fields[11] + fields[12]
      [name.force_encoding('UTF-8'), data]
    end
  end
  # Như Sketchup.require thật: nạp file (bỏ đuôi cũng được) và ghi vào $LOADED_FEATURES
  def self.require(path); Kernel.require(path); end
end

module UI
  class Menu
    def add_item(_command); end
    def add_submenu(_name); self; end
  end
  class Command
    attr_accessor :tooltip, :status_bar_text, :small_icon, :large_icon
    def initialize(_title, &_block); end
  end
  class Toolbar
    def initialize(_name); end
    def add_item(_command); end
    def restore; end
  end
  def self.menu(_name); Menu.new; end
  def self.start_timer(_seconds, _repeat); end
  def self.messagebox(message, _type = 0); $stub_messages << message; $stub_answer; end
  def self.openURL(url); $stub_opened_urls << url; end
  def self.savepanel(*_args); $stub_save_path; end
  def self.openpanel(*_args); $stub_open_path; end
end
