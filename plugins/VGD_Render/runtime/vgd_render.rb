# encoding: UTF-8
require 'sketchup.rb'
require 'extensions.rb'
require_relative 'vgd_render/version'
module VGD
  module Render
    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('VGD Render', 'vgd_render/main')
      extension.description = 'Render thời gian thực kiểu D5 và sơ đồ lắp ráp (cấu kiện, số lượng, thứ tự lắp, video lắp ráp).'
      extension.version = VERSION
      extension.creator = 'VGD'
      Sketchup.register_extension(extension, true)
      file_loaded(__FILE__)
    end
  end
end
