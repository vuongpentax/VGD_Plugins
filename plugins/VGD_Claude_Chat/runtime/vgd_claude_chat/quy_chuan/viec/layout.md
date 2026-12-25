# Làm file LayOut bằng Ruby
> Dùng khi: làm, sửa, xuất file LayOut

Trước khi làm
1. Khung hình trong LayOut đọc file .skp đang nằm trên đĩa, không thấy phần chưa lưu. Model có thay đổi chưa lưu thì nhờ người dùng nhắn "lưu lại", đừng tự lưu.
2. Người dùng phải đóng file .layout đó trong LayOut trước, không thì LayOut lưu đè mất phần vừa sửa. Nhắc trước khi sửa.
3. Không sửa thẳng file có sẵn: mở ra rồi save sang tên mới cạnh bên (tên_v2.layout). Kiểm xong mới báo tên file mới. Chỉ ghi đè khi người dùng nhắn rõ tên file.

Quy tắc của API
- Toạ độ giấy là inch, gốc góc trên trái, Y đi xuống. 1 mm = 1 / 25.4.
- Tài liệu luôn còn ít nhất một trang, một layer. Đối tượng hoặc layer khoá: mở khoá, sửa, khoá lại.
- Chọn scene bằng viewport.scenes.index(tên), không tự đếm. FormattedText không nhận chữ rỗng.
- Đặt nhãn, kích thước đúng chỗ bằng viewport.model_to_paper_point(điểm 3D), không ước lượng.
- Thay chữ làm mất cỡ chữ và font: giữ style trước, gán lại sau.
- Tỉ lệ chỉ đặt được khi perspective = false; 1:50 là 1.0 / 50.

Dựng trang
```ruby
mm = 1 / 25.4
doc = Layout::Document.new
doc.page_info.width, doc.page_info.height = 420 * mm, 297 * mm
layer = doc.layers.first
page = doc.pages.first            # trang sau: doc.pages.add(tên)
view = Layout::SketchUpModel.new(Sketchup.active_model.path, Geom::Bounds2d.new(20 * mm, 20 * mm, 380 * mm, 230 * mm))
doc.add_entity(view, layer, page)
view.current_scene = view.scenes.index('TÊN SCENE') or raise 'Không có scene'
doc.add_entity(Layout::FormattedText.new('TÊN BẢN VẼ', Geom::Point2d.new(20 * mm, 270 * mm), Layout::FormattedText::ANCHOR_TYPE_TOP_LEFT), layer, page)
doc.save(đường dẫn mới)
```

Xuất PDF nét
- Đặt page_info.output_resolution và image_output_resolution = Layout::PageInfo::RESOLUTION_HIGH.
- Mỗi khung hình (cả khung nằm trong group): render_mode = Layout::SketchUpModel::HYBRID_RENDER rồi gọi render. Thiếu render thì PDF mất nét viền.
- doc.export(tên mới .pdf, compress_images: false). start_page đếm từ 0. Xem nhanh thì xuất .png, dpi: 50.
- Hatch mặt cắt (SketchUp 2027) không ra khi xuất bằng Ruby: nhờ người dùng xuất từ cửa sổ LayOut.
- File vẫn hiện hình cũ: file .layout giữ bản model nhúng cũ, nhờ người dùng mở Document Setup > References > Update.

Làm xong: mở lại file bằng Layout::Document.open, đếm trang, kiểm scene từng khung, rồi báo tên file và nhắc người dùng mở xem. Các trang không được giao thì phải y nguyên.
