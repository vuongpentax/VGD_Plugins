# encoding: UTF-8

module VGD
  module AiChat
    remove_const(:VERSION) if const_defined?(:VERSION, false)
    VERSION = '0.6.0-beta.11'
  end
end
