# encoding: UTF-8
require 'json'
require_relative 'model_io'
require_relative 'render_env'

module VGD
  module Render
    # Thiết lập theo Scene (từ 0.20.0-beta.51, như danh sách Scene của D5): mỗi góc nhìn đã lưu / Scene SketchUp có thể
    # mang thiết lập riêng = môi trường và hậu kỳ (như RenderEnv) + phơi sáng và mặt cắt gần (bảng Camera). Góc nhìn đã
    # lưu giữ nó trong danh sách (render_views.rb), Scene SketchUp trong thuộc tính của chính Scene (khóa render_look).
    # Cách lưu của model: Lưu riêng từng scene (mặc định, đổi Scene thì đọc thiết lập của Scene) hoặc Áp cho tất cả
    # (đổi Scene giữ thiết lập đang dùng). Scene chưa có thiết lập riêng (model cũ): dùng thiết lập chung như trước.
    # Cùng giới hạn với anim/render_look.js.
    module RenderLook
      extend self

      PAGE_KEY = 'render_look'.freeze
      MODE_KEY = 'render_scene_mode'.freeze
      MODES = %w[separate all].freeze
      EXPOSURE = (-3.0..3.0).freeze # EV, như bảng Camera (render_camera.js)
      CLIP = (0.0..20.0).freeze     # mét, mặt cắt gần, 0 = tắt

      # Thiết lập hợp lệ từ dữ liệu bất kỳ, hoặc nil khi không phải Hash / thiếu phần môi trường (không đoán).
      def clean(raw)
        return nil unless raw.is_a?(Hash) && raw['env'].is_a?(Hash)
        { 'env' => RenderEnv.clean(raw['env']), 'exposure' => clamp(EXPOSURE, raw['exposure']), 'clip' => clamp(CLIP, raw['clip']) }
      end

      def mode(model)
        value = model.get_attribute(ModelIO::DICT, MODE_KEY)
        MODES.include?(value) ? value : 'separate'
      end

      # Đổi cách lưu trong một thao tác; Lưu riêng là mặc định nên xóa thuộc tính.
      def set_mode(model, value)
        raise ArgumentError, 'Cách lưu Scene không hợp lệ.' unless MODES.include?(value)
        operation(model, 'VGD Render: cách lưu Scene') do
          value == 'separate' ? model.delete_attribute(ModelIO::DICT, MODE_KEY) : model.set_attribute(ModelIO::DICT, MODE_KEY, value)
        end
      end

      def page_look(page)
        text = page.respond_to?(:get_attribute) ? page.get_attribute(ModelIO::DICT, PAGE_KEY) : nil
        text.is_a?(String) && !text.empty? ? clean(JSON.parse(text)) : nil
      rescue JSON::ParserError
        nil
      end

      # Lưu thiết lập cho Scene id "su-N" (look nil: bỏ, Scene dùng thiết lập chung) trong một thao tác. Scene phải còn
      # đúng tên lúc giao diện gửi; sai, hoặc thiết lập sai, thì ArgumentError, không ghi gì. Không đổi camera Scene.
      def set_page_look(model, id, name, look)
        index = id.to_s[/\Asu-(\d+)\z/, 1]
        page = index && model.pages.to_a[index.to_i]
        raise ArgumentError, 'Scene đã đổi trong SketchUp, hãy chọn lại.' unless page && page.name.to_s == name.to_s
        data = look.nil? ? nil : clean(look)
        raise ArgumentError, 'Thiết lập Scene không hợp lệ.' if !look.nil? && data.nil?
        operation(model, 'VGD Render: thiết lập Scene') do
          data ? page.set_attribute(ModelIO::DICT, PAGE_KEY, JSON.generate(data)) : page.delete_attribute(ModelIO::DICT, PAGE_KEY)
        end
      end

      # Mã ảnh HDRI mà thiết lập theo Scene đang dùng (góc nhìn đã lưu, Scene SketchUp, việc trong hàng chờ): RenderEnv.write
      # giữ lại các ảnh này khi đổi môi trường chung.
      def hdri_ids(model)
        looks = RenderViews.read(model).map { |view| view['look'] }
        pages = model.respond_to?(:pages) && model.pages ? model.pages.to_a : []
        looks.concat(pages.map { |page| page_look(page) })
        RenderQueue.read(model).each do |item|
          looks << item['look']
          looks.concat((item['cams'] || []).map { |cam| cam['look'] })
        end
        looks.compact.map { |look| look['env']['sky']['hdri'] }.compact.uniq
      end

      private

      def clamp(range, value)
        return 0.0 unless value.is_a?(Numeric) && value.to_f.finite?
        [[value.to_f, range.min].max, range.max].min.round(3)
      end

      def operation(model, name)
        model.start_operation(name, true)
        begin
          yield
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
      end
    end
  end
end
