# encoding: UTF-8
require 'sketchup.rb'
require 'extensions.rb'
require File.join(__dir__.dup.force_encoding('UTF-8'), 'vgd_ai_chat', 'version.rb')

module VGD
  module AiChat
    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('VGD AI Chat', 'vgd_ai_chat/main')
      extension.creator = 'VGD'
      extension.version = VERSION
      extension.description = 'Chat với Claude, Gemini hoặc ChatGPT ngay trong SketchUp. Mỗi người dùng tài khoản của mình.'
      Sketchup.register_extension(extension, true)
      file_loaded(__FILE__)
    end
  end
end
