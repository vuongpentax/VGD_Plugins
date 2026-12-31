"""Danh sách công cụ gửi cho Claude."""


def _tool(name, look, description, properties, required=()):
    return {'name': name, 'description': description,
            'inputSchema': {'type': 'object', 'properties': properties, 'required': list(required)},
            'annotations': {'readOnlyHint': look, 'destructiveHint': name == 'run_maxscript', 'openWorldHint': False}}


TEXT, WHOLE, NUMBER, YES = {'type': 'string'}, {'type': 'integer'}, {'type': 'number'}, {'type': 'boolean'}
THREE = {'type': 'array', 'items': NUMBER}
TEXTS, WHOLES = {'type': 'array', 'items': TEXT}, {'type': 'array', 'items': WHOLE}

TOOLS = [
    _tool('scene_info', True, 'Xem cảnh 3ds Max đang mở: file, đơn vị, lớp, loại, camera, số mặt, RAM, phần đang chọn và từng món (id, cỡ, vị trí mm, số mặt, modifier). Gọi trước mọi việc khác. '
          'Lọc bằng ten, lop (tên lớp), loai (Box, light, camera...), dang_chon. bat_dau: xem tiếp từ số thứ tự đó.',
          {'ten': TEXT, 'lop': TEXT, 'loai': TEXT, 'dang_chon': YES, 'bat_dau': WHOLE}),
    _tool('build', False, 'Dựng nhiều khối hộp một lần (tấm ván, tường, sàn), cả lần là một bước Undo. co: [X, Y, Z] mm. Hình khác hộp: thay co bằng dinh (các đỉnh [x, y, z] mm) và mat (mỗi mặt là các số đỉnh, đếm từ 1, ngược chiều kim đồng hồ nhìn từ ngoài), o là chỗ của gốc. '
          'o: các chỗ đặt [[x, y, z], ...] mm, mỗi điểm là góc nhỏ nhất; nhiều điểm thì thành instance. lop: tên lớp. vat_lieu: tên vật liệu đang có trong cảnh. nhom: tên nhóm bọc tất cả.',
          {'viec': TEXT, 'nhom': TEXT, 'mon': {'type': 'array', 'items': {'type': 'object', 'required': ['ten'], 'properties': {
              'ten': TEXT, 'co': THREE, 'dinh': {'type': 'array', 'items': THREE}, 'mat': {'type': 'array', 'items': WHOLES}, 'o': {'type': 'array', 'items': THREE}, 'lop': TEXT, 'vat_lieu': TEXT}}}}, ['viec', 'mon']),
    _tool('modify', False, 'Sửa món có sẵn theo id. Cả danh sách viec là một bước Undo, hỏng một việc thì huỷ hết. lam: dich ([x, y, z] mm), '
          'xoay (goc độ, truc x|y|z, quanh: điểm mm, bỏ trống là tâm món), gan (ten, lop, vat_lieu), nhan_ban (dich, so bản, lien_ket: làm instance), an, hien, xoa, '
          'modifier (tên loại như TurboSmooth, chưa có thì thêm, có rồi thì sửa; thong_so {tên MAXScript: giá trị}, số đo dài viết "20mm"), bo_modifier.',
          {'viec': {'type': 'array', 'items': {'type': 'object', 'required': ['lam', 'id'], 'properties': {
              'lam': {'type': 'string', 'enum': ['dich', 'xoay', 'gan', 'nhan_ban', 'an', 'hien', 'xoa', 'modifier', 'bo_modifier']}, 'id': WHOLES, 'dich': THREE, 'goc': NUMBER,
              'truc': {'type': 'string', 'enum': ['x', 'y', 'z']}, 'quanh': THREE, 'ten': TEXT, 'lop': TEXT, 'vat_lieu': TEXT, 'so': WHOLE, 'lien_ket': YES,
              'modifier': TEXT, 'thong_so': {'type': 'object'}}}}}, ['viec']),
    _tool('run_maxscript', False, 'Chạy MAXScript trong 3ds Max, trả về giá trị của biểu thức cuối và chữ in bằng print, format. Số trong code là đơn vị hệ thống của cảnh, xem tỉ lệ ở scene_info. '
          'Không viết undo: mỗi lần gọi là một bước hoàn tác, lỗi thì tự huỷ. Chỉ xem số liệu thì khai biến bằng local. '
          'tep: chạy tệp .ms có sẵn theo đường dẫn đầy đủ, tham_so vào mảng vgdThamSo, rồi mới tới code. Code dài thì ghi ra tệp, sai thì sửa đúng dòng đó rồi chạy lại. '
          'Quá 120 giây, gần hết RAM hoặc thêm hơn 5 triệu mặt thì tự huỷ; vuot_nguong: người dùng đã đồng ý chạy việc nặng. '
          'xoa: đường dẫn đầy đủ các file sẽ xoá, đổi tên. ghi_de: đường dẫn đầy đủ các file sẽ ghi, lưu, xuất, render ra. Không khai thì bị chặn.',
          {'code': TEXT, 'tep': TEXT, 'tham_so': TEXTS, 'vuot_nguong': YES, 'xoa': TEXTS, 'ghi_de': TEXTS}),
    _tool('screenshot', True, 'Ảnh khung nhìn đang mở của 3ds Max để kiểm bằng mắt, rộng 800 px; rong tới 1600 khi cần soi kỹ. '
          'goc: góc chuẩn, tự phóng vừa cảnh. camera: nhìn qua camera tên đó. mon: phóng vừa các món có id này. '
          'luoi: canh (tô bóng kèm cạnh lưới) hoặc day (khung dây). Chụp xong khung nhìn trở lại như cũ. anh: render (render thử, 3ds Max đứng tới khi xong) hoặc vfb (ảnh render gần nhất).',
          {'rong': WHOLE, 'mon': WHOLES, 'luoi': {'type': 'string', 'enum': ['canh', 'day']}, 'anh': {'type': 'string', 'enum': ['render', 'vfb']}, 'goc': {'type': 'string', 'enum': ['tren', 'truoc', 'sau', 'trai', 'phai', 'phoi_canh']}, 'camera': TEXT}),
    _tool('macro', False, 'Lệnh, script đã cài thêm trong 3ds Max (macroscript). tim: tìm theo tên, nhóm, tệp. chay: số của lệnh cần chạy.', {'tim': TEXT, 'chay': WHOLE}),
    _tool('undo_last', False, 'Hoàn tác lần sửa gần nhất của mình khi vừa làm sai. Có thao tác khác xen vào thì từ chối, khi đó đừng tự lùi bằng cách khác.', {'ly_do': TEXT}),
    _tool('read_more', True, 'Xem tiếp kết quả dài gần nhất đã bị ngắt, từ ký tự bat_dau. Không chạy lại lệnh.', {'bat_dau': WHOLE}, ['bat_dau']),
]
