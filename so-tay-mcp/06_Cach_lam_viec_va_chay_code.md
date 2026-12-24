---
ten: Cach lam viec va cach chay code
ap_dung_cho: moi du an co dung SketchUp, LayOut, PDF bang ma
nguon: duc ket tu viec da chay tren may anh (Windows 11, SketchUp 2027), anh gui ngay 2026-12-24
doc_khi: truoc khi nhan mot viec nhieu buoc; truoc khi viet ma dung model, dan trang LayOut, xuat PDF
file_lien_quan: [04_Ket_noi_MCP.md, 05_Rut_kinh_nghiem.md, 07_Ho_so_do_go.md, LayOut/LayOut_API.md]
---

# Cách làm việc và cách chạy code (cập nhật 24/12/2026)

Phần A là cách làm việc. Phần B là cách chạy code, kèm mã mẫu dùng lại được. Mã có nhãn **[CT]** là đã chạy trên máy anh. Điều phải tránh, phải giữ khi dựng: `05_Rut_kinh_nghiem.md`.

## Phần A. Cách làm việc

### A1. Vòng làm một việc

1. **Hiểu:** đọc hết yêu cầu, ghi chú, ảnh, file mẫu. Xác định gửi cho ai, dùng làm gì, hạn khi nào.
2. **Chốt chỗ mơ hồ:** gom thành một danh sách ngắn, hỏi một lần. Việc sửa lại được thì chọn cách hợp lý nhất, làm luôn và nói đã chọn gì. Riêng cao độ tầng và những điều ở `01_Quy_tac_chung.md` mục 2 thì luôn hỏi, không tự chọn.
3. **Làm trên bản sao:** giữ nguyên file gốc, đặt tên và thư mục theo cây dự án có sẵn.
4. **Làm mẫu một món:** xem kỹ, sửa mẫu, rồi mới chạy cả bộ.
5. **Kiểm bằng số và bằng hình:** đếm, đo, rồi xem từng trang. Phóng to chỗ liên kết và chỗ chữ nhỏ.
6. **Giao:** nói kết quả trước, file nằm ở đâu, chỗ nào còn chờ chốt. Nói thật chỗ chưa kiểm.
7. **Ghi lại:** anh sửa sai thì thêm bài học chung vào `05_Rut_kinh_nghiem.md`.

### A2. Thứ tự làm một bộ bản vẽ

1. Model: đúng hình, đúng vật liệu, chia tag theo thứ tự lắp.
2. Scene: mỗi hình trên giấy là một scene.
3. Nhắc anh lưu model, chỉ tự lưu khi anh cho phép (`04_Ket_noi_MCP.md` mục 6.4). LayOut chỉ đọc bản .skp **đã lưu** trên đĩa.
4. Dựng LayOut, gửi anh xem hình các trang.
5. Sửa theo góp ý. Góp ý ở một chỗ thì rà lỗi cùng loại ở mọi trang.
6. Anh duyệt rồi mới xuất PDF.

### A3. Trình bày diagram lắp ráp

Nội dung từng bước lắp, vít, logo: `05_Rut_kinh_nghiem.md` mục 9.

1. Trang tổng quan: khối đã lắp đặt phía trước, các phần tách rời phía sau, cùng một góc nhìn.
2. Mũi tên hướng lắp: đầu nhỏ, đuôi dài (đầu to, đuôi ngắn là sai).
3. Chữ của nhãn cách đường dẫn đều nhau ở cả hai bên. Nhãn nằm bên trái thì canh chữ về bên phải.
4. Còn chỗ trống trên trang thì ưu tiên thêm hình giải thích, không thêm chữ.

### A4. Xuất PDF

1. Mặc định: khung hình Hybrid, độ phân giải **High**, **không nén ảnh**.
2. Mức Medium làm hình rỗ rõ rệt. Nếu được yêu cầu Medium thì xuất thử một trang, phóng to xem và báo trước khi xuất cả bộ.
3. Xuất xong phải mở chính file PDF ra xem, vì hình trong PDF có thể khác hình xem trước.

## Phần B. Cách chạy code

### B1. Chọn đường chạy

| Tình huống | Cách chạy |
|---|---|
| Cổng MCP mở, việc ngắn | `eval_ruby`, theo `04_Ket_noi_MCP.md` mục 9 |
| Nhiều cửa sổ SketchUp, cần làm riêng một cửa sổ không đụng cửa sổ anh đang dùng | Mở cửa sổ riêng với vòng nhận lệnh (B3) |
| Dựng, sửa, xuất LayOut | Ruby API `Layout` chạy trong SketchUp (B5, B6) |
| Ghép ảnh, xem PDF, chép file | PowerShell (B7, B8, B9) |

### B2. Quy tắc viết mã

1. Mỗi file một việc. Dòng cuối trả về kết quả ngắn: đếm được gì, mất bao lâu, file nặng bao nhiêu.
2. Dòng đầu kiểm đúng file: sai tên model thì `raise`, không chạy tiếp.
3. Lọc không ra vật nào thì phải báo lỗi. Ra 0 mà im lặng là nguy hiểm nhất.
4. Tìm vật bằng `respond_to?(:definition)` để lấy cả group lẫn component.
5. Mã sửa vị trí theo kiểu cộng dồn (dời thêm vài mm) phải có chốt chặn để chạy lần hai không dời tiếp.
6. Mã nào dựng lại từ đầu thì ghi rõ các mã phải chạy sau nó.
7. Để chữ, số, toạ độ trong bảng dữ liệu ở đầu file, tách khỏi phần vẽ.
8. Việc lâu thì chia phần độc lập để chạy song song, nhưng không để hai mã cùng ghi một file.
9. File `.ps1` chạy bằng PowerShell 5.1: chỉ dùng chữ không dấu trong mã, hoặc lưu UTF-8 có BOM. Nếu không, chữ tiếng Việt bị hỏng.
10. Không ghi token, mật khẩu, tên khách, đường dẫn riêng vào mã đưa lên sổ.

### B3. Vòng nhận lệnh trong một cửa sổ SketchUp riêng [CT]

Mở một cửa sổ SketchUp với file bản sao, nạp sẵn `vong.rb`. Cứ nửa giây nó xem có `lenh.rb` trong cùng thư mục thì chạy, rồi ghi kết quả ra `kq.txt`.

```ruby
# vong.rb
module VongLenh
  O = __dir__
  TEN = File.read("#{O}/ten_model.txt", encoding: 'UTF-8').strip
  @ban = false
  def self.dung
    UI.stop_timer(@t)
  end
  @t = UI.start_timer(0.5, true) do
    f = "#{O}/lenh.rb"
    if !@ban && File.exist?(f)
      @ban = true
      begin
        ma = File.read(f, encoding: 'UTF-8')
        File.delete(f)
        m = Sketchup.active_model
        raise 'sai file model' unless m && File.basename(m.path) == TEN
        kq = eval(ma, TOPLEVEL_BINDING.dup).to_s
      rescue StandardError, ScriptError => e
        kq = "LOI #{e.class}: #{e.message}\n#{e.backtrace.first(4).join("\n")}"
      end
      File.write("#{O}/kq.tmp", kq)
      File.rename("#{O}/kq.tmp", "#{O}/kq.txt")
      @ban = false
    end
  end
end
```

Mở cửa sổ (điền hai đường dẫn, `vong.rb` và `ten_model.txt` nằm cùng thư mục tạm):

```powershell
# mo.ps1
param([string]$SketchUp,[string]$Model)
[IO.File]::WriteAllText("$PSScriptRoot\ten_model.txt",[IO.Path]::GetFileName($Model))
$p = Start-Process $SketchUp -ArgumentList '-RubyStartup',"`"$PSScriptRoot\vong.rb`"","`"$Model`"" -PassThru
"pid $($p.Id)"
```

Gửi một file mã và chờ kết quả:

```powershell
# chay.ps1
param([string]$Rb,[int]$Cho=50)
$v = $PSScriptRoot
if (Test-Path "$v\kq.txt") { Remove-Item "$v\kq.txt" }
[IO.File]::WriteAllText("$v\lenh.tmp",[IO.File]::ReadAllText($Rb))
Move-Item "$v\lenh.tmp" "$v\lenh.rb" -Force
for ($i=0; $i -lt $Cho*5 -and -not (Test-Path "$v\kq.txt"); $i++) { Start-Sleep -Milliseconds 200 }
if (Test-Path "$v\kq.txt") { [IO.File]::ReadAllText("$v\kq.txt") } else { 'CHUA XONG' }
```

1. Ghi ra file tạm rồi đổi tên, để bên kia không đọc phải file đang ghi dở.
2. `CHUA XONG` nghĩa là mã có thể vẫn đang chạy. Không gửi lại; chờ, rồi xem `kq.txt`.
3. **An toàn:** vòng này không có token, ai ghi được vào thư mục tạm là chạy được mã. Chỉ mở trong cửa sổ mình tự bật, để trong thư mục tạm riêng, xong việc thì gọi `VongLenh.dung` hoặc đóng cửa sổ.
4. Không tắt ngang tiến trình SketchUp. Lưu bản sao đang làm xong rồi gọi `Sketchup.quit`. Có lúc cửa sổ đã đóng mà tiến trình còn chạy ngầm: đúng pid mình mở, đã lưu và không còn cửa sổ thì mới dừng tiến trình đó.

### B4. Mã sửa model [CT]

Cũng là mã thử kết nối: chạy ra `them 1, 100.0 x 100.0 x 100.0 mm` là được. Bản trả JSON kèm `id` cho lượt sau: `04_Ket_noi_MCP.md` mục 9.6.

```ruby
# sua.rb
m = Sketchup.active_model
m.active_path = nil if m.active_path
truoc = m.entities.size
m.start_operation('Ten viec', true)
begin
  g = m.entities.add_group
  f = g.entities.add_face([0, 0, 0], [100.mm, 0, 0], [100.mm, 100.mm, 0], [0, 100.mm, 0])
  f.reverse! if f.normal.z < 0
  f.pushpull(100.mm)
  g.name = 'HOP_THU'
  m.commit_operation
  b = g.bounds
  "them #{m.entities.size - truoc}, #{[b.width, b.height, b.depth].map { |v| v.to_mm.round(1) }.join(' x ')} mm"
rescue StandardError => e
  m.abort_operation
  "LOI #{e.class}: #{e.message}"
end
```

Scene và tag:

1. Tạo tag mới thì tag đó hiện ở mọi scene cũ. Phải đặt ẩn hiện rõ cho từng scene bằng `page.set_visibility(layer, true/false)`.
2. Kiểm lại bằng cách chuyển qua từng scene và đọc `layer.visible?`.

### B5. Dựng trang LayOut [CT]

```ruby
# dung_trang.rb
raise 'model chua luu' if Sketchup.active_model.modified?
skp = Sketchup.active_model.path
ra = '<thu_muc_tam>/NHAP.layout'
trang = [['<ten_scene_1>', 'TITLE 1'], ['<ten_scene_2>', 'TITLE 2']]
d = Layout::Document.new
d.page_info.width = 10.0
d.page_info.height = 7.5
lop = d.layers.first
trang.each_with_index do |(sc, ten), i|
  pg = i.zero? ? d.pages.first : d.pages.add(ten)
  vp = Layout::SketchUpModel.new(skp, Geom::Bounds2d.new(1, 1, 8, 5.5))
  d.add_entity(vp, lop, pg)
  so = vp.scenes.index(sc) or raise "THIEU SCENE #{sc}"
  vp.current_scene = so
  vp.display_background = false
  t = Layout::FormattedText.new(ten, Geom::Point2d.new(5, 0.4), Layout::FormattedText::ANCHOR_TYPE_TOP_CENTER)
  d.add_entity(t, lop, pg)
end
d.save(ra)
"#{d.pages.count} trang"
```

1. Toạ độ giấy tính bằng inch, gốc ở góc trên bên trái, Y đi xuống.
2. Đặt nhãn, kích thước đúng chỗ bằng `vp.model_to_paper_point(diem_3d)`, không ước lượng bằng mắt.
3. `FormattedText` không nhận chuỗi rỗng: bỏ qua ô trống.
4. Khổ giấy mm, tỉ lệ, chiếu song song, bảng, kích thước: `LayOut/LayOut_API.md`.
5. Dựng vào file nháp trong thư mục tạm. Kiểm xong mới chép vào dự án (B9).
6. Thay chữ bằng API làm chữ đổi cỡ và font: lấy kiểu chữ (`style`) trước, thay chữ, rồi gán lại kiểu.
7. **Model nhúng:** file `.layout` là gói zip, bên trong giữ một bản `.skp`. Model đổi rồi mà file vẫn giữ bản nhúng cũ thì hình không đổi, scene mới không thấy. Cách sửa bằng mã, chỉ làm trên **bản chép**: lấy model mới bằng `save_copy` (không lưu đè file đang mở), thay file `.skp` trong gói, rồi `render` lại từng khung. File đang mở trong cửa sổ LayOut thì dùng Document Setup > References > Update (`07_Ho_so_do_go.md` mục 8.2).
8. Kích thước, mã món, thay ảnh trên trang bằng API: `07_Ho_so_do_go.md` mục 6, 7.

### B6. Xuất PDF nét [CT]

```ruby
# xuat_pdf.rb
vao = '<thu_muc_tam>/NHAP.layout'
ra = '<thu_muc_tam>/NHAP'
d = Layout::Document.open(vao)
cao = Layout::PageInfo::RESOLUTION_HIGH
pi = d.page_info
pi.output_resolution = cao
pi.display_resolution = cao
pi.image_output_resolution = cao
pi.image_display_resolution = cao
n = 0
quet = lambda { |e|
  if e.is_a?(Layout::SketchUpModel)
    e.render_mode = Layout::SketchUpModel::HYBRID_RENDER
    e.render
    n += 1
  elsif e.is_a?(Layout::Group)
    e.entities.each { |x| quet.call(x) }
  end }
d.pages.each { |g| g.entities.each { |e| quet.call(e) } }
raise 'khong thay khung hinh' if n.zero?
d.save("#{ra}_HYBRID.layout")
d.export("#{ra}.pdf", { compress_images: false })
"#{n} khung, #{File.size("#{ra}.pdf")} byte"
```

1. **Phải gọi `render` cho từng khung** sau khi đổi sang Hybrid. Thiếu bước này PDF mất nét viền.
2. Xem nhanh các trang thì xuất PNG `dpi: 50` đến `100`, rẻ hơn xuất PDF.
3. PNG xuất từ LayOut có nền trong suốt, xem trên nền tối sẽ thấy đen. Đổ nền trắng trước khi gửi (B8 làm sẵn).
4. Xuất một đoạn trang bằng `start_page`, `end_page`: trang đầu là số 0.
5. Hatch mặt cắt của bản 2027 không ra khi xuất bằng API. Trang có hatch thì xuất từ cửa sổ LayOut (`LayOut/LayOut_Cong_cu.md` D10).

### B7. Đổi PDF ra ảnh để kiểm [CT]

Dùng bộ đọc PDF có sẵn của Windows, không cần cài thêm.

```powershell
# pdf_ra_anh.ps1
param([string]$Pdf,[string]$Ra,[int]$Rong=2000)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
[void][Windows.Data.Pdf.PdfDocument,Windows.Data.Pdf,ContentType=WindowsRuntime]
[void][Windows.Storage.Streams.InMemoryRandomAccessStream,Windows.Storage.Streams,ContentType=WindowsRuntime]
$ms = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$op = @($ms | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$ac = @($ms | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
function Wait-Op($o,$t) { $k = $op.MakeGenericMethod($t).Invoke($null,@($o)); $k.Wait(); $k.Result }
$f = Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($Pdf)) ([Windows.Storage.StorageFile])
$d = Wait-Op ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($f)) ([Windows.Data.Pdf.PdfDocument])
for ($i=0; $i -lt $d.PageCount; $i++) {
  $p = $d.GetPage($i)
  $s = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
  $o = New-Object Windows.Data.Pdf.PdfPageRenderOptions
  $o.DestinationWidth = $Rong
  $ac.Invoke($null,@($p.RenderToStreamAsync($s,$o))).Wait()
  $r = [IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($s.GetInputStreamAt(0))
  $fs = [IO.File]::Create(('{0}{1:00}.png' -f $Ra,($i+1)))
  $r.CopyTo($fs); $fs.Close(); $p.Dispose()
}
"$($d.PageCount) trang"
```

Đường dẫn PDF phải là đường dẫn đầy đủ, dùng dấu `\`.

### B8. Ghép nhiều ảnh thành một tấm để xem [CT]

```powershell
# ghep.ps1
param([string[]]$Anh,[string]$Ra,[int]$Cot=2,[int]$Rong=900)
Add-Type -AssemblyName System.Drawing
$ims = @($Anh | ForEach-Object { [Drawing.Image]::FromFile($_) })
$hs = @($ims | ForEach-Object { [int]($Rong*$_.Height/$_.Width) })
$mh = ($hs | Measure-Object -Maximum).Maximum
$o = New-Object Drawing.Bitmap ($Rong*$Cot),([int]($mh*[math]::Ceiling($ims.Count/$Cot)))
$g = [Drawing.Graphics]::FromImage($o)
$g.Clear('White')
$g.InterpolationMode = 'HighQualityBicubic'
for ($i=0; $i -lt $ims.Count; $i++) {
  $g.DrawImage($ims[$i],($i%$Cot)*$Rong,[int]([math]::Floor($i/$Cot)*$mh),$Rong,$hs[$i])
  $ims[$i].Dispose()
}
$o.Save($Ra); $g.Dispose(); $o.Dispose()
```

Tấm ghép để soát đủ trang và bố cục. Độ nét thì phải mở riêng từng trang hoặc cắt phóng to, tấm ghép không thấy được.

### B9. Chép kết quả vào dự án [CT]

```powershell
# chep.ps1
param([string]$Moi,[string]$Dich,[string]$BanTruoc)
if (Test-Path -LiteralPath $Dich) {
  if (-not $BanTruoc) { throw 'File dich da co, chua biet ban truoc' }
  if ((Get-FileHash -LiteralPath $Dich).Hash -ne (Get-FileHash -LiteralPath $BanTruoc).Hash) { throw 'File dich da bi sua, khong ghi de' }
  $ten = [IO.Path]::GetFileNameWithoutExtension($Dich)
  if (Get-Process | Where-Object { $_.MainWindowTitle -like "*$ten*" }) { throw 'File dich dang mo' }
}
Copy-Item -LiteralPath $Moi -Destination $Dich -Force
Get-Item -LiteralPath $Dich | Select-Object Name,Length,LastWriteTime
```

1. `BanTruoc` là bản mình đã chép lần trước. Khác nhau nghĩa là anh đã sửa: lưu bản mới bên cạnh, không đè.
2. Tiêu đề cửa sổ chỉ hiện tab đang đứng trước. File mở ở tab phía sau sẽ không thấy, nên hỏi anh khi nghi ngờ.

### B10. Lỗi hay gặp khi chạy

| Thấy gì | Vì sao, xử lý |
|---|---|
| PDF Hybrid mất nét viền | Chưa `render` từng khung (B6) |
| Hình trong PDF rỗ | Đang ở Medium hoặc có nén ảnh. Đổi sang High, không nén |
| Ảnh trang bị nền đen | PNG trong suốt, chưa đổ nền trắng |
| Scene cũ hiện thêm khối lạ | Tag mới chưa ẩn ở các scene đó (B4) |
| Trang LayOut vẫn hiện hình cũ | Model chưa lưu, LayOut đọc bản cũ trên đĩa; hoặc file còn giữ model nhúng cũ (B5 ý 7) |
| Sửa bằng API xong bị mất | File đang mở trong LayOut và bị lưu đè. Đóng tab trước |
| Mở lại file đang mở, sau đó không lưu được | SketchUp 2027 mở thành hai bản. Kiểm file đang mở trước khi mở |
| Chuyển scene bị giật | Mỗi scene một camera khác nhau. Dùng chung một camera |
