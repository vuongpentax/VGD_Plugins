# frozen_string_literal: true

module VGD_Cabinet
  module UIRenderer
    remove_const(:TEMPLATE_PATH) if const_defined?(:TEMPLATE_PATH, false)
    TEMPLATE_PATH = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'VGD_Cabinet_UI.html').freeze
    remove_const(:THEME_DIR) if const_defined?(:THEME_DIR, false)
    # Bản sao bộ theme chung (shared/vgd-theme), do tools/sync_vgd_theme.py chép; không sửa tay.
    THEME_DIR = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'vgd-theme').freeze

    class << self
      def render(data, presets, defaults)
        template = File.read(TEMPLATE_PATH, mode: 'r:BOM|UTF-8')
        template
          .gsub('#{vgd_theme_css}') { theme_css }
          .gsub('#{vgd_controls_css}') { theme_file('vgd-controls.css') }
          .gsub('#{vgd_theme_js}') { theme_file('vgd-theme.js') }
          .gsub('#{presets_json}') { JSON.generate(presets.to_json).gsub('<', '\u003c') }
          .gsub('#{default_json}') { JSON.generate(defaults.to_json).gsub('<', '\u003c') }
          .gsub('#{initial_json}') { JSON.generate(data.to_json).gsub('<', '\u003c') }
      rescue => e
        warn("VGD_CABINET UI error: #{e.class}: #{e.message}")
        '<html><body><h3>VGD_CABINET</h3><p>Không thể nạp giao diện.</p></body></html>'
      end

      private

      def theme_file(name)
        File.read(File.join(THEME_DIR, name), mode: 'r:BOM|UTF-8')
      end

      # HtmlDialog#set_html không có thư mục gốc để tìm file, nên phông chữ của theme chung được nhúng thẳng vào CSS.
      def theme_css
        theme_file('vgd-theme.css').gsub(%r{url\("fonts/([^"/]+\.woff2)"\)}) do
          bytes = File.binread(File.join(THEME_DIR, 'fonts', Regexp.last_match(1)))
          %(url("data:font/woff2;base64,#{[bytes].pack('m0')}"))
        end
      end
    end
  end
end
