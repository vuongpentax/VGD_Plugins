# encoding: UTF-8
# Danh sách file mã của plugin, theo thứ tự nạp (main nạp cuối). Là MỘT nơi duy nhất: main.rb dùng lúc mở SketchUp,
# reload.rb dùng khi "Tải lại code". Thêm file mới thì thêm ở đây và ở dev/package.py.
module VGD
  module Render
    CODE_FILES = %w[version core/tree core/model_io core/scene core/phasing core/mp4_export core/glb_writer core/render_materials core/render_library core/render_lights core/render_assets core/render_scatter core/model_export core/render_views core/render_env core/render_output core/render_objects core/render_queue core/render_look core/render_favorites core/live_sync ui/dialog ui/light_tool main].freeze unless const_defined?(:CODE_FILES, false)
  end
end
