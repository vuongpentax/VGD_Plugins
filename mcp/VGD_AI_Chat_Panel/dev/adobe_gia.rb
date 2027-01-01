# encoding: UTF-8
# Illustrator, Photoshop giả qua lớp WIN32OLE giả: DoJavaScript chạy mã trong adobe_gia.cjs (cần Node).
# VGD_GIA_DOI_CU=1: bản đời cũ, hình không có mã riêng, thiếu lệnh mới. VGD_GIA_KHO_LON=1: Illustrator khổ lớn.
require File.join(__dir__, 'corel_gia.rb')
require 'open3'

module Gia
  class Adobe < WIN32OLE
    has Visible: false
    attr_reader :kind, :calls

    def initialize(files)
      @files = files.map { |path| path.tr('\\', '/') }
      @calls = 0
    end

    def ask(what)
      @in, @out, = Open3.popen2('node', File.join(__dir__, 'adobe_gia.cjs'), self.class::KIND, *@files) unless @in
      @in.puts(JSON.generate(what))
      JSON.parse(@out.gets)
    end

    def see
      ask('xem' => 1)
    end

    def set(name, value)
      ask('dat' => [name, value])
    end

    def DoJavaScript(code)
      WIN32OLE.busy!
      raise 'mã phải là chữ ASCII' unless code.ascii_only?

      @calls += 1
      said = ask('ma' => code)
      raise WIN32OLERuntimeError, "DoJavaScript\n#{said['hong']}" if said['hong']

      said['duoc']
    end
  end

  class IllustratorApp < Adobe
    KIND = 'illus'
  end

  class PhotoshopApp < Adobe
    KIND = 'ps'
  end

  MORE['Illustrator.Application'] = IllustratorApp
  MORE['Photoshop.Application'] = PhotoshopApp
end
