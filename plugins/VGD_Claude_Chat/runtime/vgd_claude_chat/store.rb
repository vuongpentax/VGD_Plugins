# encoding: UTF-8
require 'json'
require 'digest'
require 'fileutils'

module VGD
  module ClaudeChat
    # Cài đặt và lịch sử chat, lưu trên máy của từng người. Không lưu mật khẩu hay khoá đăng nhập.
    module Store
      MAX_LOG = 200
      # Số đoạn chat cũ giữ lại cho mỗi file SketchUp
      MAX_OLD = 10

      def self.root
        dir = File.join(ENV['LOCALAPPDATA'].to_s.dup.force_encoding('UTF-8').tr('\\', '/'), 'VGD_Claude_Chat')
        FileUtils.mkdir_p(dir)
        dir
      end

      # Thư mục tạm riêng của cửa sổ SketchUp này
      def self.run_dir
        dir = File.join(root, "run_#{Process.pid}")
        FileUtils.mkdir_p(dir)
        dir
      end

      def self.remove_run_dir
        FileUtils.rm_rf(File.join(root, "run_#{Process.pid}"))
      end

      def self.settings
        read_json(File.join(root, 'settings.json')) || {}
      end

      def self.save_setting(key, value)
        write_json(File.join(root, 'settings.json'), settings.merge(key => value))
      end

      def self.load_chat(model_path)
        return new_chat if model_path.empty?

        read_json(chat_file(model_path)) || new_chat
      end

      def self.save_chat(model_path, data)
        return if model_path.empty?

        data['log'] = data['log'].last(MAX_LOG)
        write_json(chat_file(model_path), data)
      end

      def self.new_chat
        { 'sessions' => {}, 'log' => [], 'old' => [] }
      end

      # Mở đoạn chat trống, cất đoạn đang có vào danh sách đoạn cũ
      def self.start_over(data)
        old = data['old'] || []
        old = [data.reject { |k, _| k == 'old' }.merge('at' => Time.now.strftime('%d/%m/%Y %H:%M'))] + old unless data['log'].empty?
        new_chat.merge('old' => old.first(MAX_OLD))
      end

      def self.chat_file(model_path)
        dir = File.join(root, 'chats')
        FileUtils.mkdir_p(dir)
        File.join(dir, "#{Digest::MD5.hexdigest(model_path.downcase.tr('\\', '/'))}.json")
      end

      def self.read_json(file)
        JSON.parse(File.read(file, encoding: 'UTF-8')) if File.file?(file)
      rescue JSON::ParserError
        nil
      end

      def self.write_json(file, data)
        File.write(file, JSON.pretty_generate(data), encoding: 'UTF-8')
      end
    end
  end
end
