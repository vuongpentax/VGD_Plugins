'use strict';
// Dịch giao diện sang tiếng Anh. Mã nguồn vẫn viết tiếng Việt; khi Cài đặt chọn English, mọi chữ hiện ra trong cửa sổ
// (nội dung, ô gợi ý, chú thích, nhãn trợ năng) được đổi tại chỗ qua từ điển bên dưới. Chữ chưa có trong từ điển giữ nguyên tiếng Việt.
// Chuỗi có số / tên xen vào dùng các mẫu (rule). Báo cáo CSV và hộp thoại gốc của SketchUp không đi qua đây.
// Khoá của từ điển là chữ đã cắt khoảng trắng đầu / cuối (translateText tự cắt rồi ghép lại).
const VGD_I18N=(()=>{
  const EN={
    // --- Khung, tab, thanh trạng thái ---
    'Chuyển sang giao diện tối':'Switch to dark theme','Chuyển sang giao diện sáng':'Switch to light theme',
    'Dữ liệu mô hình nội thất':'Interior model data','Bảng khối lượng':'Quantity table','Thông tin':'Information','Quét & xuất':'Scan & export',
    'Phân loại':'Classify','Soạn tag':'Tag editor','Hình ảnh':'Images','Cài đặt':'Settings','Chức năng':'Functions',






    'Dữ liệu mô hình · VGD':'Model data · VGD','Hủy':'Cancel','Xác nhận chuyển đổi':'Confirm conversion','Xem trước chuyển đổi':'Preview conversion',
    'Sẵn sàng.':'Ready.','Đang đọc dữ liệu…':'Reading data…',
    // --- Chung ---
    'Có':'Yes','Không':'No','Chưa có dữ liệu để hiển thị.':'No data to show.','Tất cả':'All','cái':'pcs','Đóng':'Close','Xóa':'Delete','Sửa':'Edit','Bỏ qua':'Skip','Thao tác':'Actions',
    'Chưa đặt tên':'Unnamed','Chưa có vật liệu':'No material','Chưa phân loại':'Unclassified','Nhóm':'Group','Thành phần':'Component','Trạng thái':'Status',
    // --- Thông tin ---
    'Mẫu hạng mục':'Item template','Chọn mẫu hạng mục…':'Choose an item template…','Thông tin bổ sung · Hoàn thiện, hãng, sản phẩm, ghi chú':'More info · Finish, manufacturer, product, note',
    'Cập nhật':'Update','Nhiều giá trị · Giữ nguyên':'Multiple values · Keep as is','Chưa chọn':'Not selected',
    'Ví dụ: Tủ áo phòng ngủ chính':'Example: Master bedroom wardrobe','Ví dụ: Phòng khách':'Example: Living room','Ví dụ: Tầng 1':'Example: Floor 1',
    'Đánh dấu các trường cần sửa. Trường không đánh dấu sẽ giữ nguyên; đánh dấu và để trống để xóa nội dung.':'Tick the fields to change. Unticked fields stay as they are; tick and leave empty to clear a field.',
    'Hãy chọn Có hoặc Không cho mục đưa vào bảng khối lượng.':'Choose Yes or No for "Include in quantity table".',
    'Thông tin đối tượng':'Object information','Hãy chọn nhóm hoặc đồ nội thất trong SketchUp để bắt đầu.':'Select a group or furniture in SketchUp to begin.',
    'Áp dụng thông tin':'Apply information','Xóa dữ liệu VGD':'Clear VGD data','Thông tin từ SketchUp · Chỉ xem':'Information from SketchUp · View only',
    'Loại / Nguồn':'Type / Source','Tên đối tượng / Định nghĩa':'Object name / Definition','Thẻ / Vật liệu':'Tag / Material',
    'Rộng × Sâu × Cao (mm)':'Width × Depth × Height (mm)',
    // --- Quét & xuất ---
    'Phạm vi quét':'Scan scope','Toàn bộ model':'Whole model','Group / đối tượng đang chọn':'Selected groups / objects',
    'Quét cả mặt (để tính m²)':'Scan faces too (to compute m²)',
    'Quét cả mặt sẽ chậm hơn với model lớn. Tắt nếu chỉ cần đếm group / component.':'Scanning faces is slower on large models. Turn it off if you only need to count groups / components.',
    'Đang tắt quét mặt: diện tích và số liệu theo mặt sẽ để trống.':'Face scanning is off: areas and face-based figures stay empty.',
    'Thống kê thành phần của mô hình':'Model component statistics','Tên định nghĩa':'Definition name','Tên đối tượng':'Object name','Số lượng':'Quantity',
    'Rộng × Sâu × Cao mẫu (mm)':'Sample width × depth × height (mm)',
    'Diện tích vật liệu · Khối lượng hình học gốc':'Material area · Raw geometry quantity',
    'Diện tích mặt trước có tính vật liệu kế thừa. Mặt sau có sơn được báo riêng. Số liệu chưa trừ hao hụt hoặc phần che khuất.':'Front-face area includes inherited materials. Painted back faces are reported separately. Figures do not subtract waste or hidden parts.',
    'Vật liệu':'Material','Mặt trước (m²)':'Front faces (m²)','Mặt sau có sơn (m²)':'Painted back faces (m²)','Số mặt trước':'Front face count',
    'Xuất báo cáo để mở trong Excel':'Export reports to open in Excel','Danh mục đối tượng':'Object list',
    'Mã, mô tả, nhóm hạng mục, khu vực, tầng, đơn vị, kích thước và nguồn dữ liệu.':'Code, description, item group, zone, floor, unit, size and data source.',
    'Thống kê thành phần':'Component statistics','Số lần xuất hiện theo định nghĩa, tên, thẻ, vật liệu và kích thước mẫu.':'Occurrences by definition, name, tag, material and sample size.',
    'Diện tích vật liệu gốc':'Raw material area','Diện tích mặt trước và mặt sau có sơn. Chưa phải khối lượng báo giá đã kiểm duyệt.':'Front and painted back face areas. Not a reviewed quotation quantity.',
    'Kết quả kiểm tra':'Check results','Danh sách thông tin thiếu, lỗi đơn vị và cảnh báo cần xem lại.':'Missing information, unit errors and warnings to review.',
    'Báo cáo chưa tính đơn giá hoặc thành tiền. File CSV dùng tiếng Việt UTF-8, dấu chấm phẩy tách cột và dấu phẩy thập phân. Nếu Excel chưa tách cột, vào Dữ liệu → Từ văn bản/CSV, chọn UTF-8 và dấu chấm phẩy.':'Reports do not include unit prices or amounts. CSV files are UTF-8 Vietnamese, with semicolon-separated columns and decimal commas. If Excel does not split the columns, use Data → From Text/CSV and choose UTF-8 and semicolon.',
    // --- Phân loại, quy tắc, kiểm tra ---
    'Quy tắc':'Rules','Kiểm tra':'Check','Phân loại / Chuyển đổi mô hình':'Classify / Convert model','Lưu quy tắc để dùng lại':'Save rule for reuse',
    'Xem trước quy tắc vật liệu':'Preview material rule',
    'Chọn một dòng → sửa thông tin → xem trước → xác nhận. Dữ liệu VGD đã có được giữ nguyên. Với vật liệu, chỉ lưu quy tắc phân loại.':'Pick a row → edit the information → preview → confirm. Existing VGD data is kept. For materials, only the classification rule is saved.',
    'Tìm tên đối tượng hoặc vật liệu…':'Search object or material name…','Nguồn':'Source','Số lượng / Có thể ghi':'Count / Writable','Gợi ý hạng mục':'Suggested item',
    'Độ tin cậy / Căn cứ':'Confidence / Basis','Chưa có gợi ý':'No suggestion','Chỉnh thông tin':'Edit information',
    'Toàn bộ mô hình':'Whole model','Đối tượng đang chọn':'Selected objects','Đối tượng đã quét':'Scanned objects','Sẵn sàng':'Ready','Cảnh báo':'Warnings','Có lỗi':'Errors',
    'Bấm vào dòng kết quả để chọn và phóng tới đúng đối tượng trong SketchUp. Đối tượng chưa phân loại không bị coi là lỗi.':'Click a result row to select and zoom to that object in SketchUp. Unclassified objects are not treated as errors.',
    'Đối tượng / Đường dẫn':'Object / Path','Nội dung kiểm tra':'Check details','Xuất kết quả kiểm tra':'Export check results',
    'Thêm quy tắc phân loại':'Add classification rule','Sửa quy tắc phân loại':'Edit classification rule','Dựa trên':'Based on','Tên nguồn cần khớp':'Source name to match',
    'Lưu quy tắc':'Save rule','Hãy nhập tên nguồn cần khớp.':'Enter the source name to match.','Quy tắc phân loại':'Classification rules',
    'Lưu cách phân loại theo tên để dùng lại. Quy tắc nằm trong file SketchUp; xuất / nhập để dùng ở model khác.':'Save name-based classification to reuse. Rules live in the SketchUp file; export / import to use them in other models.',
    'Tên nguồn':'Source name','Hạng mục':'Item','Thêm quy tắc':'Add rule','Xuất bộ quy tắc':'Export rule set','Nhập bộ quy tắc':'Import rule set',
    'Nâng cao · Chỉnh dữ liệu kỹ thuật':'Advanced · Edit technical data','Tên trường kỹ thuật giữ nguyên để các plugin VGD dùng chung dữ liệu.':'Technical field names stay unchanged so VGD plugins share the same data.',
    'Lưu dữ liệu kỹ thuật':'Save technical data','Dữ liệu kỹ thuật không đúng định dạng.':'The technical data is not in a valid format.',
    'Xem trước':'Preview',
    'Chỉ lưu quy tắc vật liệu; các mặt hình học không được chuyển thành đối tượng BIM.':'Only the material rule is saved; geometry faces are not converted into BIM objects.',
    'Đối tượng lồng trong định nghĩa dùng chung sẽ nhận cùng dữ liệu ở mọi lần xuất hiện.':'Objects nested in a shared definition receive the same data at every occurrence.',
    'Quy tắc phân loại sẽ được lưu để dùng lại.':'The classification rule will be saved for reuse.','Giữ nguyên hình học, tên, thẻ và vật liệu.':'Geometry, names, tags and materials stay unchanged.',
    // --- Soạn tag ---
    
    'Tên tag':'Tag name','Mới':'New','Có trong model':'In model','Có trong model · đang ẩn':'In model · hidden','Chưa có trong model':'Not in model',
    'Thêm tag':'Add tag','Lưu bộ tag':'Save tag set','Nhập Excel (CSV)':'Import Excel (CSV)','Nhập JSON':'Import JSON','Xuất Excel (CSV)':'Export Excel (CSV)','Xuất JSON':'Export JSON',
    
    'Chọn tag':'Choose tag','Gán tag':'Assign tag','Hãy lưu bộ tag trước, rồi chọn tag để gán.':'Save the tag set first, then choose a tag to assign.',
    
    'Nhóm hạng mục':'Item group','Phần thô':'Rough work','Hoàn thiện':'Finishing','Đồ rời':'Loose furniture','Thiết bị':'Equipment','Khác':'Other',
    // --- Bảng khối lượng ---
    'Chưa lưu file SketchUp. Hãy lưu file (Ctrl+S) rồi thử lại: ảnh và cài đặt được lưu trong thư mục cạnh file SketchUp.':'The SketchUp file is not saved. Save it (Ctrl+S) and try again: images and settings are stored in a folder next to the SketchUp file.',
    'Chưa có thư mục ảnh. Thư mục sẽ được tạo khi bạn chụp ảnh đầu tiên hoặc đổi cài đặt.':'There is no image folder yet. It is created when you take the first photo or change a setting.',
    'Đã đổi cài đặt (file SketchUp chưa lưu nên cài đặt chỉ giữ trong phiên này; hãy lưu file).':'Settings changed (the SketchUp file is not saved, so they are kept for this session only; save the file).',
    'Thư mục ảnh và cài đặt':'Image and settings folder','Chưa lưu file SketchUp':'SketchUp file not saved yet',
    'Thư mục ảnh và cài đặt của file SketchUp này, nằm cạnh file SketchUp. Khi gửi file đi, hãy gửi kèm thư mục này.':'Image and settings folder of this SketchUp file, next to the file. When you send the file, send this folder with it.',
    'Gửi kèm thư mục này khi gửi file SketchUp để giữ ảnh, cột và tag loại trừ.':'Send this folder along with the SketchUp file to keep images, columns and excluded tags.',
    'Thư mục sẽ được tạo khi bạn chụp ảnh hoặc đổi cài đặt.':'The folder is created when you take a photo or change a setting.',
    'Chưa lưu file SketchUp. Hãy lưu file (Ctrl+S): ảnh và cài đặt sẽ nằm trong thư mục cạnh file.':'The SketchUp file is not saved. Save it (Ctrl+S): images and settings go in a folder next to the file.',
    'Thêm sheet':'Add sheet','Thêm sheet (sao chép cài đặt của sheet đang mở)':'Add sheet (copies the settings of the open sheet)','Bấm để mở · kéo để đổi chỗ · bấm đúp hoặc F2 để đổi tên · bấm phải để nhân đôi hoặc xóa':'Click to open · drag to reorder · double-click or F2 to rename · right-click to duplicate or delete',
    'Khóa sheet này: giữ các món đang có trong bảng, không đổi khi chọn món khác trong SketchUp.':'Lock this sheet: keep the items currently in the table, unchanged when you select other items in SketchUp.',
    'Đang khóa: sheet giữ các món đã khóa, không đổi theo lựa chọn. Bấm để mở khóa.':'Locked: this sheet keeps its locked items and ignores the selection. Click to unlock.',
    'Khóa sheet này':'Lock this sheet','Mở khóa sheet này':'Unlock this sheet',
    'Tên sheet':'Sheet name','Nhân đôi':'Duplicate','Xóa sheet':'Delete sheet','Bấm lần nữa để xóa':'Click again to delete','Tối đa 20 sheet.':'At most 20 sheets.',
    'Tên sheet không được để trống.':'The sheet name cannot be empty.','Đã có sheet tên này. Hãy đặt tên khác.':'A sheet with this name already exists. Choose another name.','Phải còn ít nhất một sheet.':'At least one sheet must remain.',
    'Cầu nối dữ liệu':'Data bridge','Cầu nối dữ liệu · nhập từ Excel / CSV':'Data bridge · import from Excel / CSV','Chọn file Excel / CSV…':'Choose Excel / CSV file…','Chọn file khác…':'Choose another file…',
    'Đọc file Excel (.xlsx, trang tính đầu) hoặc CSV rồi cập nhật dữ liệu chữ của các món đang có trong bảng (tên, mô tả, xuất xứ, liên kết, quy cách, đơn giá, cột chữ tự thêm). Không đổi tag, vật liệu, tầng, phòng. File Excel xuất từ BIM nhập lại được nếu có cột VGD ID hoặc Mã đối tượng.':'Reads an Excel file (.xlsx, first sheet) or CSV and updates the text data of the items in the table (name, description, origin, link, size, unit price, custom text columns). Tags, materials, levels and rooms are not changed. An Excel file exported from BIM can be imported back if it has a VGD ID or Object code column.',
    'Khớp theo':'Match by','Cột của file dùng để khớp':'File column used for matching','(chọn cột)':'(choose column)','(bỏ qua)':'(skip)','Cột của file → trường cần nhập (để trống = bỏ qua)':'File column → field to import (blank = skip)',
    'Không có trong bảng':'Not in the table','Trùng khóa trong bảng, bỏ qua':'Duplicate key in the table, skipped','Khóa lặp trong file, bỏ qua':'Key repeated in the file, skipped','Bị khóa, bỏ qua':'Locked, skipped',
    'Hãy chọn cột của file dùng để khớp.':'Choose the file column used for matching.','Hãy chọn ít nhất một cột để nhập.':'Choose at least one column to import.',
    'Sửa bằng plugin dựng hình':'Edit with the building plugin','Hãy chọn đúng một dòng (món do plugin dựng hình tạo ra) để sửa bằng plugin.':'Select exactly one row (an item created by a building plugin) to edit with the plugin.',
    'Món này không do plugin dựng hình tạo ra nên không có gì để sửa bằng plugin.':'This item was not created by a building plugin, so there is nothing to edit with a plugin.',
    'Mở plugin đã dựng ra món đang chọn (ví dụ VGD Structure) ở đúng phần tử để sửa. VGD_BIM chỉ gọi plugin, không tự sửa hình của plugin khác':'Opens the plugin that built the selected item (for example VGD Structure) at that exact element. VGD_BIM only calls the plugin and never edits another plugin’s geometry',
    'Đang chuẩn bị xuất, hãy đợi xong.':'Preparing the export, please wait.',
    'Đang tính lại số đo theo tag loại trừ của sheet…':'Recalculating measurements for this sheet’s excluded tags…',
    'Chọn cột':'Choose columns','Tìm kiếm...':'Search...','Tìm trong bảng':'Search in table','Tất cả nhóm':'All groups','Đổi tên':'Rename','Chụp ảnh':'Take photo',

    'Chọn tất cả cột':'Select all columns','Chọn tất cả':'Select all','Tìm cột':'Search columns','Ẩn danh sách cột':'Hide column list','Bỏ chọn tất cả':'Deselect all','Tìm cột...':'Search columns...','Tạo mới...':'Create new...',
    'Đang chọn':'Selected','Cập nhật từ bảng hiện tại':'Update from the current table','Xóa preset này':'Delete this preset',
    'Preset có sẵn: không sửa, không xóa (↻ để khôi phục).':'Built-in preset: cannot be edited or deleted (↻ to restore).',
    'Tên preset mới':'New preset name','Hãy nhập tên preset.':'Enter a preset name.','Xóa preset':'Delete preset','Preset':'Preset',

    'Thu phóng đối tượng':'Zoom to object','Cô lập đối tượng chọn':'Isolate selected object','Chọn sâu bên trong':'Select nested objects','Hiển thị dòng tính tổng':'Show totals row','Tổng chỉ cấp cao nhất':'Total top level only',
    

    'Chưa chọn đối tượng nào. Chọn group hoặc component trong SketchUp, bảng sẽ tự đọc.':'Nothing selected. Select a group or component in SketchUp and the table reads it.',
    'Bỏ chọn':'Deselect','(Không có tag)':'(No tag)','(Không vật liệu)':'(No material)','Tìm...':'Search...','Tìm trong danh sách':'Search in list','Không có mục nào khớp.':'No matching items.',
    'Đối tượng đang bị khóa nên không sửa được.':'The object is locked and cannot be edited.','Không nhóm':'No grouping','Cha (Parent)':'Parent','Loại (Entity)':'Type (Entity)',
    'Tên họ (Definition)':'Family name (Definition)','Tên (Instance)':'Name (Instance)','Tag':'Tag','Tình trạng':'Status','(Gốc)':'(Root)','(Chưa đặt tên)':'(Unnamed)','(Chưa phân loại)':'(Unclassified)','(Untagged)':'(Untagged)',
'Tổng cộng':'Total','Bấm để chọn cả nhóm':'Click to select the whole group','Kéo để đổi vị trí dòng':'Drag to move this row','Bỏ xếp tay':'Clear manual order','Bỏ thứ tự bạn đã kéo, về thứ tự quét ban đầu':'Remove the order you dragged and go back to the scan order','Đã bỏ sắp xếp theo cột để giữ thứ tự bạn vừa kéo.':'Column sorting was turned off to keep the order you just dragged.','Mở nhóm':'Expand group','Thu gọn nhóm':'Collapse group',
    'Không có đối tượng nào khớp bộ lọc.':'No objects match the filter.','Nhóm theo':'Group by','Gộp dòng giống nhau':'Merge identical rows','Mở tất cả nhóm':'Expand all groups','Thu gọn tất cả':'Collapse all','Dựng khối':'Build volume','Dựng lại khối':'Rebuild volume','Cập nhật viền từ mặt đang chọn':'Update boundary from selected face','Dựng (hoặc dựng lại) khối 3D của phòng: một khối trên tag VGD_ROOMS, một bước hoàn tác.':'Builds (or rebuilds) the 3D volume of the room: one volume on the VGD_ROOMS tag, one undo step.','Dựng khối tất cả phòng':'Build all room volumes','Dựng (hoặc dựng lại) khối 3D của mọi phòng, một bước hoàn tác cho cả đợt.':'Builds (or rebuilds) the 3D volume of every room, one undo step for the whole batch.','Đã xuất file':'File exported','Xem ngay':'Open now','Mở thư mục chứa file':'Open containing folder',
    'Chỉ đổi cách hiển thị. Dòng gộp: Số lượng, diện tích, thể tích là tổng của các dòng gộp.':'Display only. On merged rows, quantity, area and volume are the sum of the merged rows.',
    // --- Cột bảng (Ruby gửi) ---
    'Ảnh':'Photo','Loại':'Type','Họ':'Family','Tên':'Name','Mô tả':'Description','Rộng (X) mm':'Width (X) mm','Dài (Y) mm':'Length (Y) mm','Cao (Z) mm':'Height (Z) mm','Cao độ gốc trục (cốt 0) mm':'Axis origin elevation (datum 0) mm','Cao độ gốc trục (sàn tầng) mm':'Axis origin elevation (level floor) mm',
    '(X) x (Z) mm':'(X) x (Z) mm','(X) x (Y) mm':'(X) x (Y) mm','(X) x (Y) x (Z) mm':'(X) x (Y) x (Z) mm','Diện tích (X*Z) m²':'Area (X*Z) m²','Diện tích (X*Y) m²':'Area (X*Y) m²',
    'Diện tích mặt m²':'Face area m²','Thể tích m³':'Volume m³','Phân loại thẻ':'Tag classification','Hiện hữu':'Existing','Dùng lại':'Reused','Tạm thời':'Temporary','Loại bỏ':'Removed',
    // --- Nhập cao độ trong bảng ---
    'Nhấp đúp, nhập cao độ rồi bấm Enter: món sẽ được dời lên / xuống tới đúng cao độ này.':'Double-click, type an elevation and press Enter: the item moves up / down to exactly that elevation.',
    'Món chưa gán tầng nên không nhập được cao độ từ sàn tầng. Hãy gán tầng trước.':'This item has no level assigned, so an elevation above the level floor cannot be entered. Assign a level first.',
    'Hãy nhập một số theo đơn vị đang hiện của cột (mm, cm, m...).':'Enter a number in the unit shown in the column (mm, cm, m...).',
    // --- Menu chuột phải của bảng ---
    'Sắp xếp tăng dần':'Sort ascending','Sắp xếp giảm dần':'Sort descending','Bỏ sắp xếp':'Clear sort','Ẩn cột này':'Hide this column','Đổi tên cột…':'Rename column…','Về tên gốc':'Restore original name',
    'Nhóm theo cột này':'Group by this column','Bỏ nhóm':'Ungroup','Vừa độ rộng nội dung':'Fit width to content','Đặt lại độ rộng':'Reset width','Chọn cột…':'Choose columns…',
    'Thu phóng tới món':'Zoom to item','Sửa ô này':'Edit this cell','Đổi tên…':'Rename…','Mặt trước…':'Front face…','Chụp lại ảnh':'Retake photo',
    'Chọn các dòng cùng giá trị ô này':'Select rows with the same value','Chọn cả nhóm':'Select whole group','Thu gọn tất cả nhóm':'Collapse all groups',
    // --- Trình sửa / ghi chú ảnh ---
    'Sửa / ghi chú ảnh…':'Edit / annotate image…','Màu nét':'Stroke color','Độ dày nét / cỡ chữ':'Stroke width / text size',
    'Xóa hết ghi chú':'Clear all notes','Lưu (ghi đè ảnh)':'Save (overwrite image)','Chưa có ghi chú nào để lưu.':'There are no notes to save yet.',
    'Chọn: bấm ghi chú để dời, đổi cỡ, đổi màu, xóa':'Select: click a note to move, resize, recolor or delete','Bút vẽ tay':'Freehand pen','Đường thẳng':'Line','Mũi tên':'Arrow','Khung chữ nhật':'Rectangle','Hình tròn':'Ellipse','Tô sáng':'Highlight','Chữ':'Text','Số bước (tự tăng)':'Step number (auto-increment)','Làm mờ (che thông tin)':'Blur (hide information)',
    'Kiểu nét':'Line style','Kiểu nét: Liền':'Line style: Solid','Kiểu nét: Nét đứt':'Line style: Dashed','Kiểu nét: Chấm':'Line style: Dotted','Kiểu nét: Gạch-chấm':'Line style: Dash-dot','Kiểu nét: Gạch-chấm-chấm':'Line style: Dash-dot-dot','Liền':'Solid','Nét đứt':'Dashed','Chấm':'Dotted','Gạch-chấm':'Dash-dot','Gạch-chấm-chấm':'Dash-dot-dot','Hoàn tác (Ctrl+Z)':'Undo (Ctrl+Z)','Làm lại (Ctrl+Y)':'Redo (Ctrl+Y)','Xóa ghi chú đang chọn (Delete)':'Delete selected note (Delete)',
    'Không đọc được ảnh để ghi chú.':'Could not read the image to annotate.','Ảnh quá lớn để lưu.':'The image is too large to save.','Đối tượng chưa có ảnh để ghi chú.':'This item has no image to annotate yet.',
    // --- Cửa sổ Đổi tên (rename.html) ---
    "Tên mới":"New name","Tự động:":"Auto:","Ẩn":"Hide","Bằng":"With","Thay":"Replace","Kéo để đổi chiều cao":"Drag to resize","Nhập tên mới":"Enter a new name","Viết CHỮ HOA cho tên mới":"Write the new names in CAPITALS","Nhiều tên":"Several names","Bấm để xếp theo tên hiện tại":"Click to sort by current name","Bấm để xếp theo tên mới":"Click to sort by new name","Bỏ tên mới chưa áp dụng của các dòng đang chọn (chưa chọn dòng nào thì bỏ hết)":"Clear the unapplied new names of the selected rows (all rows when none is selected)","Thêm số thứ tự vào cuối tên mới (01, 02...) khi nhiều món cùng tên mới":"Add a sequence number (01, 02...) at the end when several objects get the same new name","Mở / thu các món cùng định nghĩa":"Expand / collapse objects of the same definition","Lưu tên này vào mẫu Tên":"Save this name to the Name templates","Chữ cần thay":"Text to replace","Đổi tên xong thì ẩn các món đó trong SketchUp để không đặt nhầm lần nữa (Edit > Unhide để hiện lại)":"Hide the objects in SketchUp after renaming so they are not renamed again by mistake (Edit > Unhide to show them again)","Ẩn món đã đổi tên":"Hide renamed objects","Bấm để đặt cho các món đang chọn":"Click to set it on the selected objects","Bấm lại để bỏ khỏi các món đang chọn":"Click again to remove it from the selected objects","Xóa khỏi mẫu":"Remove from templates","Chưa có mẫu nào":"No templates yet","Chưa chọn món nào trong SketchUp":"Nothing selected in SketchUp","Chọn group hoặc component trong SketchUp để đổi tên. Danh sách tự cập nhật theo vùng chọn.":"Select groups or components in SketchUp to rename them. The list follows the selection.","Đổi giao diện sáng / tối":"Switch light / dark theme","VGD BIM · Đổi tên":"VGD BIM · Rename","Đổi tên xong sẽ ẩn các món đó trong SketchUp (Edit > Unhide để hiện lại).":"Objects will be hidden in SketchUp after renaming (Edit > Unhide to show them again).","Đổi tên xong các món vẫn hiện như cũ.":"Objects stay visible after renaming.","Không có món nào để đặt tên (món bị khóa không đổi được).":"No objects to name (locked objects cannot be renamed).","Đã đổi tên.":"Renamed.","Danh sách đã cũ. Hãy chọn lại các món trong SketchUp.":"The list is out of date. Select the objects again in SketchUp.","Có món bị khóa, không đổi tên được. Hãy mở khóa hoặc bỏ chọn món đó.":"Some objects are locked and cannot be renamed. Unlock or deselect them.","Có món không còn trong model. Hãy chọn lại các món cần đổi tên.":"Some objects are no longer in the model. Select the objects to rename again.","Đã mở file SketchUp khác. Hãy chọn lại các món cần đổi tên.":"Another SketchUp file is open. Select the objects to rename again.","Tên mới không được để trống.":"The new name cannot be empty.","Tên mới có ký tự điều khiển.":"The new name contains control characters.","Dữ liệu đổi tên không hợp lệ.":"Invalid rename data.","Không có món nào cần đổi tên.":"No objects need renaming.","Không lưu được mẫu tên trên máy này.":"Could not save the name templates on this computer.","Không thực hiện được thao tác. Hãy chọn lại các món và thử lại.":"The action failed. Select the objects again and retry.","Chọn sâu":"Deep select","Danh sách có cả các group / component nằm bên trong các món đang chọn":"The list also includes the groups / components inside the selected objects","dùng chung":"shared","Món nằm trong component / group có nhiều bản sao: đổi tên sẽ đổi ở mọi bản sao.":"This object is inside a component / group with several copies: renaming it renames it in every copy.","Lưu vào mẫu":"Save to templates","Lưu tiền tố vào mẫu":"Save prefix to templates","Lưu tên vào mẫu":"Save name to templates","Lưu hậu tố vào mẫu":"Save suffix to templates","Xóa chữ trong ô":"Clear the box","Xóa tiền tố":"Clear prefix","Xóa tên":"Clear name","Xóa hậu tố":"Clear suffix","Nhiều giá trị":"Several values","Gõ vào ô Tiền tố, Tên, Hậu tố hoặc bấm một mẫu: tên mới của các dòng đang chọn đổi ngay (chưa chọn dòng nào thì mọi dòng). Xong thì bấm Áp dụng.":"Type in the Prefix, Name, Suffix boxes or click a template: the new names of the selected rows change at once (all rows when none is selected). Click Apply when done.","Chọn sâu: danh sách có cả group / component nằm bên trong các món đang chọn.":"Deep select: the list includes the groups / components inside the selected objects.","Danh sách chỉ có đúng các món đang chọn.":"The list only has the selected objects.","Các món nằm ở cấp lồng khác nhau nên SketchUp chỉ chọn món cuối.":"The objects are at different nesting levels, so SketchUp only selects the last one.","Dữ liệu chọn món không hợp lệ.":"Invalid selection data.",
    // --- Đổi tên hàng loạt ---
    'Sẽ đổi':'Will change','Giữ nguyên':'Unchanged','Bị khóa':'Locked','Tên trống':'Empty name','Quá dài':'Too long','(trống)':'(empty)','Đổi tên hàng loạt':'Batch rename',
    '. Chỉ đổi tên đối tượng, không đổi tên định nghĩa, hình học hay dữ liệu hạng mục. Cả đợt là một bước hoàn tác.':'. Only object names change, not definition names, geometry or item data. The whole batch is one undo step.',
    'Áp dụng':'Apply','Mẫu tên':'Name template','Tìm':'Find','Thay bằng':'Replace with','Tiền tố':'Prefix','Hậu tố':'Suffix','Số bắt đầu':'Start number','Số chữ số':'Digits','Bước nhảy':'Step',
    'Kiểu chữ':'Letter case','CHỮ HOA':'UPPERCASE','chữ thường':'lowercase','Viết Hoa Chữ Đầu':'Title Case','Đánh số theo':'Number by','Thứ tự trong bảng':'Table order','Vị trí (X, rồi Y, rồi Z)':'Position (X, then Y, then Z)','Tên hiện tại':'Current name',
    // --- Cài đặt ---

    'Ngôn ngữ':'Language','Tiếng Việt':'Tiếng Việt','Đổi ngôn ngữ sẽ tải lại cửa sổ. Báo cáo CSV luôn xuất bằng tiếng Việt.':'Changing the language reloads the window. CSV reports are always exported in Vietnamese.',
    'Đơn vị chiều dài':'Length unit',


    'Thư mục lưu ảnh':'Image folder','Mở thư mục':'Open folder',

    '(chưa có, sẽ được tạo khi chụp ảnh đầu tiên)':'(does not exist yet; it will be created with the first photo)',


    'Cỡ ảnh':'Image size',
    'Nền ảnh':'Image background',
    // --- Hình ảnh ---
    'Kéo thả ảnh vào đây hoặc chọn ô rồi dán (Ctrl+V)':'Drop an image here, or select the cell and paste (Ctrl+V)',
    'Hãy dùng file ảnh PNG, JPG, WebP hoặc BMP.':'Use a PNG, JPG, WebP or BMP image file.','Ảnh quá lớn (tối đa 20 MB).':'Image too large (20 MB maximum).','Không đọc được ảnh.':'Could not read the image.',
    'Hãy thả file ảnh PNG, JPG, WebP hoặc BMP.':'Drop a PNG, JPG, WebP or BMP image file.','Hãy chọn đúng một đối tượng (hoặc bấm vào ô ảnh của nó) rồi dán ảnh.':'Select exactly one object (or click its photo cell), then paste.',

    'Cập nhật ảnh':'Update photos','Chỉ chụp đối tượng chưa có ảnh':'Only objects without a photo','Dừng':'Stop','Mở thư mục ảnh':'Open image folder',
'Chụp lại':'Retake','Chọn ảnh…':'Choose image…','Xóa ảnh':'Delete photo',

    // --- Thông báo từ Ruby ---
    'Đã lưu cài đặt.':'Settings saved.','Đã đổi thư mục lưu ảnh.':'Image folder changed.','Đã đổi thư mục lưu ảnh của file này.':'Image folder of this file changed.','Đã lưu ảnh cho đối tượng.':'Photo saved for the object.','Đã xóa ảnh của đối tượng.':'Photo deleted for the object.',
    'Bản SketchUp này không có hộp chọn thư mục. Hãy gõ đường dẫn thư mục vào ô.':'This SketchUp version has no folder picker. Type the folder path into the box.',
    'Đang chụp ảnh. Hãy đợi xong hoặc bấm Dừng.':'A capture is running. Wait for it to finish or press Stop.','Bảng đã cũ. Hãy làm mới bảng.':'The table is out of date. Refresh the table.',
    'Không có đối tượng nào cần chụp.':'No objects need photographing.','Danh sách ảnh không hợp lệ.':'Invalid image list.','Đối tượng không còn trong bảng. Hãy làm mới bảng.':'The object is no longer in the table. Refresh the table.',
    'không ghi được file ảnh, kiểm tra thư mục lưu ảnh.':'could not write the image file; check the image folder.','không chụp được.':'could not take the photo.',

    'Đối tượng không còn tồn tại. Hãy làm mới bảng.':'The object no longer exists. Refresh the table.','Mã đối tượng không hợp lệ.':'Invalid object ID.','Dữ liệu không phải ảnh PNG.':'The data is not a PNG image.',
    'Cài đặt không hợp lệ.':'Invalid settings.','Ngôn ngữ không hợp lệ.':'Invalid language.','Nền ảnh không hợp lệ.':'Invalid image background.','Đơn vị chiều dài không hợp lệ.':'Invalid length unit.',
    'Đường dẫn thư mục ảnh không hợp lệ.':'Invalid image folder path.','Thư mục ảnh phải là đường dẫn đầy đủ (ví dụ C:\\Anh\\NoiThat).':'The image folder must be a full path (for example C:\\Images\\Interior).',
    'Đã lưu quy tắc phân loại.':'Classification rule saved.','Đã lưu bộ tag trên máy này.':'Tag set saved on this computer.','Tính năng không hợp lệ.':'Invalid function.',
    'Không thực hiện được thao tác. Hãy làm mới dữ liệu và thử lại.':'The action could not be completed. Refresh the data and try again.',
    'Không ghi được tệp. Kiểm tra vị trí lưu và đóng tệp nếu đang mở trong Excel.':'Could not write the file. Check the location and close the file if it is open in Excel.',
    'Mô hình đã thay đổi. Hãy làm mới trước khi tiếp tục.':'The model has changed. Refresh before continuing.','Hãy chọn group hoặc đối tượng cần quét trong SketchUp.':'Select the group or object to scan in SketchUp.',
    'Hãy chọn nhóm hoặc đối tượng thành phần trong SketchUp trước.':'Select a group or component in SketchUp first.','Hãy đánh dấu ít nhất một trường cần cập nhật.':'Tick at least one field to update.',
    'Các dòng nằm ở cấp lồng khác nhau nên SketchUp chỉ chọn dòng cuối. Đổi tên vẫn áp dụng cho mọi dòng đã chọn trong bảng.':'The rows are at different nesting levels, so SketchUp selects only the last row. Renaming still applies to every selected row in the table.',
    'Hãy chọn ít nhất một dòng trong bảng.':'Select at least one row in the table.','Chỉ số dòng không hợp lệ.':'Invalid row index.','Ô này không sửa được trong bảng.':'This cell cannot be edited in the table.',
    'Vật liệu này không có trong model.':'This material is not in the model.','Đã xóa preset.':'Preset deleted.','Thao tác preset không hợp lệ.':'Invalid preset action.',
    'Bảng chưa có dòng nào. Hãy chọn group hoặc component trong SketchUp.':'The table has no rows. Select a group or component in SketchUp.','Có đối tượng không còn tồn tại. Hãy làm mới bảng.':'Some objects no longer exist. Refresh the table.',
    'Không có đối tượng nào cần đổi tên.':'No objects need renaming.','Hãy chọn đối tượng hoặc mặt trong SketchUp trước khi gán tag.':'Select objects or faces in SketchUp before assigning a tag.',
    'Lựa chọn đã thay đổi. Hãy làm mới trước khi áp dụng.':'The selection has changed. Refresh before applying.','Bản xem trước đã hết hiệu lực. Hãy xem trước lại.':'The preview has expired. Preview again.',
    'Đối tượng không còn tồn tại. Hãy chạy kiểm tra lại.':'The object no longer exists. Run the check again.','Hãy đợi quét xong trước khi xuất báo cáo.':'Wait for the scan to finish before exporting a report.',
    'Loại báo cáo không hợp lệ.':'Invalid report type.','Đối tượng nằm trong thành phần dùng chung nhiều nơi nên không cô lập được.':'The object is inside a component shared in several places, so it cannot be isolated.',
    'Đối tượng đang bị khóa.':'The object is locked.','Đối tượng không hỗ trợ dữ liệu VGD hoặc không còn tồn tại.':'The object does not support VGD data or no longer exists.',
    'Preset không hợp lệ.':'Invalid preset.','Tên preset không được để trống.':'The preset name cannot be empty.','Tên preset quá dài (tối đa 40 ký tự).':'The preset name is too long (40 characters maximum).',
    'Preset phải có ít nhất một cột.':'A preset needs at least one column.','Tên này trùng với preset có sẵn. Hãy đặt tên khác.':'This name matches a built-in preset. Choose another name.','Trạng thái bảng không hợp lệ.':'Invalid table state.',
    'Một ô chữ dài quá 400 ký tự.':'A text box is longer than 400 characters.','Thứ tự đánh số không hợp lệ.':'Invalid numbering order.','Kiểu chữ không hợp lệ.':'Invalid letter case.',
    'Bộ tag phải là một danh sách.':'The tag set must be a list.','Mỗi tag phải là một mục hợp lệ.':'Each tag must be a valid entry.','Tên tag không được để trống.':'The tag name cannot be empty.',
    'Tên "Untagged" là tên mặc định của SketchUp, hãy chọn tên khác.':'"Untagged" is SketchUp\'s default name; choose another name.','File này là Excel (.xlsx). Hãy lưu lại dưới dạng CSV UTF-8 rồi nhập lại.':'This file is Excel (.xlsx). Save it as CSV UTF-8 and import again.',
    'File không có dữ liệu.':'The file has no data.','Thiếu cột "Tên tag" trong file.':'The file is missing the "Tên tag" column.','File không có tag nào.':'The file has no tags.','File JSON không có tag nào.':'The JSON file has no tags.',
    'File JSON không đúng định dạng.':'The JSON file is not in a valid format.','Hãy chọn một tag.':'Choose a tag.','Tên "Untagged" không dùng để gán.':'"Untagged" cannot be assigned.',
    'Mục đưa vào bảng khối lượng phải là Có hoặc Không.':'"Include in quantity table" must be Yes or No.','Mục đưa vào bảng khối lượng phải là Có hoặc Không':'"Include in quantity table" must be Yes or No',
    'Phiên bản dữ liệu chưa được hỗ trợ.':'This data version is not supported.','Phiên bản dữ liệu chưa được hỗ trợ':'This data version is not supported',
    'Quy tắc phải là một danh sách.':'Rules must be a list.','Loại nguồn phân loại không hợp lệ.':'Invalid classification source type.',
    'Đối tượng không còn tồn tại':'The object no longer exists','Chưa nhập mã hạng mục':'Item code not entered','Chưa gán khu vực / phòng':'Zone / room not assigned','Không đọc được dữ liệu BIM':'Could not read BIM data',
    'Đếm số lượng cần đơn vị cái / bộ / lô':'Counting needs a unit of pcs / set / lot','Thông tin hợp lệ':'Valid information',
    'Xóa dữ liệu VGD của các đối tượng đang chọn? Hình học vẫn được giữ nguyên.':'Clear VGD data of the selected objects? Geometry stays unchanged.',
    // --- Thanh đầu, bảng preset, bánh răng ---
    'Preset: cột, đơn vị và ảnh của bảng':'Preset: columns, units and photos of the table',
    'Đơn vị':'Units','Hình ảnh':'Images','Chiều dài':'Length','Diện tích':'Area','Thể tích':'Volume','Tiền tệ':'Currency','Dấu thập phân':'Decimal separator',
    'Chiều dài: số lẻ':'Length: decimals','Chiều dài: đơn vị':'Length: unit','Diện tích: số lẻ':'Area: decimals','Diện tích: đơn vị':'Area: unit','Thể tích: số lẻ':'Volume: decimals','Thể tích: đơn vị':'Volume: unit',
    'Chiều rộng ảnh':'Image width','Chiều cao ảnh':'Image height','Góc nhìn ảnh':'Image view','Kiểu hiển thị ảnh':'Image style',
    'Khung nhìn hiện tại':'Current view','Phối cảnh iso':'Isometric view','Chính diện':'Front view','Màu (có texture)':'Color (textured)','Kiểu hiện tại':'Current style','Nền trong suốt':'Transparent background','Nền trắng':'White background',
    'Thư mục lưu ảnh của file SketchUp này (lưu trong file, mở file khác không bị đổi theo). Để trống để dùng thư mục mặc định.':'Image folder of this SketchUp file (saved in the file, so opening another file does not change it). Leave empty to use the default folder.',
    'Chọn thư mục lưu ảnh':'Choose image folder','Tạo preset từ bảng hiện tại':'Create a preset from the current table',
    'Khôi phục cột, tiêu đề và thiết lập gốc của preset':'Restore the preset\'s original columns, headers and settings',
    'Preset lưu cột, tiêu đề, đơn vị và cách chụp ảnh trên máy này. Preset tự tạo tự cập nhật khi bạn đổi bảng.':'Presets keep columns, headers, units and photo settings on this computer. Your own presets update automatically when you change the table.',
    'Mặc định':'Default','Phòng & Khu vực':'Rooms & Zones','Cửa & Cửa sổ':'Doors & Windows','Nội thất':'Furniture','Thiết bị & Phụ kiện':'Fixtures & Fittings','Chiếu sáng':'Lighting','Vật liệu':'Material',
    'Mã phòng':'Room code','Tên phòng':'Room name','Rộng':'Width','Dài':'Length','Diện tích phòng':'Room area','STT':'No.','Ảnh vật liệu':'Material photo','Tên vật liệu':'Material name','Diện tích mặt':'Face area',
    'Mã hạng mục':'Item code','Loại':'Type','Hoàn thiện & phụ kiện':'Finish & hardware','Rộng x Cao':'Width x Height','Diện tích (R x C)':'Area (W x H)','Kích thước (R x S x C)':'Size (W x D x H)','Thương hiệu':'Brand','Thông số':'Specifications',
    'Ngôn ngữ':'Language',
    // --- Thanh công cụ, chân trang, cột mới ---
    'Thay thế':'Replace','Thay bằng...':'Replace with...','Xóa chữ tìm':'Clear search',
    'Thay chữ đang tìm trong các cột Tên, Mô tả, Xuất xứ, Quy cách đang hiện (một bước hoàn tác)':'Replaces the searched text in the visible Name, Description, Brand and Size columns (one undo step)',
    'Hãy hiện ít nhất một cột Tên, Mô tả, Hãng hoặc Cỡ':'Show at least one Name, Description, Brand or Size column',

    'Nhấp để sắp xếp · nhấp đúp để đổi tên cột · kéo để dời cột':'Click to sort · double-click to rename the column · drag to move the column','Tên cột':'Column name',
    'SketchUp không chụp được ảnh. Kiểm tra thư mục lưu ảnh.':'SketchUp could not take the photo. Check the image folder.','SketchUp không tạo được ảnh. Kiểm tra thư mục lưu ảnh trong bảng Preset.':'SketchUp could not create the image. Check the image folder in the Preset panel.',
    'nền trong suốt không dùng được trên máy này nên ảnh dùng cách thay thế':'transparent background is not available on this computer, so the image uses a normal background','khử răng cưa không dùng được trên máy này nên ảnh dùng cách thay thế':'anti-aliasing is not available on this computer, so the image uses a fallback','nền trong suốt và khử răng cưa không dùng được trên máy này nên ảnh dùng cách thay thế':'transparent background and anti-aliasing are not available on this computer, so the image uses a fallback',
    'Chụp':'Shoot','Chụp ảnh':'Take photo','Chụp lại':'Retake','Xóa ảnh':'Delete photo','Chọn ảnh…':'Choose image…','Mở thư mục ảnh':'Open image folder','Mở link':'Open link','Dừng':'Stop','Cập nhật ảnh':'Update photos',
    'Chỉ chụp đối tượng chưa có ảnh':'Only objects without a photo','Đổi trong bảng preset.':'Change it in the preset panel.',
    'Diện tích chiếu':'Projected area','Nhập / Xuất':'Import / Export','Cầu nối dữ liệu':'Data bridge','Gắn tag tự động theo tên':'Auto-tag by name','Thư viện tag mẫu (Auto Tag)':'Sample tag library (Auto Tag)','Nhập':'Import','Hãy tick ít nhất một cụm.':'Tick at least one cluster.',
    'Tick các cụm cần dùng rồi bấm Nhập: tag của cụm được thêm vào bộ tag của BIM và tạo sẵn trong model đang mở (chỉ tên tag, không đổi đối tượng nào). Bấm vào tên cụm để xem các tag trong cụm.':'Tick the clusters you need, then click Import: the cluster tags are added to the BIM tag set and created in the open model (tag names only, no object is changed). Click a cluster name to see its tags.','Chừa lề (%)':'Margin (%)','Chừa lề quanh món khi chụp ảnh Iso / Chính diện, tính theo %: 0 = ôm sát món, 20 = chừa 20%.':'Margin around the object when taking Isometric / Front photos, in %: 0 = tight, 20 = 20% margin.','Chụp Iso từ bên trái':'Capture isometric from the left','Chụp Iso từ bên phải':'Capture isometric from the right','Lề ảnh phải từ 0 đến 100 (%).':'The image margin must be between 0 and 100 (%).','Bên của góc Iso không hợp lệ.':'The isometric side is not valid.','Hãy chọn bên Iso là trái hoặc phải.':'Choose the isometric side: left or right.',
    'Mỗi luật là "tên tag ← từ khóa trong tên group / component" (nhiều từ khóa cách nhau dấu phẩy). Luật nằm trên thắng. Không phân biệt hoa thường và dấu tiếng Việt; từ khóa chỉ cần nằm trong tên (ví dụ "door" cũng khớp "Doorway"), nên hãy Xem trước rồi mới Áp dụng.':'Each rule is "tag name ← keywords in the group / component name" (separate several keywords with commas). The rule on top wins. Case and Vietnamese accents are ignored; a keyword only has to appear inside the name (for example "door" also matches "Doorway"), so Preview first and then Apply.',
    'Từ khóa trong tên':'Keywords in name','Lên trên':'Move up','Xuống dưới':'Move down','Thêm luật':'Add rule','Lưu làm mặc định':'Save as default','Đặt lại':'Reset',
    'Nhập file luật':'Import rules file','Xuất file luật':'Export rules file','Dựa theo':'Based on','Phạm vi':'Scope',
    'Cả tên bản sao và tên component':'Instance and component names','Tên bản sao':'Instance name','Tên component':'Component name','Đối tượng đang chọn':'Selected objects','Cả model':'Whole model',
    'Gắn cả group / component bên trong (đổi tag của mọi bản sao dùng chung định nghĩa)':'Also tag groups / components inside (changes the tag of every copy sharing the definition)',
    'Ghi đè tag đã có (mặc định chỉ gắn đối tượng chưa có tag)':'Overwrite existing tags (by default only untagged objects are tagged)',
    'Bấm Xem trước để biết sẽ gắn tag cho những đối tượng nào.':'Click Preview to see which objects will be tagged.','Luật hoặc tùy chọn đã đổi: bấm Xem trước lại.':'Rules or options changed: click Preview again.',
    'Sẽ gắn tag cho các đối tượng sau:':'These objects will be tagged:','Không có đối tượng nào cần gắn tag.':'No object needs tagging.',
    'Tổng đã xét':'Examined','Sẽ gắn':'To tag','Đã đúng tag sẵn':'Already correct','Giữ nguyên (đã có tag khác)':'Kept (already has another tag)','Không khớp luật nào':'No rule matched',
    'Đã lưu bộ luật gắn tag tự động làm mặc định.':'Saved the auto-tag rules as the default.','Đã đặt lại bộ luật về mặc định.':'Reset the rules to the default.',
    'Chưa có luật nào. Hãy thêm ít nhất một luật.':'There are no rules. Add at least one rule.','Hãy chọn group hoặc component trong SketchUp trước, hoặc bật "Cả model".':'Select a group or component in SketchUp first, or choose "Whole model".',
    'Không có đối tượng nào cần gắn tag. Bấm Xem trước để biết lý do.':'No object needs tagging. Click Preview to see why.','Tùy chọn "Dựa theo" không hợp lệ.':'The "Based on" option is not valid.','Tùy chọn "Phạm vi" không hợp lệ.':'The "Scope" option is not valid.',
    'Danh sách luật phải là một danh sách.':'The rules must be a list.','Mỗi luật phải là một mục hợp lệ.':'Each rule must be a valid entry.','Cần ít nhất một từ khóa.':'At least one keyword is needed.','File luật không đúng định dạng.':'The rules file is not in a valid format.','File không có luật nào.':'The file has no rules.',
    'Xếp tag vào thư mục (Auto Tag)':'Arrange tags into folders (Auto Tag)','Tên thư mục':'Folder name','Từ khóa trong tên tag':'Keywords in tag name',
    'Mỗi luật là "tên thư mục ← từ khóa trong TÊN TAG" (nhiều từ khóa cách nhau dấu phẩy). Luật nằm trên thắng; tag không khớp luật nào giữ nguyên chỗ cũ. Tag được xếp vào thư mục tag của SketchUp (cần SketchUp 2021 trở lên), thư mục chưa có sẽ được tạo. Hãy Xem trước rồi mới Áp dụng.':'Each rule is "folder name ← keywords in the TAG NAME" (separate several keywords with commas). The rule on top wins; tags that match no rule stay where they are. Tags are placed into SketchUp tag folders (SketchUp 2021 or newer), and missing folders are created. Preview first and then Apply.',
    'Ghi đè thư mục đã có (mặc định chỉ xếp tag chưa nằm trong thư mục nào)':'Overwrite existing folders (by default only tags not in any folder are arranged)',
    'Bấm Xem trước để biết sẽ xếp những tag nào vào thư mục nào.':'Click Preview to see which tags will go into which folders.','Sẽ xếp các tag sau vào thư mục:':'These tags will be placed into folders:','Không có tag nào cần xếp vào thư mục.':'No tag needs to be placed into a folder.',
    'Tổng tag đã xét':'Tags examined','Sẽ xếp':'To arrange','Đã đúng thư mục sẵn':'Already in place','Giữ nguyên (đã ở thư mục khác)':'Kept (already in another folder)',
    'Đã lưu bộ luật xếp thư mục làm mặc định.':'Saved the folder rules as the default.','Đã đặt lại bộ luật xếp thư mục về mặc định.':'Reset the folder rules to the default.',
    'Đặt lại bộ luật xếp thư mục về mặc định? Bộ luật đã lưu trên máy này sẽ bị xóa.':'Reset the folder rules to the default? The rules saved on this computer will be deleted.',
    'Phiên bản SketchUp này chưa có thư mục tag (cần SketchUp 2021 trở lên).':'This SketchUp version has no tag folders (SketchUp 2021 or newer is required).',
    'Chưa có tag nào trong model ngoài Untagged. Hãy nhập tag mẫu hoặc gán tag trước.':'The model has no tags other than Untagged. Import sample tags or assign tags first.',
    'Không có tag nào cần xếp vào thư mục. Bấm Xem trước để biết lý do.':'No tag needs to be placed into a folder. Click Preview to see why.',
    'Hãy nhập tên thư mục.':'Enter a folder name.','Tên thư mục không hợp lệ.':'The folder name is not valid.',
    'Kéo để đổi độ rộng':'Drag to resize',
    'Tô màu theo tag':'Color by tag','Bật / tắt chế độ tô màu theo tag của SketchUp (Color by Tag)':'Turn the SketchUp Color by Tag display mode on or off','Màu tag':'Tag color','Kiểu nét':'Line style','(mặc định)':'(default)',
    'Màu không hợp lệ.':'The color is not valid.','Kiểu nét không có trong model.':'This line style is not in the model.','Phiên bản SketchUp này chưa có kiểu nét cho tag (cần SketchUp 2021 trở lên).':'This SketchUp version has no tag line styles (SketchUp 2021 or newer is required).','Giá trị không hợp lệ.':'The value is not valid.',
    'Lưu ý: SketchUp báo vị trí group đang mở khác với vị trí tính từ các group cha. VGD_BIM dùng vị trí tính từ các group cha.':'Note: SketchUp reports a different position for the open group than the one computed from its parent groups. VGD_BIM uses the position computed from the parent groups.',
    'Ảnh vị trí':'Location photo','Kéo thả ảnh vào đây để dùng làm ảnh vị trí':'Drop an image here to use it as the location photo','Chụp vị trí từ bên trái (Iso)':'Capture location from the left (isometric)','Chụp vị trí từ bên phải (Iso)':'Capture location from the right (isometric)','Xóa ảnh vị trí':'Delete location photo',
    'Vùng nhìn ảnh vị trí (lần)':'Location photo view area (times)','Ảnh vị trí nhìn vùng quanh món rộng gấp bao nhiêu lần kích thước món: 1 = đúng như ảnh Iso, 2 = gần, 4 = vừa, 10 = xa (thấy cả căn phòng).':'How many times wider than the item the location photo looks: 1 = same as the Iso photo, 2 = close, 4 = medium, 10 = far (shows the whole room).',
    'Chiều rộng ảnh vị trí':'Location photo width','Chiều cao ảnh vị trí':'Location photo height','Góc nhìn ảnh vị trí':'Location photo view','Kiểu hiển thị ảnh vị trí':'Location photo display style','Chừa lề ảnh vị trí (%)':'Location photo margin (%)','Nền ảnh vị trí':'Location photo background','Lệch trái / phải (độ)':'Left / right turn (degrees)','Góc cao (độ)':'Elevation angle (degrees)','Lệch trái / phải ảnh vị trí (độ)':'Location photo left / right turn (degrees)','Góc cao ảnh vị trí (độ)':'Location photo elevation angle (degrees)','Chỉ dùng khi góc nhìn là Chính diện: lệch camera sang phải (số dương) hoặc sang trái (số âm) so với nhìn thẳng, để thấy một chút bên hông món. 0 = nhìn thẳng.':'Only used when the view is Front: turns the camera to the right (positive) or to the left (negative) of a straight-on view, to show a little of the side of the item. 0 = straight on.','Chỉ dùng khi góc nhìn là Chính diện: nâng camera lên nhìn từ trên xuống (số dương). 0 = nhìn ngang.':'Only used when the view is Front: raises the camera to look down from above (positive). 0 = level.','Góc lệch trái / phải phải từ -90 đến 90 độ.':'The left / right turn must be between -90 and 90 degrees.','Góc cao phải từ -30 đến 80 độ.':'The elevation angle must be between -30 and 80 degrees.','Góc nhìn của ảnh vị trí không hợp lệ.':'The view of the location photo is not valid.','Kiểu hiển thị của ảnh vị trí không hợp lệ.':'The display style of the location photo is not valid.','Nền ảnh vị trí không hợp lệ.':'The location photo background is not valid.',
    'Chụp view hiện tại':'Capture the current view','Thông số ảnh riêng của món này':'Photo settings of this item','Thông số ảnh chính của món này':'Main photo settings of this item','Thông số ảnh vị trí của món này':'Location photo settings of this item','Góc nhìn':'View','Bên Iso':'Iso side','Theo preset':'Per preset','Iso phải':'Iso right','Iso trái':'Iso left','Góc nhìn riêng':'Own view','Bên Iso riêng':'Own Iso side','Lệch trái / phải riêng':'Own left / right turn','Góc cao riêng':'Own elevation angle','Chừa lề riêng':'Own margin','Vùng nhìn riêng':'Own view area','Vùng nhìn (lần)':'View area (times)','Lưu':'Save','Lưu và chụp':'Save and capture','Về theo preset':'Back to preset','Đã lưu thông số ảnh riêng của món này.':'Saved the photo settings of this item.','Đã bỏ thông số ảnh riêng của món này, món theo preset.':'Removed the own photo settings of this item; it follows the preset.','Đối tượng đang bị khóa nên không lưu được thông số ảnh.':'The object is locked, so its photo settings cannot be saved.',
    'Xem trước góc chụp':'Preview the capture angle','Ảnh chính':'Main photo','Chọn hết':'Select all','Bỏ chọn hết':'Select none','Chụp các món đã chọn':'Capture the selected items','Đang vẽ':'Drawing','Đang vẽ…':'Drawing…','Đã vẽ xong':'Done drawing','Đã dừng':'Stopped','Chưa vẽ':'Not drawn','Không vẽ được':'Could not draw',
    'Dán ảnh từ clipboard':'Paste image from clipboard','Đang đọc ảnh trong clipboard…':'Reading the image from the clipboard…','Trong clipboard chưa có ảnh. Hãy chụp màn hình hoặc copy ảnh rồi bấm lại.':'There is no image in the clipboard. Take a screenshot or copy an image, then click again.',
    'Hạng mục (suy ra từ tag)':'Category (from tag)','Cách tính':'Calculation','Khối lượng tính':'Calculated quantity','Đơn vị tính':'Calculation unit','Thành tiền (theo khối lượng tính)':'Amount (by calculated quantity)','Theo cái':'By piece','Theo diện tích':'By area','Theo mét dài':'By length','Theo thể tích':'By volume','Không tính':'Not counted','Kiến trúc':'Architecture','Điện':'Electrical','Cấp thoát nước':'Plumbing','Điều hòa / Thông gió':'HVAC','Theo dữ liệu đã ghi trong món':'From the data written in the item','Theo cách tính bạn đặt cho tag':'From the calculation you set for the tag','Theo từ khóa trong tên tag':'From a keyword in the tag name','Theo nhóm tag':'From the tag group','Mặc định (theo cái)':'Default (by piece)','Nhấp đúp để đổi cách tính của tag này.':'Double-click to change the calculation of this tag.','ước tính theo khối bao':'estimated from the bounding box','Theo từ khóa / nhóm tag (bỏ cách tính riêng)':'By keyword / tag group (remove the own calculation)','Ghi cách tính vào món đang chọn':'Write the calculation into the selected items','Ghi hạng mục, cách tính và đơn vị suy ra từ tag vào các món đang chọn (chỉ điền mục còn trống, không ghi đè dữ liệu đã nhập; một bước hoàn tác)':'Writes the category, calculation and unit derived from the tag into the selected items (fills only empty fields, never overwrites entered data; one undo step)','Hãy chọn các dòng cần ghi cách tính (Ctrl+A chọn hết các dòng đang hiện).':'Select the rows to write the calculation for (Ctrl+A selects all visible rows).','Món chưa có tag nên không đặt cách tính theo tag được. Hãy gắn tag trước, hoặc dùng Ghi cách tính vào món.':'The item has no tag, so a calculation cannot be set by tag. Assign a tag first, or use Write calculation.','Đối tượng đang bị khóa nên không ghi được.':'The object is locked, so it cannot be written.','Các món đã đủ dữ liệu chuẩn, không có gì để ghi.':'All items already have their standard data; nothing to write.',
    'Ảnh khác (vị trí, ảnh 3, ảnh 4)':'Other photos (location, photo 3, photo 4)','◣ Trái':'◣ Left','◢ Phải':'◢ Right','Chụp cảnh quanh món (không cô lập), lưu vào cột Ảnh vị trí: Trái / Phải chụp Iso một lần từ bên đó, Theo preset chụp đúng thiết lập ảnh vị trí của preset (góc nhìn, góc lệch, cỡ ảnh...)':'Captures the scene around the item (not isolated) and saves it to the Location photo column: Left / Right capture an isometric view once from that side, Per preset captures with the location photo settings of the preset (view, left / right turn, image size...)','● Theo preset':'● Per preset',
    'Đã xóa ảnh vị trí của đối tượng.':'Deleted the location photo of the object.','Loại ảnh không hợp lệ.':'The image type is not valid.','Vùng nhìn của ảnh vị trí phải từ 1 đến 20 lần kích thước món.':'The location photo view area must be between 1 and 20 times the item size.',
    'Đã ghim':'Pinned','Gần đây':'Recent','Ghim tag':'Pin tag','Bỏ ghim tag':'Unpin tag','Chọn tag này cho nút Gán tag':'Choose this tag for the Assign tag button',
    'Bấm tên để chọn tag cho nút Gán tag · kéo thả vào thư mục để chuyển':'Click the name to choose the tag for the Assign tag button · drag and drop onto a folder to move it','Thả vào đây để đưa tag ra ngoài thư mục (gốc)':'Drop here to move the tag out of its folder (root)',
    'Tag đã nằm sẵn ở đó.':'The tag is already there.','Tag Untagged không xếp vào thư mục được.':'The Untagged tag cannot be placed in a folder.','Mã thư mục không hợp lệ.':'The folder id is not valid.',
    'Xóa tag (các đối tượng đang dùng sẽ chuyển sang tag khác)':'Delete tag (objects using it are moved to another tag)',
    'Không bấm trúng đối tượng nào.':'No object was clicked.',
    'Chuyển các đối tượng sang tag:':'Move the objects to tag:','Chuyển các đối tượng sang tag':'Move the objects to tag','Untagged (không có tag)':'Untagged (no tag)','Xóa tag':'Delete tag',
    'Không đối tượng nào bị xóa: chỉ đổi tag của chúng rồi gỡ tag.':'No object is deleted: their tag is changed and then the tag is removed.',
    
    'Mã tag nhận không hợp lệ.':'The receiving tag id is not valid.','Không tìm thấy tag nhận. Hãy làm mới danh sách.':'The receiving tag was not found. Refresh the list.','Tag nhận phải khác tag cần xóa.':'The receiving tag must differ from the tag to delete.','Tag Untagged không xóa được.':'The Untagged tag cannot be deleted.',
    'Nhập Excel':'Import Excel','Nhập tag (kèm màu, kiểu nét, thư mục) từ file Excel .xlsx':'Import tags (with color, line style and folder) from an Excel .xlsx file','Nhập tag từ Excel':'Import tags from Excel','Đã có':'Exists','Màu':'Color','Thư mục':'Folder',
    'Cập nhật cả tag đã có (màu, kiểu nét, thư mục); mặc định chỉ tạo tag mới':'Also update tags that already exist (color, line style, folder); by default only new tags are created',
    'Hãy chọn file Excel đuôi .xlsx.':'Choose an Excel file ending in .xlsx.','Chưa chọn tag nào để nhập.':'No tag is selected to import.',
    'File Excel quá lớn (tối đa 5 MB).':'The Excel file is too large (5 MB at most).','File không phải Excel (.xlsx) hợp lệ.':'The file is not a valid Excel (.xlsx) file.','File Excel có quá nhiều phần.':'The Excel file has too many parts.','File Excel có mã hóa, chưa đọc được.':'The Excel file is encrypted and cannot be read yet.',
    'File Excel có phần quá lớn.':'The Excel file has a part that is too large.','File Excel dùng kiểu nén chưa hỗ trợ.':'The Excel file uses an unsupported compression type.','File Excel bị hỏng (không giải nén được).':'The Excel file is damaged (cannot be unzipped).','Không đọc được trang tính đầu tiên.':'The first worksheet cannot be read.',
    'File Excel không có dữ liệu.':'The Excel file has no data.','Không tìm thấy dòng tiêu đề. Dòng đầu của bảng cần có cột "Name" (hoặc "Tên tag").':'No header row was found. The table needs a column named "Name" (or "Tag name") in its first row.','File không có tag nào để nhập.':'The file has no tags to import.','Danh sách tag không hợp lệ.':'The tag list is not valid.',
    'Tên tag không được để trống.':'The tag name cannot be empty.',
    'Trong model':'In model',
    'Mắt: ẩn / hiện · Nút tròn: cô lập, bấm lại để trả như cũ · Nhấp đúp tên: đổi tên · Chuột phải: hiện / ẩn ở mọi scene, việc với thư mục. Mỗi thao tác hoàn tác được.':'Eye: hide / show · Round button: isolate, click again to restore · Double-click a name: rename · Right-click: show / hide in every scene, folder actions. Each action can be undone.',
    'Chế độ thu gọn':'Compact mode','Ẩn ô màu và kiểu nét để danh sách gọn hơn':'Hide the color and line style boxes for a shorter list','Danh sách loại trừ...':'Exclusion list...','Danh sách loại trừ':'Exclusion list',
    'Tạo ▾':'New ▾','Tag mới':'New tag','Hút / đổ tag':'Pick / paint tag','Bấm: đổ tag đang chọn · Alt: đổi giữa hút và đổ · Ctrl: đổi cấp đối tượng (nhóm trên cùng / trong cùng / mặt) · Shift + bấm: mọi bản sao cùng component · Bấm vào món đang chọn: đổ cho cả lựa chọn. Trong lúc dùng, SketchUp bật Color by Tag.':'Click: paint the selected tag · Alt: switch between pick and paint · Ctrl: switch object level (top group / deepest group / face) · Shift + click: every copy of the component · Click an object in the selection: paint the whole selection. SketchUp turns on Color by Tag while the tool is in use.',
    'Đang đổ tag:':'Painting tag:','Chưa có tag để đổ: bấm vào đối tượng để hút tag.':'No tag to paint yet: click an object to pick its tag.','Thoát':'Exit',
    'Bấm: đổ · Alt: hút / đổ · Ctrl: đổi cấp đối tượng · Shift + bấm: mọi bản sao · Bấm món đang chọn: cả lựa chọn · Esc trong SketchUp: thoát':'Click: paint · Alt: pick / paint · Ctrl: object level · Shift + click: every copy · Click a selected object: whole selection · Esc in SketchUp: exit',
    'Đã hút Untagged: bấm vào đối tượng để bỏ tag của nó.':'Picked Untagged: click an object to remove its tag.','Tên tag không hợp lệ.':'Invalid tag name.','Tạo':'Create','Thư mục mới':'New folder','Bật tất cả tag':'Turn on all tags','Tắt tất cả tag':'Turn off all tags','Bật tất cả thư mục':'Turn on all folders','Tắt tất cả thư mục':'Turn off all folders',
    'Rã thư mục':'Explode folder','Đưa tag và thư mục con ra ngoài rồi bỏ thư mục này':'Move the tags and subfolders out, then remove this folder','Tạo tag trong thư mục':'New tag in this folder','Tạo thư mục con':'New subfolder',
    'Scene được tick giữ nguyên thư mục này.':'Ticked scenes keep this folder as it is.','Tên thư mục mới':'New folder name','Tên tag mới':'New tag name','Ở ngoài cùng':'At the top level','Hãy nhập tên thư mục.':'Enter a folder name.','Hãy nhập tên tag.':'Enter a tag name.',
    'Ví dụ: old, tạm, z_':'For example: old, temp, z_','Từ khóa loại trừ':'Exclusion keywords','Bỏ loại trừ':'Clear exclusions',
    'Tag và thư mục có tên chứa một trong các từ này (cách nhau bằng dấu phẩy) không hiện trong danh sách. Chỉ ẩn khỏi danh sách, không đổi model; lưu trên máy, dùng cho mọi model.':'Tags and folders whose names contain any of these words (separated by commas) are not shown in the list. This only hides them from the list and does not change the model; it is saved on this computer and used for every model.',
    'Tên không đổi.':'The name did not change.','Đã lưu danh sách loại trừ.':'Exclusion list saved.','Đã bỏ danh sách loại trừ.':'Exclusion list cleared.','Tag Untagged không đổi tên được.':'The Untagged tag cannot be renamed.',
    'Loại mục không hợp lệ.':'Invalid item type.','Tên không hợp lệ.':'Invalid name.','Phiên bản SketchUp này chưa ẩn / hiện thư mục theo scene được (cần SketchUp 2021 trở lên).':'This SketchUp version cannot show / hide folders per scene (SketchUp 2021 or later is needed).',
    'Mọi tag đã hiện sẵn.':'All tags are already shown.','Mọi tag đã ẩn sẵn.':'All tags are already hidden.','Mọi thư mục đã hiện sẵn.':'All folders are already shown.','Mọi thư mục đã ẩn sẵn.':'All folders are already hidden.',
    'Tên tag quá dài (tối đa 60 ký tự).':'The tag name is too long (60 characters at most).','Tên thư mục quá dài (tối đa 60 ký tự).':'The folder name is too long (60 characters at most).',
    'Bộ tag lưu trên máy, dùng cho mọi model; tên không phân biệt hoa thường. Excel dùng file CSV UTF-8.':'The tag set is saved on this computer and used for every model; names are not case sensitive. Excel uses UTF-8 CSV files.',
    'Thêm ▾':'More ▾','Nhập / xuất ▾':'Import / export ▾','Hiển thị tag theo scene':'Tag visibility by scene','Untagged luôn hiện ở mọi scene.':'Untagged is always shown in every scene.',
    'Model chưa có scene nào.':'The model has no scenes yet.','Tag Untagged luôn hiện, không ẩn được.':'The Untagged tag is always shown and cannot be hidden.','Giá trị hiển thị không hợp lệ.':'Invalid visibility value.','Danh sách scene loại trừ không hợp lệ.':'Invalid list of excluded scenes.','Hiện ở mọi scene':'Show in all scenes','Ẩn ở mọi scene':'Hide in all scenes','không lưu tag':'tags not saved',
    'đang ẩn':'hidden','đang hiện':'shown','Scene được tick giữ nguyên tag này.':'Ticked scenes keep this tag as it is.','Mở hết':'Expand all','Gập hết':'Collapse all','Làm mới':'Refresh','Mở':'Expand','Gập':'Collapse','Khôi phục hiển thị':'Restore visibility','Bỏ cô lập':'Remove isolation',
    'Tìm tag hoặc thư mục...':'Find tag or folder...','Tìm tag hoặc thư mục':'Find tag or folder','Model chưa có tag nào.':'The model has no tags yet.','Không có tag hoặc thư mục nào khớp.':'No tag or folder matches.',
    'Ẩn tag':'Hide tag','Hiện tag':'Show tag','Ẩn thư mục':'Hide folder','Hiện thư mục':'Show folder','Cô lập tag':'Isolate tag','Cô lập thư mục':'Isolate folder',
    
    'Phiên bản SketchUp này chưa có thư mục tag (cần SketchUp 2021 trở lên). Chỉ hiện danh sách tag.':'This SketchUp version has no tag folders (SketchUp 2021 or newer is required). Only the tag list is shown.',
    'Đã khôi phục hiển thị tag như trước khi cô lập.':'Restored tag visibility as it was before isolating.','Giá trị hiển thị không hợp lệ.':'The visibility value is not valid.',
    'Không tìm thấy tag hoặc thư mục này. Hãy làm mới danh sách.':'This tag or folder was not found. Refresh the list.','Không tìm thấy tag này. Hãy làm mới danh sách.':'This tag was not found. Refresh the list.','Không tìm thấy thư mục này. Hãy làm mới danh sách.':'This folder was not found. Refresh the list.',
    'Chưa cô lập gì để khôi phục.':'Nothing is isolated, so there is nothing to restore.','Mã tag hoặc thư mục không hợp lệ.':'The tag or folder id is not valid.','Loại mục không hợp lệ.':'The item type is not valid.',
    'Bộ tag':'Tag set','Tự động':'Automatic','Thư viện mẫu':'Sample library','Lọc theo nhóm':'Filter by group','Tất cả nhóm':'All groups','Bảng luật':'Rules table','Chưa có thư viện tag mẫu.':'No sample tag library.',
    'Chưa có tag nào. Bấm Thêm tag, nhập file, hoặc nhập cụm tag ở tab Thư viện mẫu.':'There are no tags yet. Click Add tag, import a file, or import tag clusters from the Sample library tab.',
    
    'Nếu tag đang tắt hiển thị, các đối tượng gán vào sẽ bị ẩn.':'If the tag is hidden, the objects assigned to it will be hidden.',
    'Giữ Ctrl và lăn chuột giữa trên bảng để đổi độ cao hàng (ảnh to ra theo).':'Hold Ctrl and scroll the mouse wheel over the table to change the row height (images grow with it).','Đặt lại độ rộng cột':'Reset column widths','Kéo mép tiêu đề cột để chỉnh độ rộng.':'Drag the edge of a column header to resize it.','Độ rộng cột phải là số từ 20 đến 2000.':'Column width must be a number from 20 to 2000.','Loại trừ tag':'Exclude tags','Chọn các tag không tính vào Rộng / Dài / Cao':'Pick the tags that are not counted in Width / Length / Height','Tìm tag...':'Find tag...','Tìm tag':'Find tag','Ẩn danh sách tag':'Hide tag list','Chọn tất cả tag':'Select all tags','Phần nằm trên tag được tick không tính vào Rộng / Dài / Cao của Bảng khối lượng.':'Parts on a ticked tag are not counted in Width / Length / Height of the quantity table.','(không có trong model)':'(not in this model)','Không có tag nào khớp.':'No tag matches.','Không có tag nào trong model.':'There are no tags in this model.','Danh sách tag loại trừ không hợp lệ.':'Invalid list of excluded tags.','Tối đa 300 tag loại trừ, mỗi tên không quá 100 ký tự.':'At most 300 excluded tags, each name at most 100 characters.','Số đo thân':'Body size','Ghi chú số đo':'Measurement note','Bỏ khỏi Rộng / Dài / Cao các phần có tên hoặc tag chứa từ khóa (xem cột Ghi chú số đo).':'Leaves out of Width / Length / Height the parts whose name or tag contains a keyword (see the Measurement note column).','Từ khóa loại trừ khỏi số đo':'Keywords left out of measurements','Group, component hoặc tag có tên chứa một trong các từ này (cách nhau dấu phẩy, không phân biệt hoa thường và dấu) không được tính vào Rộng / Dài / Cao.':'Groups, components or tags whose name contains one of these words (separated by commas, case and accent insensitive) are not counted in Width / Length / Height.','Danh sách từ khóa tối đa 200 ký tự.':'The keyword list is at most 200 characters.','Tối đa 12 từ khóa, mỗi từ không quá 40 ký tự.':'At most 12 keywords, each at most 40 characters.','Sửa trục theo mặt trước':'Fix axes by front','Xem trước sửa trục':'Preview axis fix','Áp dụng sửa trục':'Apply axis fix','Xoay nội dung của món (bội của 90°) để mặt trước thành hướng -Y và bù cho mọi bản sao, nên hình trong model không đổi chỗ. Đây là thay đổi hình học; Ctrl+Z hoàn tác một lần. Chỉ áp dụng cho các dòng đang chọn.':'Rotates the contents of the item (in multiples of 90°) so the front becomes the -Y direction, and compensates every copy, so the geometry in the model does not move. This changes geometry; Ctrl+Z undoes it in one step. Applies only to the selected rows.','Không có món nào cần sửa trục.':'No item needs an axis fix.','chưa có mặt trước':'no front set','là ảnh':'is an image','không có hình bên trong':'has no geometry inside','không có bản sao nào trong model':'has no copies in the model','có bản sao bị khóa':'a copy is locked','có bản sao bị lật gương':'a copy is mirrored','nằm trong đối tượng bị khóa':'is inside a locked object','Hãy chọn các món cần sửa trục trong bảng.':'Select the items to fix in the table.','Không có món nào cần sửa trục. Bấm Xem trước để biết lý do.':'No item needs an axis fix. Click Preview to see why.','Cách đặt mặt trước không hợp lệ.':'Invalid way to set the front.','Hướng mặt trước không hợp lệ.':'Invalid front direction.','Đối tượng đang bị khóa nên không đặt được mặt trước.':'The objects are locked, so the front cannot be set.','Đối tượng đang bị khóa nên không xóa được mặt trước.':'The objects are locked, so the front cannot be cleared.','Các bản sao của cùng một component đang cho hướng khác nhau. Hãy chọn từng bản sao.':'Copies of the same component give different directions. Select the copies one by one.','Không xác định được hướng nhìn ngang của camera. Hãy xoay camera nhìn vào mặt trước của món (không nhìn thẳng từ trên xuống).':'Could not determine the camera horizontal direction. Orbit the camera to look at the front of the item (not straight down).','Chưa có mặt trước để xoay / đảo. Hãy phát hiện hoặc đặt tay trước.':'There is no front to rotate or reverse yet. Detect or set it by hand first.','Chưa có đối tượng nào trong bảng.':'There are no objects in the table.','ở góc tường (hai mặt kề sát tường)':'in a wall corner (two adjacent sides against walls)','kẹp giữa hai tường, không dùng được bằng chứng tường':'between two walls, wall evidence is not usable','mặt có nhiều chi tiết nhất':'side with the most detail','chưa đủ bằng chứng, cần duyệt':'not enough evidence, needs review','món không đứng thẳng (trục Z không hướng lên)':'item is not upright (Z axis does not point up)','món bị lật gương':'item is mirrored','component động':'dynamic component','món lệch góc so với trục, mặt trước chỉ gần đúng':'item is rotated off its axes, the front is only approximate','các bản sao cho kết quả khác nhau: cần duyệt':'copies gave different results: needs review','Mặt trước':'Front','Bảng tên trên model':'Name label in the model','món chưa có mặt trước nên chụp theo trục thế giới':'item has no front set, so it was shot along the world axes','Độ tin cậy mặt trước':'Front confidence','Mặt trước (độ tin cậy)':'Front (confidence)','(Chưa có mặt trước)':'(No front set)','Thủ công':'Manual','Tự động · cao':'Auto · high','Tự động · trung bình':'Auto · medium','Cần duyệt':'Needs review','Phát hiện tự động':'Detect automatically','Theo hướng nhìn hiện tại':'Use current view direction','Xoay 90°':'Rotate 90°','Đảo chiều':'Reverse','Xóa mặt trước':'Clear front','Ghi đè cả món đã đặt tay':'Also overwrite manually set items','Hãy chọn đối tượng trong bảng trước.':'Select objects in the table first.','Mặt trước là hướng ra của món theo trục riêng của nó. Khi chọn món, mũi tên trong SketchUp chỉ hướng này.':'The front is the direction the item faces, along its own axes. When an item is selected, an arrow in SketchUp shows this direction.','Xoay camera nhìn thẳng vào mặt trước của món rồi bấm nút này':'Orbit the camera to look straight at the front of the item, then click this button','Món tin cậy "Cần duyệt" nên được xem lại: chọn dòng, nhìn mũi tên trong SketchUp, đúng thì giữ, sai thì xoay hoặc đảo.':'Items marked "Needs review" should be checked: select the row, look at the arrow in SketchUp, keep it if right, rotate or reverse it if wrong.','Định dạng xuất không hợp lệ.':'Invalid export format.','Dữ liệu bảng không hợp lệ.':'Invalid table data.','Bảng chưa có dòng nào. Hãy chọn group hoặc component trong SketchUp.':'The table has no rows yet. Select groups or components in SketchUp.','Số lẻ không hợp lệ.':'Invalid number of decimals.','Sắp có':'Coming soon','Xuất Excel':'Export Excel','In PDF':'Print PDF','Mô hình':'Model','Ngày':'Date','In / Lưu PDF':'Print / Save PDF','Nhập preset (JSON)':'Import presets (JSON)','Xuất preset (JSON)':'Export presets (JSON)',
    'Diện tích chiếu bằng m²':'Projected area m²','Loại IFC':'IFC type','Xuất xứ':'Origin','Liên kết':'Link','Quy cách':'Specification','Đơn giá':'Unit price','Thành tiền':'Total',
    'Đặt mã đối tượng hàng loạt...':'Set object codes in bulk...','Đặt mã đối tượng':'Set object codes','Tiền tố':'Prefix','Số bắt đầu':'Start number','Số chữ số':'Digits','Đặt lại cả món đã có mã':'Also reset items that already have a code','Hãy chọn các dòng cần đặt mã (Ctrl+A chọn hết các dòng đang hiện).':'Select the rows to set a code (Ctrl+A selects all visible rows).','Hãy chọn các dòng cần đặt mã.':'Select the rows to set a code.','Đặt Mã đối tượng (D01, D02...) cho các món đang chọn theo thứ tự trong bảng':'Set object codes (D01, D02...) for the selected items in table order','Mã':'Code','Mã đối tượng':'Object code',
    'Tường':'Wall','Sàn':'Floor','Trần':'Ceiling','Cửa đi':'Door','Cửa sổ':'Window','Cột':'Column','Dầm':'Beam','Cầu thang':'Stair','Tủ':'Cabinet','Thiết bị vệ sinh':'Sanitary','Chiếu sáng':'Lighting','Chung':'Generic',
    'Quản lý tầng...':'Manage levels...','Quản lý tầng':'Manage levels','Thêm / sửa tầng của công trình và gán tầng cho món (chỉ là nhãn, không dời hình)':'Add / edit the building levels and assign levels to items (labels only, nothing is moved)','Tầng':'Level','Tên tầng':'Level name','Cao độ sàn (mm)':'Floor elevation (mm)','Chiều cao tầng (mm)':'Level height (mm)','Cao độ (mm)':'Elevation (mm)','Cao (mm)':'Height (mm)','+ Thêm tầng':'+ Add level','Chưa có tầng nào. Bấm Thêm tầng.':'No levels yet. Click Add level.','(Không có tầng)':'(No level)','(Chưa gán tầng)':'(No level assigned)','(tầng đã xóa)':'(deleted level)',
    'Gán tầng theo cao độ cho món đang chọn':'Assign levels by elevation to selected items','Hãy chọn các dòng cần gán tầng (Ctrl+A chọn hết các dòng đang hiện).':'Select the rows to assign a level (Ctrl+A selects all visible rows).','Chọn dòng để gán tầng theo cao độ; hoặc nhấp đúp ô Tầng để gán tay.':'Select rows to assign levels by elevation, or double-click a Level cell to assign by hand.','Xóa tầng này (món đã gán chỉ hiện "tầng đã xóa", không mất dữ liệu khác)':'Delete this level (assigned items just show "deleted level", no other data is lost)','Mỗi món nhận tầng cao nhất có cao độ sàn bằng hoặc thấp hơn đáy món (dung sai 50 mm). Chỉ là nhãn, không dời hình.':'Each item gets the highest level whose floor elevation is at or below the item base (tolerance 50 mm). Labels only, nothing is moved.',
    
    'Thư viện vật liệu...':'Material library...','Thư viện vật liệu':'Material library','Mã vật liệu':'Material code','Tên vật liệu':'Material name','Đơn vị vật liệu':'Material unit','Đơn giá':'Unit price','Hao hụt (%)':'Waste (%)','Độ dày (mm)':'Thickness (mm)','Vật liệu SketchUp được nối':'Linked SketchUp material','(Chưa nối vật liệu SketchUp)':'(No SketchUp material linked)','Hãng':'Manufacturer','Sản phẩm':'Product','Quy cách':'Specification','Dày mm':'Thick mm','Hao hụt %':'Waste %','+ Thêm vật liệu':'+ Add material','Chưa có vật liệu nào. Bấm Thêm vật liệu.':'No materials yet. Click Add material.','Xóa vật liệu này khỏi thư viện':'Remove this material from the library','cái':'pcs','bộ':'set','lô':'lot','không':'none',
    'Nối với vật liệu SketchUp theo tên. Khối lượng có hao hụt = khối lượng tính x (1 + hao hụt %). Thành tiền chỉ tính khi đơn vị vật liệu trùng đơn vị tính của dòng (m², m, m³, cái).':'Linked to SketchUp materials by name. Quantity with waste = calculated quantity x (1 + waste %). The cost is only calculated when the material unit matches the row calculation unit (m², m, m³, piece).','Thư viện vật liệu (mã, hãng, đơn giá, hao hụt...) nối với vật liệu SketchUp theo tên để tính khối lượng có hao hụt và thành tiền theo vật liệu':'Material library (code, manufacturer, price, waste...) linked to SketchUp materials by name to calculate quantities with waste and cost by material',
    'Hao hụt vật liệu %':'Material waste %','Đơn giá vật liệu':'Material unit price','Khối lượng có hao hụt':'Quantity with waste','Thành tiền (theo vật liệu)':'Cost (by material)',
    'Hạ nền khác':'Lower floor','Hạ nền khác (nhập tay cao độ sàn)':'Lower floor (enter floor level by hand)',
    'Bật nếu phòng hạ nền khác với tầng: khi đó nhập cao độ sàn tay':'Turn on if the room floor is lower than its level: then enter the floor level by hand',
    'Phòng chưa có tầng: nhập cao độ sàn tay':'The room has no level: enter the floor level by hand',
    'Cao độ sàn nhập tay':'Floor level entered by hand','Theo cao độ của tầng; bật Hạ nền khác để nhập tay':'Follows the level elevation; turn on Lower floor to enter it by hand',
    'Cao độ sàn (mm)':'Floor level (mm)',
    'Thay viền phòng bằng đúng một mặt sàn đang chọn trong SketchUp. Tên, mã, tầng, chiều cao, hoàn thiện giữ nguyên; cao độ sàn chỉ đổi theo mặt với phòng hạ nền (nhập tay).':'Replace the room outline with exactly one selected floor face in SketchUp. Name, code, level, height and finishes are kept; the floor level changes with the face only for rooms with a lowered floor (entered by hand).',
    'Quản lý phòng...':'Manage rooms...','Tất cả tầng':'All levels','Chưa có tầng':'No level yet','Tìm theo tên hoặc mã':'Search by name or code','Tìm phòng':'Search rooms','Lọc theo tầng':'Filter by level','Thu gọn tất cả':'Collapse all','Mở tất cả':'Expand all','Nhóm theo tầng':'Group by level','Giữ nguyên tầng':'Keep level','Chọn tất cả đang hiện':'Select all shown','Bỏ chọn':'Clear selection','Áp dụng cho phòng đã chọn':'Apply to selected rooms','Cao (mm)':'Height (mm)','Chiều cao cho phòng đã chọn (mm)':'Height for selected rooms (mm)','Tầng cho phòng đã chọn':'Level for selected rooms','Sàn (giữ nguyên)':'Floor (keep)','Tường (giữ nguyên)':'Wall (keep)','Trần (giữ nguyên)':'Ceiling (keep)','Hãy chọn ít nhất một phòng.':'Select at least one room.','Tiền tố mã (vd WC)':'Code prefix (e.g. WC)','Tiền tố mã gợi ý':'Suggested code prefix','Gợi ý mã cho phòng đã chọn':'Suggest codes for selected rooms','Hãy nhập tiền tố mã (vd WC).':'Enter a code prefix (e.g. WC).','Các phòng đã chọn đều đã có mã.':'The selected rooms already have codes.','thiếu tầng':'no level','thiếu mã':'no code','Quản lý phòng':'Manage rooms','Phòng':'Room','Tên phòng':'Room name','Mã phòng':'Room code','Mã':'Code','Tầng của phòng':'Room level','Chiều cao phòng (mm)':'Room height (mm)','Cao độ sàn (mm)':'Floor elevation (mm)','Hoàn thiện sàn':'Floor finish','Hoàn thiện tường':'Wall finish','Hoàn thiện trần':'Ceiling finish','Tên phòng mới':'New room name','Mã phòng mới':'New room code','Tầng của phòng mới':'New room level','(Không có phòng)':'(No room)','(Chưa gán phòng)':'(No room assigned)','(phòng đã xóa)':'(deleted room)',
    'Trừ cửa khỏi tường':'Deduct openings from walls',
    'Tick các tag của cửa đi / cửa sổ rồi bấm Trừ cửa. Cửa nằm sát viền phòng được trừ khỏi diện tích tường của phòng đó (cửa giữa hai phòng trừ cho cả hai). Cửa của VGD Structure dùng số đo lỗ, cửa khác ước tính theo khung bao.':'Tick the tags of doors / windows, then click Deduct. An opening next to a room outline is deducted from that room\'s wall area (an opening between two rooms is deducted from both). VGD Structure openings use the exact hole size, others are estimated from the bounding box.',
    'Model chưa có tag nào. Hãy đặt tag cho cửa đi / cửa sổ trước.':'The model has no tags yet. Tag the doors / windows first.',
    'Tìm trong cả model các group / component nằm trên các tag đã tick (chỉ đọc, chỉ khi bấm), ghép mỗi cửa vào phòng có viền sát cửa rồi ghi số cửa và diện tích vào phòng. Một bước hoàn tác, không đổi cửa hay tường.':'Finds the groups / components on the ticked tags in the whole model (read-only, only when clicked), matches each opening to the rooms whose outline is next to it, then stores the opening count and area in the rooms. One undo step, doors and walls are not changed.',
    'Hãy chọn ít nhất một tag của cửa đi / cửa sổ.':'Select at least one door / window tag.','Danh sách tag cửa không hợp lệ.':'Invalid list of opening tags.','Không chọn được tag Untagged làm tag cửa.':'Untagged cannot be used as an opening tag.','Dữ liệu trừ cửa không hợp lệ.':'Invalid opening deduction data.','Chưa có phòng nào. Hãy tạo phòng trước.':'There are no rooms yet. Create rooms first.',
    'Tối đa 50 tag cửa, mỗi tên không quá 100 ký tự.':'At most 50 opening tags, each name at most 100 characters.',
    // --- Công thức khối lượng ---
    'Theo công thức':'By formula','(Rộng + Sâu) x 2':'(Width + Depth) x 2','Theo công thức…':'By formula…','Công thức khối lượng':'Quantity formula','Đơn vị của công thức':'Formula unit','Hãy nhập công thức.':'Enter a formula.',
    'Dùng Rộng, Sâu, Cao (m), Diện tích (m²), Thể tích (m³), các phép + − x / và ngoặc, so sánh (= <> < > <= >=) và hàm như Excel: ROUND, ROUNDUP, ROUNDDOWN, CEILING, MIN, MAX, IF, ABS, SQRT, PI (đối số ngăn bằng ;). Ví dụ ROUNDUP(Rộng / 0,6; 0). Mọi món cùng tag dùng chung công thức; xuất Excel giữ nguyên công thức.':'Use Width, Depth, Height (m), Area (m²), Volume (m³), the operators + − x / and brackets, comparisons (= <> < > <= >=) and Excel functions: ROUND, ROUNDUP, ROUNDDOWN, CEILING, MIN, MAX, IF, ABS, SQRT, PI (separate arguments with ;). Example ROUNDUP(Width / 0.6; 0). All items with the same tag share the formula; Excel export keeps the formula.',
    '(cột gốc)':'(base column)','Dấu ";" chỉ dùng để ngăn các đối số của hàm.':'The ";" sign only separates function arguments.','CEILING: số dương cần bội số dương':'CEILING: a positive number needs a positive multiple','SQRT: căn bậc hai của số âm':'SQRT: square root of a negative number',
    'công thức chia cho 0':'the formula divides by 0','Công thức dài tối đa 200 ký tự.':'The formula is at most 200 characters.','Công thức thiếu dấu ngoặc đóng ")".':'The formula is missing a closing bracket ")".',
    'Công thức có dấu ngoặc đóng ")" thừa.':'The formula has an extra closing bracket ")".','Công thức chưa xong (thiếu số hoặc số đo ở cuối).':'The formula is not finished (a number or measurement is missing at the end).','Công thức lồng ngoặc quá sâu.':'The formula has too many nested brackets.',
    'Đơn vị của công thức không hợp lệ.':'Invalid formula unit.','Dữ liệu công thức không hợp lệ.':'Invalid formula data.',
    // --- Dò phòng từ tường ---
    'Dò phòng từ tường':'Detect rooms from walls','Dò phòng từ tường đang chọn':'Detect rooms from selected walls','Độ cao cắt (mm)':'Cut height (mm)','Bề rộng tối thiểu (mm)':'Minimum width (mm)',
    'Chọn các tường trong SketchUp rồi bấm Dò. Độ cao cắt nên cao hơn đỉnh cửa đi để tường liền mạch.':'Select the walls in SketchUp, then click Detect. The cut height should be above the door heads so the walls stay continuous.',
    'Chọn các tường (Group / Component) rồi bấm. Mặt phẳng nằm ngang ở độ cao cắt (tính từ chân tường thấp nhất) cắt tường thành các đoạn; vùng kín giữa các đoạn là phòng. Chỉ đọc, không đổi tường, không thêm hình.':'Select the walls (groups / components), then click. A horizontal plane at the cut height (measured from the lowest wall base) slices the walls into segments; closed areas between them are rooms. Read-only: walls are not changed and no geometry is added.',
    'Dò lại tường đang chọn rồi tạo phòng cho các vùng đã tích: tên theo ô Tên phòng mới ở trên (tiền tố, vd Phòng 1, Phòng 2), tầng theo ô tầng, cao độ sàn lấy theo chân tường. Một bước hoàn tác, không đổi tường.':'Re-detects the selected walls, then creates rooms for the ticked areas: names follow the New room name box above (prefix, e.g. Room 1, Room 2), the level follows the level box, the floor elevation comes from the wall base. One undo step, walls are not changed.',
    'Không dò được vùng kín nào. Kiểm tra tường có khép kín không, hoặc thử đổi độ cao cắt.':'No closed area found. Check that the walls form closed loops, or try another cut height.',
    'Hãy chọn các tường (Group hoặc Component) trong SketchUp rồi bấm Dò phòng.':'Select the walls (groups or components) in SketchUp, then click Detect.',
    'Trong phần đang chọn không có mặt đứng nào (tường). Hãy chọn các Group / Component tường.':'The selection has no vertical faces (walls). Select the wall groups / components.',
    'Hãy tích ít nhất một vùng để tạo phòng.':'Tick at least one area to create rooms.',
    'Các vùng đã tích không còn khớp với tường hiện tại. Hãy bấm Dò phòng lại.':'The ticked areas no longer match the current walls. Click Detect again.',
    'Dữ liệu dò phòng không hợp lệ.':'Invalid room detection data.','Độ cao cắt phải là số từ 100 đến 20000 mm.':'Cut height must be a number from 100 to 20000 mm.','Bề rộng tối thiểu phải là số từ 50 đến 5000 mm.':'Minimum width must be a number from 50 to 5000 mm.',
    'Không dò được vùng kín nào. Kiểm tra tường có khép kín không, hoặc thử đổi độ cao cắt.':'No closed area found. Check that the walls form closed loops, or try another cut height.',
    'Tạo phòng từ các mặt đang chọn':'Create rooms from selected faces','Tên phòng mới (nhiều mặt: tiền tố, vd Phòng)':'New room name (several faces: prefix, e.g. Room)',
    'Chưa có phòng nào. Chọn một hoặc nhiều mặt sàn trong SketchUp rồi bấm Tạo phòng từ các mặt đang chọn.':'No rooms yet. Select one or more floor faces in SketchUp, then click Create rooms from selected faces.',
    'Đọc viền (và các lỗ, vd cột) của các mặt sàn nằm ngang đang chọn trong SketchUp, mỗi mặt thành một phòng. Một mặt: tên và mã như đã nhập. Nhiều mặt: tên là tiền tố (Phòng 1, Phòng 2...), không đặt mã. Chỉ lưu dữ liệu, không dựng hình.':'Reads the outline (and holes, e.g. columns) of the selected horizontal floor faces in SketchUp, one room per face. One face: name and code as typed. Several faces: the name is a prefix (Room 1, Room 2...), no code. Data only, no geometry is built.',
    
    'Tạo phòng từ mặt đang chọn':'Create room from selected face','Gán món vào phòng theo vị trí':'Assign items to rooms by position','Chưa có phòng nào. Chọn một mặt sàn trong SketchUp rồi bấm Tạo phòng từ mặt đang chọn.':'No rooms yet. Select a floor face in SketchUp, then click Create room from selected face.','Chọn dòng để gán phòng theo vị trí; hoặc nhấp đúp ô Phòng để gán tay.':'Select rows to assign rooms by position, or double-click a Room cell to assign by hand.','Hãy chọn các dòng cần gán phòng (Ctrl+A chọn hết các dòng đang hiện).':'Select the rows to assign a room (Ctrl+A selects all visible rows).',
    'Xóa phòng này (món đã gán chỉ hiện "phòng đã xóa", không mất dữ liệu khác)':'Delete this room (assigned items just show "deleted room", no other data is lost)','Đọc viền của mặt sàn (Face nằm ngang) đang chọn trong SketchUp và lưu thành phòng. Chỉ lưu dữ liệu, không dựng hình.':'Reads the outline of the selected horizontal floor face in SketchUp and saves it as a room. Data only, no geometry is built.','Mỗi món nhận phòng chứa tâm đáy của nó (trong viền và trong khoảng cao của phòng). Chỉ là nhãn, không dời hình.':'Each item gets the room that contains the centre of its base (inside the outline and the room height). Labels only, nothing is moved.','Tạo phòng từ mặt sàn đang chọn, sửa tên / mã / tầng / chiều cao / hoàn thiện, xem diện tích, thể tích và gán món vào phòng (dữ liệu và khối 3D của phòng)':'Create rooms from the selected floor face, edit name / code / level / height / finishes, see area and volume and assign items to rooms (data and the 3D room volume)',
    'Chưa có VGD ID, hãy bấm Gán VGD ID cho tất cả món chưa có':'No VGD ID yet. Press Assign VGD ID to all items without one','Mọi món đều đã có VGD ID.':'All items already have a VGD ID.',
    'Luật kiểm tra...':'Check rules...',
    'Đặt luật kiểm tra riêng cho bảng (ví dụ Rộng nhỏ hơn 700 thì cảnh báo, Tầng để trống thì thông tin) rồi chạy và bấm vào kết quả để chọn món':'Define your own check rules for the table (for example Width less than 700 gives a warning, empty Level gives info), run them and click a result to select the item',
    'Luật kiểm tra':'Check rules',
    'Mỗi luật kiểm tra một cột của bảng (số đo tính bằng mm). Luật lưu trong file SketchUp, chỉ đọc bảng, không đổi gì trong model.':'Each rule checks one table column (measurements are in mm). Rules are saved in the SketchUp file; they only read the table and change nothing in the model.',
    'nhỏ hơn':'less than',
    'nhỏ hơn hoặc bằng':'less than or equal to',
    'lớn hơn':'greater than',
    'lớn hơn hoặc bằng':'greater than or equal to',
    'bằng':'equals',
    'khác':'not equal to',
    'chứa':'contains',
    'để trống':'is empty',
    'không để trống':'is not empty',
    'Lỗi':'Error',
    '+ Thêm luật':'+ Add rule',
    'Chạy kiểm tra':'Run check',
    'Tên luật':'Rule name',
    'Xóa luật này':'Delete this rule',
    'Phép so sánh':'Comparison',
    'Giá trị so sánh':'Compare to value',
    'Mức độ':'Severity',
    'Lời nhắn (để trống thì dùng tên luật)':'Message (leave empty to use the rule name)',
    'Chưa có luật nào. Bấm Thêm luật.':'No rules yet. Press Add rule.',
    'So sánh phiên bản...':'Compare versions...',
    'So sánh phiên bản':'Compare versions',
    'Chụp mốc giá trị các món rồi so với bảng hiện tại để biết món nào thêm, xóa hoặc đổi':'Take a snapshot of item values, then compare it with the current table to see which items were added, removed or changed',
    'Chụp mốc để nhớ giá trị của các món ở thời điểm này, sau đó so với bảng hiện tại để biết món nào thêm, xóa hoặc đổi. Mốc lưu trong file SketchUp (tối đa 5 mốc), chỉ đọc bảng.':'Take a snapshot to remember item values at this moment, then compare it with the current table to see which items were added, removed or changed. Snapshots are saved in the SketchUp file (up to 5) and only read the table.',
    'Tên mốc':'Snapshot name',
    'Tên mốc (ví dụ Bản gửi khách 12/11)':'Snapshot name (e.g. Version sent to client)',
    'Chụp mốc hiện tại':'Take snapshot now',
    'So sánh':'Compare',
    'Xóa mốc này':'Delete this snapshot',
    'Chưa có mốc nào. Nhập tên rồi bấm Chụp mốc hiện tại.':'No snapshots yet. Enter a name and press Take snapshot now.',
    'Đã xóa mốc.':'Snapshot deleted.',
    'Hãy nhập tên mốc.':'Enter a snapshot name.',
    'Thay đổi':'Changed','Không còn':'Removed',
    'Ảnh 3':'Photo 3',
    'Chiều rộng ảnh 3':'Photo 3 width',
    'Chiều cao ảnh 3':'Photo 3 height',
    'Góc nhìn ảnh 3':'Photo 3 view',
    'Kiểu hiển thị ảnh 3':'Photo 3 display style',
    'Chừa lề ảnh 3 (%)':'Photo 3 margin (%)',
    'Nền ảnh 3':'Photo 3 background',
    'Lệch trái / phải ảnh 3 (độ)':'Photo 3 left / right turn (degrees)',
    'Góc cao ảnh 3 (độ)':'Photo 3 elevation angle (degrees)',
    'Kéo thả ảnh vào đây để dùng làm ảnh 3':'Drop an image here to use it as photo 3',
    'Xóa ảnh 3':'Delete photo 3',
    'Thông số ảnh 3 của món này':'Photo 3 settings of this item',
    'Đã xóa ảnh 3 của đối tượng.':'Deleted photo 3 of the object.',
    'Góc nhìn của ảnh 3 không hợp lệ.':'The view of photo 3 is not valid.',
    'Kiểu hiển thị của ảnh 3 không hợp lệ.':'The display style of photo 3 is not valid.',
    'Nền ảnh 3 không hợp lệ.':'The photo 3 background is not valid.',
    'Ảnh 4':'Photo 4',
    'Chiều rộng ảnh 4':'Photo 4 width',
    'Chiều cao ảnh 4':'Photo 4 height',
    'Góc nhìn ảnh 4':'Photo 4 view',
    'Kiểu hiển thị ảnh 4':'Photo 4 display style',
    'Chừa lề ảnh 4 (%)':'Photo 4 margin (%)',
    'Nền ảnh 4':'Photo 4 background',
    'Lệch trái / phải ảnh 4 (độ)':'Photo 4 left / right turn (degrees)',
    'Góc cao ảnh 4 (độ)':'Photo 4 elevation angle (degrees)',
    'Kéo thả ảnh vào đây để dùng làm ảnh 4':'Drop an image here to use it as photo 4',
    'Xóa ảnh 4':'Delete photo 4',
    'Thông số ảnh 4 của món này':'Photo 4 settings of this item',
    'Đã xóa ảnh 4 của đối tượng.':'Deleted photo 4 of the object.',
    'Góc nhìn của ảnh 4 không hợp lệ.':'The view of photo 4 is not valid.',
    'Kiểu hiển thị của ảnh 4 không hợp lệ.':'The display style of photo 4 is not valid.',
    'Nền ảnh 4 không hợp lệ.':'The photo 4 background is not valid.',
    'Chụp thêm góc khác của món (cô lập như ảnh chính), lưu vào cột Ảnh 3 theo thiết lập Ảnh 3 của preset (góc nhìn, góc lệch, cỡ ảnh...)':'Captures another angle of the item (isolated like the main photo) and saves it to the Photo 3 column using the Photo 3 settings of the preset (view, left / right turn, image size...)',
    'Chụp thêm góc khác của món (cô lập như ảnh chính), lưu vào cột Ảnh 4 theo thiết lập Ảnh 4 của preset (góc nhìn, góc lệch, cỡ ảnh...)':'Captures another angle of the item (isolated like the main photo) and saves it to the Photo 4 column using the Photo 4 settings of the preset (view, left / right turn, image size...)',
    'Lề %':'Margin %','Lệch °':'Turn °','Cao °':'Tilt °','Vùng nhìn (lần)':'View area (times)',
    'Quét ngay':'Scan now','Quét':'Scan','Chưa quét. Quét toàn bộ model có thể mất vài phút và làm SketchUp đứng hình với model lớn. Chọn phạm vi rồi bấm Quét ngay khi bạn sẵn sàng.':'Not scanned yet. Scanning the whole model can take minutes and freeze SketchUp on large models. Choose the scope and press Scan now when you are ready.',
    'Hao hụt %':'Waste %','Dày mm':'Thick. mm','Cao mm':'Height mm','Cao độ sàn':'Floor level',
    'Công cụ ▾':'Tools ▾','Tất cả hạng mục':'All categories','Bảng':'Table','Đổi tên...':'Rename...','Đổi tên theo mẫu...':'Rename by pattern...','Mở cửa sổ Đổi tên riêng cho các món đang chọn trong SketchUp (vẫn dùng được khi đóng bảng)':'Open the separate Rename window for the objects selected in SketchUp (works even after closing the table)','Mặt trước...':'Front side...','Đổi tên hàng loạt các món trong bảng':'Rename items in the table in bulk','Nhận và sửa mặt trước của món (dùng cho Rộng / Sâu và ảnh Chính diện)':'Detect and edit the front side of items (used for Width / Depth and Front photos)','Các tag này không tính vào Rộng / Dài / Cao. Bấm để xem hoặc đổi.':'These tags are not counted in Width / Length / Height. Click to view or change.','Số đo':'Measurements','Thư mục ảnh':'Image folder','đã có':'exists','chưa tạo':'not created yet','chưa lưu file':'file not saved','không bỏ gì':'nothing skipped','Tùy chọn ▾':'Options ▾','Nhóm theo ▾':'Group by ▾','Xuất':'Export','Mã và dữ liệu món':'Codes and item data','Công trình':'Building','Vật liệu và kiểm tra':'Materials and checks','Khi chọn dòng trong bảng':'When selecting rows','Dòng tính tổng':'Total row',
    'Thu phóng, cô lập, chọn sâu, diện tích chiếu, bảng tên trên model, dòng tính tổng':'Zoom, isolate, deep select, projected area, model label, total row','Xuất Excel / PDF, mã và VGD ID, tầng, phòng, vật liệu, luật kiểm tra, so sánh phiên bản':'Export Excel / PDF, codes and VGD ID, levels, rooms, materials, check rules, compare versions',
    'Gán VGD ID cho món đang chọn':'Assign VGD ID to selected items','Sửa VGD ID trùng':'Fix duplicate VGD IDs','Hãy chọn các dòng cần gán VGD ID (Ctrl+A chọn hết các dòng đang hiện).':'Select the rows to assign a VGD ID (Ctrl+A selects all visible rows).','Gán mã định danh VGD ID cho các món đang chọn chưa có ID (món đã có ID giữ nguyên, món bị khóa bỏ qua; một bước hoàn tác)':'Assign a VGD ID to the selected items that have none (items that already have one are kept, locked items are skipped; one undo step)','Các món do copy mà dùng chung VGD ID: món cũ nhất giữ ID, các món còn lại nhận ID mới (một bước hoàn tác)':'Items that share a VGD ID because of copying: the oldest keeps the ID, the others get a new one (one undo step)','VGD ID':'VGD ID',
    'Thêm cột mới: thuộc tính tùy chọn, thuộc tính động hoặc cột tự nhập':'Add a column: custom attribute, dynamic attribute or free-text column','Thêm cột':'Add column','Kiểu cột':'Column type','Thuộc tính tùy chọn':'Custom attribute','Thuộc tính động (Dynamic Components)':'Dynamic attribute (Dynamic Components)','Cột tự nhập':'Free-text column',
    'Tên cột':'Column name','Tên dictionary':'Dictionary name','Tên thuộc tính':'Attribute name','Ví dụ: Mã vật tư':'e.g. Material code','Ví dụ: vgd':'e.g. vgd','Ví dụ: ma_vat_tu':'e.g. material_code','Ví dụ: price':'e.g. price','Thêm':'Add',
    'Hãy nhập tên cột.':'Enter a column name.','Hãy nhập tên dictionary.':'Enter a dictionary name.','Hãy nhập tên thuộc tính.':'Enter an attribute name.','Xóa cột này (dữ liệu đã nhập trong các món vẫn còn)':'Delete this column (data already entered in the items is kept)',
    'Đã xóa cột. Dữ liệu đã nhập trong các món vẫn còn.':'Column deleted. Data already entered in the items is kept.',
    'Bảng quá lớn để xuất.':'The table is too large to export.','Dữ liệu bảng không hợp lệ.':'Invalid table data.',
    'Link không hợp lệ.':'Invalid link.','Tệp preset không đúng định dạng.':'The preset file is not in a valid format.','Phiên bản tệp preset chưa được hỗ trợ.':'This preset file version is not supported.','Tệp không có preset hợp lệ nào.':'The file has no valid presets.',
    'File preset quá lớn.':'The preset file is too large.','File không phải JSON hợp lệ.':'The file is not valid JSON.','Thiết lập của preset không hợp lệ.':'Invalid preset settings.',
    'Đơn vị diện tích không hợp lệ.':'Invalid area unit.','Đơn vị thể tích không hợp lệ.':'Invalid volume unit.','Dấu thập phân không hợp lệ.':'Invalid decimal separator.','Tiền tệ không hợp lệ.':'Invalid currency.',
    'Góc nhìn của ảnh không hợp lệ.':'Invalid image view.','Kiểu hiển thị của ảnh không hợp lệ.':'Invalid image style.','Tiêu đề cột không hợp lệ.':'Invalid column header.','Tiêu đề cột phải là chữ.':'The column header must be text.',
    'Chưa có preset tự tạo để xuất. Bấm + trong bảng preset để lưu một preset.':'There are no custom presets to export. Press + in the preset panel to save one.',
    'Hãy chọn cột cần thay: chỉ có Tên, Mô tả, Xuất xứ, Quy cách.':'Choose the columns to replace in: only Name, Description, Origin and Specification.','Không có ô nào chứa chữ cần tìm.':'No cell contains the searched text.','Hãy nhập chữ cần tìm.':'Enter the text to search for.'
  };
  const MM_UNIT=/ (cm|m)$|\((cm|m)\)$/;
  const patterns=[];
  const rule=(re,fn)=>patterns.push([re,fn]);
  rule(/^Đang hiện ở (\d+) \/ (\d+) scene$/,m=>`Shown in ${m[1]} / ${m[2]} scenes`);
  rule(/^Loại trừ scene \((\d+)\)$/,m=>`Excluded scenes (${m[1]})`);
  rule(/^Hiển thị (\d+) \/ (\d+) phòng\.$/,(m,a,b)=>`Showing ${a} / ${b} rooms.`);
  rule(/^(.+?) · (.+?) · (.+?) · ([\d.,]+) m²$/,(m,a,b,c,d)=>`${a} · ${b} · ${T(c)} · ${d} m²`);
  rule(/^Mở hoặc thu gọn phòng (.+)$/,(m,a)=>`Expand or collapse room ${a}`);
  rule(/^Mở hoặc thu gọn nhóm (.+)$/,(m,a)=>`Expand or collapse group ${T(a)}`);
  rule(/^(.+) · (\d+) phòng$/,(m,a,b)=>`${T(a)} · ${b} rooms`);
  rule(/^Chọn phòng (.+)$/,(m,a)=>`Select room ${a}`);
  rule(/^Cần kiểm tra \((\d+) phòng\)$/,(m,a)=>`Needs review (${a} rooms)`);
  rule(/^(\d+) phòng chưa dựng khối 3D\.$/,(m,a)=>`${a} rooms have no 3D volume yet.`);
  rule(/^(.+) — (.+)$/,(m,a,b)=>`${a} — ${b.split(', ').map(T).join(', ')}`);
  rule(/^Đã chọn (\d+) phòng$/,(m,a)=>`Selected ${a} rooms`);
  rule(/^Hoàn thiện (sàn|tường|trần) cho phòng đã chọn$/,(m,a)=>`Finish ${({'sàn':'floor','tường':'wall','trần':'ceiling'})[a]} for selected rooms`);
  let lang='vi',names={};
  const N=(group,value)=>((names[group]||{})[value])||value;
  const lower=s=>s.toLocaleLowerCase('en');
  // Tra từ điển; kích thước theo đơn vị cm / m được tra như mm rồi đổi lại đơn vị.
  function lookup(text){
    if(Object.prototype.hasOwnProperty.call(EN,text))return EN[text];
    const unit=text.match(MM_UNIT);
    if(unit){
      const u=unit[1]||unit[2],base=text.replace(MM_UNIT,m=>m.replace(u,'mm'));
      if(Object.prototype.hasOwnProperty.call(EN,base))return EN[base].replace(/mm(\)?)$/,u+'$1');
    }
    return undefined;
  }
  const T=text=>{const hit=lookup(text);return hit===undefined?text:hit;};
  const plural=(n,one,many)=>`${n} ${Number(String(n).replace(/\D/g,''))===1?one:many}`;
  // Cửa sổ Đổi tên (rename.html)
  const PART_EN={'tiền tố':'prefix','tên':'name','hậu tố':'suffix'};
  rule(/^(\d+) món đang chọn trong SketchUp$/,(m,n)=>`${plural(n,'object','objects')} selected in SketchUp`);
  rule(/^Đang hiện (\d+) \/ (\d+) món đang chọn$/,(m,a,b)=>`Showing ${a} / ${b} selected objects`);
  rule(/^Đang hiện (\d+) món đầu tiên$/,(m,n)=>`Showing the first ${plural(n,'object','objects')}`);
  rule(/^(\d+) món, gồm cả món bên trong$/,(m,n)=>`${plural(n,'object','objects')}, including nested ones`);
  rule(/^Áp dụng \((\d+)\)$/,(m,n)=>`Apply (${n})`);
  rule(/^Đã đổi tên (\d+) món( và ẩn đi \(Edit > Unhide để hiện lại\))?\. Bấm Ctrl\+Z để hoàn tác\.$/,(m,n,hid)=>`Renamed ${plural(n,'object','objects')}${hid?' and hid them (Edit > Unhide to show them again)':''}. Press Ctrl+Z to undo.`);
  rule(/^Tên mới dài quá (\d+) ký tự\.$/,(m,n)=>`The new name is longer than ${n} characters.`);
  rule(/^Tên mới dài quá (\d+) ký tự, sẽ không đổi\.$/,(m,n)=>`The new name is longer than ${n} characters and will not be applied.`);
  rule(/^Đã đặt (tiền tố|tên|hậu tố) "(.*)" cho (\d+) món\. Bấm Áp dụng để ghi vào model\.$/,(m,p,w,n)=>`Set ${PART_EN[p]} "${w}" on ${plural(n,'object','objects')}. Click Apply to write it to the model.`);
  rule(/^Đã bỏ (tiền tố|tên|hậu tố) "(.*)" của (\d+) món\.$/,(m,p,w,n)=>`Removed ${PART_EN[p]} "${w}" from ${plural(n,'object','objects')}.`);
  rule(/^Đã lưu "(.*)" vào mẫu (tiền tố|tên|hậu tố)\.$/,(m,w,p)=>`Saved "${w}" to the ${PART_EN[p]} templates.`);
  rule(/^"(.*)" đã có trong mẫu\.$/,(m,w)=>`"${w}" is already in the templates.`);
  rule(/^Mẫu tên tối đa (\d+) ký tự, không có ký tự điều khiển\.$/,(m,n)=>`A template has at most ${n} characters and no control characters.`);
  rule(/^Đã bỏ tên mới chưa áp dụng của (\d+) món\.$/,(m,n)=>`Cleared the unapplied new names of ${plural(n,'object','objects')}.`);
  const SKIPPED=/ Bỏ qua (\d+) đối tượng bị khóa\./;
  // ---- Mẫu cho chuỗi có số / tên xen vào ----
  rule(/^Preset: (.+)$/,(m,name)=>{const hit=lookup(name);return `Preset: ${hit===undefined?name:hit}`;});
  rule(/^(VGD-[0-9A-F]{6}) \(trùng\)$/,(m,id)=>`${id} (duplicate)`);
  rule(/^Đang chuẩn bị (\d+) sheet để xuất…$/,(m,n)=>`Preparing ${plural(n,'sheet','sheets')} for export…`);
  rule(/^Hết thời gian chờ tính lại số đo cho sheet “(.*)”\. Hãy thử xuất lại\.$/,(m,name)=>`Timed out waiting for the measurements of sheet “${name}” to be recalculated. Try exporting again.`);
  rule(/^Đã tạo trang báo cáo (\d+) dòng trong (\d+) sheet và mở trong trình duyệt\..*$/,(m,n,k)=>`Created a report page with ${plural(n,'row','rows')} in ${plural(k,'sheet','sheets')} and opened it in the browser. To print, press In / Lưu PDF on the page and choose Save as PDF.`);
  rule(/^(.*) · (\d+) dòng dữ liệu$/,(m,name,n)=>`${name} · ${plural(n,'data row','data rows')}`);
  rule(/^Dòng (\d+) · (.*)$/,(m,n,rest)=>`Row ${n} · ${rest}`);
  rule(/^Dòng (\d+)$/,(m,n)=>`Row ${n}`);
  rule(/^Hiện thêm \((\d+) dòng nữa\)$/,(m,n)=>`Show more (${n} more rows)`);
  rule(/^Sẽ nhập (\d+) giá trị cho (\d+) đối tượng · không đổi (\d+) · không khớp (\d+)(?: · giá trị sai (\d+))?(?: · khóa trùng trong bảng (\d+))?(?: · khóa lặp trong file (\d+))?(?: · bị khóa (\d+))?\. Chỉ đọc món đang có trong bảng; ô trống trong file nghĩa là không đổi\.$/,(m,c,o,u,x,e,a,f,l)=>`Will import ${plural(c,'value','values')} for ${plural(o,'object','objects')} · unchanged ${u} · not matched ${x}`+(e?` · invalid values ${e}`:'')+(a?` · duplicate keys in table ${a}`:'')+(f?` · repeated keys in file ${f}`:'')+(l?` · locked ${l}`:'')+'. Only items already in the table are read; an empty cell in the file means no change.');
  rule(/^Đã nhập (\d+) giá trị cho (\d+) đối tượng\.(?: Bỏ qua (\d+) đối tượng bị khóa\.)?$/,(m,v,o,l)=>`Imported ${plural(v,'value','values')} for ${plural(o,'object','objects')}.${l?` Skipped ${l} locked.`:''}`);
  rule(/^(\d+) dòng đang chọn\.$/,(m,n)=>`${plural(n,'row','rows')} selected.`);
  rule(/^Đọc (\d+) mặt tường ở độ cao cắt (\d+) mm \(tường cao (\d+) mm\)\. Tìm được (\d+) vùng kín\.$/,(m,w,c,h,n)=>`Read ${plural(w,'wall face','wall faces')} at cut height ${c} mm (walls ${h} mm high). Found ${plural(n,'closed area','closed areas')}.`);
  rule(/^Vùng (\d+) · ([\d.]+) m² · rộng (\d+) mm · tâm \((-?\d+), (-?\d+)\)(?: · (\d+) lỗ)?$/,(m,i,a,w,x,y,h)=>`Area ${i} · ${a} m² · ${w} mm wide · center (${x}, ${y})${h?` · ${plural(h,'hole','holes')}`:''}`);
  rule(/^Tạo (\d+) phòng từ các vùng đã tích$/,(m,n)=>`Create ${plural(n,'room','rooms')} from the ticked areas`);
  rule(/^Bỏ (?:(\d+) )?vùng hẹp hơn (\d+) mm \(ruột tường, khe giữa hai lớp tường\)\.$/,(m,n,w)=>`Skipped ${n?n+' areas':'1 area'} narrower than ${w} mm (wall core, gap between two wall layers).`);
  rule(/^Bỏ (?:(\d+) )?vùng diện tích quá nhỏ \(mảnh vụn ở góc tường\)\.$/,(m,n)=>`Skipped ${n?n+' areas':'1 area'} that are too small (slivers at wall corners).`);
  rule(/^Bỏ vùng quanh \((-?\d+), (-?\d+)\) mm: viền hoặc lỗ không hợp lệ \(quá nhiều điểm, tự cắt nhau hoặc cột dính sát tường\)\.$/,(m,x,y)=>`Skipped the area around (${x}, ${y}) mm: invalid outline or hole (too many points, self-intersecting, or a column touching a wall).`);
  rule(/^Tạo phòng cho vùng (\d+)$/,(m,n)=>`Create a room for area ${n}`);
  rule(/^Có (\d+) đầu tường hở \(đầu tường lơ lửng hoặc khe cửa\): phòng không khép kín sẽ không được tạo\. Nếu là cửa đi, hãy tăng độ cao cắt cao hơn đỉnh cửa\.$/,(m,n)=>`${plural(n,'wall end is','wall ends are')} open (dangling wall end or door gap): rooms that are not closed will not be created. If it is a door, raise the cut height above the door head.`);
  rule(/^Chỉ đọc (\d+) mặt đầu tiên của phần đang chọn \(model quá nặng\): hãy chọn ít tường hơn\.$/,(m,n)=>`Only the first ${n} faces of the selection were read (model too heavy): select fewer walls.`);
  rule(/^Mặt phẳng cắt \(cao (\d+) mm\) nằm trên đỉnh tường \(tường cao (\d+) mm\)\. Hãy giảm độ cao cắt\.$/,(m,c,h)=>`The cutting plane (${c} mm high) is above the top of the walls (walls ${h} mm high). Lower the cut height.`);
  rule(/^Đã tạo (\d+) phòng từ tường \(tổng diện tích ([\d.]+) m², cao độ sàn (-?\d+) mm theo chân tường thấp nhất\)\.(?: \((\d+) vùng đã tích không còn khớp nên bị bỏ qua\))?$/,(m,n,a,z,k)=>`Created ${plural(n,'room','rooms')} from walls (total area ${a} m², floor elevation ${z} mm from the lowest wall base).${k?` (${plural(k,'ticked area no longer matches and was','ticked areas no longer match and were')} skipped)`:''}`);
  rule(/^Đã lưu (\d+) tầng\.$/,(m,n)=>`Saved ${plural(n,'level','levels')}.`);
  rule(/^Đã gán tầng cho (\d+) món theo cao độ\.(?: (\d+) món thấp hơn mọi tầng hoặc không đo được cao độ\.)?(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,n,none,locked)=>`Assigned levels to ${plural(n,'item','items')} by elevation.${none?` ${plural(none,'item is','items are')} below every level or has no elevation.`:''}${locked?` Skipped ${locked} locked.`:''}`);
  rule(/^Đặt mã cho (\d+) dòng đang chọn, theo thứ tự trong bảng\.$/,(m,n)=>`Set codes for ${plural(n,'selected row','selected rows')}, in table order.`);
  rule(/^Ví dụ: (.*)$/,(m,rest)=>`e.g. ${rest}`);
  rule(/^Đã đặt mã cho (\d+) món\.(?: (\d+) món đã có mã giữ nguyên\.)?(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,n,kept,locked)=>`Set codes for ${plural(n,'item','items')}.${kept?` ${plural(kept,'item with a code kept','items with a code kept')}.`:''}${locked?` Skipped ${locked} locked.`:''}`);
  rule(/^Đã gán VGD ID cho (\d+) món\.(?: (\d+) món đã có ID từ trước\.)?(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,n,have,locked)=>`Assigned a VGD ID to ${plural(n,'item','items')}.${have?` ${plural(have,'item already had','items already had')} an ID.`:''}${locked?` Skipped ${locked} locked.`:''}`);
  rule(/^Các món đã chọn đều đã có VGD ID\.(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,locked)=>`All selected items already have a VGD ID.${locked?` Skipped ${locked} locked.`:''}`);
  rule(/^Đã cấp VGD ID mới cho (\d+) món bị trùng \(món cũ nhất giữ ID\)\.(?: (\d+) món bị khóa nên chưa đổi được\.)?$/,(m,n,locked)=>`Issued a new VGD ID to ${plural(n,'duplicated item','duplicated items')} (the oldest keeps the ID).${locked?` ${locked} locked not changed.`:''}`);
  rule(/^Không có VGD ID trùng trong bảng\.(?: (\d+) món bị khóa nên chưa đổi được\.)?$/,(m,locked)=>`No duplicate VGD IDs in the table.${locked?` ${locked} locked not changed.`:''}`);
  rule(/^Đã (dựng|dựng lại) khối phòng (.+) \(thể tích ([\d.,]+) m³\)\.$/,(m,a,name,v)=>`${a==='dựng'?'Built':'Rebuilt'} the volume of room ${name} (volume ${v} m³).`);
  rule(/^Đã lưu (\d+) vật liệu\.$/,(m,n)=>`Saved ${plural(n,'material','materials')}.`);
  rule(/^Xóa phòng (.+)$/,(m,name)=>`Delete room ${name}`);
  rule(/^Sàn ([\d.,]+) m² · Chu vi ([\d.,]+) m · Thể tích ([\d.,]+) m³ · Tường \(chưa trừ cửa\) ([\d.,]+) m² · Trần ([\d.,]+) m²$/,(m,a,p,v,w,c)=>`Floor ${a} m² · Perimeter ${p} m · Volume ${v} m³ · Walls (doors not deducted) ${w} m² · Ceiling ${c} m²`);
  rule(/^Sàn ([\d.,]+) m² · Chu vi ([\d.,]+) m · Thể tích ([\d.,]+) m³ · Tường ([\d.,]+) m² \(đã trừ (\d+) cửa, ([\d.,]+) m²\) · Trần ([\d.,]+) m²$/,(m,a,p,v,w,n,o,c)=>`Floor ${a} m² · Perimeter ${p} m · Volume ${v} m³ · Walls ${w} m² (${plural(n,'opening','openings')} deducted, ${o} m²) · Ceiling ${c} m²`);
  rule(/^Trừ cửa khỏi tường \((\d+) tag\)$/,(m,n)=>`Deduct openings from walls (${plural(n,'tag','tags')})`);
  rule(/^Tag cửa (.+)$/,(m,name)=>`Opening tag ${name}`);
  rule(/^Đã trừ cửa khỏi tường: tìm thấy (\d+) cửa, trừ (\d+) lượt ở (\d+) phòng, tổng ([\d.]+) m²\.(?: \((.*)\))?$/,(m,f,c,r,a,notes)=>`Deducted openings from walls: found ${plural(f,'opening','openings')}, deducted ${c} times in ${plural(r,'room','rooms')}, total ${a} m².${notes?` (${notes.split('; ').map(t=>t.replace(/^(\d+) cửa không nằm sát phòng nào$/,'$1 not next to any room').replace(/^(\d+) lượt cửa ước tính theo khung bao$/,'$1 estimated from the bounding box').replace(/^tag không có trong model: (.*)$/,'tags not in the model: $1').replace(/^chỉ duyệt (\d+) đối tượng đầu tiên \(model quá lớn\)$/,'only the first $1 objects were read (model too large)')).join('; ')})`:''}`);
  rule(/^Model không có tag: (.*)\.$/,(m,t)=>`The model has no tag: ${t}.`);
  rule(/^Đã lưu (\d+) phòng\.$/,(m,n)=>`Saved ${plural(n,'room','rooms')}.`);
  rule(/^Đã gán phòng cho (\d+) món theo vị trí\.(?: (\d+) món nằm ngoài mọi phòng hoặc không đo được vị trí\.)?(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,n,none,locked)=>`Assigned rooms to ${plural(n,'item','items')} by position.${none?` ${plural(none,'item is','items are')} outside every room or has no position.`:''}${locked?` Skipped ${locked} locked.`:''}`);
  rule(/^Dựng khối tất cả phòng \((\d+)\)$/,(m,n)=>`Build all room volumes (${n})`),
  rule(/^Đã tạo phòng (.+) từ mặt đang chọn \(diện tích ([\d.,]+) m²\)\.$/,(m,name,area)=>`Created room ${name} from the selected face (area ${area} m²).`);
  rule(/^Xóa tầng (.+)$/,(m,name)=>`Delete level ${name}`);
  rule(/^Đã thêm cột (.+)\.$/,(m,name)=>`Added column ${name}.`);
  rule(/^Xóa cột (.+)$/,(m,name)=>`Delete column ${name}`);
  rule(/^Gán VGD ID cho tất cả món chưa có \((\d+)\)$/,(m,n)=>`Assign VGD ID to all items without one (${n})`);
  rule(/^Xóa luật (.+)$/,(m,name)=>`Delete rule ${name}`);
  rule(/^(\d+) vi phạm trên (\d+) dòng \((\d+) luật\)\.( Chỉ hiện một phần\.)? Bấm vào dòng để chọn món trong bảng\.$/,(m,n,rows,rules,part)=>`${n} violations in ${rows} rows (${rules} rules).${part?' Showing only part.':''} Click a row to select the item in the table.`);
  rule(/^Không có vi phạm nào \((\d+) dòng, (\d+) luật\)\.$/,(m,rows,rules)=>`No violations (${rows} rows, ${rules} rules).`);
  rule(/^Đã lưu (\d+) luật kiểm tra\.$/,(m,n)=>`Saved ${n} check rules.`);
  rule(/^Xóa mốc (.+)$/,(m,name)=>`Delete snapshot ${name}`);
  rule(/^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}) · (\d+) món$/,(m,when,n)=>`${when} · ${n} items`);
  rule(/^So với mốc (.+): (\d+) món mới, (\d+) món không còn, (\d+) món đổi, (\d+) món giữ nguyên\.$/,(m,name,a,r,c,u)=>`Compared with snapshot ${name}: ${a} new, ${r} removed, ${c} changed, ${u} unchanged.`);
  rule(/^Đã chụp mốc (.+) \((\d+) món\)\.$/,(m,name,n)=>`Snapshot ${name} taken (${n} items).`);
  rule(/^Xóa vật liệu (.+)$/,(m,name)=>`Delete material ${name}`);
  rule(/^Đang chọn ([\d.,]+) đối tượng trong SketchUp\.$/,(m,n)=>`${plural(n,'object','objects')} selected in SketchUp.`);
  rule(/^Đang chọn ([\d.,]+) đối tượng hoặc mặt trong SketchUp\.$/,(m,n)=>`${plural(n,'object or face','objects or faces')} selected in SketchUp.`);
  rule(/\((\d+) biến thể\)/,(m,n)=>`(${n} variants)`);
  rule(/^([\d.,]+) lần xuất hiện · ([\d.,]+) đối tượng có thể ghi · ([\d.,]+) lần xuất hiện được bảo vệ\.$/,(m,a,b,c)=>`${a} occurrences · ${b} writable objects · ${c} protected occurrences.`);
  rule(/^Chụp ảnh cho tất cả (\d+) đối tượng đang hiện\?$/,(m,n)=>`Take photos of all ${plural(n,'visible object','visible objects')}?`);
  rule(/^Chụp ảnh cho (\d+) đối tượng đang chọn\?$/,(m,n)=>`Take photos of the ${plural(n,'selected object','selected objects')}?`);
  rule(/^Cỡ (\d+) x (\d+), (.+)\. Đổi trong bảng preset\.$/,(m,w,h,v)=>`Size ${w} x ${h}, ${T(v)}. Change it in the preset panel.`);
  rule(/^Thay thế \((\d+)\)$/,(m,n)=>`Replace (${n})`);
  rule(/^Đã thay chữ trong (\d+) ô của (\d+) đối tượng\.(.*)$/,(m,c,n,rest)=>`Replaced text in ${plural(c,'cell','cells')} of ${plural(n,'object','objects')}.${rest.replace(SKIPPED,' Skipped $1 locked.')}`);
  rule(/^Đã nhập (\d+) preset\.$/,(m,n)=>`Imported ${plural(n,'preset','presets')}.`);
  rule(/^Đã xuất (\d+) preset: (.*)$/,(m,n,p)=>`Exported ${plural(n,'preset','presets')}: ${p}`);
  rule(/^Quá nhiều preset \(tối đa (\d+)\)\.$/,(m,n)=>`Too many presets (${n} maximum).`);
  rule(/^Tiêu đề cột tối đa (\d+) ký tự\.$/,(m,n)=>`A column header is at most ${n} characters.`);
  rule(/^Số chữ số lẻ phải từ (\d+) đến (\d+)\.$/,(m,a,b)=>`Decimals must be from ${a} to ${b}.`);
  rule(/^Cỡ tối đa (\d+) ký tự\.$/,(m,n)=>`Size is at most ${n} characters.`);
  rule(/^Chữ cần tìm hoặc chữ thay thế quá dài \(tối đa (\d+) ký tự\)\.$/,(m,n)=>`The search or replacement text is too long (${n} characters maximum).`);
  rule(/^Link phải bắt đầu bằng http:\/\/ hoặc https:\/\/, không có khoảng trắng, tối đa (\d+) ký tự\.$/,(m,n)=>`A link must start with http:// or https://, contain no spaces, and be at most ${n} characters.`);
  rule(/^Đơn giá phải là số không âm, ví dụ 1250000 hoặc 12,5 \(không dùng dấu chấm ngăn cách hàng nghìn\)\.$/,()=>'The unit price must be a non-negative number, for example 1250000 or 12,5 (no thousands separator).');
  rule(/^(.*?)( Lưu ý: (.+)\.)$/,(m,head,note,list)=>`${translateText(head)} Note: ${list.split('; ').map(T).join('; ')}.`);
  rule(/^Không ghi được vào thư mục ảnh (.+)\. Hãy chọn thư mục khác trong bảng Preset\.$/,(m,d)=>`Cannot write to the image folder ${d}. Choose another folder in the Preset panel.`);
  rule(/^SketchUp không chụp được ảnh \(đã thử (\d+) cách\)\. File: (.+), cỡ (\d+) x (\d+)\. Kiểm tra thư mục lưu ảnh và quyền ghi\.$/,(m,n,f,w,h)=>`SketchUp could not take the photo (tried ${n} ways). File: ${f}, size ${w} x ${h}. Check the image folder and write permission.`);
  rule(/^lỗi (\w+): (.+) \(chi tiết trong capture\.log\)$/,(m,c,msg)=>`error ${c}: ${msg} (details in capture.log)`);
  rule(/^Phân loại: (.*)$/,(m,n)=>`Classify: ${T(n)}`);
  rule(/^(.*) \((vật liệu|đối tượng)\)$/,(m,n,k)=>`${T(n)} (${k==='vật liệu'?'material':'object'})`);
  rule(/^Đã chọn (\d+) \/ (\d+) dòng$/,(m,a,b)=>`Selected ${a} / ${b} rows`);
  rule(/^Nhóm theo: (.*) ▾$/,(m,g)=>`Group by: ${T(g)} ▾`);
  rule(/^Nhóm: (.*) ▾$/,(m,g)=>`Group: ${T(g)} ▾`);
  rule(/^(.+) ▾$/,(m,g)=>lookup(g)===undefined?m:`${T(g)} ▾`);
  rule(/^Cập nhật (.+)$/,(m,f)=>`Update ${f}`);
  rule(/^Tổng cộng · (\d+) đối tượng$/,(m,n)=>`Total · ${plural(n,'object','objects')}`);
  rule(/^(.*) · (\d+)$/,(m,label,n)=>lookup(label)===undefined?m:`${T(label)} · ${n}`);
  rule(/^Sẽ đổi (\d+) · giữ nguyên (\d+) · bị khóa (\d+)(.*)$/,(m,a,b,c,rest)=>`Will change ${a} · unchanged ${b} · locked ${c}${rest.replace(/ · tên trống (\d+)/,' · empty name $1').replace(/ · quá dài (\d+)/,' · too long $1').replace(/ · trùng tên (\d+)/,' · duplicate name $1')}`);
  rule(/^(Sẽ đổi|Giữ nguyên|Bị khóa|Tên trống|Quá dài)( · trùng)?$/,(m,s,d)=>T(s)+(d?' · duplicate':''));
  rule(/^Chỉ hiện 200 dòng đầu trong (\d+) dòng\.$/,(m,n)=>`Showing only the first 200 of ${n} rows.`);
  rule(/^Áp dụng cho (\d+) dòng đang chọn trong bảng(\..*)$/,(m,n,rest)=>`Applies to ${plural(n,'selected row','selected rows')} in the table${T(rest)}`);
  rule(/^Áp dụng cho mọi (\d+) dòng trong bảng \(chưa chọn dòng nào\)(\..*)$/,(m,n,rest)=>`Applies to all ${n} rows in the table (no row selected)${T(rest)}`);
  rule(/^Đang quét… ([\d.,]+) đối tượng hình học\.$/,(m,n)=>`Scanning… ${n} geometry objects.`);
  rule(/^Tạo tag "(.*)"$/,(m,n)=>`Create tag "${n}"`);
  rule(/^Đã quét ([\d.,]+) đối tượng và ([\d.,]+) mặt hình học\. Chọn báo cáo, rồi chọn nơi lưu file\. Tiêu đề và hạng mục xuất bằng tiếng Việt\.$/,(m,a,b)=>`Scanned ${a} objects and ${b} geometry faces. Choose a report, then choose where to save the file. Headings and items are exported in Vietnamese.`);
  rule(/^Xuất CSV · (.*)$/,(m,n)=>`Export CSV · ${T(n)}`);
  rule(/^Sẽ ghi dữ liệu cho (\d+) đối tượng \((\d+) lần xuất hiện\)\. Bỏ qua (\d+) lần xuất hiện\.$/,(m,a,b,c)=>`Will write data for ${a} objects (${b} occurrences). Skipping ${c} occurrences.`);
  rule(/^Đang dùng: (.*?)( \(chưa có, sẽ được tạo khi chụp ảnh đầu tiên\))?$/,(m,dir,note)=>`In use: ${dir}${note?' '+T(note.trim()):''}`);
  rule(/^Đang chụp (\d+)\/(\d+)…$/,(m,a,b)=>`Taking photo ${a}/${b}…`);
  rule(/^Đang chụp ảnh (\d+)\/(\d+)…$/,(m,a,b)=>`Taking photos ${a}/${b}…`);
  // Danh sách lỗi sau kết quả chụp: "<tên>: <nội dung>" cách nhau bằng " | "; nội dung được dịch từng mục.
  const errorsTail=rest=>rest.startsWith(' Lỗi: ')?' Errors: '+rest.slice(6).split(' | ').map(item=>item.replace(/^(.+?): (.+)$/,(x,n,msg)=>`${n}: ${translateText(msg)}`)).join(' | '):rest;
  rule(/^Đã dừng: chụp được (\d+)\/(\d+) ảnh\.(.*)$/,(m,a,b,rest)=>`Stopped: ${a}/${b} photos taken.${errorsTail(rest)}`);
  rule(/^Đã chụp (\d+)\/(\d+) ảnh\.(.*)$/,(m,a,b,rest)=>`Took ${a}/${b} photos.${errorsTail(rest)}`);
  rule(/^Hiện thêm \((\d+) đối tượng nữa\)$/,(m,n)=>`Show more (${n} more)`);
  rule(/^Mỗi lần chỉ chụp tối đa (\d+) đối tượng\. Hãy chọn ít hơn\.$/,(m,n)=>`Photograph at most ${n} objects at a time. Select fewer.`);
  rule(/^Ảnh quá lớn \(tối đa (\d+) MB\)\.$/,(m,n)=>`Image too large (${n} MB maximum).`);
  rule(/^Cỡ ảnh phải từ (\d+) đến (\d+) điểm ảnh\.$/,(m,a,b)=>`Image size must be between ${a} and ${b} pixels.`);
  rule(/^Đã cập nhật (\d+) đối tượng; bỏ qua (\d+) đối tượng bị khóa\.$/,(m,a,b)=>`Updated ${plural(a,'object','objects')}; skipped ${b} locked.`);
  rule(/^Đã chuyển (\d+) ảnh và cài đặt về (.+)\.$/,(m,n,d)=>`Moved ${n} image${n==='1'?'':'s'} and the settings to ${d}.`),
  rule(/^Đã dựng (\d+) khối phòng(?: \((\d+) dựng lại\))?, một bước hoàn tác cho cả đợt\.$/,(m,n,r)=>`Built ${n} room volume${n==='1'?'':'s'}${r?` (${r} rebuilt)`:''}, one undo step for the whole batch.`),
  rule(/^Đã tạo (\d+) phòng từ (\d+) mặt đang chọn \(tổng diện tích ([\d.]+) m²\)\.(.*)$/,(m,n,f,a,rest)=>`Created ${n} rooms from ${f} selected faces (total area ${a} m²).${rest}`),
  rule(/^Đã xóa sheet “(.+)”\.$/,(m,n)=>`Deleted sheet “${n}”.`),
  rule(/^Đã sửa (.+?) cho (\d+) đối tượng\.(.*)$/,(m,f,n,rest)=>`Changed ${({'tên':'name','mô tả':'description','tình trạng':'status','tag':'tag','vật liệu':'material'})[f]||f} for ${plural(n,'object','objects')}.${rest.replace(SKIPPED,' Skipped $1 locked.')}`);
  rule(/^Đã lưu preset "(.*)"\.$/,(m,n)=>`Saved preset "${n}".`);
  rule(/^Đã đổi tên (\d+) đối tượng\.(.*)$/,(m,n,rest)=>`Renamed ${plural(n,'object','objects')}.${rest.replace(SKIPPED,' Skipped $1 locked.').replace(/ Có (\d+) dòng trùng tên\./,' $1 rows have duplicate names.')}`);
  rule(/^Đã gán tag "(.*)" cho (\d+) đối tượng\.(.*)$/,(m,t,n,rest)=>`Assigned tag "${t}" to ${plural(n,'object','objects')}.${rest.replace(SKIPPED,' Skipped $1 locked.').replace(' Tag này đang tắt hiển thị nên các đối tượng gán vào sẽ bị ẩn.',' This tag is hidden, so the assigned objects will be hidden.')}`);
  rule(/^Đã xuất (\d+) tag: (.*)$/,(m,n,p)=>`Exported ${n} tags: ${p}`);
  rule(/^Đã nhập (\d+) tag\. Bộ tag hiện có (\d+) tag\.$/,(m,a,b)=>`Imported ${a} tags. The tag set now has ${b} tags.`);
  rule(/^Đã chuyển đổi (\d+) đối tượng\.(.*)$/,(m,n,rest)=>`Converted ${plural(n,'object','objects')}.${rest.replace(' Đã lưu quy tắc phân loại.',' Classification rule saved.')}`);
  rule(/^Đã xuất (\d+) dòng(?: và (\d+) ảnh)? ra Excel: (.*)$/,(m,n,i,p)=>`Exported ${plural(n,'row','rows')}${i?` and ${plural(i,'image','images')}`:''} to Excel: ${p}`);
  rule(/^Đã tạo trang báo cáo (\d+) dòng và mở trong trình duyệt\. Khi cần in, bấm nút In \/ Lưu PDF trên trang rồi chọn Lưu thành PDF\.$/,(m,n)=>`Created a report page with ${plural(n,'row','rows')} and opened it in the browser. When you want to print, click the Print / Save PDF button on the page, then choose Save as PDF.`);
  rule(/^Đã xuất quy tắc: (.*)$/,(m,p)=>`Exported rules: ${p}`);
  const METHOD_EN={'theo cái':'by piece','theo diện tích':'by area','theo mét dài':'by length','theo thể tích':'by volume','không tính':'not counted'};
  // Công thức khối lượng: tên số đo tiếng Việt trong công thức hiện theo tiếng Anh (Ruby nhận cả hai cách viết)
  const formulaEn=text=>String(text).replace(/Diện tích|Dien tich/gi,'Area').replace(/Thể tích|The tich/gi,'Volume').replace(/Rộng|Rong/gi,'Width').replace(/Sâu|Sau/gi,'Depth').replace(/Cao/gi,'Height');
  rule(/^Đã đặt cách tính theo công thức (.+) \(([^()]+)\) cho (\d+) tag: (.*)\.$/,(m,f,u,n,tags)=>`Set the calculation by formula ${formulaEn(f)} (${({'bộ':'set','lô':'lot','cái':'pcs'})[u]||u}) for ${plural(n,'tag','tags')}: ${tags}.`);
  rule(/^Công thức cho tag (.*)$/,(m,t)=>`Formula for tag ${t}`);
  rule(/^Công thức: (.*)$/,(m,f)=>`Formula: ${formulaEn(f)}`);
  rule(/^thiếu số đo (.+)$/,(m,list)=>`missing measurement ${formulaEn(list)}`);
  rule(/^Không biết số đo "(.*)"\. Dùng: Rộng, Sâu, Cao, Diện tích, Thể tích\.$/,(m,w)=>`Unknown measurement "${w}". Use: Width, Depth, Height, Area, Volume.`);
  rule(/^Công thức có ký tự không dùng được: "(.*)"\.$/,(m,c)=>`The formula has a character that cannot be used: "${c}".`);
  rule(/^Công thức sai ở "(.*)"\.$/,(m,c)=>`The formula is wrong at "${c}".`);
  rule(/^Hàm ([A-Z]+) cần (\d+(?: đến \d+)?) đối số, ngăn bằng dấu ";" \(đang có (\d+)\)\.$/,(m,f,n,k)=>`The function ${f} needs ${n.replace(' đến ',' to ')} arguments, separated by ";" (it has ${k}).`);
  rule(/^Sau tên hàm ([A-Z]+) cần dấu ngoặc "\("\.$/,(m,f)=>`The function name ${f} must be followed by "(".`);
  rule(/^Hàm ([A-Z]+) thiếu dấu ngoặc đóng "\)"\.$/,(m,f)=>`The function ${f} is missing a closing bracket ")".`);
  rule(/^Số không hợp lệ ở "(.*)"\.$/,(m,c)=>`Invalid number at "${c}".`);
  rule(/^Đã đặt cách tính (.+) cho (\d+) tag: (.*)\.$/,(m,method,n,tags)=>`Set the calculation ${METHOD_EN[method]||method} for ${plural(n,'tag','tags')}: ${tags}.`);
  rule(/^Đã bỏ cách tính riêng của (\d+) tag, tính theo từ khóa \/ nhóm tag\.$/,(m,n)=>`Removed the own calculation of ${plural(n,'tag','tags')}; they follow keywords / tag groups.`);
  rule(/^Đã ghi cách tính vào (\d+) món\.(?: (\d+) món đã đủ dữ liệu\.)?(?: Bỏ qua (\d+) món bị khóa\.)?$/,(m,n,full,locked)=>`Wrote the calculation into ${plural(n,'item','items')}.${full?` ${plural(full,'item','items')} already had complete data.`:''}${locked?` Skipped ${plural(locked,'locked item','locked items')}.`:''}`);
  rule(/^Các món đã đủ dữ liệu chuẩn, không có gì để ghi\. Bỏ qua (\d+) món bị khóa\.$/,(m,n)=>`All items already have their standard data; nothing to write. Skipped ${plural(n,'locked item','locked items')}.`);
  rule(/^Áp dụng cho (\d+) đối tượng đang chọn\.$/,(m,n)=>`Applies to the ${plural(n,'selected object','selected objects')}.`);
  rule(/^Chưa chọn dòng nào: phát hiện tự động cho tất cả (\d+) đối tượng đang hiện\.$/,(m,n)=>`No row selected: detect automatically for all ${plural(n,'visible object','visible objects')}.`);
  rule(/^Mỗi lần phát hiện tối đa (\d+) đối tượng\. Hãy chọn ít hơn\.$/,(m,n)=>`Detect at most ${n} objects at a time. Select fewer.`);
  const frontTail=tail=>tail
    .replace(/ Chưa xác định được (\d+) loại \(cần đặt tay\)\./,(x,n)=>` Could not determine ${plural(n,'type','types')} (set by hand).`)
    .replace(/ Bỏ qua (\d+) đối tượng đã đặt tay\./,(x,n)=>` Skipped ${plural(n,'object','objects')} set by hand.`)
    .replace(/ Bỏ qua (\d+) đối tượng bị khóa\./,(x,n)=>` Skipped ${plural(n,'locked object','locked objects')}.`)
    .replace(/ Bỏ qua (\d+) đối tượng chưa có mặt trước\./,(x,n)=>` Skipped ${plural(n,'object','objects')} without a front.`)
    .replace(/ \((\d+) đối tượng được xem xét\)/,(x,n)=>` (${plural(n,'object','objects')} examined)`);
  rule(/^Đã xác định mặt trước cho (\d+) loại: tin cậy cao (\d+), trung bình (\d+), cần duyệt (\d+)\.(.*)$/,(m,n,a,b,c,tail)=>`Front found for ${plural(n,'type','types')}: high confidence ${a}, medium ${b}, needs review ${c}.${frontTail(tail)}`);
  rule(/^Đã đặt mặt trước cho (\d+) loại \(thủ công\)\.(.*)$/,(m,n,tail)=>`Front set for ${plural(n,'type','types')} (manual).${frontTail(tail)}`);
  rule(/^Đã xóa mặt trước của (\d+) loại\.$/,(m,n)=>`Cleared the front of ${plural(n,'type','types')}.`);
  rule(/^Sẽ sửa trục (\d+) loại \((\d+) bản sao\)\.$/,(m,n,k)=>`Will fix the axes of ${plural(n,'type','types')} (${plural(k,'copy','copies')}).`);
  rule(/^Gồm: (.*)$/,(m,names)=>`Includes: ${names}`);
  rule(/^Đã có mặt trước -Y: (\d+) loại\.$/,(m,n)=>`Front is already -Y: ${plural(n,'type','types')}.`);
  rule(/^Bỏ qua (\d+) loại: (.*)\.$/,(m,n,reason)=>`Skipped ${plural(n,'type','types')}: ${translateText(reason)}.`);
  rule(/^Đã sửa trục cho (\d+) loại \((\d+) bản sao\): mặt trước giờ là -Y, hình trong model không đổi chỗ\.( Bỏ qua (\d+) loại\.)?$/,(m,n,k,x,s)=>`Fixed the axes of ${plural(n,'type','types')} (${plural(k,'copy','copies')}): the front is now -Y and the geometry in the model did not move.${s?` Skipped ${plural(s,'type','types')}.`:''}`);
  rule(/^Mỗi lần sửa trục tối đa (\d+) đối tượng\. Hãy chọn ít hơn\.$/,(m,n)=>`Fix at most ${n} objects at a time. Select fewer.`);
  rule(/^Bỏ (\d+) phần theo từ khóa hoặc tag \((.*)\)$/,(m,n,names)=>`Left out ${plural(n,'part','parts')} by keyword or tag (${names})`);
  rule(/^Đã ẩn (\d+) đối tượng thuộc tag loại trừ\.$/,(m,n)=>`Hid ${plural(n,'object','objects')} on excluded tags.`);
  rule(/^Đã xuất (\d+) luật: (.*)$/,(m,n,p)=>`Exported ${plural(n,'rule','rules')}: ${p}`);
  rule(/^Đã nhập (\d+) luật từ file\. Bộ luật chưa lưu làm mặc định\.$/,(m,n)=>`Imported ${plural(n,'rule','rules')} from the file. The rules are not saved as the default yet.`);
  rule(/^Đã gắn tag tự động cho (\d+) đối tượng \((\d+) tag\)\.(.*)$/,(m,n,k,tail)=>`Auto-tagged ${plural(n,'object','objects')} (${plural(k,'tag','tags')}).${tail
    .replace(/ Đã đúng tag sẵn: (\d+)\./,' Already correct: $1.').replace(/ Giữ nguyên (\d+) đối tượng đã có tag khác\./,' Kept $1 objects that already have another tag.')
    .replace(/ Bỏ qua (\d+) đối tượng bị khóa\./,' Skipped $1 locked.').replace(/ Tag đang tắt hiển thị nên đối tượng gắn vào sẽ bị ẩn: (.*)\./,' The tag is hidden, so the tagged objects will be hidden: $1.')}`);
  rule(/^Quá nhiều đối tượng \(tối đa (\d+)\)\. Hãy chọn ít hơn\.$/,(m,n)=>`Too many objects (${n} at most). Select fewer.`);
  rule(/^Tên thư mục quá dài \(tối đa (\d+) ký tự\): (.*)$/,(m,n,t)=>`Folder name too long (${n} characters maximum): ${t}`);
  rule(/^Đã xếp (\d+) tag vào (\d+) thư mục \((\d+) thư mục mới tạo\)\.(.*)$/,(m,n,k,c,tail)=>`Placed ${plural(n,'tag','tags')} into ${plural(k,'folder','folders')} (${plural(c,'new folder','new folders')} created).${tail
    .replace(/ Đã đúng thư mục sẵn: (\d+)\./,' Already in place: $1.').replace(/ Giữ nguyên (\d+) tag đã nằm trong thư mục khác\./,' Kept $1 tags that are already in another folder.')}`);
  rule(/^Tối đa (\d+) luật\.$/,(m,n)=>`At most ${n} rules.`);
  rule(/^Từ khóa phải có ít nhất (\d+) ký tự\.$/,(m,n)=>`A keyword needs at least ${n} characters.`);
  rule(/^Mỗi luật tối đa (\d+) từ khóa, mỗi từ khóa không quá (\d+) ký tự\.$/,(m,a,b)=>`Each rule allows at most ${a} keywords of ${b} characters.`);
  rule(/^(\d+) đối tượng( · .*)?$/,(m,n,rest)=>`${plural(n,'object','objects')}${rest||''}`);
  rule(/^Nhập (\d+) cụm \((\d+) tag\)$/,(m,a,b)=>`Import ${plural(a,'cluster','clusters')} (${plural(b,'tag','tags')})`);
  rule(/^Đã hút tag "(.*)"\. Bấm vào đối tượng để đổ\.$/,(m,name)=>`Picked tag "${name}". Click objects to paint it.`);
  rule(/^Đã đổ tag (.+?) cho (\d+) đối tượng\.(?: Đã đúng tag sẵn: (\d+)\.)?(?: Bỏ qua (\d+) đối tượng bị khóa\.)?( Tag này đang tắt hiển thị nên các đối tượng sẽ bị ẩn\.)?$/,(m,name,n,same,locked,hidden)=>
    `Painted tag ${name} on ${n} objects.${same?` Already tagged: ${same}.`:''}${locked?` Skipped ${locked} locked objects.`:''}${hidden?' This tag is turned off, so the objects will be hidden.':''}`);
  rule(/^Đã (bật|tắt) (\d+) (tag|thư mục)\.$/,(m,act,n,kind)=>`Turned ${act==='bật'?'on':'off'} ${n} ${kind==='tag'?'tags':'folders'}.`);
  rule(/^Danh sách loại trừ đang ẩn (\d+) mục$/,(m,n)=>`The exclusion list hides ${n} items`);
  rule(/^Trong thư mục (.+)$/,(m,name)=>`In folder ${name}`);
  rule(/^Đã tạo (tag|thư mục) "(.*?)"( trong thư mục "(.*)")?\.$/,(m,kind,name,inside,folder)=>`Created ${kind==='tag'?'tag':'folder'} "${name}"${inside?` in folder "${folder}"`:''}.`);
  rule(/^Đã đổi tên (tag|thư mục) "(.*)" thành "(.*)"\.$/,(m,kind,a,b)=>`Renamed ${kind==='tag'?'tag':'folder'} "${a}" to "${b}".`);
  rule(/^Đã rã thư mục "(.*)": (\d+) tag và (\d+) thư mục con chuyển ra (thư mục "(.*)"|ngoài cùng)\.$/,(m,name,t,f,where,parent)=>`Exploded folder "${name}": ${t} tags and ${f} subfolders moved ${parent!==undefined?`to folder "${parent}"`:'to the top level'}.`);
  rule(/^Đã có tag "(.*)" trong model\.$/,(m,name)=>`Tag "${name}" already exists in the model.`);
  rule(/^Đã có thư mục "(.*)" ở đây\.$/,(m,name)=>`Folder "${name}" already exists here.`);
  rule(/^Tên "(.*)" là tên tag mặc định của SketchUp, hãy chọn tên khác\.$/,(m,name)=>`"${name}" is the SketchUp default tag name; choose another name.`);
  rule(/^Đã (hiện|ẩn) (tag|thư mục) (.+) ở (\d+) scene\.(?: Giữ nguyên (\d+) scene loại trừ\.)?(?: Bỏ qua (\d+) scene không lưu hiển thị tag \((.*)\)\.)?$/,(m,act,kind,name,n,kept,skipped,list)=>
    `${act==='hiện'?'Showed':'Hid'} ${kind==='tag'?'tag':'folder'} ${name} in ${n} scenes.${kept?` Kept ${kept} excluded scenes.`:''}${skipped?` Skipped ${skipped} scenes that do not save tag visibility (${list}).`:''}`);
  rule(/^Không có scene: (.*)\. Hãy làm mới danh sách\.$/,(m,list)=>`No such scene: ${list}. Refresh the list.`);
  rule(/^Đã chuyển tag "(.*)" (vào thư mục "(.*)"|ra ngoài thư mục)\.$/,(m,name,where,folder)=>`Moved tag "${name}" ${folder?`into folder "${folder}"`:'out of its folder'}.`);
  rule(/^: (\d+) đối tượng đang dùng tag này$/,(m,n)=>`: ${plural(n,'object uses','objects use')} this tag`);
  rule(/^Đã xóa tag "([^"]*)"\.( Đã chuyển (\d+) đối tượng sang tag "([^"]*)"\.)?( Các đối tượng đang dùng tag này đã về Untagged\.)?$/,(m,name,moved,n,target,back)=>`Deleted tag "${name}".${moved?` Moved ${plural(n,'object','objects')} to tag "${target}".`:''}${back?' The objects that used this tag are now Untagged.':''}`);
  rule(/^Nhập (\d+) tag$/,(m,n)=>`Import ${plural(n,'tag','tags')}`);
  rule(/^File Excel có quá nhiều dòng \(tối đa (\d+)\)\.$/,(m,n)=>`The Excel file has too many rows (${n} at most).`);
  rule(/^Quá nhiều tag \(tối đa (\d+)\)\.$/,(m,n)=>`Too many tags (${n} at most).`);
  rule(/^Tên tag không hợp lệ: (.*)$/,(m,t)=>`The tag name is not valid: ${t}`);
  rule(/^Màu của tag "(.*)" không hợp lệ\.$/,(m,t)=>`The color of tag "${t}" is not valid.`);
  rule(/^Kiểu nét: (.*)$/,(m,n)=>`Line style: ${n}`);
  rule(/^Kiểu nét của tag "(.*)" không hợp lệ\.$/,(m,t)=>`The line style of tag "${t}" is not valid.`);
  rule(/^Tên thư mục của tag "(.*)" không hợp lệ\.$/,(m,t)=>`The folder name of tag "${t}" is not valid.`);
  rule(/^thiếu tên tag, bỏ qua\.$/,()=>'missing tag name, skipped.');
  rule(/^tên tag quá dài \(tối đa (\d+) ký tự\), bỏ qua\.$/,(m,n)=>`tag name too long (${n} characters at most), skipped.`);
  rule(/^Untagged là tag mặc định của SketchUp, bỏ qua\.$/,()=>'Untagged is SketchUp\'s default tag, skipped.');
  rule(/^tag "(.*)" bị trùng, bỏ qua\.$/,(m,t)=>`tag "${t}" is duplicated, skipped.`);
  rule(/^màu "(.*)" không đọc được, bỏ qua màu\.$/,(m,t)=>`color "${t}" cannot be read, color skipped.`);
  rule(/^tên thư mục không hợp lệ, bỏ thư mục\.$/,()=>'invalid folder name, folder skipped.');
  rule(/^… và (\d+) cảnh báo khác$/,(m,n)=>`… and ${plural(n,'more warning','more warnings')}`);
  rule(/^(\d+) dòng · (\d+) đã có trong model$/,(m,a,b)=>`${plural(a,'row','rows')} · ${b} already in the model`);
  rule(/^Đã nhập (\d+) tag từ Excel \((\d+) mới tạo, (\d+) cập nhật\)\.( Bỏ qua (\d+) tag đã có trong model\.)?( Đã tạo (\d+) thư mục tag\.)?( Kiểu nét không nhận ra, đã bỏ qua: (.*)\.)?$/,(m,n,c,u,sk,skn,fo,fn,st,names)=>`Imported ${plural(n,'tag','tags')} from Excel (${c} new, ${u} updated).${sk?` Skipped ${skn} tags that already exist in the model.`:''}${fo?` Created ${plural(fn,'tag folder','tag folders')}.`:''}${st?` Line styles not recognized and skipped: ${names}.`:''}`);
  rule(/^Đang cô lập: (.*)$/,(m,name)=>`Isolated: ${name}`);
  rule(/^Đã cô lập (tag|thư mục) "(.*)" \(ẩn (\d+) tag khác\)\. Bấm lại để khôi phục hiển thị\.$/,(m,kind,name,n)=>`Isolated ${kind==='tag'?'tag':'folder'} "${name}" (${plural(n,'other tag','other tags')} hidden). Click again to restore visibility.`);
  rule(/^(\d+) luật$/,(m,n)=>plural(n,'rule','rules'));
  rule(/^(\d+) \/ (\d+) tag$/,(m,a,b)=>`${a} / ${plural(b,'tag','tags')}`);
  rule(/^(\d+) tag( · .*)?$/,(m,n,rest)=>`${plural(n,'tag','tags')}${rest||''}`);
  rule(/^Đã nhập (\d+) tag từ (\d+) cụm vào bộ tag \((\d+) tag mới tạo trong model\)\.$/,(m,n,k,c)=>`Imported ${plural(n,'tag','tags')} from ${plural(k,'cluster','clusters')} into the tag set (${plural(c,'new tag','new tags')} created in the model).`);
  rule(/^Cụm không hợp lệ: (.*)$/,(m,g)=>`Invalid cluster: ${g}`);
  rule(/^hiện trong bảng: (.*)$/,(m,p)=>`shown in the table as: ${p}`);
  rule(/^Loại trừ tag \((\d+)\)$/,(m,n)=>`Exclude tags (${n})`);
  rule(/^Loại trừ (\d+) tag$/,(m,n)=>`Excluding ${plural(n,'tag','tags')}`);
  rule(/^bỏ (\d+) từ khóa$/,(m,n)=>`skips ${plural(n,'keyword','keywords')}`);
  rule(/^(\d+)×(\d+) · (.+)$/,(m,w,h,view)=>{const hit=lookup(view);return `${w}×${h} · ${hit===undefined?view:hit}`;});
  rule(/^(.+) \(không có trong model\)$/,(m,name)=>`${name} (not in this model)`);
  rule(/^sát tường phía ([+-][xy])$/,(m,d)=>`against a wall on the ${d} side`);
  rule(/^tường chỉ ([+-][xy]) nhưng chi tiết hình học chỉ ([+-][xy]): cần duyệt$/,(m,a,b)=>`wall evidence says ${a} but geometry detail says ${b}: needs review`);
  rule(/^chỉ đọc (\d+) mặt đầu tiên của món \(lấy mẫu\)$/,(m,n)=>`only the first ${n} faces were read (sampled)`);
  rule(/^Dòng (\d+): (.*)$/,(m,n,rest)=>`Row ${n}: ${translateText(rest)}`);
  rule(/^(.+?): (không ghi được file ảnh, kiểm tra thư mục lưu ảnh\.|không chụp được\.)$/,(m,n,why)=>`${n}: ${T(why)}`);
  rule(/^Tên tag quá dài \(tối đa (\d+) ký tự\): (.*)$/,(m,n,t)=>`Tag name too long (${n} characters maximum): ${t}`);
  rule(/^Tên tag bị trùng: (.*)$/,(m,t)=>`Duplicate tag name: ${t}`);
  rule(/^Nhóm không hợp lệ: (.*)$/,(m,t)=>`Invalid group: ${t}`);
  rule(/^Nhóm hạng mục không hợp lệ: (.*)$/,(m,t)=>`Invalid item group: ${t}`);
  rule(/^Trường dữ liệu không hợp lệ: (.*)$/,(m,t)=>`Invalid data field: ${t}`);
  rule(/^(.+) phải là số nguyên từ (\d+) đến (\d+)\.$/,(m,l,a,b)=>`${T(l)} must be a whole number from ${a} to ${b}.`);
  rule(/^Lớp phủ lỗi, dùng công cụ vẽ khung: (.*)$/,(m,e)=>`Overlay failed, using the outline tool: ${e}`);
  // Thông báo kiểm tra có tên trường / cách đo / đơn vị (bảng tên do Ruby gửi khi chọn English)
  rule(/^Thiếu (.+)$/,(m,f)=>{const hit=Object.entries(names.fields||{}).find(([vi])=>vi.toLocaleLowerCase('vi')===f);return hit?`Missing ${lower(hit[1])}`:m;});
  rule(/^(.+) phải là văn bản\.?$/,(m,f)=>(names.fields||{})[f]?`${N('fields',f)} must be text.`:m);
  rule(/^Giá trị (.+) không hợp lệ: (.*)$/,(m,f,v)=>(names.fields||{})[f]?`Invalid ${lower(N('fields',f))}: ${v}`:m);
  rule(/^(.+) không hợp lệ$/,(m,f)=>(names.fields||{})[f]?`${N('fields',f)} is invalid`:m);
  rule(/^(.+) cần đơn vị (.+)$/,(m,method,units)=>(names.quantity_method||{})[method]?`${N('quantity_method',method)} needs unit ${units.split(' / ').map(u=>N('unit',u)).join(' / ')}`:m);

  // Mẫu chung "<chữ có trong từ điển>: <giá trị>" (nhãn trợ năng kèm tên preset...): đặt sau các mẫu cụ thể.
  rule(/^(.+): (.+)$/,(m,a,b)=>lookup(a)===undefined?m:`${T(a)}: ${T(b)}`);
  rule(/^(.+) \/ (.+)$/,(m,a,b)=>`${translateText(a)} / ${translateText(b)}`);

  rule(/^(.+?); (.+)$/,(m,a,b)=>`${translateText(a)}; ${translateText(b)}`); // ghi chú mặt trước ghép bằng "; "
  function translateText(text){
    const lead=text.match(/^\s*/)[0],trail=text.match(/\s*$/)[0],core=text.trim();
    if(!core)return text;
    const hit=lookup(core);
    if(hit!==undefined)return lead+hit+trail;
    for(const [re,fn] of patterns){
      if(re.test(core)){const out=core.replace(re,fn);if(out!==core)return lead+out+trail;}
    }
    return text;
  }
  const ATTRS=['placeholder','title','aria-label','alt'];
  const SKIP='script,style,textarea,[data-no-i18n]';
  function walk(root){
    if(root.nodeType===Node.TEXT_NODE){translateNode(root);return;}
    if(root.nodeType!==Node.ELEMENT_NODE||root.matches(SKIP))return;
    ATTRS.forEach(a=>{if(root.hasAttribute(a)){const v=root.getAttribute(a),t=translateText(v);if(t!==v)root.setAttribute(a,t);}});
    root.childNodes.forEach(walk);
  }
  function translateNode(node){
    if(node.parentElement&&node.parentElement.closest(SKIP))return;
    const t=translateText(node.nodeValue);if(t!==node.nodeValue)node.nodeValue=t;
  }
  let observer=null,scheduled=false;
  function schedule(){if(scheduled)return;scheduled=true;queueMicrotask(()=>{scheduled=false;walk(document.body);document.title=translateText(document.title);});}
  function setLanguage(next,viEn){
    lang=next==='en'?'en':'vi';names=viEn||{};
    document.documentElement.lang=lang;
    if(lang!=='en'){if(observer){observer.disconnect();observer=null;}return;}
    walk(document.body);
    if(!observer){observer=new MutationObserver(schedule);observer.observe(document.body,{childList:true,subtree:true,characterData:true,attributes:true,attributeFilter:ATTRS});}
  }
  return {setLanguage,translateText,get language(){return lang;}};
})();
