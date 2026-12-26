# encoding: UTF-8

module VGD
  module ClaudeChat
    remove_const(:VERSION) if const_defined?(:VERSION, false)
    VERSION = '0.5.1-beta.18'
  end
end
