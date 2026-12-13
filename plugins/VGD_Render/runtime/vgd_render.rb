# encoding: UTF-8
require 'sketchup.rb'
require 'extensions.rb'
require_relative 'vgd_render/version'
module VGD
  module Render
    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('VGD Render', 'vgd_render/main')
      extension.description = 'Render thời gian thực cho model SketchUp bằng three.js (WebGL), cách dùng giống D5 Render.'
      extension.version = VERSION
      extension.creator = 'VGD'
      Sketchup.register_extension(extension, true)
      file_loaded(__FILE__)
    end
  end
end
