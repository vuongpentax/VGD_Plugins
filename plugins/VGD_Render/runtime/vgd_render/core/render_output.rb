# encoding: UTF-8
require 'base64'
require 'fileutils'

module VGD
  module Render
    # Ghi file xuất từ khung Render (tab Xuất, giai đoạn 5): giao diện vẽ ảnh rồi gửi từng đoạn base64, ở đây ghép vào
    # file tạm "<file>.part" và đổi tên khi đủ (ghi dở hoặc hủy thì không để lại file hỏng). Không gọi API SketchUp.
    module RenderOutput
      # Loại xuất: tiêu đề hộp lưu, đuôi tên gợi ý, định dạng cho phép (định dạng đầu là mặc định).
      KINDS = {
        'image' => { title: 'Lưu ảnh render', suffix: 'render', formats: %w[png jpg] },
        'video' => { title: 'Lưu video render', suffix: 'render', formats: %w[mp4] },
        'panorama' => { title: 'Lưu ảnh 360°', suffix: '360', formats: %w[png jpg] }
      }.freeze
      # Tên phụ của file (ảnh kênh...): rỗng là file chính; chữ thường, số, gạch ngang.
      KEY = /\A([a-z0-9]+(-[a-z0-9]+)*)?\z/
      EXTS = %w[png jpg mp4 webm].freeze

      # Tên gợi ý trong hộp lưu: tên model (chưa lưu thì vgd) + đuôi của loại.
      def self.default_name(model_path, kind, format)
        base = model_path.to_s.empty? ? 'vgd' : File.basename(model_path.to_s, '.skp')
        "#{base}-#{KINDS.fetch(kind)[:suffix]}.#{format}"
      end

      # Một lần xuất: path là file chính người dùng chọn; file phụ (key) nằm cạnh, tên "<tên>-<key>.<đuôi>".
      class Job
        attr_reader :files, :folder

        def initialize(path)
          @folder = File.dirname(path)
          @base = File.basename(path, File.extname(path))
          @files = []
          @current = nil
        end

        def path_for(key, ext)
          raise ArgumentError, "Tên file phụ không hợp lệ: #{key}" unless KEY.match?(key.to_s)
          raise ArgumentError, "Định dạng không hợp lệ: #{ext}" unless EXTS.include?(ext)
          name = key.to_s.empty? ? @base : "#{@base}-#{key}"
          File.join(@folder, "#{name}.#{ext}")
        end

        # Một đoạn: index 0 mở file mới; các đoạn sau phải đúng thứ tự và cùng file; done thì đổi tên thành file thật.
        def write(key, ext, index, data, done)
          target = path_for(key, ext)
          index = Integer(index)
          if index.zero?
            discard
            @current = { target: target, temp: "#{target}.part", next: 0 }
            File.binwrite(@current[:temp], '')
          end
          raise ArgumentError, 'Đoạn dữ liệu sai thứ tự.' unless @current && @current[:target] == target && @current[:next] == index
          File.open(@current[:temp], 'ab') { |f| f.write(Base64.decode64(data.to_s)) }
          @current[:next] += 1
          finish if done
          target
        end

        # File đã có sẵn trên đĩa (video ghép bằng ffmpeg ở thư mục tạm): chuyển về đúng tên như file ghi từng đoạn.
        def place(source, key, ext)
          target = path_for(key, ext)
          File.delete(target) if File.exist?(target) # Windows không đổi tên đè lên file có sẵn
          FileUtils.mv(source, target)
          @files << target unless @files.include?(target)
          target
        end

        # Bỏ file đang ghi dở (hủy, lỗi).
        def discard
          return unless @current
          File.delete(@current[:temp]) if File.exist?(@current[:temp])
          @current = nil
        end

        private

        def finish
          target = @current[:target]
          File.delete(target) if File.exist?(target) # Windows không đổi tên đè lên file có sẵn
          File.rename(@current[:temp], target)
          @files << target unless @files.include?(target)
          @current = nil
        end
      end
    end
  end
end
