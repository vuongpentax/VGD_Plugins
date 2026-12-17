# VGD Render 0.20.0-beta.57

Plugin SketchUp **render thời gian thực** (three.js, theo hướng D5 Render) kiêm **sơ đồ lắp ráp**. Đổi tên từ VGD Diagram ở 0.20.0-beta.2: mọi tính năng của Diagram giữ nguyên. Vẽ **sơ đồ cây lắp ráp** của đối tượng (các cấu kiện, số lượng và thứ tự lắp) và dựng **video lắp ráp** theo cách dùng của D5 Render (timeline, mẫu chuyển động, scene, camera), để khách hàng và thợ lắp đặt dễ hiểu mô hình. Yêu cầu SketchUp 2022 trở lên.

## Trạng thái

- **Bản thử 0.20.0-beta.57, chưa phát hành** (chưa có trong VGD Center). Xây trên VGD Diagram 0.19.0-beta.50, thêm chế độ **Render** (giai đoạn 0, 1, 2 vật liệu, 3 ánh sáng và môi trường, 4 hậu kỳ, 5 xuất ảnh, video, ảnh 360°, 6 thư viện mô hình và rải mô hình của kế hoạch VGD Render). Ghi chú của Diagram 0.19.0 ở [RELEASE_NOTES_v0.19.0.md](RELEASE_NOTES_v0.19.0.md).
- **Từ VGD Diagram chuyển sang:** gỡ VGD Diagram trong Extension Manager rồi cài VGD Render. **Không đọc dữ liệu của Diagram:** model đã làm bằng Diagram mở bằng VGD Render không còn thứ tự lắp, timeline, scene, clip, môi trường (dữ liệu nay lưu ở mục `VGD_Render`, `VGD_RenderPhasing`); cỡ cửa sổ và thiết lập giao diện về mặc định.
- **Đã kiểm tra tự động:** Ruby (gom nhóm, thứ tự, lưu / đọc segment, scene, shot, clip, Tải lại code, MP4), JavaScript thuần (chuyển động, timeline, shot, scene) và giao diện trong Chromium (`dev/`, xem mục Kiểm thử).
- **Chưa thử trong SketchUp thật** phần lớn tính năng từ 0.19.0-beta.1 trở đi (khung 3D trong hộp thoại SketchUp, phím tắt, lưu / mở lại model có timeline, scene, clip, xuất MP4 trên Windows và macOS). Cần thử xong mới phát hành.

## Tính năng

- **Sơ đồ và thứ tự lắp:** cây cấu kiện (gom bản giống nhau kèm số lượng), nhãn số trên cây và trên mô hình 3D. **Số thứ tự lắp lấy theo timeline** (như D5): mỗi segment "đi vào" là một bước, bắt đầu sớm hơn thì số nhỏ hơn; tab Thứ tự lắp chỉ để xem. **Đề xuất thứ tự** tạo sẵn timeline từ dưới lên. Xuất sơ đồ SVG, ảnh theo cụm và theo bước, danh sách CSV.
- **Khung 3D:** xoay, lia, thu phóng giống SketchUp (Orbit xoay quanh điểm dưới con trỏ / Fly / Walk đi bộ trên mặt sàn), nút máy ảnh chỉnh góc nhìn FOV, tốc độ chuột, tầm mắt Walk, tách rời theo cụm (hướng, khoảng cách), bảng màu, kiểu vẽ (đặc, phẳng, khung cạnh), màu và texture của SketchUp, ẩn / khóa từng nhóm, bảng Tag.
- **Môi trường (như Environment của D5):** tab **Môi trường** ở cột phải chỉnh ánh sáng (hướng và độ cao mặt trời, độ sáng mặt trời, ánh sáng nền, đổ bóng, bóng mềm) và vật liệu theo từng vật liệu SketchUp (màu, độ bóng, kim loại, độ trong, bump từ texture hoặc ảnh tự chọn, phát sáng). Render raster thời gian thực (WebGL); riêng xuất ảnh có thêm path tracing (từ 0.20.0-beta.41). Chỉ đổi cách hiển thị trong VGD Render, không sửa vật liệu SketchUp (trừ nút Ghi vào vật liệu SketchUp); ảnh và video xuất dùng cùng thiết lập.
- **Timeline chuyển động (như D5):** nhiều làn, kéo thả, thu phóng (Alt + cuộn), chọn nhiều, chuột phải và phím tắt (Ctrl + C / X / V / D / A, Ctrl + Z hoàn tác, Ctrl + Shift + Z làm lại, Delete, Space phát), Solo / Xem riêng. Mẫu: Theo Tách rời, Rơi xuống, Nâng lên, Gom vào / Nổ ra, Bay vào / Bay ra theo hướng, Trượt 4 hướng, Phóng vào / Thu nhỏ, Mở / Đóng cánh, Tháo dỡ. Thuộc tính: easing, nhịp, sắp xếp, khoảng cách, ẩn / hiện trước và sau; hiệu ứng Xoay, Nảy khi chạm, Phình. Chọn cấu kiện kiểu Edit Objects (bấm trên 3D, cây, tag; G cả nhóm).
- **Scene, shot, camera, clip:** lưu góc nhìn và nhóm đang ẩn thành scene; làn shot (Add Current View, Alt + C); camera bay giữa các shot, easing và chuyển động camera theo mẫu (quay quanh, tiến / lùi, nâng / hạ); Camera tự do khi phát; **nhiều Clip** trong một model.
- **Xuất:** ảnh PNG / JPG (khung tỉ lệ, nền trong suốt), video WebM hoặc MP4 (H.264, dựng từng khung; có ffmpeg đi kèm cho máy không mã hóa được).
- **Hai chế độ như D5:** mở cửa sổ là **Render** chiếm cả cửa sổ (nút **Render | Sơ đồ lắp ráp** giữa thanh tiêu đề; cửa sổ nhớ chế độ lần trước). Render đọc **toàn bộ model đang thấy** (không cần chọn) thành GLB: ánh sáng vật lý, tone mapping ACES, phản chiếu môi trường, bóng mặt trời, vật liệu và texture SketchUp; cấu kiện giống nhau vẽ chung (instancing). Bố cục như D5 (từ 0.20.0-beta.26): thanh trên có Menu (Theo góc SketchUp, Thông số, ẩn / hiện cột), Nhập model (từ 0.20.0-beta.50 đọc từng lượt, màn chờ có logo VGD, thanh tiến trình và nút **Hủy**), LiveSync, Thư viện (phím M, nổi trên khung render), thêm đèn (phím 1 / 2 / 3 / 4), Rải, bên phải **Ảnh** / **360°** / **Video** (360° riêng từ 0.20.0-beta.57) và **Hàng chờ**; cột trái hai tab **Scene** và **Đối tượng** (đèn, vùng rải; từ 0.20.0-beta.57); cột phải (phím ~) tab Môi trường, Hiệu ứng, Thuộc tính (Thuộc tính chỉ hiện khi đang chọn, từ 0.20.0-beta.57); **dòng gợi ý phím** ở đáy khung (tắt ở Menu > Gợi ý phím); **kéo mép** cột trái, cột phải, thư viện, thanh trên (nút to / nhỏ theo) và dải Video để đổi cỡ như thanh tray, cỡ được nhớ, bấm đúp mép về cỡ mặc định (từ 0.20.0-beta.55); nút trên khung (Shift + H): Chọn vật liệu / **Chọn đối tượng** (bấm lên nhóm hoặc component: khung viền, thông tin ở Thuộc tính, nút **Chọn trong SketchUp**; bấm dấu đèn để chỉnh đèn; chọn hai chiều: chọn nhóm, component hay đèn trong SketchUp thì khung render tự chọn theo; **chọn nhiều** như SketchUp từ 0.20.0-beta.42: Ctrl + bấm thêm, Shift + bấm thêm / bớt, Ctrl + Shift + bấm bớt, mỗi đối tượng một khung viền, Chọn trong SketchUp chọn đủ cả danh sách), bảng nổi **Hiển thị** (mức chất lượng **Thấp / Vừa / Cao**), **Điều hướng** (**Tự do / Đi bộ**, Vừa khung, Góc SketchUp) và **Camera**: phối cảnh / **2 điểm tụ** (F8, P), góc nhìn 15–120°, **phơi sáng** ±3 EV, **mặt cắt gần** 0–20 m, tốc độ 1–200, tầm mắt Đi bộ 0,8–2,5 m, tốc độ chuột (nhớ cho lần sau, trừ góc nhìn). Điều hướng như D5 (chuột như D5 từ 0.20.0-beta.46): kéo chuột trái xoay quanh điểm dưới con trỏ (bấm không kéo vẫn là chọn), giữ con lăn kéo để dời, cuộn tiến / lùi về con trỏ (đang giữ W A S D / Q / E thì cuộn đổi tốc độ, từ 0.20.0-beta.47), bấm đúp chuột trái lên vật để phóng tới vật đó, chuột phải nhìn quanh, W A S D Q E di chuyển (Shift nhanh, Space chậm; từ 0.20.0-beta.56 như D5 2.9: Shift gấp 4, Shift + Space gấp 2, Space chậm 4 lần), chuột phải + cuộn đổi tốc độ; phím thêm từ 0.20.0-beta.56: Alt + V đổi Tự do / Đi bộ, Z phóng tới vật đang chọn, I Chọn vật liệu, G Chọn đối tượng, L ẩn / hiện dấu đèn, Alt + L hiện tầm chiếu của đèn (không lọt vào ảnh xuất), F9 ẩn / hiện mọi bảng, F2 bật / tắt xem nhanh (mức Thấp); bảng Camera có **tiêu cự mm** (đổi qua lại với góc nhìn) và **tầm mắt** (nâng hạ máy ảnh, giữ hướng nhìn); bảng Điều hướng có **Khóa điều hướng** (chuột và phím không dời máy ảnh, có nhãn báo trên khung) và **Về góc trước** (tối đa 20 bước); Đi bộ bám sàn, bước lên bậc ≤ 0,4 m, tường chặn. **Sơ đồ lắp ráp** là bố cục cũ (cây, thứ tự lắp, timeline, xuất ảnh / video), không đổi. Cột trái **Góc nhìn**: Scene của SketchUp (bấm để nhảy tới) và góc nhìn tự lưu trong Render (lưu vào model, Ctrl+Z được), mỗi góc có **ảnh thu nhỏ** như D5 (từ 0.20.0-beta.55: tự vẽ từ khung render, bấm tới góc nào thì chụp lại đúng thiết lập góc đó; chỉ trên máy, không lưu vào model); **thiết lập theo Scene** như D5 (từ 0.20.0-beta.51): công tắc **Lưu riêng từng scene** (mặc định) cho mỗi góc nhìn / Scene giữ môi trường, hậu kỳ, phơi sáng, mặt cắt gần riêng (bấm Scene là dùng thiết lập đó, sửa xong bấm **Cập nhật** để lưu, nút nhắc khi chưa lưu, Scene có thiết lập riêng có dấu chấm; **Chép** / **Dán** thiết lập giữa các Scene), tắt thì **Áp cho tất cả** (đổi Scene giữ thiết lập đang dùng); **Bay chuyển cảnh** khi đổi Scene (tắt được); hàng chờ và video dùng thiết lập của từng Scene (video chuyển dần giữa hai Scene). **Vật liệu** (tab Thuộc tính, như D5): bấm lên vật thể để chọn vật liệu, chọn mẫu (Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây) và chỉnh thông số, gán **ảnh PBR** (màu, Normal, độ nhám, kim loại, AO, phát sáng, độ đục; **Chọn bộ ảnh...** tự nhận ô theo tên file), chỉnh **trải ảnh** (cỡ, xoay, dời; cỡ ô cho mặt không có texture), lưu vào model kể cả ảnh; nút **Ghi vào vật liệu SketchUp** ghi màu và ảnh màu vào chính vật liệu SketchUp; **thư viện vật liệu CC0** (Poly Haven, ambientCG): tìm, bấm Gán để tải bộ ảnh 1K về máy (lần sau lấy từ máy) và gán cho vật liệu đang chọn; **Yêu thích** như D5: bấm ☆ cạnh vật liệu, HDRI hay mô hình để đánh sao, nút **★ Yêu thích** chỉ hiện mục đã đánh sao (lưu trên máy, dùng chung mọi model). Tab **Môi trường**: mặt trời **Theo SketchUp** (ngày giờ trong cửa sổ Shadows) hoặc **Tự chỉnh** tháng, ngày, giờ, độ sáng; tính theo vị trí địa lý của model (Geo-location); màu nắng và ánh sáng nền đổi theo độ cao mặt trời, lặn thì tắt nắng; **bầu trời** Phòng chụp, Trời quang, Chiều tà, U ám hoặc **ảnh HDRI** (file .hdr trên máy hoặc thư viện Poly Haven CC0) làm nền, ánh sáng và phản chiếu, chỉnh độ sáng, xoay; **sương mù** theo tầm nhìn; lưu vào model kể cả ảnh HDRI (Ctrl+Z được). **Đèn** (nút trên thanh, danh sách ở cột trái, sửa ở Thuộc tính): thêm **đèn điểm**, **đèn rọi** (góc chiếu, độ mềm, đổ bóng), **đèn mảng** (đèn hắt, hộp đèn: rộng, cao), **đèn dải** (dải LED hắt trần, hắt tủ: dài) bằng bấm lên một mặt trong khung render, hoặc bằng công cụ **Đặt đèn** ngay trong SketchUp (nút trên toolbar VGD RND, menu, hoặc nút **Đặt trong SketchUp** ở cột trái); chỉnh công suất (lm), nhiệt độ màu (K), bật / tắt, xóa. Đèn là component trong model SketchUp (dời, chép, xóa trong SketchUp được; Ctrl+Z được). Tab **Hiệu ứng**: **che khuất môi trường (AO)** làm tối góc, khe (độ đậm, tầm), **tỏa sáng (bloom)** quanh chỗ rất sáng (độ mạnh, ngưỡng, độ lan), **phản chiếu màn hình (SSR)** trên mặt bóng (độ rõ, tầm, độ dày), **độ sâu trường ảnh (DOF)** ở bảng Camera (khoảng lấy nét, độ nhòe, nút Lấy nét giữa khung), **tối viền** (độ tối, độ lan), **ánh sáng hắt trong phòng** (từ 0.20.0-beta.39, mức Cao, mặc định bật), **phơi sáng** (chung với ô ở bảng Camera, từ 0.20.0-beta.53; **tự phơi sáng** từ 0.20.0-beta.54), **lóa ống kính** khi thấy mặt trời và **lệch màu viền** (từ 0.20.0-beta.54), **chỉnh màu** (tương phản, bão hòa, độ nét; từ 0.20.0-beta.53 như D5 2.9: **vùng sáng**, **vùng tối**, **cân bằng trắng** theo độ K, mặc định 6500 K, và **Tint**) và **khử răng cưa Cao** (SMAA), mặc định tắt hết; lưu vào model cùng môi trường; mức chất lượng Thấp không chạy hậu kỳ. Nút **Ảnh** / **Video** (từ 0.20.0-beta.55 như D5 2.9: thiết lập xuất là tab **Xuất ảnh** / **Xuất video** ở cột phải, khung render không bị che; Video thêm dải góc nhìn có ảnh thu nhỏ dưới khung; bấm lại nút để thoát): **Xuất ảnh...** lưu ảnh PNG hoặc JPG đúng góc nhìn đang thấy, cỡ Full HD, 2K, 4K, 6K, 8K (cạnh dài), tỉ lệ theo khung hoặc 16:9, 3:2, 4:3, 1:1, 9:16 (từ 0.20.0-beta.45 **tỉ lệ riêng từng góc nhìn** như D5: chọn một góc đã lưu hay Scene ở cột trái rồi chọn Tỉ lệ thì tỉ lệ lưu theo góc đó trong model; khung xem hiện **khung tỉ lệ**, phần ngoài tối đi, ảnh và video xuất đúng phần trong khung); ảnh lớn vẽ **từng mảnh rồi ghép**, **khử răng cưa** bằng cộng dồn 1 đến 64 khung lệch nhau (từ 0.20.0-beta.40 mỗi khung nắng lệch nhẹ: viền bóng mềm như thật); **Cách vẽ Path tracing** (từ 0.20.0-beta.41): dò tia sáng dội nhiều lần như thật, 64 đến 1024 mẫu mỗi điểm ảnh, chậm, Hủy được giữa chừng (từ 0.20.0-beta.48 nhanh hơn: chọn Path tracing là dựng sẵn cảnh, model không đổi thì lần xuất sau dùng lại cảnh, mỗi mảnh chỉ chép ảnh lên khung một lần; từ 0.20.0-beta.49 **Dừng sớm**: chia ảnh thành ô 256 điểm, ô nào đã đủ mịn thì thôi dò thêm, mức Tắt / Khi mịn vừa / Khi mịn (mặc định) / Khi rất mịn, số mẫu đã chọn là mức tối đa), **khử nhiễu** Tắt / Nhẹ / Mạnh (từ 0.20.0-beta.44, mặc định Nhẹ: ảnh mịn với ít mẫu hơn, giữ cạnh vật); kèm **ảnh kênh** để hậu kỳ (độ sâu, vùng vật liệu, vùng đối tượng, AO; PNG cạnh ảnh chính); **Xuất video MP4...** cho camera bay lần lượt qua các góc nhìn đã lưu hoặc các Scene SketchUp (720p, 1080p, 4K; 24, 30, 60 khung / giây; 2 đến 12 giây mỗi đoạn, chậm lại ở mỗi góc), mã hóa H.264 ngay trong cửa sổ (SketchUp 2024 trở lên); máy không mã hóa được (SketchUp 2022, 2023, hoặc cỡ / số khung bị từ chối) thì dùng chung ffmpeg đi kèm của video Sơ đồ (bộ cài không lớn thêm); có thanh tiến độ và nút Hủy. Mọi kiểu xuất (ảnh, path tracing, 360°, video, hàng chờ) có **thanh tiến trình** ghi phần trăm, thời gian đã chạy và ước còn lại (từ 0.20.0-beta.48). **Hàng chờ render** (nút bên phải thanh trên, như D5): ở bảng Ảnh / 360° / Video bấm **Thêm vào hàng chờ...**, chọn nơi lưu ngay; mỗi việc giữ góc nhìn, cỡ và thiết lập lúc thêm; **Chạy hàng chờ** xuất lần lượt không hỏi lại, việc lỗi ghi lại rồi chạy tiếp, **Dừng** hủy việc đang chạy (việc sau vẫn chờ); hàng chờ lưu trong model, đóng mở lại cửa sổ (hay lưu file rồi mở lại) vẫn còn, việc đang xuất dở thì thành Chờ, ghi "Chưa xong"; mở file .skp khác khi cửa sổ đang mở thì hàng chờ tự đổi sang hàng chờ của file đó (từ 0.20.0-beta.43; đang xuất thì dừng); khung render bỏ model của file cũ và **chờ bấm Nhập model** mới đọc file mới (từ 0.20.0-beta.52). **Thư viện** mục Mô hình: thư viện mô hình CC0 (Poly Haven), bấm Đặt hoặc kéo thả vào khung; trong SketchUp chỉ là hộp thay thế nhẹ. **Rải trên vùng**: chọn một nhóm có mặt (bãi cỏ, sân) rồi tạo vùng rải, thêm mô hình (cây, cỏ, đá), chỉnh mật độ, cỡ, xoay ngẫu nhiên, đổi kiểu rải; khung render vẽ, SketchUp chỉ lưu thiết lập trong nhóm.
- **LiveSync (như bộ nút đồng bộ của D5):** toolbar VGD RND có thêm 3 nút (và nút **Đặt đèn** từ 0.20.0-beta.15): **Đồng bộ sang Render** (gửi phần vừa đổi ngay; cửa sổ đang đóng thì mở thẳng vào Render), **LiveSync** (bật / tắt tự cập nhật, mặc định bật) và **Đồng bộ góc nhìn** (khung render đi theo camera SketchUp, mặc định tắt; từ 0.20.0-beta.36 camera gửi ngay, tới 60 lần / giây, trong lúc quay view khung render vẽ nhẹ rồi dừng tay thì vẽ lại đủ chất lượng). Sửa, thêm, xóa, dời, tô vật liệu, đổi màu vật liệu, ẩn tag trong SketchUp thì khoảng 0,4 giây sau khung render cập nhật; chỉ gửi hình đã đổi, vị trí các bản đặt gửi lại mỗi lần, góc nhìn đang xem giữ nguyên. Hai nút LiveSync / Theo góc SketchUp cũng có trong khung render. Đang ở sơ đồ thì không gửi, bật lại Render thì gửi phần đã đổi.
- **Lưu trong model:** thứ tự lắp, segment, scene, shot, clip, môi trường lưu thành thuộc tính của model, chỉ ghi khi bấm Lưu; đóng hộp thoại khi còn thay đổi thì được hỏi lưu.

## Cách dùng

1. Chọn đối tượng (nhóm hoặc component) trong model.
2. Bấm **Extensions → VGD → VGD Render → VGD Render** (chỉ mở) hoặc nút trên thanh **VGD RND** (bấm lần nữa thì đóng), rồi bấm **Làm mới**.
3. Cây hiện các cấu kiện ở cấp đầu, bên trong là cấu kiện con.
   - Bấm tên để chọn các bản đó trong model.
   - Thứ tự lắp lấy theo timeline (clip đầu tiên): segment đi vào bắt đầu sớm hơn thì số nhỏ hơn, cùng lúc thì làn trên trước. Sửa timeline rồi bấm **Lưu chuyển động** để ghi số vào model (Ctrl+Z trong SketchUp để hoàn tác).
   - Hoặc bấm **Đề xuất thứ tự** để tạo sẵn timeline từ dưới lên (mỗi bước một segment), rồi chỉnh và lưu.
   - Cấu kiện cùng số là cùng một bước. Số thứ tự chung cho mọi cấp.
   - Nhóm mẹ (chỉ chứa nhóm con, không có hình riêng) hiện số nhỏ nhất của các nhóm con, chữ mờ, chỉ để xem.
4. Nhóm **Xuất** dưới khung 3D: **SVG** lưu sơ đồ thành file ảnh vector (vẽ bằng plugin).
5. **Ảnh** chọn nơi lưu. Plugin lưu:
   - 4 ảnh tổng quan (`truoc`, `phai`, `tren`, `iso`) theo trạng thái mô hình 3D hiện tại;
   - ảnh theo cụm (`cum-01`...), mỗi nhóm cấp đầu một ảnh;
   - ảnh theo bước (`buoc-01`...), mỗi số thứ tự lắp một ảnh;
   - file `danh-sach.csv`.
6. **Kiểm tra** báo nhóm chưa có thứ tự lắp (theo timeline đang mở) trước khi xuất. Không giới hạn số nhãn trên một ảnh.
7. **Định dạng:** chọn PNG hoặc JPG (ảnh), WebM hoặc MP4 (video, MP4 chỉ chọn được khi máy hỗ trợ) ở ô liền bên nút **Ảnh** / **Video**; hoặc gõ đuôi file trong hộp lưu.

## Mô hình 3D

- Hình học lấy từ các mặt của đối tượng đã chọn, chỉ đọc. Model không bị đổi khi tách rời hay phát lắp ráp. Đối tượng đang ẩn hoặc trên tag đã tắt không có trong sơ đồ.
- **Tách rời:** mặc định (Hướng tách "Tự động") mỗi cụm đi ra xa tâm mô hình, cộng nửa kích thước của cụm và một khe hở nhỏ. Có thể đặt hướng tách cố định (Trước, Sau, Trái, Phải, Lên, Xuống) hoặc Giữ nguyên cho từng cụm, và nhập khoảng cách tay (mm). Khi chọn một hướng cố định, cụm nằm phía ngược với hướng đó vẫn chỉ được đẩy đi theo kích thước của chính nó.
- **Phát:** có timeline thì phát theo timeline (và shot nếu có). Chưa có timeline thì các cấu kiện có thứ tự lắp được lắp lần lượt theo bước từ nhỏ đến lớn (cùng số thì bay cùng lúc); cấu kiện chưa có thứ tự theo thanh trượt.
- Số nhãn hiện trên cây và trên mô hình, khớp nhau. Mỗi nhóm có hình học một nhãn, đặt trên cấu kiện đầu tiên của nhóm. Công tắc **Số** và kiểu hiển thị (chấm số, số. tên, nhãn có đường dẫn) ở góc trên trái khung 3D, áp dụng cả cho ảnh và video xuất.
- Khi bấm tên hoặc trỏ vào một dòng trong cây, các cấu kiện thuộc dòng đó được tô màu cam.
- Không giới hạn số tam giác: đọc hết mọi cấu kiện đang thấy (model rất lớn mở chậm hơn). Model trên 20.000 tam giác được gửi sang hộp thoại nhiều đợt.
- Thư viện three.js r187 (MIT), kèm three-gpu-pathtracer 0.0.28 và three-mesh-bvh 0.9.18 (MIT, path tracing khi xuất ảnh, từ 0.20.0-beta.41), nằm trong `runtime/vgd_render/vendor/three.bundle.js` (gom và dịch cho Chromium 88 bằng `dev/three_bundle/`), không cần mạng.

## Quy tắc gom và thứ tự (giả định cần xác nhận)

- Các cấu kiện **cùng tên và cùng cấu trúc con** được gom thành một dòng kèm số lượng (ví dụ "Chân × 4").
- Dòng con chỉ hiện theo **một bản đại diện**. Khi bấm một dòng, chỉ các bản thuộc đại diện đó được chọn.
- Thứ tự lắp lưu thành thuộc tính trong model (dictionary `VGD_Render`, khóa `order`). Thứ tự áp cho mọi bản trong nhóm; là MỘT dãy chung cho mọi cấp, số trùng là cùng bước. Khi các bản có thứ tự khác nhau, ô hiện "nhiều số".
- Plugin **chỉ đọc** hình học. Chỉ thêm/xóa thuộc tính thứ tự khi bạn bấm Lưu chuyển động, và bỏ qua đối tượng bị khóa.

## Cài đặt và tải lại

- Cài file `VGD_Render_v<phiên bản>.rbz` qua Extension Manager.
- Nút **Tải lại code** (Extensions → VGD → VGD Render → Tải lại code) nạp lại mã sau khi cài bản mới. Không tải lại khi đang ghi thứ tự lắp.
- Menu và toolbar chỉ đổi sau khi **mở lại SketchUp**.

## Kiểm thử

Chạy từ thư mục `plugins/VGD_Render`:

```bash
ruby dev/test_tree.rb
ruby dev/test_reload.rb
ruby dev/test_scene.rb
ruby dev/test_scene_send.rb
ruby dev/test_formats.rb
ruby dev/test_phasing.rb
ruby dev/test_mp4.rb
ruby dev/test_render_export.rb
ruby dev/test_live_sync.rb
ruby dev/test_render_views.rb
ruby dev/test_render_materials.rb
ruby dev/test_render_library.rb
ruby dev/test_render_env.rb
ruby dev/test_render_lights.rb
ruby dev/test_light_tool.rb
ruby dev/test_render_output.rb
ruby dev/test_render_assets.rb
ruby dev/test_render_scatter.rb
ruby dev/test_render_favorites.rb
node dev/test_anim.cjs
node dev/test_shots.cjs
node dev/test_scenes.cjs
node dev/test_mp4mux.cjs
node dev/test_render_views.cjs
node dev/test_render_materials.cjs
node dev/test_render_env.cjs
node dev/test_render_lights.cjs
node dev/test_render_scatter.cjs
node dev/test_render_output.cjs
node dev/test_ui.cjs
node dev/test_render_ui.cjs
node dev/test_compat.cjs   # cần: cd dev/three_bundle && npm ci
```

Đóng gói: `python dev/package.py` (tạo RBZ và SHA-256 trong `outputs/`, không commit).

## Lịch sử các bản thử

Từng bản thử từ 0.10.0-beta.1 tới bản hiện tại, mới nhất ở trên.

<details>
<summary>Xem lịch sử</summary>

**0.20.0-beta.57 (giao diện theo D5 2.9, cách A).** Thay đổi so với 0.20.0-beta.56. Chỉ sửa giao diện, không thêm tính năng.

- Nút **360°** riêng trên thanh trên (giữa Ảnh và Video) như D5: tab **Xuất 360°** ở cột phải chỉ có Cỡ ảnh, Định dạng và thẻ 360°; tab Xuất ảnh không còn thẻ 360°.
- Cột trái chia hai tab **Scene** / **Đối tượng** (đèn, vùng rải), nhớ tab đang mở. Công tắc Lưu riêng từng Scene và Bay giữa các Scene gói vào nút **Thiết lập** cạnh chữ Scene.
- Tab **Hiệu ứng** xếp như D5: Phơi sáng, Chỉnh màu, Bloom, Lóa ống kính, Tối viền, Lệch màu viền, rồi nhóm **Nâng cao** (AO, ánh sáng hắt trong phòng, phản chiếu SSR, khử răng cưa SMAA). Nút gạt bật / tắt nằm ở dòng tiêu đề mỗi nhóm; bấm tiêu đề để gập / mở (nhớ cho lần sau); nhóm đang tắt thì gập sẵn, bật lên thì tự mở.
- Tab **Thuộc tính** chỉ hiện khi đang chọn vật liệu, đèn, vùng rải hay đối tượng; bỏ chọn thì ẩn và về tab trước đó. Danh sách vật liệu nay mở bằng cách bấm lên một vật thể.
- **Dòng gợi ý phím** mờ ở đáy khung render (chuột, phím bay; đổi theo khi Đi bộ hay đang đặt đèn / mô hình), tắt / bật ở **Menu > Gợi ý phím**; không có trong ảnh xuất.
- Sửa chú thích các nút Ảnh, Video, Hàng chờ cho đúng chỗ mới (tab Xuất ở cột phải).

**0.20.0-beta.56 (phím còn lại theo D5 2.9, tiêu cự, tầm mắt, khóa điều hướng). Hết đợt A.** Thay đổi so với 0.20.0-beta.55.

- **Tốc độ đi** như D5 2.9: Shift gấp 4, Shift + Space gấp 2, Space chậm 4 lần.
- **Phím mới**: Alt + V đổi Tự do / Đi bộ; Z phóng tới vật đang chọn (hoặc đèn đang chọn); I Chọn vật liệu; G Chọn đối tượng; L ẩn / hiện dấu đèn; Alt + L hiện tầm chiếu của đèn (khung lưới, không lọt vào ảnh xuất); F9 ẩn / hiện mọi bảng (khung render rộng ra); F2 bật / tắt xem nhanh (mức Thấp, bấm lại về mức cũ).
- **Bảng Camera**: ô **Tiêu cự** (mm, theo khung 24 mm cao) đổi qua lại với góc nhìn; ô **Tầm mắt** (m, tính từ đáy model) nâng hạ máy ảnh, giữ hướng nhìn.
- **Bảng Điều hướng**: **Khóa điều hướng** (chuột, cuộn và phím không dời máy ảnh; khung có nhãn "Đang khóa điều hướng"; nút trên bảng và nhảy Scene vẫn được) và **Về góc trước** (sau Vừa khung, Góc SketchUp, nhảy Scene, phóng tới vật, đổi tầm mắt; tối đa 20 bước).
- Sửa **Tự phơi sáng** (từ 0.20.0-beta.54): ô Phơi sáng là mức bù thêm, trước đây tự phơi sáng kéo ngược mức bù đó về giữa.
- Sửa: khung render đổi cỡ trong lúc đang xuất (hay khi bật / tắt dải Video) thì tính lại tỉ lệ máy ảnh ngay khi xuất xong; trước đây có lúc giữ tỉ lệ cũ, hình bị kéo dãn đến khi đổi cỡ cửa sổ.

**0.20.0-beta.55 (xuất ảnh / video gọn như D5, kéo cỡ các thanh, ảnh thu nhỏ).** Thay đổi so với 0.20.0-beta.54.

- **Xuất ảnh / video** không còn là bảng đẩy lên che khung render: bấm **Ảnh** hay **Video** thì cột phải có tab **Xuất ảnh** / **Xuất video** (các thẻ xếp dọc), khung render giữ nguyên cỡ. Cột phải đang ẩn thì tự hiện, thoát chế độ thì ẩn lại. Vẫn sang tab Môi trường, Hiệu ứng chỉnh được rồi quay lại tab Xuất.
- **Video**: dải góc nhìn camera bay qua nằm dưới khung render, mỗi góc một ảnh thu nhỏ, bấm để nhảy tới.
- **Kéo đổi cỡ** như thanh tray: mép cột trái (160 đến 480 px), cột phải (220 đến 520 px), thư viện (240 đến 600 px), thanh trên (30 đến 64 px, nút chữ to theo) và dải Video (64 đến 260 px). Khung render luôn còn ít nhất 320 px. Cỡ được nhớ cho lần sau, bấm đúp lên mép thì về mặc định.
- **Ảnh thu nhỏ** cho góc nhìn đã lưu và Scene SketchUp (như D5): tự vẽ ngầm từng ảnh khi khung rảnh; bấm một góc thì tới nơi chụp lại khung đang xem (đủ hậu kỳ, thiết lập của Scene đó). Scene không lưu camera là ô trống. Ảnh chỉ giữ trên máy trong lúc mở cửa sổ, không ghi vào model; đọc model mới thì vẽ lại.

**0.20.0-beta.54 (bảng Hiệu ứng theo D5 2.9, phần 2).** Thay đổi so với 0.20.0-beta.53.

- **Tự phơi sáng** (công tắc ở thẻ Phơi sáng, mặc định tắt): tự chỉnh độ sáng theo cảnh, chỗ tối sáng lên, chỗ chói dịu xuống, trong khoảng ±5 EV; ô Phơi sáng thành mức bù thêm. Khi xuất, cả ảnh (mọi mảnh) và cả video dùng một mức đo lúc bắt đầu.
- **Lóa ống kính** (mặc định tắt, độ mạnh 0 đến 2): quầng sáng, vệt ngang và các vòng mờ khi mặt trời nằm trong khung. Chỉ có khi bầu trời là Trời quang hoặc Chiều tà, mặt trời trên chân trời và không bị vật che (che một phần thì lóa yếu đi). Hình lóa do VGD tự vẽ.
- **Lệch màu viền** (mặc định tắt, độ mạnh 0 đến 10): viền đỏ / xanh ở mép ảnh như ống kính thật, giữa ảnh không đổi.
- Ba thiết lập lưu cùng môi trường, theo từng Scene như các hiệu ứng khác.

**0.20.0-beta.53 (bảng Hiệu ứng theo D5 2.9, phần 1).** Thay đổi so với 0.20.0-beta.52.

- **Phơi sáng** có thêm ô ở đầu tab **Hiệu ứng** như D5; ô ở bảng Camera giữ làm lối tắt, hai ô là một giá trị.
- **Chỉnh màu** thêm **Vùng sáng** (âm: kéo lại chi tiết chỗ cháy sáng) và **Vùng tối** (dương: tối sâu hơn; âm: thấy chi tiết chỗ tối nhưng ngả xám).
- **Cân bằng trắng** theo độ K (2000 đến 12.000 K, mặc định 6500 K là giữ nguyên; cao hơn thì ảnh ấm hơn, thấp hơn thì lạnh hơn) và **Tint** (dương ngả hồng tím, âm ngả xanh lá) thay ô **Nhiệt độ màu** -1 đến 1. Model và Scene đã lưu nhiệt độ cũ tự đổi sang độ K có màu gần như cũ (ví dụ 0,5 thành 7450 K). Nút **Về mặc định** đưa về 6500 K, còn lại 0.
- Tự phơi sáng, lóa ống kính, lệch màu viền để bản sau.

**0.20.0-beta.52 (mở file khác khi đang Render: chờ bấm Nhập model).** Thay đổi so với 0.20.0-beta.51.

- Đang mở cửa sổ VGD Render mà mở file .skp khác (hay tạo file mới) thì khung render **không tự đọc** file mới nữa: bỏ model, đèn, vùng rải, đối tượng đang chọn của file cũ, hiện màn chờ "SketchUp vừa mở file khác" với nút **Nhập model**. Bấm Nhập model (hay Đồng bộ trên toolbar) mới đọc. File nặng không bị đọc khi chưa muốn.
- Góc nhìn, Môi trường, Vật liệu chuyển ngay sang của file mới (sửa tiếp không ghi thiết lập file cũ vào file mới). LiveSync không tự đọc trong lúc chờ.
- Đang ở Sơ đồ lắp ráp mà mở file khác: bật lại Render thì tự đọc file mới như lần mở đầu (như trước).
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.

**0.20.0-beta.51 (thiết lập theo Scene như D5: Lưu riêng từng scene / Áp cho tất cả, Cập nhật, Chép / Dán, bay chuyển cảnh).** Thay đổi so với 0.20.0-beta.50.

- Cột trái Góc nhìn có thẻ **Thiết lập theo Scene**. **Lưu riêng từng scene** (mặc định): mỗi góc nhìn đã lưu và mỗi Scene SketchUp giữ môi trường (mặt trời, bầu trời, HDRI, sương), hậu kỳ (Hiệu ứng), phơi sáng và mặt cắt gần riêng. Bấm Scene là khung render dùng thiết lập của Scene đó (chỉ xem, không ghi model); sửa môi trường thì bấm **Cập nhật** ở Scene để lưu vào Scene (nút đổi màu nhắc khi thiết lập đang dùng khác bản đã lưu). Scene có thiết lập riêng có dấu chấm trước tên. Tắt công tắc là **Áp cho tất cả**: đổi Scene giữ thiết lập đang dùng. Cách lưu ghi trong model.
- **Chép** / **Dán**: chép thiết lập của một Scene rồi dán sang Scene khác (giữ camera của Scene nhận).
- Scene SketchUp: thiết lập lưu trong thuộc tính của chính Scene đó (không đổi camera, tag hay thứ gì khác của Scene). Ctrl+Z trong SketchUp hoàn tác được.
- **Bay chuyển cảnh**: đổi Scene thì máy ảnh bay dần khoảng 1 giây tới góc mới; bấm W A S D Q E, chuột hoặc lăn chuột để dừng; tắt bằng công tắc (nhớ trên máy).
- Hàng chờ: việc thêm khi Lưu riêng từng scene giữ thiết lập lúc thêm, chạy thì xuất bằng thiết lập đó rồi trả lại thiết lập đang dùng. Video qua các Scene có thiết lập riêng thì chuyển dần giữa hai Scene (số đi dần; kiểu trời, ảnh HDRI, tháng, ngày đổi ở giữa đoạn). Ảnh HDRI các Scene dùng được giữ trong model và nạp trước khi xuất.
- Model cũ chưa có thiết lập theo Scene: dùng thiết lập chung như trước, không đổi gì.
- Chưa xác minh trong SketchUp thật (ghi thuộc tính Scene, Ctrl+Z); test giao diện chỉ chạy trên CI.

**0.20.0-beta.50 (màn chờ khi đọc model: logo VGD, thanh tiến trình, nút Hủy).** Thay đổi so với 0.20.0-beta.49.

- Bật Render (hay Nhập model, Đồng bộ, đổi file) đọc model **từng lượt ngắn** (0,05 giây) thay vì đọc một mạch: SketchUp không đứng hình suốt lần đọc, khung render hiện **màn chờ** có logo VGD, thanh tiến trình (đọc, nhận, dựng khung), phần trăm, thời gian đã chạy và còn khoảng bao lâu.
- Nút **Hủy** trên màn chờ: dừng đọc, bỏ hết phần đã đọc, model SketchUp không đổi gì; khung render giữ model đang xem (lần đầu thì hiện nút **Đọc lại model**). Sau Hủy, LiveSync không tự đọc lại cả file khi sửa model: bấm **Nhập model** hay **Đồng bộ** để đọc lại.
- Cập nhật LiveSync nhỏ vẫn chỉ hiện chữ "Đang cập nhật"; đọc lâu quá nửa giây mới hiện màn chờ để hủy được.
- Model đọc ra giống hệt trước (GLB giống từng byte). Số đo (máy CI / máy ảo, model giả lập 156 nghìn tam giác): xem bàn giao `HANDOFF_261215_beta50.md` trong `docs/vgd-render/LICH_SU_BAN_GIAO.md`.
- Chưa xác minh trong SketchUp thật (thời gian giữa các lượt hẹn giờ của SketchUp chỉ đo được trên máy thật); test giao diện chỉ chạy trên CI.

**0.20.0-beta.49 (path tracing dừng sớm khi đủ mịn).** Thay đổi so với 0.20.0-beta.48.

- **Dừng sớm** (ô mới trong bảng xuất, chỉ với Path tracing): chia ảnh thành ô 256 điểm, mỗi ô đo độ hạt ở 8, 16, 32... mẫu (so với ảnh ở mốc trước), ô đủ mịn thì thôi dò; trời, tường trơn xong sớm, góc tối dò tới số mẫu tối đa. Các ô ghép vào một ảnh rồi mới khử nhiễu cả mảnh, không lộ đường chia ô. Mức: Tắt (dò đủ như trước), Khi mịn vừa (nhanh), Khi mịn (mặc định), Khi rất mịn. Số mẫu đã chọn thành số mẫu tối đa.
- Thanh tiến trình tính theo ô và số mẫu ước cần, không chạy lùi.
- Số lần dội tia giữ 6: đo giảm còn 3 chỉ nhanh khoảng 3%, không đáng mất ánh sáng hắt; thư viện đã có sẵn cắt tia ngẫu nhiên (russian roulette).
- Số đo trên máy CI (card đồ họa giả lập bằng CPU, chỉ để so tương đối): xem bàn giao `HANDOFF_261215_beta49.md` trong `docs/vgd-render/LICH_SU_BAN_GIAO.md`.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_output.cjs` (mốc đo, độ hạt theo ô, số mẫu ước cần, tiến độ theo ô), `dev/test_render_ui.cjs` (ô Dừng sớm, ngưỡng dễ dừng ở 8 mẫu, ngưỡng không tới được thì dò đủ, Tắt như trước, đo trước / sau, đường chia ô, thanh không lùi, đo số lần dội).

**0.20.0-beta.48 (thanh tiến trình, path tracing nhanh hơn).** Thay đổi so với 0.20.0-beta.47.

- **Thanh tiến trình khi xuất** (anh yêu cầu): mọi kiểu xuất (ảnh thường, path tracing, 360°, video, ghép MP4, ghi file, hàng chờ) có thanh chạy tới và dòng "25% · đã chạy 0:10 · còn khoảng 0:30"; dòng này cũng hiện cạnh trạng thái Hàng chờ. Nút Hủy như cũ.
- **Path tracing nhanh hơn:** mỗi mảnh chỉ chép ảnh lên khung vẽ một lần (trước chép sau mỗi lượt vẽ); gom nhiều lượt vẽ rồi mới chờ card đồ họa một lần; giữ cảnh và BVH giữa các lần xuất khi model không đổi; chọn Path tracing là dựng sẵn cảnh và dịch shader trước, lần xuất đầu không phải chờ.
- Số đo trên máy CI (card đồ họa giả lập bằng CPU, chỉ để so tương đối): xem bàn giao `HANDOFF_261215_beta48.md` trong `docs/vgd-render/LICH_SU_BAN_GIAO.md`.
- Chưa làm: dừng sớm khi ảnh đã đủ mịn.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_output.cjs` (phần trăm theo diện tích, ước còn lại, dòng tiến trình, cỡ lô vẽ), `dev/test_render_ui.cjs` (thanh tiến trình chạy tới rồi Hủy, dùng lại cảnh, dời model thì dựng lại, dựng sẵn khi chọn Path tracing, đo từng khâu, so cách cũ và cách mới).

**0.20.0-beta.47 (cuộn chuột như D5).** Thay đổi so với 0.20.0-beta.46.

- **Bỏ Alt + cuộn đổi góc mở** (anh chốt): Alt + cuộn giờ như cuộn thường (tiến / lùi về con trỏ). Góc mở chỉnh ở ô FOV bảng Camera. Hết rủi ro phím Alt gọi menu SketchUp.
- **Cuộn trong lúc giữ W A S D / Q / E**: đổi tốc độ như D5 (cuộn lên nhanh hơn, xuống chậm hơn), hiện số tốc độ giữa khung, camera không tiến lùi theo cuộn. Giữ chuột phải + cuộn vẫn đổi tốc độ như cũ.
- Bảng "Phím và chuột", chú thích khung render và ô Tốc độ ghi lại cho đúng.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` (Alt + cuộn không đổi góc mở, giữ W + lăn tăng tốc độ, giữ Q + lăn giảm tốc độ).

**0.20.0-beta.46 (chuột như D5).** Thay đổi so với 0.20.0-beta.45.

- **Kéo chuột trái**: xoay quanh điểm dưới con trỏ (trước là chuột giữa). Bấm chuột trái không kéo (nhích dưới 5 điểm ảnh) vẫn là chọn vật liệu / đối tượng như cũ.
- **Giữ con lăn kéo**: dời camera, giữ hướng nhìn (trước là Shift + chuột giữa; chuột giữa giờ không còn xoay).
- **Alt + cuộn**: phóng to / thu nhỏ bằng góc mở (mỗi nấc gấp 1,1 lần, trong 15–120°), camera đứng yên. Cuộn thường vẫn tiến / lùi về phía con trỏ.
- **Bấm đúp chuột trái lên vật**: camera giữ hướng nhìn, tới vừa đủ gần để cả nhóm / component ngoài cùng đó (mặt rời: phần hình bấm trúng; vùng rải: cả vùng) nằm gọn giữa khung. Bấm đúp chỗ trống không làm gì; đang Đi bộ, đang đặt đèn hay đặt mô hình thì không phóng.
- Dấu "Tốc độ" giữa khung chỉ hiện khi tốc độ thật sự đổi (trước đây đổi góc mở, phơi sáng... cũng hiện).
- Không đổi: chuột phải nhìn quanh, chuột phải + cuộn đổi tốc độ, W A S D, Q xuống / E lên, Shift nhanh, Space chậm, F8 / P. Chế độ Sơ đồ lắp ráp giữ cách điều khiển cũ (giống SketchUp).
- Chưa xác minh trong SketchUp thật (nhất là Alt + cuộn trong cửa sổ HtmlDialog trên Windows); test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` (kéo trái xoay, nhích nhẹ không xoay, con lăn dời giữ hướng, Alt + cuộn đổi góc mở, bấm đúp vừa khung đối tượng, bấm đúp chỗ trống đứng yên).

**0.20.0-beta.45 (tỉ lệ khung hình theo từng góc nhìn, như D5).** Thay đổi so với 0.20.0-beta.44.

- Bấm một góc nhìn đã lưu hay một Scene SketchUp ở cột trái: góc đó được **chọn** (tô đậm), giữ nguyên khi xoay, dời máy ảnh để canh lại (vào Scene canh camera rồi xuất). Ô **Tỉ lệ** của bảng Ảnh lúc đó lưu theo góc nhìn này, dòng dưới ghi tên góc; chọn góc khác thì ô Tỉ lệ đổi theo tỉ lệ của góc đó. Nút **Bỏ chọn góc nhìn** về lại tỉ lệ chung (như cũ, nhớ trên máy).
- Lưu trong model, Ctrl+Z được: góc nhìn đã lưu giữ tỉ lệ cùng góc nhìn; Scene SketchUp giữ trong thuộc tính của chính Scene (không đổi camera hay nội dung Scene; đổi tên Scene vẫn giữ). Góc chưa đặt tỉ lệ thì dùng tỉ lệ chung.
- Khung xem hiện **khung tỉ lệ** (viền màu nhấn, phần ngoài tối đi) khi tỉ lệ khác khung xem; ảnh, ảnh kênh, path tracing và video xuất đúng phần trong khung. Thay đổi so với trước: tỉ lệ rộng hơn khung xem (ví dụ 16:9 khi khung gần vuông) trước đây ảnh xuất thấy rộng hơn khung xem hai bên, nay lấy cả bề ngang khung xem và cắt trên dưới như khung hiện ra. Tỉ lệ hẹp hơn khung xem (cắt hai bên) như cũ.
- Video dùng tỉ lệ của góc đang chọn lúc bấm xuất (cả đoạn một tỉ lệ). Ảnh 360° không đổi.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_views.cjs` / `.rb` (giữ, bỏ, đặt tỉ lệ; tỉ lệ Scene ghi trong một thao tác, từ chối Scene đã đổi), `dev/test_render_output.cjs` (khung tỉ lệ cắt hai bên / trên dưới), `dev/test_render_ui.cjs` (chọn góc, lưu theo góc / Scene, khung trên khung xem, ảnh xuất đúng khung, Bỏ chọn, góc bị xóa).

**0.20.0-beta.44 (khử nhiễu path tracing).** Thay đổi so với 0.20.0-beta.43.

- Bảng **Ảnh**, Cách vẽ Path tracing: thêm ô **Khử nhiễu** Tắt / Nhẹ / Mạnh (mặc định Nhẹ). Sau khi dò đủ số mẫu, mỗi mảnh được làm mịn hạt nhiễu nhưng giữ cạnh vật, đường nét: chỉ trộn các điểm cùng mặt (hướng mặt), cùng độ sâu và màu gần nhau. Nhẹ giữ chi tiết (3 lượt lọc), Mạnh mịn hơn với ít mẫu (5 lượt lọc). Ví dụ 64 mẫu + Mạnh thường đủ mịn thay cho 256 mẫu.
- Cách vẽ Thường và khung xem (mức Thấp / Vừa / Cao) không đổi, vẫn nhanh như cũ. Ảnh kênh không khử nhiễu.
- Ảnh lớn hơn 2048 điểm ảnh vẽ từng mảnh, khử nhiễu từng mảnh: có thể thấy rất mờ đường nối giữa hai mảnh ở chỗ nhiều nhiễu (mức Mạnh, ít mẫu).
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI (card đồ họa giả bằng CPU).
- Test: `dev/test_render_output.cjs` (mức khử nhiễu, các lượt lọc), `dev/test_render_ui.cjs` (ô Khử nhiễu khóa khi vẽ Thường, lưu lựa chọn; cùng cảnh 2 mẫu thì Mạnh mịn hơn hẳn Tắt mà độ sáng giữ nguyên; xuất ảnh ghi số lượt lọc).

**0.20.0-beta.43 (hàng chờ theo file đang mở).** Thay đổi so với 0.20.0-beta.42.

- Mở, tạo mới hay chuyển sang file .skp khác khi cửa sổ VGD Render đang mở: **Hàng chờ** tự đổi sang hàng chờ đã lưu trong file đó (file chưa có thì rỗng), khung báo trên dòng thông báo. Trước đây hàng chờ của file cũ vẫn nằm đó và có thể bị ghi nhầm vào file mới.
- Đang xuất ảnh / video hay đang chạy hàng chờ mà mở file khác thì dừng việc đang xuất (bỏ file dở); thay đổi hàng chờ chưa kịp ghi của file cũ thì bỏ, không ghi vào file mới.
- Đang ở chế độ Render thì đọc lại cả model mới (góc nhìn, môi trường, vật liệu theo file mới); đang ở Sơ đồ lắp ráp thì đọc lại khi bấm sang Render.
- **Yêu thích** (thư viện) vẫn lưu theo máy, dùng chung mọi file như trước (không đổi).
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_queue.rb` (theo dõi mở / tạo / chuyển file, gom nhiều lần báo, không ghi hàng chờ cũ vào file mới, đọc lại model khi ở Render, bật Render sau khi đổi file), `dev/test_reload.rb` (tải lại nhiều lần chỉ một observer), `dev/test_render_ui.cjs` (thay hàng chờ, không gửi lưu hàng chờ cũ, dừng hàng chờ đang chạy, file chưa có hàng chờ).

**0.20.0-beta.42 (chọn nhiều đối tượng).** Thay đổi so với 0.20.0-beta.41.

- **Chọn đối tượng** chọn được nhiều nhóm / component cùng lúc, cùng phím như SketchUp: **Ctrl + bấm** thêm, **Shift + bấm** thêm hoặc bớt, **Ctrl + Shift + bấm** bớt; bấm thường thì chỉ còn cái vừa bấm. Mỗi đối tượng đang chọn có một khung viền; tab Thuộc tính ghi số đang chọn và hiện thông tin của đối tượng bấm sau cùng.
- **Chọn trong SketchUp** chọn đủ cả danh sách (cái nào đã bị xóa trong model thì bỏ qua và báo số thiếu).
- Chọn hai chiều cả danh sách: chọn nhiều nhóm / component trong SketchUp (kéo khung, Ctrl + bấm) thì khung render chọn theo; mặt rời lẫn trong phần chọn bỏ qua; đèn lẫn trong nhiều thứ thì không chọn đèn. Trước đây chọn nhiều trong SketchUp thì khung render bỏ chọn.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_objects.rb` (danh sách đang chọn, chọn nhiều trong SketchUp, thiếu đối tượng, danh sách hỏng hoặc quá dài), `dev/test_render_ui.cjs` (Ctrl / Shift / Ctrl + Shift + bấm, khung viền, gửi cả danh sách, nhận danh sách từ SketchUp, xuất ảnh không lọt khung viền).

**0.20.0-beta.41 (path tracing khi xuất ảnh).** Thay đổi so với 0.20.0-beta.40.

- Bảng **Ảnh** có ô **Cách vẽ**: **Thường** (như cũ) hoặc **Path tracing** (dò tia sáng dội nhiều lần như thật: bóng, phản chiếu, ánh sáng hắt đều do tia tính, đẹp nhất nhưng chậm). Ô **Số mẫu** 64, 128, 256 (mặc định), 512, 1024 mẫu mỗi điểm ảnh: nhiều thì ít hạt hơn, lâu hơn. Khung xem vẫn vẽ thường, chỉ ảnh xuất (và việc ảnh trong Hàng chờ) dùng path tracing.
- Vẽ từng phần nhỏ (tối đa 512 điểm ảnh), mỗi lượt khoảng 0,06 giây rồi nhường, nên chữ tiến độ ("Path tracing: mảnh, mẫu") và nút **Hủy** vẫn chạy, SketchUp không bị treo. Lúc đầu dựng cảnh (cây tìm tia) có thể mất vài giây với model lớn.
- Giới hạn: không kèm hậu kỳ (AO, tỏa sáng, DOF, tối viền, chỉnh màu); ánh sáng nền của bầu trời lấy từ môi trường (bầu trời, HDRI, Phòng chụp); mô hình rải tách từng cái nên vùng rải rất dày làm lâu thêm; ảnh kênh vẫn vẽ thường.
- Đo trên CI (Chromium vẽ bằng CPU, không card đồ họa): dựng cảnh model mẫu 0,2 giây; lần đầu dịch shader path tracing khoảng 50 giây (chỉ một lần mỗi lần mở cửa sổ), sau đó 1 mẫu ảnh 192 × 102 mất 0,1 giây. Máy có card đồ họa nhanh hơn nhiều, nhưng lần đầu vẫn có thể chờ vài giây ở chữ "đang dịch shader".
- Thư viện: three-gpu-pathtracer 0.0.28 (bản WebGL cuối cùng; từ 0.0.29 chỉ còn WebGPU, SketchUp không có) và three-mesh-bvh 0.9.18, đều MIT, gom vào `vendor/three.bundle.js` (thêm khoảng 210 KB), giấy phép ở `vendor/PATHTRACER_LICENSE.txt`.
- Chưa xác minh trong SketchUp thật (tốc độ tùy card đồ họa); test giao diện chỉ chạy trên CI (Chromium vẽ bằng CPU, nên test xuất ảnh thu nhỏ cạnh dài 192).
- Test: `dev/test_render_output.cjs` (cách vẽ, số mẫu, chia phần nhỏ), `dev/test_render_ui.cjs` (mặc định Thường, khóa / mở Số mẫu, vẽ thử ra hình đủ mẫu, xuất 1 mẫu đủ cỡ, giao diện vẫn trả lời khi đang vẽ, Hủy giữa chừng trả máy ảnh và dấu đèn như cũ).

**0.20.0-beta.40 (ảnh xuất mịn hơn).** Thay đổi so với 0.20.0-beta.39.

- **Khử răng cưa** thêm 32 và 64 khung cộng dồn. Khi cộng dồn từ 4 khung trở lên, mỗi khung hướng nắng lệch nhẹ (rải đều trong đĩa nhỏ khoảng 0,6°): cộng lại thì viền bóng mặt trời mềm dần ra xa chân vật như bóng thật, không còn một nấc nhòe đều. Khung xem không đổi (vẫn nhanh), xong mỗi mảnh hướng nắng trả lại như cũ.
- Đo trên CI (ảnh nhỏ, Chromium vẽ bằng CPU): 1 khung 221 ms, 4 khung 714 ms.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_output.cjs` (số khung, điểm lệch nắng đều và trong đĩa), `dev/test_render_ui.cjs` (4 khung có 4 hướng nắng, nắng trả lại, bóng vẫn trong khung bóng, có 32 / 64).

**0.20.0-beta.39 (ánh sáng hắt trong phòng, AO kỹ hơn).** Thay đổi so với 0.20.0-beta.38.

- Tab **Hiệu ứng** có **Ánh sáng hắt trong phòng** (mặc định bật, độ mạnh 0 đến 2): ở mức Cao, ánh sáng môi trường lấy từ ảnh chụp cảnh quanh máy ảnh (của phản chiếu beta.38), nên tường sáng, sàn màu hắt lên đồ vật như ánh sáng dội một lần; trong phòng kín không còn sáng đều như ngoài trời. Chụp lại khi máy ảnh dừng ở chỗ mới. Mức Vừa / Thấp dùng môi trường như cũ. Lưu vào model cùng môi trường.
- **AO** ở mức Cao lấy 32 mẫu (trước 16) cho cả che khuất và khử nhiễu: góc khe mịn hơn, ít lấm tấm; Vừa giữ 16.
- Giới hạn: ánh sáng hắt lấy theo vị trí máy ảnh (vật ở xa máy ảnh nhận ánh sáng như ở chỗ máy ảnh). Trên model mẫu ngoài trời độ sáng trung bình gần như không đổi (167,0 bật / 167,2 tắt trên thang 255); khác biệt rõ ở phòng kín, chưa đo được trên CI.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_env.cjs`, `dev/test_render_env.rb` (giới hạn độ mạnh, mặc định, số lạ), `dev/test_render_views.cjs` (số mẫu AO theo mức), `dev/test_render_ui.cjs` (bật / tắt, độ mạnh, chỉ ở Cao, ảnh chụp không tự soi chính nó, AO 32 / 16 mẫu).

**0.20.0-beta.38 (phản chiếu đúng cảnh xung quanh).** Thay đổi so với 0.20.0-beta.37.

- Mức **Cao**: khi máy ảnh dừng 0,3 giây, chụp cảnh 6 hướng tại vị trí máy ảnh (256 điểm ảnh mỗi hướng), vật liệu bóng (nhám dưới 0,5) và kim loại phản chiếu ảnh chụp đó: thấy đồ đạc, tường, cửa sổ thay vì chỉ bầu trời. Đang quay view thì không chụp (không chậm); dời quá 5 cm mới chụp lại. Ảnh chụp không có dấu đèn hay khung chọn. Ảnh xuất chụp lại đúng chỗ đang xem. Mức Vừa / Thấp như cũ.
- Đo trên CI: một lần chụp 1 đến 4 ms.
- Giới hạn: phản chiếu theo vị trí máy ảnh nên mặt bóng ở xa máy ảnh phản chiếu hơi lệch; video và 360° dùng ảnh chụp ở góc đầu.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` (chụp khi dừng, không chụp khi quay, đúng chỗ máy ảnh, không có dấu đèn, xuống Vừa trả vật liệu ngay).

**0.20.0-beta.37 (bóng đổ mềm và rõ hơn).** Thay đổi so với 0.20.0-beta.36.

- Khung bóng mặt trời nay ôm sát hộp bao model nhìn theo tia nắng (trước là quả cầu bao quanh model, rộng hơn nhiều). Cùng bản đồ bóng 4096 mà mỗi điểm ảnh bóng nhỏ hơn, nên cạnh bóng rõ hơn và bóng sát chân đồ vật hơn (độ lệch chống sọc bóng tính theo cỡ điểm ảnh bóng). Trên model mẫu khung bóng còn 63% diện tích so với trước.
- Độ mềm viền bóng tính theo mét (kiểu trời quyết định: nắng khoảng 2 cm, u ám khoảng 10 cm) rồi đổi ra điểm ảnh, nên model lớn nhỏ đều mềm như nhau (trước cố định 2 điểm ảnh: model lớn bóng nhòe, model nhỏ bóng sắc cạnh).
- Mức **Cao** lọc viền bóng 16 điểm thay 5 (viền mịn, không lấm tấm), nhòe tối đa 8 điểm ảnh; mức **Vừa** giữ 5 điểm như cũ, tối đa 3 điểm ảnh (giữ nhanh); mức Thấp vẫn tắt bóng. Bóng đèn rọi không đổi.
- Cách làm: sửa đoạn lọc bóng PCF trong shader của three.js r187 lúc dựng khung render (chỉ áp cho bản đồ bóng 4096); three.js đổi khác thì để nguyên như cũ.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_views.cjs` (độ nhòe theo mét, số lạ), `dev/test_render_ui.cjs` (16 / 5 điểm, khung bóng chứa đủ model, nhỏ hơn cầu bao, độ nhòe theo mức, vẽ được).

**0.20.0-beta.36 (quay view mượt khi đồng bộ góc nhìn).** Thay đổi so với 0.20.0-beta.35.

- Sửa lỗi quay view trong SketchUp khi bật **Đồng bộ góc nhìn** thì khung render rất lag. Ba nguyên nhân: mỗi lần đổi camera đều chờ 0,1 giây mới gửi (trễ, tối đa 10 lần / giây, khung render nhảy từng nấc); gửi cả khi camera không đổi; khung render vẽ đủ chất lượng (hậu kỳ AO, bóng) mỗi lần nhận camera.
- Nay camera gửi ngay khi đổi, tối đa 60 lần / giây (dồn dập thì gửi camera mới nhất ở cuối nhịp), không gửi lại camera trùng. Trong lúc quay, khung render vẽ nhẹ: bỏ hậu kỳ, không vẽ lại bản đồ bóng (bóng mặt trời không đổi theo camera nên vẫn đúng); dừng tay 0,25 giây thì vẽ lại một lần đủ chất lượng. Ảnh xuất, video, 360° không bị ảnh hưởng.
- Đo trên CI (Chromium vẽ bằng CPU, không card đồ họa, chất lượng Cao, bật AO), 30 khung camera liên tiếp: vẽ đủ như bản cũ 859 ms / khung, vẽ nhẹ 81 ms / khung, nhanh hơn khoảng 10 lần. Phía SketchUp: camera tới sớm hơn tối đa 0,1 giây và dày gấp 6 lần (60 thay vì 10 lần / giây).
- Chưa xác minh trong SketchUp thật (tốc độ thật tùy máy và card đồ họa); test giao diện chỉ chạy trên CI.
- Test: `dev/test_live_sync.rb` (gửi ngay, gom trong một nhịp, gửi camera mới nhất, bỏ camera trùng), `dev/test_render_ui.cjs` (vẽ nhẹ khi quay, vẽ lại đủ khi dừng, camera theo đúng, đo ms / khung).

**0.20.0-beta.35 (mục yêu thích trong thư viện).** Thay đổi so với 0.20.0-beta.34.

- Thư viện (phím M) có **Yêu thích** như D5: mỗi vật liệu, HDRI, mô hình có nút ☆ bên phải; bấm thành ★ là đã thêm, bấm lại là bỏ. Nút **★ Yêu thích** cạnh ô tìm của từng danh mục chỉ hiện mục đã đánh sao (vật liệu gồm cả Poly Haven lẫn ambientCG), bấm lại về kết quả tìm.
- Từ danh sách Yêu thích bấm Gán / Dùng / Đặt như bình thường, không cần tìm lại (vật liệu ambientCG giữ sẵn địa chỉ tải, vẫn kiểm lại lúc tải).
- Lưu trên máy, không theo model: file `favorites.json` cạnh các thư mục tải về (`%APPDATA%\VGD\RenderLibrary`), dùng chung cho mọi model; tối đa 500 mục. File hỏng thì coi như chưa có mục nào; ghi lỗi thì báo trên khung render.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_favorites.rb` (mới), `dev/test_render_ui.cjs` (đánh / bỏ sao, lọc ba danh mục, gán từ Yêu thích, báo lỗi).

**0.20.0-beta.34 (chọn hai chiều SketchUp ↔ render).** Thay đổi so với 0.20.0-beta.33.

- Chọn một nhóm hoặc component trong SketchUp thì khung render tự bật **Chọn đối tượng**, hiện khung viền quanh nó và mở tab **Thuộc tính** (tên, loại, tag, vật liệu, kích thước) như khi bấm trong khung render. Chọn một đèn trong SketchUp thì khung render chọn đèn đó (Thuộc tính đèn). Bỏ chọn trong SketchUp thì khung render bỏ chọn đối tượng.
- Đang sửa bên trong một nhóm mà chọn gì đó thì khung render chọn nhóm ngoài cùng đang mở. Chọn nhiều thứ hoặc chọn mặt rời thì không đổi gì. Đối tượng đang ẩn hay chưa nhập vào khung render thì bỏ qua.
- Gọn, không làm chậm: chỉ theo dõi khi khung Render đang mở; SketchUp báo nhiều lần liền (kéo chọn) thì gom lại 0,15 giây rồi gửi một mã đối tượng, chỉ gửi khi lựa chọn đổi. Nút **Chọn trong SketchUp** chọn bên kia rồi SketchUp báo lại cùng đối tượng thì khung render không làm lại.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_objects.rb` (đối tượng đang chọn, gom lần báo, bật / tắt theo dõi), `dev/test_render_ui.cjs` (khung render nhận lựa chọn của SketchUp).

**0.20.0-beta.33 (hàng chờ giữ lại khi đóng cửa sổ).** Thay đổi so với 0.20.0-beta.32.

- Hàng chờ render lưu trong model (thuộc tính VGD_Render): đóng rồi mở lại cửa sổ vẫn thấy các việc, lưu file .skp rồi mở lại cũng còn. Việc đang xuất dở lúc đóng cửa sổ mở lại thành **Chờ**, ghi "Chưa xong: cửa sổ đóng khi đang xuất."; việc đã lưu, lỗi, đã hủy giữ nguyên.
- Mỗi lần thêm, bỏ, xóa việc thì lưu ngay; lúc đang chạy hàng chờ thì chưa ghi vào model (không chen thao tác lúc đang xuất), xong lượt chạy hoặc đóng cửa sổ mới ghi. Lưu hàng chờ không thêm bước Ctrl+Z riêng. Đã mở file khác trước khi đóng cửa sổ thì không ghi hàng chờ cũ vào model mới.
- Đọc từ model thì làm sạch: bỏ việc có loại lạ, nơi lưu không phải đường dẫn đầy đủ, đuôi file lạ, cỡ hỏng; tối đa 50 việc. Nơi lưu vẫn được kiểm lại lúc chạy (thư mục mất thì báo lỗi việc đó).
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_queue.rb` (mới), `dev/test_render_ui.cjs` (gửi lưu, nhận hàng chờ đã lưu, đang chạy / xong).

**0.20.0-beta.32 (dấu đèn không lọt vào file xuất).** Thay đổi so với 0.20.0-beta.31.

- Sửa lỗi: đang ở Chọn đối tượng (hoặc đang đặt / sửa đèn) mà xuất ảnh, ảnh 360° hay video thì dấu đèn (quả cầu nhỏ đánh dấu chỗ đặt đèn) bị vẽ luôn vào file. Nay lúc xuất ẩn hết dấu đèn và viền chọn đối tượng, xong thì hiện lại trên khung. Áp dụng cho mọi đường xuất (ảnh, ảnh kênh, 360°, video, hàng chờ).
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` (đếm dấu đèn, viền chọn đang hiện lúc xuất ảnh và ảnh 360°: phải là 0, xong hiện lại).

**0.20.0-beta.31 (chọn đối tượng SketchUp trong khung render).** Thay đổi so với 0.20.0-beta.30.

- Công cụ **Chọn đối tượng** (nút góc trái trên khung) nay chọn được nhóm và component, không chỉ đèn: bấm lên vật thể thì chọn đối tượng ngoài cùng chứa nó (như SketchUp khi không sửa bên trong nhóm), viền cam quanh đối tượng, tab Thuộc tính hiện tên, loại (Nhóm / Component), định nghĩa, tag, vật liệu, kích thước (mm, theo trục đỏ × xanh lá × xanh dương) và số bản trong model. Bấm dấu đèn vẫn chọn đèn; bấm chỗ trống thì bỏ chọn.
- Nút **Chọn trong SketchUp** chọn đúng đối tượng đó trong model SketchUp (bỏ phần đang chọn trước đó). Đang sửa bên trong một nhóm thì không đổi phần chọn, báo bấm Esc để ra ngoài rồi chọn lại. Đối tượng đã bị xóa thì báo không còn trong model.
- Mặt nằm thẳng trong model (không thuộc nhóm) không chọn được ở đây. Chọn bên SketchUp chưa tự hiện bên khung render (chỉ một chiều: khung render → SketchUp).
- Viền chọn không lẫn vào ảnh, ảnh 360° và video xuất ra; chuyển sang Chọn vật liệu thì ẩn viền.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_objects.rb` (tìm theo persistent_id, thông tin, chọn trong SketchUp, đang sửa bên trong nhóm, đối tượng không còn), `dev/test_render_export.rb` (đối tượng ngoài cùng ghi pid, bản lồng không ghi), `dev/test_render_ui.cjs` (bấm ghế trong InstancedMesh, viền, thông tin, chọn trong SketchUp, lỗi, bỏ chọn).

**0.20.0-beta.30 (hàng chờ render).** Thay đổi so với 0.20.0-beta.29.

- Nút **Hàng chờ** bên phải thanh trên (cạnh Ảnh / Video) như D5, mở bảng nổi bên phải khung render: danh sách việc (loại, cỡ, tên file, trạng thái Chờ / Đang xuất / Đã lưu / Lỗi / Đã hủy), nút **Chạy hàng chờ**, **Dừng**, **Xóa việc đã xong**, nút × bỏ từng việc.
- Bảng Ảnh, Ảnh 360°, Video có thêm nút **Thêm vào hàng chờ...**: hỏi nơi lưu ngay lúc thêm, giữ góc nhìn đang xem (video: các góc bay qua), cỡ và thiết lập lúc đó. Chạy thì xuất lần lượt, không hỏi lại nơi lưu; việc lỗi (ví dụ thư mục lưu đã bị xóa) ghi lỗi rồi chạy việc sau; Dừng hoặc Hủy thì dừng cả hàng chờ, việc chưa chạy vẫn chờ. Xong thì góc nhìn trả về như trước khi chạy và báo số việc đã lưu, số việc lỗi.
- Hàng chờ chỉ giữ trong lúc mở cửa sổ (đóng cửa sổ thì mất), chưa lưu vào model.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_output.rb` (chọn nơi lưu khi thêm việc, xuất theo nơi đã chọn không hỏi lại, thư mục mất, đường dẫn sai, đuôi sai), `dev/test_render_output.cjs` (tên việc, việc kế, tóm tắt), `dev/test_render_ui.cjs` (nút, thêm, chạy lần lượt đúng góc nhìn, lỗi một việc, Dừng giữa chừng).

**0.20.0-beta.29 (đèn dải).** Thay đổi so với 0.20.0-beta.28.

- **Đèn dải** như D5, cạnh đèn điểm, rọi, mảng: dải sáng mảnh (rộng 2 cm) để làm LED hắt trần, hắt tủ, khe sáng. Thêm bằng nút trên thanh hoặc phím **4** rồi bấm lên một mặt trong khung render, hoặc bằng công cụ **Đặt đèn** trong SketchUp (gõ **4** rồi Enter). Chỉnh **Dài** 0,1 đến 20 m, công suất (mặc định 1.000 lm), nhiệt độ màu, bật / tắt, xóa như các đèn khác.
- Đèn dải là component `VGD Đèn dải` (thanh mảnh có mũi tên chỉ hướng chiếu), dời, chép, xóa trong SketchUp được; Ctrl+Z được. Khung render vẽ bằng đèn mảng của three.js (rộng = dài, cao = 2 cm), độ sáng tính theo công suất chia diện tích.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_lights.cjs` và `dev/test_render_lights.rb` (bộ mẫu chung có đèn dải), `dev/test_light_tool.rb` (phím 4), `dev/test_render_ui.cjs` (thêm, chọn, sửa độ dài, phím 4).

**0.20.0-beta.28 (video Render dùng chung ffmpeg của Sơ đồ).** Thay đổi so với 0.20.0-beta.27.

- **Xuất video MP4** ở khung Render: khi trình duyệt của SketchUp không mã hóa được H.264 (SketchUp 2022, 2023 không có WebCodecs, hoặc cỡ / số khung / giây bị từ chối, hoặc bộ mã hóa báo lỗi giữa chừng), plugin không báo lỗi nữa mà vẽ từng khung, gửi sang SketchUp và ghép bằng **ffmpeg đi kèm của video Sơ đồ** (bộ mã hóa H.264 của Windows / macOS). Không thêm file ffmpeg nào, bộ cài không lớn thêm. File về đúng nơi đã chọn; Hủy dừng ghép và xóa file tạm.
- Chỉ báo "không mã hóa được video H.264" khi máy không có cả hai đường (ví dụ Linux, hoặc bộ cài thiếu ffmpeg).
- Chưa xác minh trong SketchUp thật (nhất là SketchUp 2022 / 2023 trên Windows); test giao diện chỉ chạy trên CI.
- Test: `dev/test_mp4.rb` thêm quy trình ghép của Render (nơi lưu, trả lời riêng, Hủy, lỗi ffmpeg); `dev/test_render_output.rb` thêm chuyển file có sẵn về nơi lưu; `dev/test_render_ui.cjs` thêm video khi không có H.264 mà có ffmpeg (đủ khung PNG theo thứ tự, ghép một lần, báo lỗi).

**0.20.0-beta.27 (sửa lỗi beta.26: ô số trống, khung render bị bóp khi cửa sổ hẹp).** Thay đổi so với 0.20.0-beta.26.

- Tab **Môi trường**, **Hiệu ứng** và bảng **Camera**: ô số hiện giá trị ngay khi mở cửa sổ (trước đây để trống tới khi SketchUp gửi thiết lập môi trường).
- **Thư viện** (phím M) nay nổi trên khung render ở cạnh trái như D5, không chiếm chỗ nữa: cửa sổ 1200 px mở đủ cột trái, thư viện, cột phải thì khung render vẫn rộng khoảng 700 px (beta.26 còn khoảng 400 px). Nút Chọn vật liệu / Chọn đối tượng và bảng thông số dời sang phải thư viện khi thư viện mở.
- Không đổi bố cục D5 khác, giữ nút **Ghi vào vật liệu SketchUp**. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` thêm kiểm tra ô số không trống trước khi Ruby trả lời và độ rộng khung render ở cửa sổ 1200 px (ít nhất 600 px, thư viện không che nút chọn và bảng thông số).

**0.20.0-beta.26 (sắp lại giao diện Render theo bố cục D5, sửa icon Đặt đèn).** Thay đổi so với 0.20.0-beta.25.

- Giao diện Render xếp như D5 (chỉ bố cục và phím tắt, không dùng logo, icon hay màu của D5): **thanh trên** có Menu (Theo góc SketchUp, Thông số, ẩn / hiện cột), Nhập model, LiveSync, Thư viện, nút thêm đèn, Rải; bên phải **Ảnh** và **Video**. **Cột trái**: Góc nhìn (Scene SketchUp, góc đã lưu) ở trên, Đèn và Vùng rải ở dưới. **Cột phải**: tab Môi trường, Hiệu ứng, **Thuộc tính** (tự mở khi chọn vật liệu, đèn, vùng rải).
- **Nút trên khung**: góc trái Chọn vật liệu / Chọn đối tượng (hiện dấu đèn, bấm chọn đèn); góc phải bảng nổi **Camera** (ống kính, phơi sáng, độ sâu trường ảnh), **Hiển thị** (mức Thấp / Vừa / Cao giữ nguyên), **Điều hướng** (Tự do / Đi bộ, Vừa khung, Góc SketchUp, tốc độ). Bấm ra ngoài thì đóng.
- **Thư viện** thành cột riêng (vật liệu, HDRI, mô hình). Bấm **Ảnh** / **Video** mở bảng xuất dưới khung; Video có dải các góc nhìn theo thứ tự, bấm để nhảy tới góc đó.
- Phím tắt như D5: **Shift + H** ẩn / hiện nút trên khung, **~** ẩn / hiện cột phải, **M** thư viện, **1 / 2 / 3** thêm đèn điểm / rọi / mảng (bấm lại để thôi).
- Giữ nút **Ghi vào vật liệu SketchUp** (theo lời anh: dùng để áp vật liệu từ thư viện online vào SketchUp).
- Icon **Đặt đèn** sửa theo quy tắc icon VGD (nét nhấn vẽ trước nét chính, cỡ tương đương 17, chân đèn không chạm bóng đèn); thêm vào bảng xem icon chung.
- Chưa có so với D5: đèn dải, hàng chờ render, mục yêu thích trong thư viện, chọn đối tượng SketchUp khác ngoài đèn. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test: `dev/test_render_ui.cjs` sửa theo bố cục mới, thêm phần bố cục, bảng nổi, Menu, phím tắt, dải góc video; `dev/shot_render_ui.cjs` chụp 12 màn hình, mỗi màn hình sáng và tối, độ nét gấp đôi.

**0.20.0-beta.25 (rải mô hình trên vùng, giai đoạn 6 phần 2).** Thay đổi so với 0.20.0-beta.24.

- Tab **Mô hình** thêm mục **Rải trên vùng**: chọn trong SketchUp một nhóm (hoặc component) có mặt, ví dụ nhóm bãi cỏ, rồi bấm **Tạo vùng rải từ nhóm đang chọn**. Chọn vùng trong danh sách, bấm **Rải** ở mô hình thư viện để thêm (tối đa 6 loại một vùng, tải xong mới thêm), **Bỏ** để bớt.
- Chỉnh **mật độ** (0,05 đến 20 mô hình / m²), **cỡ nhỏ nhất / lớn nhất** (20 đến 300 % cỡ thật), **xoay ngẫu nhiên** quanh trục đứng, **Đổi kiểu rải** (rải lại chỗ khác, cùng mật độ); **Bỏ vùng rải** giữ nguyên nhóm.
- Rải trên các mặt nằm ngang của nhóm (nghiêng dưới khoảng 60°), đều theo diện tích, cùng thiết lập thì luôn ra cùng chỗ. Khung render vẽ chung (instancing), tối đa 10.000 mô hình một vùng. SketchUp chỉ lưu thiết lập trong thuộc tính của nhóm (`VGD_RenderScatter`), không thêm hình; mỗi lần sửa là một thao tác, Ctrl+Z được.
- Giới hạn: Ctrl+Z thiết lập vùng rải trong SketchUp có thể chưa hiện trong khung render tới lần đổi model kế tiếp. Mặt dốc hơn khoảng 60° không được rải. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: `dev/test_render_scatter.cjs` (cách rải, giới hạn, dữ liệu chung `dev/render_scatter_cases.json`), `dev/test_render_scatter.rb` (tạo, sửa, bỏ vùng, chọn sai, xuất node, callback); phần Vùng rải trong `dev/test_render_ui.cjs`.

**0.20.0-beta.24 (thư viện mô hình glTF, giai đoạn 6 phần 1).** Thay đổi so với 0.20.0-beta.23.

- Tab **Mô hình** mới: tìm mô hình CC0 trên Poly Haven (bàn ghế, cây chậu, đồ trang trí...), bấm **Đặt** rồi bấm lên một mặt trong khung render, hoặc kéo thả từ danh sách vào khung. Mô hình tải một lần, lưu trên máy (cùng thư mục với vật liệu thư viện), lần sau không tải lại.
- Trong SketchUp chỉ đặt một **hộp thay thế** nhẹ (6 mặt, đúng cỡ mô hình, gốc ở giữa đáy), tên định nghĩa `VGD Mô hình: <tên>`. Dời, xoay, chép, xóa hộp như component thường; khung render vẽ mô hình thật đúng chỗ hộp. Thêm mô hình là một thao tác, Ctrl+Z được.
- Mô hình chưa tải xong (hoặc tải lỗi) thì khung render vẽ khung hộp xám tại chỗ đó.
- Giới hạn: địa chỉ và dạng dữ liệu mô hình của Poly Haven theo tài liệu công khai, chưa thử với máy chủ thật (máy build bị chặn mạng). Mô hình glTF 1k, tối đa 64 file, 120 MB. Bấm lên mô hình thật trong khung không chọn được vật liệu của nó. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: `dev/test_render_assets.rb` (đọc file mô hình, cache, file .gltf tự chứa, đặt hộp, xuất node mô hình, callback); phần Mô hình thư viện trong `dev/test_render_ui.cjs`.
- Sửa test giao diện video (từ beta.22): đặt Tỉ lệ 16:9 trước khi xuất, vì cỡ video theo mục Tỉ lệ như ảnh (Theo khung thì theo khung xem). Mã plugin không đổi.

**0.20.0-beta.23 (ảnh 360°, giai đoạn 5 phần 4).** Thay đổi so với 0.20.0-beta.22.

- Tab **Xuất** thêm mục **Ảnh 360°**: ảnh toàn cảnh 2:1 (equirectangular) quanh vị trí máy ảnh, cỡ theo mục Cỡ ảnh (Full HD 1920 × 960 tới 8K 7680 × 3840), PNG hoặc JPG theo mục Định dạng. Giữa ảnh là hướng đang nhìn, trên cùng là đỉnh trời. Mở được bằng trình xem ảnh 360° thông thường.
- Cách dựng: chụp 6 mặt khối lập phương quanh máy ảnh (mỗi mặt tới 2048 điểm ảnh, giữ dải sáng HDR), rồi trải ra từng mảnh với cùng tông màu như khung xem. Tên file mặc định đuôi `-360`.
- Giới hạn: ảnh 360° không kèm hậu kỳ (AO, bloom, phản chiếu SSR, DOF, tối viền, chỉnh màu) và không khử răng cưa cộng dồn; ở 8K mỗi mặt chỉ 2048 nên hơi mềm hơn ảnh thường. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: cỡ ảnh 360° và cạnh mặt khối trong `dev/test_render_output.cjs`; hộp lưu ảnh 360° trong `dev/test_render_output.rb`; phần Ảnh 360° trong `dev/test_render_ui.cjs` (mép trái nối mép phải, đỉnh trời một màu, từng mảnh giống một mảnh).

**0.20.0-beta.22 (video MP4 từ Render, giai đoạn 5 phần 3).** Thay đổi so với 0.20.0-beta.21.

- Tab **Xuất** thêm mục **Video MP4**: **Bay qua** góc nhìn đã lưu (tab Góc nhìn) hoặc Scene SketchUp có lưu camera, theo thứ tự trong danh sách; **Cỡ video** 720p, 1080p, 4K (tỉ lệ theo mục Tỉ lệ khung, cạnh chẵn); **Khung / giây** 24, 30, 60; **Giây mỗi đoạn** 2 đến 12. Ghi rõ số giây, số khung; cần ít nhất 2 góc.
- **Xuất video MP4...** dò bộ mã hóa H.264 của máy trước, rồi hỏi nơi lưu, vẽ từng khung với đủ hậu kỳ và khử răng cưa như ảnh (mục Khử răng cưa áp dụng cho cả video), mã hóa H.264 bằng WebCodecs và ghép MP4 trong cửa sổ (dùng chung bộ ghép của Sơ đồ lắp ráp). Camera chậm dần khi tới mỗi góc, nhanh dần khi rời đi. Xong thì khung xem về góc trước khi xuất.
- Giới hạn: SketchUp 2022, 2023 (không có WebCodecs) chưa xuất được video Render (báo rõ, không có đường dùng ffmpeg như Sơ đồ); góc 2 điểm tụ theo chế độ đang bật, không theo từng góc đã lưu. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: cỡ video, tốc độ bit, đường bay trong `dev/test_render_output.cjs`; hộp lưu video trong `dev/test_render_output.rb`; phần Video MP4 trong `dev/test_render_ui.cjs` (ffprobe đọc lại file trên CI).

**0.20.0-beta.21 (ảnh kênh, giai đoạn 5 phần 2).** Thay đổi so với 0.20.0-beta.20.

- Tab **Xuất** thêm mục **Ảnh kênh (để hậu kỳ)**, bốn nút gạt, mặc định tắt, nhớ cho lần sau: **Độ sâu** (trắng gần, đen xa theo khoảng của model), **Vùng vật liệu** (mỗi vật liệu một màu phẳng), **Vùng đối tượng** (mỗi group, component ngoài cùng một màu phẳng), **Che khuất (AO)** (ảnh xám, nhân lên ảnh chính).
- Bấm **Xuất ảnh...** vẽ ảnh chính rồi từng ảnh kênh cùng cỡ, cùng góc; lưu PNG cạnh file chính, tên thêm đuôi `-do-sau`, `-vat-lieu`, `-doi-tuong`, `-ao`. Ảnh vùng không khử răng cưa (màu phẳng để chọn vùng bằng Magic Wand); màu cố định theo vật liệu và thứ tự đối tượng nên xuất lại ra cùng màu.
- Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: kênh và màu vùng trong `dev/test_render_output.cjs`; phần Ảnh kênh trong `dev/test_render_ui.cjs`.

**0.20.0-beta.20 (xuất ảnh lớn, giai đoạn 5 phần 1).** Thay đổi so với 0.20.0-beta.19.

- Cột phải chế độ Render thêm tab **Xuất**: chọn cỡ ảnh (Full HD 1920, 2K 2560, 4K 3840, 6K 5760, 8K 7680 điểm ảnh cạnh dài), tỉ lệ (theo khung đang thấy, 16:9, 3:2, 4:3, 1:1, 9:16), số khung khử răng cưa (1, 4, 8, 16), định dạng PNG hoặc JPG; nhớ lựa chọn cho lần sau.
- **Xuất ảnh...** hỏi nơi lưu rồi vẽ ảnh từng mảnh tối đa 2048 điểm ảnh (mảnh có lề để hậu kỳ như bloom, AO không lộ đường ghép), mỗi mảnh vẽ nhiều lần lệch dưới một điểm ảnh rồi lấy trung bình để khử răng cưa; giữ hậu kỳ, 2 điểm tụ, DOF, tối viền đúng như khung xem. Thanh tiến độ, nút Hủy (không để lại file dở).
- Ruby nhận ảnh từng phần 1 MB, ghi file tạm rồi mới đổi tên; báo lỗi rõ khi không ghi được.
- Giới hạn: tỏa sáng (bloom) và độ nét tính theo điểm ảnh nên ở ảnh 8K trông nhỏ hơn khung xem; đang xuất mà model đổi (LiveSync) có thể lẫn hai trạng thái. Chưa xác minh trong SketchUp thật; test giao diện chỉ chạy trên CI.
- Test thêm: `dev/test_render_output.rb`, `dev/test_render_output.cjs`; phần Xuất ảnh trong `dev/test_render_ui.cjs`.

**0.20.0-beta.19 (chỉnh màu, giai đoạn 4 phần 4).** Thay đổi so với 0.20.0-beta.18.

- Tab **Hậu kỳ** thêm **Chỉnh màu**: **Tương phản**, **Bão hòa** (-1 là đen trắng), **Nhiệt độ màu** (âm: lạnh, ngả xanh; dương: ấm, ngả vàng), **Độ nét**. Cả bốn mặc định 0 (giữ nguyên); khác 0 là chạy, không cần công tắc. Nút **Về mặc định** đưa cả bốn về 0.
- Chỉnh màu làm trên màu đã ra màn hình (sau tông màu ACES), trước tối viền và khử răng cưa. Lưu vào model cùng thiết lập Môi trường; mức chất lượng Thấp không chạy.
- Test thêm: giới hạn chỉnh màu trong `dev/test_render_env.cjs`, `dev/test_render_env.rb`; phần Chỉnh màu trong `dev/test_render_ui.cjs`.
- Sửa: tắt hết hiệu ứng thì các lượt hậu kỳ đã tạo cũng được ghi là tắt (trước đây vẫn ghi bật dù không chạy; không ảnh hưởng hình).
- **Chưa xác minh:** màu sau chỉnh chỉ kiểm tra là có chạy và ra hình, chưa so mắt trên màn hình thật.

**0.20.0-beta.18 (độ sâu trường ảnh và tối viền, giai đoạn 4 phần 3).** Thay đổi so với 0.20.0-beta.17.

- Tab **Hậu kỳ** thêm **Độ sâu trường ảnh (DOF)**: chỉ vùng ở khoảng lấy nét rõ, gần hơn hay xa hơn thì nhòe như ảnh chụp. Chỉnh **Lấy nét** 0,2 đến 200 m và **Độ nhòe**; nút **Lấy nét giữa khung** đặt khoảng lấy nét bằng khoảng tới vật ở giữa khung.
- **Tối viền (vignette)**: bốn góc tối dần; chỉnh **Độ tối**, **Độ lan**.
- Cả hai mặc định tắt, lưu vào model cùng thiết lập Môi trường; mức chất lượng Thấp không chạy.
- three.js gom thêm `BokehPass`, `ShaderPass`, `VignetteShader` (vẫn r187). Thứ tự các lượt hậu kỳ cố định: cảnh (hoặc SSR), AO, DOF, bloom, màu ra màn hình, tối viền, SMAA.
- Test thêm: giới hạn DOF / tối viền trong `dev/test_render_env.cjs`, `dev/test_render_env.rb`; phần DOF, tối viền trong `dev/test_render_ui.cjs`. Test giao diện phần ảnh HDRI chờ ảnh đọc xong thay vì chờ cứng 0,5 giây (máy CI chậm báo lỗi ở beta.16, beta.17).
- **Chưa xác minh:** độ nhòe là cách làm nhanh (nhòe theo khoảng cách tới chỗ nét, không mô phỏng ống kính thật), mép vật nét đứng trước nền nhòe có thể bị viền; chỉ thử trong Chromium không card đồ họa.

**0.20.0-beta.17 (phản chiếu màn hình và khử răng cưa cao, giai đoạn 4 phần 2).** Thay đổi so với 0.20.0-beta.16.

- Tab **Hậu kỳ** thêm **Phản chiếu màn hình (SSR)**: sàn bóng, kính, kim loại phản chiếu rõ những vật đang thấy trên màn hình. Chỉ mặt có độ nhám dưới 0,4 hoặc kim loại hơn 0,5 mới phản chiếu (chỉnh ở tab Vật liệu). Chỉnh **Độ rõ**, **Tầm** 0,5 đến 50 m, **Độ dày**. Mặc định tắt vì nặng máy.
- **Khử răng cưa Cao** (SMAA): làm mịn thêm cạnh xiên, cạnh mảnh sau mọi hiệu ứng. Mặc định tắt.
- Lưu vào model cùng thiết lập Môi trường. Mức chất lượng Thấp không chạy hai mục này.
- **AO nay mặc định tắt** (beta.16 mặc định bật): hậu kỳ làm mỗi khung hình chậm hơn rõ trên máy không mạnh, nên để người dùng tự bật ở tab Hậu kỳ. Model đã lưu AO bật thì vẫn bật.
- three.js gom thêm `SSRPass`, `SMAAPass` (vẫn r187).
- Test thêm: giới hạn SSR / SMAA trong `dev/test_render_env.cjs`, `dev/test_render_env.rb`; phần SSR, SMAA trong `dev/test_render_ui.cjs`.
- **Chưa xác minh:** độ đẹp của phản chiếu (lỗ hổng ở mép màn hình, vật bị che) và tốc độ chỉ thử trong Chromium không card đồ họa. Phản chiếu chỉ có vật đang thấy trên màn hình, đó là giới hạn của cách làm này, không phải lỗi.

**0.20.0-beta.16 (hậu kỳ: AO và tỏa sáng, giai đoạn 4 phần 1).** Thay đổi so với 0.20.0-beta.15.

- Tab mới **Hậu kỳ** ở cột phải. **Che khuất môi trường (AO)**: góc tường, khe tủ, chân đồ đạc tối hơn cho khối rõ hơn; **mặc định bật**, chỉnh **Độ đậm** 0 đến 1 và **Tầm** 0,05 đến 2 m.
- **Tỏa sáng (bloom)**: đèn, nắng chói, chỗ phản chiếu rất sáng tỏa quầng ra xung quanh; mặc định tắt, chỉnh **Độ mạnh**, **Ngưỡng**, **Độ lan**.
- Thiết lập lưu vào model cùng thiết lập Môi trường (Ctrl+Z được). Mức chất lượng **Thấp** không chạy hậu kỳ (nhẹ máy); tắt cả hai hiệu ứng thì khung render vẽ như beta.15.
- Khi chạy hậu kỳ vẫn khử răng cưa 4 mẫu như trước. three.js gom thêm `EffectComposer`, `RenderPass`, `GTAOPass`, `UnrealBloomPass`, `OutputPass` (vẫn r187).
- Test thêm: giới hạn AO / bloom trong `dev/test_render_env.cjs` và `dev/test_render_env.rb` (dữ liệu chung `dev/render_env_cases.json`), `effects` của mức chất lượng trong `dev/test_render_views.cjs`, phần Hậu kỳ trong `dev/test_render_ui.cjs`.
- **Chưa xác minh:** độ đẹp và tốc độ khi bật hậu kỳ chỉ kiểm tra trong Chromium không card đồ họa; trên máy thật có thể cần giảm tầm AO nếu thấy chậm.

**0.20.0-beta.15 (công cụ Đặt đèn trong SketchUp, giai đoạn 3 phần 4).** Thay đổi so với 0.20.0-beta.14.

- Nút mới **Đặt đèn** trên toolbar VGD RND và trong menu Extensions → VGD → VGD Render: bấm lên một mặt trong khung nhìn SketchUp để thêm đèn tại đó, chiếu ra phía mặt đang thấy (bấm lên trần từ dưới thì chiếu xuống). Rê chuột có vạch cam xem trước hướng chiếu.
- Đổi loại đèn: gõ **1** (đèn điểm), **2** (đèn rọi), **3** (đèn mảng) rồi Enter; loại vừa dùng được nhớ cho lần sau (mặc định đèn rọi). Esc để thoát.
- Khung Render đang mở thì hiện ngay đèn vừa đặt và chọn nó để chỉnh trong tab **Đèn**. Tab Đèn có nút **Đặt trong SketchUp** bật công cụ với loại đèn vừa chọn.
- Mỗi lần đặt là một thao tác Ctrl+Z được (cùng cách lưu với beta.14).
- Test thêm: `dev/test_light_tool.rb` (loại đèn, pháp tuyến trong component, phía máy ảnh, đặt, báo khung Render), nút mới trong `dev/test_reload.rb` và `dev/test_render_ui.cjs`.
- **Chưa xác minh:** công cụ chỉ chạy bằng SketchUp giả lập; con trỏ, vạch xem trước, ô Measurements chưa thử trong SketchUp thật. Component bị co giãn không đều thì hướng chiếu có thể lệch một chút.

**0.20.0-beta.14 (đèn điểm, đèn rọi, đèn mảng, giai đoạn 3 phần 3).** Thay đổi so với 0.20.0-beta.13.

- Tab mới **Đèn** ở cột phải: bấm **Đèn điểm**, **Đèn rọi** hoặc **Đèn mảng** rồi bấm lên một mặt trong khung render (Esc để thôi). Đèn đặt sát mặt đó và chiếu ra theo pháp tuyến (bấm lên trần thì chiếu xuống); đèn điểm cách mặt 25 cm.
- Mỗi đèn là một component (`VGD Đèn điểm`, `VGD Đèn rọi`, `VGD Đèn mảng`) có hình đánh dấu nhỏ để thấy trong SketchUp; dời, xoay, chép, xóa trong SketchUp thì khung render theo (LiveSync). Ẩn component hay tag của nó thì đèn tắt.
- Chỉnh đèn đang chọn (bấm trong danh sách hoặc bấm dấu đèn trên khung): **Bật**, **Công suất** 0 đến 20.000 lm, **Nhiệt độ màu** 1500 đến 12.000 K; đèn rọi có **Góc chiếu** 5 đến 170° và **Độ mềm**; đèn mảng có **Rộng**, **Cao** (m). **Xóa đèn** xóa component. Mọi lần thêm, sửa, xóa là một thao tác Ctrl+Z được.
- Đèn rọi đổ bóng ở mức chất lượng Vừa / Cao (tối đa 4 đèn rọi); khung render bật tối đa 32 đèn.
- three.js gom thêm `RectAreaLightUniformsLib` cho đèn mảng (vẫn r187).
- Test thêm: `dev/test_render_lights.cjs`, `dev/test_render_lights.rb` (làm sạch theo dữ liệu chung `dev/render_lights_cases.json`, đặt đèn, sửa, xóa, xuất node đèn, callback), phần Đèn trong `dev/test_render_ui.cjs`.
- **Chưa xác minh:** độ sáng thực tế theo lm (hệ số `LIGHT_SCALE` 0,05) và màu đèn chỉ kiểm tra bằng số trong Chromium; đặt đèn, dời đèn trong SketchUp thật chưa thử.

**0.20.0-beta.13 (bầu trời, ảnh HDRI và sương mù, giai đoạn 3 phần 2).** Thay đổi so với 0.20.0-beta.12.

- Tab **Môi trường** có thêm thẻ **Bầu trời**: chọn **Phòng chụp** (như trước), **Trời quang**, **Chiều tà**, **U ám** (bầu trời vật lý theo hướng mặt trời, làm nền, ánh sáng nền và phản chiếu) hoặc **Ảnh HDRI**.
  - Chiều tà khi mặt trời còn cao: tự chuyển mặt trời sang **Tự chỉnh**, giờ lúc mặt trời xuống thấp của ngày đang thấy.
  - U ám: nắng rất yếu, bóng mềm, trời sáng đều.
  - **Ảnh HDRI**: **Chọn file...** (.hdr dạng Radiance) hoặc thư viện **Poly Haven (CC0)**: gõ từ khóa, **Tìm**, bấm **Dùng** để tải bản 1K về máy (lần sau lấy từ máy). Ảnh làm nền, ánh sáng nền và phản chiếu; **Xoay** quanh trục đứng, **Độ sáng** 0 đến 3; nắng vẫn theo mặt trời.
  - **Làm nền** tắt thì nền màu trơn, vẫn giữ ánh sáng của bầu trời.
- Thẻ **Sương mù**: bật / tắt, **Tầm nhìn** 5 đến 5000 m (xa hơn thì vật gần như chìm hẳn); màu sương theo bầu trời, tối dần ban đêm.
- Lưu vào model: thiết lập ở `VGD_Render` / `render_env`, ảnh HDRI ở mục `VGD_RenderEnvImages` (chỉ giữ ảnh đang dùng), cùng một thao tác Ctrl+Z được.
- three.js gom thêm `Sky` và `HDRLoader` (vẫn r187, vẫn chạy không cần mạng).
- Test thêm: bầu trời, sương mù trong `dev/test_render_env.cjs` / `dev/test_render_env.rb` (ghi, đổi, xóa ảnh HDRI; nhận ảnh từ giao diện, gửi lại), HDRI Poly Haven trong `dev/test_render_library.rb`, phần Bầu trời và Sương mù trong `dev/test_render_ui.cjs`.
- **Chưa xác minh:** thư viện HDRI chưa gọi thử máy chủ Poly Haven thật (máy dựng bị chặn mạng); màu trời, độ sáng HDRI và sương chỉ kiểm tra bằng số trong Chromium, chưa nhìn trong SketchUp thật.

**0.20.0-beta.12 (mặt trời theo ngày giờ và vị trí, giai đoạn 3 phần 1).** Thay đổi so với 0.20.0-beta.11.

- Tab mới **Môi trường** ở cột phải của Render, thẻ **Mặt trời**:
  - **Theo SketchUp** (mặc định): mặt trời theo ngày giờ trong cửa sổ Shadows của SketchUp; đổi giờ trong SketchUp thì khung render đổi theo sau khoảng 0,2 giây.
  - **Tự chỉnh**: kéo **Tháng**, **Ngày**, **Giờ** (bước 15 phút, gõ được `15:30`) chỉ cho khung render, không đổi Shadows của SketchUp; kéo thanh trượt khi đang Theo SketchUp thì bắt đầu từ ngày giờ đang thấy. **Độ sáng** nhân độ mạnh của nắng (0 đến 5).
  - Vị trí lấy từ **Window > Model Info > Geo-location** (vĩ độ, kinh độ, múi giờ, hướng Bắc). Model chưa đặt vị trí thì bảng nói rõ và dùng vị trí mặc định của SketchUp.
  - Nắng vàng cam khi mặt trời thấp, trắng khi cao; ánh sáng nền và phản chiếu yếu dần lúc chạng vạng; mặt trời lặn thì tắt nắng. Bảng hiện độ cao, hướng (8 hướng) của mặt trời.
  - Lưu vào model (mục `VGD_Render`, khóa `render_env`), mỗi lần chỉnh xong là một thao tác Ctrl+Z được.
- Sửa lỗi: cấu kiện giống nhau vẽ chung (instancing) không đổ bóng và không nhận bóng.
- Mới: `anim/render_env.js`, `core/render_env.rb`. Test mới `dev/test_render_env.cjs`, `dev/test_render_env.rb` (dữ liệu chung `dev/render_env_cases.json`) và phần Môi trường trong `dev/test_render_ui.cjs`.
- **Chưa xác minh:** chiều của hướng Bắc (NorthAngle) và cách đọc giờ ShadowTime theo giờ tại chỗ lấy theo tài liệu SketchUp, chưa so trong SketchUp thật; vị trí mặt trời tính theo công thức NOAA (sai dưới 1°).

**0.20.0-beta.11 (sửa màu nền ảnh nhỏ của thư viện).** Thay đổi so với 0.20.0-beta.10.

- Nền ô ảnh nhỏ trong thư viện vật liệu dùng màu của theme (beta.10 có một mã màu cứng, test giao diện trên CI báo lỗi). Không đổi tính năng.

**0.20.0-beta.10 (thư viện vật liệu CC0, giai đoạn 2 phần 4).** Thay đổi so với 0.20.0-beta.9.

- Tab Vật liệu có thẻ **Thư viện vật liệu (CC0, miễn phí)**: chọn nguồn **Poly Haven** hoặc **ambientCG**, gõ từ khóa (tiếng Anh, vd. wood, brick), bấm **Tìm**; mỗi kết quả có ảnh nhỏ, tên và nút **Gán**; **Xem thêm** cho trang sau.
  - Bấm **Gán**: tải bộ ảnh PBR 1K (màu, Normal GL, độ nhám, AO, kim loại nếu có) rồi gán cho vật liệu đang chọn, nhận ô theo tên file như Chọn bộ ảnh. Ảnh lưu vào model như ảnh tự chọn (Ctrl+Z được).
  - Ảnh tải về lưu ở máy (`%APPDATA%\VGD\RenderLibrary` trên Windows, `~/.vgd/RenderLibrary` trên máy khác); gán lại cùng vật liệu thì lấy từ máy, không tải lại. Tải lỗi giữa chừng thì không lưu bộ dở.
  - Chỉ tải từ máy chủ của Poly Haven và ambientCG (địa chỉ khác bị từ chối). Tải bằng `Sketchup::Http` (không treo SketchUp), báo lỗi khi mất mạng hoặc máy chủ trả lỗi.
- Test mới `dev/test_render_library.rb` (đọc danh sách, lọc, phân trang, đọc zip, cache, Dialog tìm / tải / lỗi với mạng giả lập) và phần thư viện trong `dev/test_render_ui.cjs`.
- **Chưa kiểm với máy chủ thật:** máy làm bản này không vào được Poly Haven và ambientCG, cách đọc danh sách và file theo tài liệu API công khai, chưa thử gọi thật. Cần thử trong SketchUp thật có mạng.

**0.20.0-beta.9 (ghi ngược vào vật liệu SketchUp, giai đoạn 2 phần 3).** Thay đổi so với 0.20.0-beta.8.

- Nút **Ghi vào vật liệu SketchUp** trong tab Vật liệu (dưới Về như SketchUp): ghi màu đặt và ảnh màu của Render vào CHÍNH vật liệu SketchUp, để model SketchUp (và các plugin khác) cùng thấy. Chỉ bật khi thiết lập đã lưu và có màu đặt (không phải Theo SketchUp) hoặc ảnh màu.
  - Ảnh màu thành texture của vật liệu. Cỡ ô = cỡ texture SketchUp cũ (hoặc Cỡ ô chiếu hộp nếu vật liệu chưa có texture) nhân Cỡ ảnh; chiều dọc theo tỉ lệ ảnh. Màu đặt thành màu vật liệu (có texture thì SketchUp nhuộm màu lên ảnh).
  - Ghi xong, thiết lập Render bỏ màu, ảnh màu và trải ảnh đã ghi (nay theo SketchUp, không nhân đôi); ảnh Normal, độ nhám... giữ nguyên. **Xoay và dời ảnh không ghi được** vào vật liệu SketchUp (có báo).
  - Một thao tác **Ctrl+Z được** trong SketchUp (trả lại cả vật liệu SketchUp và thiết lập Render). Khung render gửi lại phần hình dùng vật liệu đó ngay, kể cả khi tắt LiveSync.
- Test mới trong `dev/test_render_materials.rb` (ghi texture, cỡ ô, màu, lỗi, Dialog) và `dev/test_render_ui.cjs` (nút Ghi).
- Test giao diện của beta.8 trên CI: 84 đạt, 1 lỗi ở chính test bấm chọn vật liệu (mẫu thử có nhiều mặt chưa gán vật liệu, các điểm bấm trúng mặt đó hoặc trúng khoảng trống; tính năng vẫn đúng: báo "Mặt này chưa gán vật liệu"). Đã sửa test: dò lưới tìm điểm trúng mặt có vật liệu rồi mới bấm, kiểm đúng vật liệu được chọn.
- Chưa thử trong SketchUp thật: cách SketchUp trải texture lên mặt trước đây không có texture có thể lệch hướng / gốc so với khung Render (cùng cỡ ô); màu nhuộm lên texture của SketchUp có thể khác cách Render nhân màu.

**0.20.0-beta.8 (ảnh PBR và trải ảnh, giai đoạn 2 phần 2).** Thay đổi so với 0.20.0-beta.7.

- **Ảnh vật liệu (PBR)** trong tab Vật liệu, nhóm **Ảnh vật liệu (PBR)**: 7 ô Màu, Normal, Độ nhám, Kim loại, AO, Phát sáng, Độ đục; mỗi ô có **Chọn** và **Bỏ**. Vật liệu chưa có mẫu thì gán ảnh là lấy mẫu Chung.
  - **Chọn bộ ảnh...** chọn nhiều ảnh một lần, tự nhận ô theo tên file kiểu Poly Haven, ambientCG, Quixel (`_diff`, `_color`, `_basecolor`, `_nor_gl`, `_normaldx`, `_rough`, `_metal`, `_ao`, `_emissive`, `_opacity`...). Ảnh gộp **ARM / ORM** gán cho AO, Độ nhám và Kim loại. Có cả Normal GL và DX thì lấy GL; ảnh không nhận ra (ảnh độ cao, displacement) thì bỏ qua và báo tên.
  - Mới gán ảnh Độ nhám / Kim loại thì thanh tương ứng về 1 (ảnh quyết định). Màu "Theo SketchUp" khi có ảnh màu thì không nhuộm ảnh. **Normal DirectX** có ô đánh dấu (đảo kênh xanh lá), thanh **Độ gồ Normal** 0 đến 5.
  - Ảnh thu về cạnh dài tối đa 2048 px (JPEG, giữ PNG khi có nền trong) và **lưu trong model** (mục `VGD_RenderImages`, mỗi ảnh một thuộc tính, ghi cùng thao tác lưu nên Ctrl+Z được); ảnh không còn vật liệu nào dùng thì tự xóa. Tối đa 300 ảnh, mỗi ảnh dưới 16 MB. Model có nhiều ảnh sẽ nặng thêm tương ứng.
- **Trải ảnh** (mẫu nào cũng có): **Cỡ ảnh** (x0,01 đến x100), **Xoay** (−180 đến 180 độ), **Dời ngang / dọc**. Mặt không có texture SketchUp có thêm **Cỡ ô** 10 đến 100.000 mm (mặc định 1.000 mm = 1 m, ảnh phủ phẳng theo hướng mặt như chiếu hộp).
- Test giao diện của beta.7 đã chạy trên CI: 74 đạt, 1 lỗi ở chính test (bấm giữa khung trúng mặt không có vật liệu); đã sửa test cho dò nhiều điểm.
- `dev/test_render_ui.cjs` có thêm phần ảnh PBR (chọn bộ ảnh, gửi ảnh, trải ảnh, nhận ảnh từ model) nhưng chưa chạy được ở máy dựng bản này (không có Chromium, để CI chạy); chưa thử trong SketchUp thật (nhất là cửa sổ chọn file của hộp thoại SketchUp và model nặng khi có nhiều ảnh).

**0.20.0-beta.7 (tab Vật liệu, giai đoạn 2 phần 1).** Thay đổi so với 0.20.0-beta.6.

- **Tab Vật liệu** ở cột phải khung Render (như bảng Material của D5):
  - **Chọn vật liệu:** bấm chuột trái lên vật thể trong khung render (bấm, không kéo) là mở tab Vật liệu và chọn vật liệu SketchUp của mặt đó; hoặc chọn trong danh sách **Vật liệu trong model** (ô màu, tên, mẫu đang dùng). Mặt chưa gán vật liệu thì báo.
  - **Mẫu vật liệu:** Theo SketchUp (chưa chỉnh), Chung (màu, độ nhám, kim loại, phản xạ, độ đục), Kính (độ trong, chiết suất, không đổ bóng đặc), Kim loại, Nước, Vải (ánh vải), Phát sáng (màu và độ sáng), Lá cây (ngưỡng cắt cho ảnh PNG có nền trong). Màu để "Theo SketchUp" thì dùng màu / texture của vật liệu SketchUp.
  - Kéo thanh trượt là khung đổi ngay; nhả chuột thì lưu vào model (mục `VGD_Render`, khóa `render_materials`), mỗi lần lưu là một thao tác **Ctrl+Z được** trong SketchUp (Hoàn tác trong SketchUp thì bảng và khung đổi theo). **Về như SketchUp** bỏ thiết lập của vật liệu đó.
  - **Không sửa vật liệu SketchUp:** chỉ đổi cách vẽ trong khung Render. Tùy chọn ghi màu / texture ngược về vật liệu SketchUp để ở bản sau.
- Mới: `core/render_materials.rb`, `anim/render_materials.js`; vật liệu trong GLB mang khóa vật liệu SketchUp (`extras.vgd`). Test mới `dev/test_render_materials.rb`, `dev/test_render_materials.cjs` (dữ liệu chung `dev/render_material_cases.json`).
- Chưa có ở bản này (các bản sau của giai đoạn 2): ảnh PBR (normal, roughness, metal, AO, phát sáng, độ đục) và tự nhận bộ ảnh theo tên file, chỉnh UV (tỉ lệ, xoay, dời) và chiếu hộp, thư viện vật liệu miễn phí (Poly Haven, ambientCG).
- `dev/test_render_ui.cjs` có thêm phần tab Vật liệu nhưng chưa chạy được ở máy dựng bản này (không có Chromium, để CI chạy); chưa thử trong SketchUp thật.

**0.20.0-beta.6 (tab Góc nhìn và mức chất lượng, tiếp giai đoạn 1).** Thay đổi so với 0.20.0-beta.5.

- **Tab Góc nhìn** ở cột phải khung Render (cạnh tab Camera, nhớ tab đang mở):
  - **Scene của SketchUp:** danh sách Scene theo thứ tự trong model, bấm là khung render nhảy tới góc của Scene đó (góc mở đổi theo chiều dọc như Góc SketchUp, giữ kiểu phối cảnh đang chọn). Scene không lưu vị trí camera thì mờ. Thêm, xóa, đổi tên, cập nhật Scene trong SketchUp thì danh sách tự đổi (khoảng 0,3 giây sau, chỉ khi đang ở Render). Chỉ đọc: không tạo, không sửa Scene của SketchUp.
  - **Góc nhìn đã lưu:** nút **Lưu góc nhìn hiện tại** lưu vị trí, hướng, góc nhìn và 2 điểm tụ của khung render (tên tự đặt "Góc nhìn N"). Mỗi góc có **Cập nhật** (thay bằng góc đang xem, giữ tên), **Đổi tên** (Enter lưu, Esc bỏ), **Xóa**; bấm tên là nhảy tới. Lưu vào model (mục `VGD_Render`, khóa `render_views`), mỗi lần lưu / đổi tên / xóa là một thao tác **Ctrl+Z được** trong SketchUp. Tối đa 200 góc, tên tối đa 60 ký tự. Model mở bằng bản cũ hơn thì bỏ qua dữ liệu này.
- **Mức chất lượng Thấp / Vừa / Cao** trên thanh công cụ Render (nhớ cho lần sau, mặc định **Cao** = như beta.5). Thấp: độ phân giải 0,75, tắt bóng đổ. Vừa: độ phân giải thường, bóng 2048. Cao: độ phân giải tới 2 lần, bóng 4096, vân vật liệu nhìn nghiêng nét nhất. Bảng Thông số có dòng Chất lượng. Từ 0.20.0-beta.37 khung bóng mặt trời ôm sát model theo hướng nắng (bóng rõ hơn), viền bóng mềm theo mét; mức Cao lọc viền bóng 16 điểm (mịn), mức Vừa giữ 5 điểm như cũ.
- Mới: `core/render_views.rb`, `anim/render_views.js`, `anim/render_quality.js`; LiveSync theo dõi thêm danh sách Scene (`PagesObserver`). Test mới `dev/test_render_views.rb`, `dev/test_render_views.cjs`.
- `dev/test_render_ui.cjs` có thêm phần tab Góc nhìn và chất lượng nhưng chưa chạy được ở máy dựng bản này (không có Chromium); chưa thử trong SketchUp thật (nhất là báo khi bấm Update Scene).

**0.20.0-beta.5 (bộ icon và logo theo bộ icon chung VGD).** Thay đổi so với 0.20.0-beta.4.

- Vẽ lại 4 icon toolbar VGD RND (VGD Render, Đồng bộ sang Render, LiveSync, Đồng bộ góc nhìn) theo quy tắc trong `shared/VGD_ICON_SYSTEM_RULES.md` (nét 1,0, không tô, cỡ và canh giữa chuẩn), tham khảo ý hình Material Symbols của Google. Bộ SVG đã thêm vào `shared/VGD_ICON_SYSTEM_PREVIEW.html` (nhóm VGD RENDER). Icon mới chỉ hiện sau khi mở lại SketchUp.
- Thanh tiêu đề cửa sổ có logo VGD (đổi theo nền sáng / tối) như VGD Scenes.
- Chưa có bản PDF cho SketchUp trên Mac (như các icon cũ của plugin). Chưa xem trong SketchUp thật.

**0.20.0-beta.4 (màn hình Render toàn cửa sổ như D5, điều hướng và Camera).** Thay đổi so với 0.20.0-beta.3.

- Mở cửa sổ là chế độ Render chiếm cả cửa sổ; Sơ đồ lắp ráp thành chế độ riêng (nút giữa thanh tiêu đề, nhớ lựa chọn). Bỏ nút Render nhỏ ở góc khung sơ đồ.
- Điều hướng Tự do / Đi bộ như D5 (`ui/render_camera.js`), cột phải tab Camera: 2 điểm tụ, FOV, phơi sáng, mặt cắt gần, tốc độ, tầm mắt, tốc độ chuột. Đang ở Render thì phím tắt của sơ đồ (Space, Ctrl + Z...) không chạy.
- **Kiểm tra tự động:** `dev/test_render_ui.cjs` 50, `dev/test_ui.cjs` (sơ đồ) 862, `dev/test_compat.cjs` 5. **Chưa xác minh trong SketchUp thật**; Đi bộ (bám sàn, tường chặn) chưa có test tự động với model có sàn trong khung Render.

**0.20.0-beta.3 (LiveSync, giai đoạn 1).** Thay đổi so với 0.20.0-beta.2.

- LiveSync như D5: theo dõi thay đổi trong model, chỉ gửi hình đã đổi. 3 nút mới trên toolbar VGD RND (Đồng bộ sang Render, LiveSync, Đồng bộ góc nhìn; biểu tượng mới, chờ duyệt) và trong menu VGD Render. Nút toolbar mới chỉ hiện sau khi mở lại SketchUp.
- **Kiểm tra tự động:** `dev/test_live_sync.rb` 28, `dev/test_render_export.rb` 37, `dev/test_render_ui.cjs` 35, `dev/test_reload.rb` 38. **Chưa xác minh trong SketchUp thật** (observer của SketchUp chỉ giả lập trong test); chưa đo tốc độ cập nhật trên model thật.

**0.20.0-beta.2 (đổi tên VGD Diagram thành VGD Render).** Thay đổi so với 0.20.0-beta.1.

- Tên extension **VGD Render**, toolbar **VGD RND** (biểu tượng mới), menu Extensions → VGD → VGD Render, file cài `VGD_Render_v<phiên bản>.rbz`, logo trong cửa sổ ghi Render. Phải gỡ VGD Diagram trước khi cài.
- Dữ liệu lưu trong model đổi sang mục `VGD_Render` / `VGD_RenderPhasing` (chủ dự án chọn đổi hẳn): model làm bằng Diagram không còn thứ tự lắp, timeline, scene, môi trường. Cỡ cửa sổ, thiết lập giao diện đã nhớ về mặc định.
- **Kiểm tra tự động:** toàn bộ test của plugin đạt như 0.20.0-beta.1. **Chưa xác minh trong SketchUp thật.**

**0.20.0-beta.1 (chế độ Render, three.js r187).** Thay đổi so với 0.19.0-beta.50.

- **Nâng three.js r150 lên r187** (bản gom `vendor/three.bundle.js` dịch cho Chromium 88 của SketchUp 2022 / 2023). Khung sơ đồ mặc định giữ y hệt hình cũ (so ảnh từng điểm ảnh: không khác). Khi bật vật liệu Môi trường (bóng, kim loại) và bóng mềm: vật liệu kim loại / bóng **sáng hơn một chút**, viền bóng mềm lọc hơi khác (khoảng 4% điểm ảnh khác).
- **Chế độ Render** (nút Render ở khung 3D, chỉ tải khi bật): đọc cả model thành GLB, gửi từng đoạn, instancing, UV cho mọi mặt, góc nhìn SketchUp, bảng thông số tốc độ.
- **Kiểm tra tự động:** `dev/test_render_export.rb` 29, `dev/test_render_ui.cjs` 23, `dev/test_compat.cjs` 4, `dev/test_ui.cjs` 862, `dev/test_reload.rb` 35. **Chưa xác minh trong SketchUp thật**, chưa đo tốc độ trên model thật.

**0.19.0-beta.50 (sửa lỗi từ lần thử trong SketchUp 2024).** Thay đổi so với 0.19.0-beta.49.

- **Lỗi:** hai nhóm giống nhau (ví dụ hai "Cánh"), mỗi nhóm có nhóm con riêng (Kính khác định nghĩa): cây chỉ lấy con của bản đầu, nên Kính của cánh thứ hai không được ghi số, CSV ghi Kính số lượng 1. **Sửa:** con của mọi bản được gom chung (Cánh × 2 → Kính × 2), Lưu chuyển động ghi số cho cả hai. Số lượng của con nay là tổng trong mọi bản cha (Tủ × 2, mỗi tủ 4 chân → Chân × 8).
- **Lỗi:** segment chưa có cấu kiện làm cột phải tràn ngang (ô Kiểu, "Đảo chiều" bị cắt). **Sửa:** lời nhắc "Chưa có cấu kiện..." xuống dòng.
- Gợi ý ở thanh trạng thái ghi đúng cách xoay: chuột phải hoặc chuột giữa (không phải chuột trái).
- Làm mới khi còn thay đổi chưa lưu: hiện đủ các thông báo cùng lúc, cảnh báo số thứ tự lệch không còn bị che.
- **Kiểm tra tự động:** `dev/test_tree.rb` 71, `dev/test_ui.cjs` 862 (test tràn cột phải lỗi khi bỏ phần sửa). **Chưa xác minh trong SketchUp thật.**

**0.19.0-beta.49 (bỏ giới hạn 15 nhãn khi Kiểm tra).** Thay đổi so với 0.19.0-beta.48.

- **Kiểm tra** không còn báo "Tổng quan có N nhãn (tối đa 15), nên xuất theo cụm" và "Bước k có N nhãn, nên tách bước". Ảnh xuất vẫn vẽ đủ mọi nhãn như trước.
- Cảnh báo "N nhóm chưa có thứ tự lắp" nay tính theo số đang hiện trên cây (theo timeline đang mở, kể cả vừa Đề xuất thứ tự mà chưa Lưu chuyển động), không theo số đã lưu trong model.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 860 (20 nhóm không còn cảnh báo nhãn; Đề xuất xong thì hết cảnh báo). **Chưa xác minh trong SketchUp thật.**

**0.19.0-beta.48 (bỏ giới hạn số tam giác).** Thay đổi so với 0.19.0-beta.47.

- Khung 3D trước đây chỉ đọc tối đa 1.000.000 tam giác; model lớn hơn thì các cấu kiện phía sau không có hình, không được đánh số nên **Đề xuất thứ tự** bỏ sót. Nay bỏ giới hạn: đọc hết mọi cấu kiện đang thấy, Đề xuất thứ tự gồm đủ.
- Lưu ý: model rất lớn (vài triệu tam giác) sẽ mở chậm hơn và tốn bộ nhớ hơn. Cấu kiện bị ẩn hoặc tag đang tắt vẫn không được đưa vào (như trước).
- **Kiểm tra tự động:** `dev/test_scene.rb` 40 (300 cấu kiện đọc đủ), `dev/test_scene_send.rb` 4, `dev/test_ui.cjs` 858. **Chưa xác minh trong SketchUp thật** với model của bạn.

**0.19.0-beta.47 (bóng mềm, bump, phát sáng).** Thay đổi so với 0.19.0-beta.46.

- **Bóng mềm** (công tắc dưới Đổ bóng, mặc định bật): bóng nét hơn (bản đồ bóng 4096) và viền mềm.
- **Bump (gồ ghề)**, như mục Normal của D5: thanh **Độ gồ ghề** (âm thì lõm); **Ảnh bump** chọn Tự tạo từ texture (dùng chính ảnh texture của vật liệu), Ảnh Normal (xanh tím) hoặc Ảnh đen trắng, nút **Chọn ảnh…**. Ảnh chọn được thu về tối đa 1024 px (JPEG) và **lưu trong model** (gửi file .skp đi máy khác vẫn còn). Vật liệu không có texture thì ảnh bọc kiểu hộp, ô **Cỡ ảnh (mm)** (mặc định 600).
- **Phát sáng** (như Emissive của D5): công tắc, màu, cường độ 0 đến 10. Mặt vật liệu tự sáng nhưng không chiếu sáng vật khác, chưa có quầng sáng (bloom).
- Nút **Lưu môi trường** dời lên đầu tab cho dễ thấy.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 858, `dev/test_phasing.rb` 34, `dev/test_reload.rb` 35. **Chưa xác minh trong SketchUp thật:** chọn ảnh bằng hộp chọn file trong hộp thoại SketchUp, độ đậm bump trên texture thật, lưu / mở lại model có ảnh bump, ảnh / video xuất.

**0.19.0-beta.46 (ánh sáng và vật liệu cơ bản).** Thay đổi so với 0.19.0-beta.45.

- Cột phải có tab mới **Môi trường** (như Environment của D5).
- **Ánh sáng:** Hướng mặt trời (0° đến 360°), Độ cao mặt trời (5° đến 90°), Độ sáng mặt trời và Ánh sáng nền (0 đến 2), nút gạt **Đổ bóng** (mặc định tắt; bóng rơi xuống mặt sàn ở đáy mô hình), nút **Ánh sáng mặc định**.
- **Vật liệu:** chọn một vật liệu SketchUp của mô hình theo tên, chỉnh **Màu** (vật liệu có ảnh texture thì nhuộm ảnh), **Độ bóng**, **Kim loại**, **Độ trong**; nút **Bỏ chỉnh vật liệu này**. Vật liệu đã chỉnh có chữ "(đã chỉnh)". Cần bật "Màu SketchUp" (có nút bật ngay trong tab).
- **Lưu môi trường** ghi vào model (khóa `environment`), không sửa vật liệu SketchUp; đóng hộp thoại khi chưa lưu thì được hỏi. Ảnh và video xuất dùng cùng ánh sáng, bóng và vật liệu.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 842 (độ sáng, hướng mặt trời, đổ bóng, vật liệu bóng / kim loại / màu / trong, lưu, nhận dữ liệu sai từ model), `dev/test_phasing.rb` 32, `dev/test_scene.rb` 40, `dev/test_reload.rb` 35. **Chưa xác minh trong SketchUp thật:** đổ bóng và vật liệu bóng trên máy yếu (có thể chậm), ảnh / video xuất có bóng, lưu / mở lại model.

**0.19.0-beta.45 (nhập số FOV).** Thay đổi so với 0.19.0-beta.44.

- Bảng Camera: cạnh thanh **Góc nhìn (FOV)** có ô nhập số (độ). Gõ số rồi Enter hoặc rời ô thì áp dụng; ngoài 15 đến 90 thì đưa về giới hạn gần nhất; gõ chữ thì giữ góc cũ.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 821 (nhập 72, nhập 150 thành 90, nhập chữ giữ nguyên). **Chưa xác minh trong SketchUp thật.**

**0.19.0-beta.44 (camera như D5: xoay quanh điểm dưới con trỏ, nút Camera).** Thay đổi so với 0.19.0-beta.43.

- **Xoay quanh điểm dưới con trỏ (như D5):** trước đây Orbit luôn xoay quanh tâm nhìn (giữa mô hình lúc mở, rồi dời theo pan / Fly), nên dễ bị văng. Nay bấm chuột phải (Orbit) hoặc chuột giữa lên mô hình thì xoay quanh đúng điểm đó; bấm ra nền thì xoay quanh cấu kiện gần giữa màn hình nhất. Trong lúc kéo có dấu tròn nhỏ đánh dấu tâm xoay. Không nhảy hình khi bắt đầu kéo.
- **Nút máy ảnh** ở góc trên bên phải khung 3D (cạnh nút Orbit / Fly / Walk) mở bảng **Camera**: **Góc nhìn (FOV)** 15° đến 90° (mặc định 35°, theo chiều dọc; áp dụng cả ảnh và video xuất), **Tốc độ chuột** 0,2× đến 2× (xoay ở Orbit, quay đầu ở Fly / Walk), **Tầm mắt (Walk)** 0,8 đến 2,5 m, nút **Mặc định**. Nhớ cho lần mở sau. Esc hoặc bấm ra ngoài để đóng.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 818 (xoay quanh điểm: camera giữ khoảng cách tới điểm xoay; bảng Camera mở / đóng, FOV đổi và nhớ, tốc độ 0,5× xoay chậm một nửa, Mặc định). **Chưa xác minh trong SketchUp thật:** cảm giác xoay và tốc độ chuột trên model thật.

**0.19.0-beta.43 (góp ý sau khi thử beta.42: phím tắt, nhóm mẹ, kiểu Walk).** Thay đổi so với 0.19.0-beta.42.

- **Space luôn phát / dừng**, kể cả khi đang ở ô chọn hay đang bay Fly; chỉ trừ khi đang gõ chữ / số. Fly không còn dùng Space để bay chậm (Shift vẫn nhanh gấp 4).
- **Ctrl + A** chọn mọi segment của clip đang mở (chế độ Animation).
- **Ctrl + Shift + Z = làm lại** (cả Animation và Scene). **Ctrl + Z** nay chạy cả ở chế độ Scene, lúc đang chọn cấu kiện, và ngay sau khi Enter trong ô số (con trỏ còn trong ô); đang gõ dở thì Ctrl + Z chỉ hoàn tác chữ trong ô.
- **Nhóm mẹ hiện số thứ tự:** nhóm chỉ chứa nhóm con (không có số nhãn) hiện số nhỏ nhất của các nhóm con, chữ mờ, viền nét đứt, chỉ để xem, không ghi vào model.
- **Kiểu Walk (như D5):** nút ở góc khung 3D đổi vòng Orbit → Fly → Walk. Vào Walk thì camera rơi xuống mặt ngay bên dưới (không có gì bên dưới thì xuống đáy mô hình), nhìn ngang, mắt cao **1,6 m**; **E / Q** nâng / hạ tầm mắt trong **0,8 đến 2,5 m** (nhớ cho lần sau); **W A S D** đi trên mặt phẳng; **không xuyên vật thể** (đi men theo khi vướng), tự bước lên bậc thấp hơn 0,4 m; chuột phải kéo = nhìn quanh; Shift = nhanh gấp 4; chuột phải + cuộn = chỉnh tốc độ; cuộn = tiến / lùi. Khác D5: Space không dùng để đi chậm (Space luôn phát).
- **Kiểm tra tự động:** `dev/test_ui.cjs` 809 (Space ở ô chọn, Ctrl + A, làm lại, Ctrl + Z ở Scene / lúc chọn cấu kiện / trong ô số, số nhóm mẹ, Walk: rơi xuống, mắt 1,6 m, đi ngang giữ cao độ, E / Q trong giới hạn, không xuyên mô hình). **Chưa xác minh trong SketchUp thật:** SketchUp có bắt mất Ctrl + A / Ctrl + Shift + Z trước hộp thoại không; cảm giác tốc độ đi và va chạm trên model thật.

**0.19.0-beta.42 (số thứ tự lắp lấy theo timeline, như D5).** Thay đổi so với 0.19.0-beta.41.

- **Timeline là nơi duy nhất định thứ tự lắp.** Mỗi segment "đi vào" (Rơi xuống, Nâng lên, Gom vào, Bay vào, Trượt, Theo Tách rời) là một bước; segment bắt đầu sớm hơn có số nhỏ hơn, bắt đầu cùng lúc thì làn trên trước; mọi cấu kiện trong một segment chung số. Segment rời đi, Mở / Đóng cánh và Phóng vào không tạo số. Cấu kiện nằm trong nhiều segment lấy lần đi vào sớm nhất; cấu kiện không có trên timeline thì chưa có số.
- **Clip đầu tiên** trong danh sách quyết định số; các clip khác chỉ để làm video.
- **Số đổi ngay khi sửa timeline** (dời, thêm, xóa segment, Hoàn tác), và được **ghi vào model khi bấm Lưu chuyển động** (cùng lúc với segment). Sơ đồ SVG, CSV, ảnh, Phát lắp ráp đọc số đã lưu như trước.
- **Bảng Thứ tự lắp chỉ để xem** (có ghi chú), ô số trong cây chỉ đọc. Đã bỏ: nút Lưu thứ tự, Bấm trên 3D, Hoàn tác / Đảo thứ tự / Xóa hết của bảng, kéo thả trong bảng, kéo bước sang timeline, nút Cập nhật từ thứ tự.
- **Đề xuất thứ tự** nay tạo timeline mới cho clip đầu (mỗi bước một segment, mỗi bước một làn), thay timeline cũ của clip đó; dùng Hoàn tác để lấy lại.
- **Model cũ:** chưa có timeline thì timeline được tạo từ thứ tự cũ (số không đổi). Đã có timeline mà số lệch thì thanh trạng thái báo số cấu kiện bị lệch; model giữ số cũ cho tới khi bạn bấm Lưu chuyển động. ⚠️ Số trên sơ đồ / ảnh có thể khác bản đã gửi trước đây.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 101 (cách đánh số từ timeline; bỏ test kéo bước / đồng bộ cũ), `dev/test_tree.rb` 68, `dev/test_reload.rb` 34 (đóng hộp thoại lưu kèm số), `dev/test_ui.cjs` 792 (số theo timeline, lưu kèm số, Hoàn tác, clip đầu, Đề xuất tạo segment; bỏ các test sửa bảng cũ). **Chưa xác minh trong SketchUp thật:** ghi số lên cấu kiện khi Lưu chuyển động (một hay hai bước Ctrl+Z trong SketchUp), model cũ có số lệch.

**0.19.0-beta.41 (nhiều Clip trong một model, như Clip của D5).** Thay đổi so với 0.19.0-beta.40.

- **Clip:** mỗi clip là một đoạn phim riêng, có segment và shot riêng; danh sách scene (góc nhìn) dùng chung cho mọi clip. Ô chọn clip nằm cạnh chữ "Chuyển động" ở dải timeline; nút **⋯** bên cạnh có: Clip mới (trống), Nhân bản clip (chép segment và shot của clip đang mở), Đổi tên clip (gõ tên, Enter để lưu, Esc để bỏ), Xóa clip (bấm hai lần để chắc chắn; không xóa được clip cuối cùng).
- **Phát, tua, xuất video** theo clip đang mở. Đổi clip thì dừng phát, bỏ chọn và xóa lịch sử Hoàn tác của clip cũ (thay đổi chưa lưu vẫn giữ, vẫn được hỏi lưu khi đóng).
- **Lưu:** segment của mọi clip lưu bằng Lưu chuyển động; shot và danh sách clip (tên) lưu bằng Lưu scene. Dữ liệu cũ đọc ra là một clip "Clip 1", không mất gì. Lưu ý: model đã lưu nhiều clip mà mở bằng bản cũ hơn (beta.40 trở về trước) thì segment và shot của mọi clip hiện chung một timeline.
- **Kiểm tra tự động:** `dev/test_phasing.rb` 29 (lưu / đọc clip, dữ liệu cũ), `dev/test_ui.cjs` 844 (chọn, thêm, đổi tên, xóa, nhân bản clip, lưu đủ mọi clip). **Chưa xác minh trong SketchUp thật:** lưu và mở lại model có nhiều clip.

**0.19.0-beta.40 (camera chuyển động theo mẫu, như Camera Movement của D5).** Thay đổi so với 0.19.0-beta.39.

- **Mỗi shot có thể có chuyển động camera:** sau khi camera bay tới góc của scene, nó chạy tiếp (êm hai đầu) tới hết shot. Có 7 kiểu: Đứng yên (như cũ, mặc định), Quay quanh sang trái / phải 40 độ, Tiến lại gần / Lùi ra xa 30 % khoảng cách, Nâng lên cao / Hạ xuống thấp 15 độ. Shot sau bay vào từ đúng chỗ shot trước dừng lại nên không bị giật.
- **Chọn kiểu:** ở tab Mẫu có mục **Camera chuyển động** (7 thẻ, rê chuột có hình động), hoặc ô **Chuyển động camera** trong bảng thuộc tính shot. Đang chọn một shot thì bấm thẻ là đặt cho shot đó; chưa chọn shot thì Diagram lưu góc đang xem thành scene + shot mới mang chuyển động đó và chuyển timeline sang chế độ Scene (một bước Hoàn tác).
- **Lưu:** kiểu chuyển động lưu cùng shot khi bấm Lưu scene; shot cũ đọc ra là Đứng yên. Phát, tua và video đều theo chuyển động này (trừ khi bật Camera tự do khi phát).
- **Kiểm tra tự động:** `dev/test_shots.cjs` 23 (thêm chuyển động camera), `dev/test_phasing.rb` 28 (lưu / đọc kiểu chuyển động), `dev/test_ui.cjs` 829. **Chưa xác minh trong SketchUp thật:** cảm giác tốc độ và lượng quay / tiến trên model thật (lượng đang cố định, chưa chỉnh được).

**0.19.0-beta.39 (dải timeline gọn như D5, Camera tự do khi phát).** Thay đổi so với 0.19.0-beta.38.

- **Dải timeline gọn:** bỏ các nút Sao chép, Cắt, Dán, Nhân bản, Solo, Xóa khỏi hàng nút (còn Switch View, + Segment, Hoàn tác, Cập nhật từ thứ tự, Lưu chuyển động). Các thao tác này nay làm như D5:
  - **Chuột phải lên segment:** Đổi tên, Xem riêng (Solo), Sao chép, Cắt, Dán, Nhân bản, Xóa (menu ghi kèm phím tắt).
  - **Chuột phải vào chỗ trống của một làn:** Dán vào đúng làn đó (khi đã sao chép hoặc cắt).
  - **Phím tắt:** Ctrl + C / X / V / D, Delete (hoặc Backspace) để xóa, Ctrl + Z để hoàn tác. Chỉ có tác dụng khi đang chọn segment (Ctrl + Z, Ctrl + V thì luôn), không gõ chữ trong ô nhập, ở chế độ Animation.
  - Xem riêng cũng có nút ở bảng Thuộc tính (từ beta.38).
- **Camera tự do** (Free Camera Playback của D5): nút cạnh thanh phát. Bật thì khi phát hoặc tua, camera không chạy theo shot nữa, bạn xoay / bay tự do; ẩn / hiện của scene vẫn theo shot. Video xuất vẫn theo shot như cũ. Lựa chọn được nhớ cho lần sau. Cửa sổ hẹp thì nút chỉ còn hình máy quay.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 822 (các test cũ dùng nút nay dùng phím tắt; thêm menu chỗ trống, Ctrl + Z, Delete khi không chọn gì, Camera tự do). **Chưa xác minh trong SketchUp thật:** SketchUp có thể bắt Ctrl + C / V / Z, Delete trước hộp thoại (nếu phím không ăn, dùng chuột phải); xoay camera tự do trong lúc phát.

**0.19.0-beta.38 (cột phải và bảng segment giống D5).** Thay đổi so với 0.19.0-beta.37.

- **Cột phải:** hai tab đổi tên thành **Mẫu** (thẻ kiểu animation, trước là "Animation") và **Thuộc tính** (trước là "Thiết lập"). Như D5: chọn một segment hoặc shot thì cột phải tự sang Thuộc tính, bỏ chọn hết thì tự về Mẫu. Bạn vẫn bấm tab tay được.
- **Tách rời và góc nhìn** thành mục gập riêng dưới hai tab, lúc nào cũng thấy; bấm tiêu đề để gập / mở (nhớ cho lần sau).
- **Bảng segment xếp theo D5:** trên cùng là Tên, **Kiểu** (ô chọn để đổi kiểu, như bấm thẻ), Easing, nút **▶ Xem riêng** (chạy riêng segment này, như Solo). Rồi nhóm **Thuộc tính**: Sắp xếp, Cấu kiện, Nhịp, Khoảng cách, Hướng / Mở cánh, Hiện cấu kiện. Rồi nhóm **Hiệu ứng**. Cuối cùng là mục gập **Thời gian** (Bắt đầu, Thời lượng, Làn, Mỗi vật, Cách nhau; mở sẵn, nhớ trạng thái).
- **Hiệu ứng mới: Nảy khi chạm (Bounce của D5):** cấu kiện chạm chỗ lắp thì nảy lên vài lần rồi nằm yên. Dùng được với mẫu đi vào có bay (Rơi xuống, Nâng lên, Gom vào, Bay vào, Trượt, Theo Tách rời); khóa với mẫu rời đi, Phóng vào và Mở cánh. Khi bật, đường nảy thay cho Easing (ô Easing bị khóa). Hiệu ứng cũ "Nhún" đổi tên thành **Phình (Scale bounce)**, hoạt động như cũ.
- **Thẻ mẫu có hình động:** rê chuột lên thẻ thì khối trong hình chạy theo kiểu đó (mẫu rời đi chạy ngược).
- **Kiểm tra tự động:** `dev/test_anim.cjs` 107 (thêm Nảy khi chạm), `dev/test_ui.cjs` 813 (thêm tab, tự chuyển tab, thứ tự bảng, ô Kiểu, Xem riêng, Nảy, mục gập, hình động). **Chưa xác minh trong SketchUp thật:** hình động khi rê chuột và mục gập trong hộp thoại SketchUp, cảm giác nảy trên model thật. Dữ liệu `land` lưu cùng segment; bản cũ hơn mở model sẽ bỏ qua hiệu ứng này.

**0.19.0-beta.37 (chọn cấu kiện cho segment giống D5: Edit Objects).** Thay đổi so với 0.19.0-beta.36.

- **Bấm thẻ kiểu khi chưa chọn segment** (tab Animation) thì tạo segment mới với kiểu đó và vào ngay chế độ **Chọn cấu kiện** (như Edit Objects của D5). Đang chọn một segment thì bấm thẻ vẫn đổi kiểu như cũ.
- **Chế độ Chọn cấu kiện:** cột phải thay bằng khung "Chọn cấu kiện" (tên segment, danh sách thứ tự ▲ ▼ ×, kéo thả). Bấm cấu kiện trên khung 3D, tên trong cây Object hoặc tên tag để thêm / bỏ; thứ tự chạy là thứ tự bấm. Cấu kiện đã chọn được tô màu trên cây và trên 3D.
- **G = Chọn cả nhóm** (nút "Chọn cả nhóm (G)"): bấm một cấu kiện là lấy cả nhóm chứa nó (từng cấu kiện trong nhóm). Bấm tên một nhóm trong cây cũng lấy cả nhóm.
- **Xong:** nút Xong, phím Enter hoặc Esc để thoát chế độ chọn. Muốn sửa lại sau: nút **Sửa cấu kiện** ở tab Thiết lập.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 797 (thêm tạo segment từ thẻ, bấm 3D / cây, chế độ nhóm, Enter, Sửa cấu kiện, Hoàn tác). **Chưa xác minh trong SketchUp thật:** phím G / Enter / Esc trong hộp thoại SketchUp. Bấm tên tag để chọn chưa có kiểm tra tự động (mô hình thử không có tag).

**0.19.0-beta.36 (Animation khớp D5 hơn: đợt 1).** Thay đổi so với 0.19.0-beta.35. Đối chiếu với Phasing Animation của D5 2.9; danh sách điểm khác và các đợt sau xem kế hoạch của chủ dự án.

- **Hỏi lưu khi đóng hộp thoại:** còn segment hoặc scene / shot đã sửa mà chưa bấm Lưu thì khi đóng (nút X, nút toolbar, Tải lại code) hiện câu hỏi "Lưu vào model trước khi đóng?". Có = lưu rồi đóng, Không = đóng và bỏ thay đổi. Nếu lưu bị lỗi thì hộp thoại được giữ mở. Segment tự tạo từ các bước lúc mở lần đầu (chưa sửa gì) không bị hỏi. Thứ tự lắp (tab Thứ tự lắp) chưa lưu thì chưa được hỏi.
- **Tên mẫu theo D5:** thẻ "Bay vào / Bay ra" cũ (bay theo hướng từ tâm mô hình) đổi tên thành **Gom vào / Nổ ra** (Implode / Explode của D5). Chuyển động không đổi, segment đã lưu vẫn chạy như cũ.
- **Mẫu mới Bay vào / Bay ra** (Fly in / Fly out của D5): bay từ / về **một hướng bạn chọn** ở tab Thiết lập, mục "Bay vào / Bay ra": Trái, Phải, Trước, Sau, Trên, Dưới (mặc định Trái). Khoảng cách bay tự động hoặc nhập tay như các mẫu khác. Tab Animation có 16 thẻ.
- **Thứ tự chạy trong segment như D5:** cấu kiện chạy theo **thứ tự bạn bấm chọn** (tick hoặc Chọn trên 3D). Danh sách "Cấu kiện trong segment" có phần thứ tự ở trên: kéo thả dòng hoặc bấm ▲ ▼ để đổi chỗ, × để bỏ; phần "Thêm / bỏ" bên dưới giữ các ô tick như cũ. Thứ tự này dùng khi Sắp xếp là **Theo danh sách** (tên mới của "Thứ tự nhập"); sắp theo trục thì có ghi chú.
- **Tên segment theo mẫu:** segment còn tên mặc định ("Segment", "Segment 2"...) khi chọn mẫu thì tự đổi tên theo mẫu (ví dụ "Rơi xuống"), Tháo dỡ đổi theo mẫu đối ngược. Tên bạn tự đặt thì giữ nguyên.
- **Sửa lỗi nhỏ:** mục "Mở cánh" ở tab Thiết lập lẽ ra chỉ hiện với mẫu Mở / Đóng cánh nhưng trước đây luôn hiện; nay ẩn đúng.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 106 (thêm Bay vào / ra, tên theo mẫu), `dev/test_reload.rb` 33 (thêm hỏi lưu khi đóng), `dev/test_ui.cjs` 782 (thêm kiểm tra thẻ mới, mục Hướng, thứ tự kéo thả, báo chưa lưu). **Chưa xác minh trong SketchUp thật:** hộp hỏi lưu khi bấm nút X của cửa sổ (`set_can_close`; trên SketchUp 2026.2 có lỗi đã biết của SketchUp khi khối này trả về "không đóng", chỉ xảy ra khi lưu lỗi), kéo thả dòng trong hộp thoại SketchUp.

**0.19.0-beta.35 (di chuyển trong khung 3D giống D5 Render: Orbit và Fly).** Thay đổi so với 0.19.0-beta.34.

- **Nút Orbit / Fly** ở góc trên bên phải khung 3D; lựa chọn được nhớ cho lần mở sau (mặc định Orbit).
- **Orbit:** chuột phải kéo = xoay quanh mô hình; Shift + chuột phải kéo = pan; cuộn = zoom về phía con trỏ.
- **Fly:** chuột phải kéo = quay đầu tại chỗ; **W A S D** = tiến / sang trái / lùi / sang phải (theo hướng nhìn); **E / Q** = bay lên / xuống; giữ **Shift** = nhanh gấp 4; giữ **Space** = chậm; Shift + Space = gấp 2; **chuột phải + cuộn** = chỉnh tốc độ; cuộn (không giữ chuột phải) = tiến / lùi. Phím bay chỉ nhận khi con trỏ đang ở trên khung 3D (hoặc đang giữ chuột phải) và không đang gõ chữ. Trong Fly, Space không bật / tắt phát khi đang bay.
- **Giữ nguyên:** chuột giữa xoay / Shift + chuột giữa pan / nhấp đúp chuột giữa xem vừa toàn bộ vẫn dùng ở cả hai kiểu; góc nhìn có sẵn, cảnh đã lưu, xuất ảnh và video dùng đúng góc đang xem như trước.
- **Chưa làm:** bấm cả hai nút chuột để lên / xuống của D5.
- **Kiểm tra tự động:** `dev/test_ui.cjs` thêm kiểm tra chuột phải (Orbit, pan), nút chuyển, WASD / Shift / E / cuộn ở Fly. **Chưa xác minh trong SketchUp thật:** hộp thoại SketchUp có nhận phím W A S D và chuột phải như trình duyệt không (nếu không nhận, dùng Orbit hoặc chuột giữa), cảm giác tốc độ bay trên model của bạn.

**0.19.0-beta.34 (model lớn không còn bị mất phần hình học).** Thay đổi so với 0.19.0-beta.33.

- **Lỗi:** mở model lớn thì mất một phần model, vì Diagram dừng đọc hình học ở **100.000 tam giác** và bỏ phần còn lại (theo thứ tự duyệt trong model, nên mất cả cụm cấu kiện về sau).
- **Sửa:** giới hạn nâng lên **1.000.000 tam giác** (gấp 10 lần). Để model lớn không làm đơ hộp thoại, hình học trên 20.000 tam giác được gửi sang hộp thoại **chia nhiều đợt** (mỗi đợt khoảng 1,5 MB) rồi ghép lại mới dựng, thay vì một lệnh rất dài; model nhỏ gửi như cũ. Phần đọc hình học cũng bớt tốn bộ nhớ (không giữ pháp tuyến và tọa độ texture cho mặt phẳng không cần).
- **Vẫn còn giới hạn:** quá 1.000.000 tam giác thì vẫn cắt và hiện thông báo "Mô hình rất lớn (hơn N tam giác): chỉ hiện một phần hình học". Nếu model của bạn vượt mức này, hãy chọn một phần model (cụm cần làm sơ đồ) rồi bấm Làm mới thay vì chọn cả model.
- **Kiểm tra tự động:** `dev/test_scene_send.rb` mới (chia đợt, ghép đủ, đúng thứ tự), `dev/test_ui.cjs` thêm kiểm tra nhận hình học nhiều đợt, `dev/test_scene.rb` giữ nguyên (39). **Chưa xác minh trong SketchUp thật:** tốc độ và bộ nhớ khi mở model hàng trăm nghìn tam giác, và việc `execute_script` nhận chuỗi 1,5 MB mỗi đợt trên máy của bạn. Nếu mở model lớn vẫn chậm hoặc đơ, báo mình kèm số tam giác để chỉnh mức chia đợt và mức giới hạn.

**0.19.0-beta.33 (video không có mũi tên và dòng chữ chú thích).** Thay đổi so với 0.19.0-beta.32.

- **Video xuất ra không còn mũi tên chiều lắp** và **không còn dòng chữ dưới khung** ("Đang lắp: ...", "Lắp ráp hoàn chỉnh"), theo yêu cầu của chủ dự án (video không có chữ). Đã ẩn bằng một hằng `VIDEO_ARROWS_AND_CAPTION = false` trong `ui/dialog.js`, code vẽ vẫn giữ để nâng cấp sau (đổi thành `true` là bật lại).
- **Không đổi:** mũi tên trong khung 3D khi xem, ảnh xuất (SVG, ảnh tổng quan, theo bước), nhãn số trên mô hình và đường guide. Công tắc "Hiện mũi tên chiều lắp" trong Tùy chọn xuất vẫn dùng cho khung 3D và ảnh, nhưng không còn tác dụng với video.
- **Kiểm tra tự động:** `dev/test_ui.cjs` sửa các kiểm tra video cũ (mũi tên, chú thích) thành "không có". **Chưa xác minh trong SketchUp thật.**

**0.19.0-beta.32 (Mở cánh: xoay cánh quanh bản lề).** Thay đổi so với 0.19.0-beta.31.

- **Mẫu mới "Mở cánh"** (tab Animation, thẻ thứ 14), dùng để mở / đóng cánh tủ, cửa ra vào trong chuyển động. **Cách dùng:** (1) chọn segment trên timeline (hoặc thêm segment mới và chọn các cánh trong "Cấu kiện trong segment", mỗi cánh là một nhóm / component riêng trong model); (2) tab Animation, bấm thẻ **Mở cánh**; (3) tab Thiết lập, mục **Mở cánh**: chọn **Bản lề** (Trái, Phải, Trên, Dưới), **Góc mở** (1 đến 180 độ, mặc định 90), tùy chọn **Mở vào trong** (mặc định mở ra ngoài); (4) phát để xem. Muốn cánh đóng lại thì thêm segment sau đó và bấm nút **Tháo dỡ** (đổi thành **Đóng cánh**, thẻ Mở cánh vẫn sáng); hoặc bấm Tháo dỡ cho chính segment đó để chỉ có chuyển động đóng.
- **Cách hiểu hướng:** "ngoài" là phía xa tâm của cả mô hình; Trái / Phải nhìn từ phía ngoài vào cánh (như đứng trước cánh); Trên là cánh lật lên, Dưới là cánh hạ xuống. Mặt cánh là chiều mỏng nhất theo trục ngang; bản lề đặt ở mép của cả nhóm (hộp bao của mọi mảnh trong nhóm), nên cánh gồm nhiều mảnh (tay nắm...) xoay chung một khối.
- Cánh luôn hiện trước và sau khi chuyển động; không có khoảng cách bay, không có mũi tên chiều lắp; Rotate và Bounce không áp dụng cho mẫu này. Nhịp, easing, sắp xếp, đảo chiều hoạt động như segment thường (nhiều cánh mở lần lượt hoặc cùng lúc). Dữ liệu lưu thêm `hinge`, `openAngle`, `openFlip` trong segment.
- **Chưa làm:** bản lề đặt theo vị trí bản lề thật của Cabinet Draw (hiện luôn chọn tay); cánh đôi tự mở hai chiều (chọn hai cánh vào hai segment khác nhau, bản lề Trái và Phải).
- **Kiểm tra tự động:** `dev/test_anim.cjs` 104, `dev/test_ui.cjs` 751 (thêm kiểm tra Mở cánh). **Chưa xác minh trong SketchUp thật:** hướng mở đúng trên cánh thật của bạn (nếu cánh mở ngược phía, bật "Mở vào trong"), cánh nhiều mảnh.

**0.19.0-beta.31 (chọn cấu kiện cho segment bằng cách bấm trên 3D).** Thay đổi so với 0.19.0-beta.30.

- **Nút Chọn trên 3D** (trong "Cấu kiện trong segment", chỉ khi chọn đúng một segment): bật rồi bấm cấu kiện trên khung 3D thì thêm vào segment, bấm lại thì bỏ. Rê chuột thì cấu kiện sáng lên. Bật "Bấm trên 3D" (đặt thứ tự) thì chế độ này tự tắt, và ngược lại.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 737. **Chưa xác minh trong SketchUp thật:** bấm chọn trên khung 3D của hộp thoại SketchUp.

**0.19.0-beta.30 (học thêm từ video Phasing Animation của D5).** Thay đổi so với 0.19.0-beta.29.

- **Ba nút nhịp nhanh** (tab Thiết lập, trên thanh Nhịp): **Đồng loạt** (nhịp 1), **Tầng tầng** (0,5, kiểu D5 khuyên dùng) và **Nối tiếp** (0). Nút sáng khi nhịp đang đúng giá trị đó; kéo thanh trượt sang giá trị khác thì không nút nào sáng. Không đổi dữ liệu lưu: chỉ đặt `interval`.
- **Rotate có tùy chọn** (hiện khi bật Xoay): **Trục xoay** X / Y / Z (mặc định Z như cũ), **Góc (độ)** từ 1 đến 360, **Góc tự động** (mặc định, đúng như bản cũ: mỗi cấu kiện một góc 30 đến 120 độ, theo hai chiều), **Ngẫu nhiên** (khi nhập góc: mỗi cấu kiện một góc ngẫu nhiên từ 1/4 đến đủ góc đó, cố định theo từng cấu kiện nên không đổi giữa các lần phát). Không bật Ngẫu nhiên thì mọi cấu kiện cùng một góc. Dữ liệu cũ đọc ra như trước. Trường mới trong segment: `rotateAxis`, `rotateAngle` (null = tự động), `rotateRandom`.
- **Shift + bấm ô cấu kiện** trong "Cấu kiện trong segment" chọn hoặc bỏ cả khoảng từ ô bấm trước tới ô này (như Shift chọn khoảng của D5).
- **Còn khác D5 (chưa làm):** chọn cả nhóm / layer một lần, phím G chọn cả nhóm, Implode / Explode, nhiều Clip, Camera Movement. Video D5 không giải thích Implode / Explode.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 101, `dev/test_ui.cjs` thêm kiểm tra nút nhịp nhanh, tùy chọn Rotate và Shift chọn khoảng. **Chưa xác minh trong SketchUp thật:** hình dáng xoay quanh trục X / Y trên model thật, độ vừa của các ô mới ở cửa sổ nhỏ.

**0.19.0-beta.29 (theme chung đầy đủ).** Thay đổi so với 0.19.0-beta.28.

- **Chuột phải trong ô nhập giữ menu Sao chép / Dán:** bỏ lệnh chặn chuột phải riêng trong `dialog.js`; `vgd-theme.js` chặn menu trình duyệt trên mọi vùng khác và chừa ô nhập (menu riêng của segment trong timeline vẫn mở như trước).
- Giao diện đã dùng `vgd-controls.css`, `body.vgd-ui` và `vgd-checkbox`; `dialog.css` và `dialog.html` không có mã màu hex. Trong `dialog.js` hex chỉ còn ở bảng màu xuất hình `PALETTES` (kiểu xuất do người dùng chọn, không đổi theo theme), màu mặc định của ô chọn màu và mẫu thử bộ mã hóa video; `dev/test_ui.cjs` kiểm tra điều này.
- Chưa xác minh trong SketchUp thật.

**0.19.0-beta.28 (khôi phục ffmpeg đi kèm).** Thay đổi so với 0.19.0-beta.27.

- **Khôi phục file ffmpeg** (Windows 1,7 MB, macOS 3,4 MB, kèm `SHA256SUMS` và giấy phép LGPL) đúng bản đã bỏ ở beta.25 (SHA-256 khớp). File RBZ lại nặng khoảng 2,6 MB.
- **Lý do:** trên máy của bạn (SketchUp 2024, Chrome 112) bộ mã hóa H.264 trong trình duyệt từ chối 1080p ở 60 khung/giây và 2560 × 1440 kể cả ở 30 khung/giây, nên MP4 mức Rất cao không xuất được. Khi trình duyệt không mã hóa được cỡ đã chọn, plugin chuyển sang ffmpeg đi kèm (mã hóa bằng bộ mã hóa H.264 của Windows qua `h264_mf`, vẽ từng khung rồi ghép) thay vì báo lỗi.
- **Đã xác minh thủ công (chủ dự án, SketchUp 2024 trên Windows):** với ffmpeg đi kèm, MP4 xuất được ở mức Rất cao (2560 × 1440). **Chưa xác minh:** macOS; Windows Defender / Smart App Control trên máy khác. (Dòng cũ:) ffmpeg có chạy được trên máy bạn và có mã hóa được 2560 × 1440 hay không. Bộ mã hóa của Windows có thể có giới hạn riêng. Nếu vẫn lỗi, thông báo sẽ nêu lý do từ ffmpeg. Đường ffmpeg này từng chỉ được kiểm tra bằng ffmpeg giả và chưa từng thử trong SketchUp thật.
- **Không đổi mã:** chỉ khôi phục file và `dev/package.py`; thông báo lỗi chi tiết của beta.27 vẫn dùng khi không có ffmpeg (ví dụ macOS không có bản này cho cỡ đó).

**0.19.0-beta.27 (báo rõ khi MP4 mức cao không xuất được).** Thay đổi so với 0.19.0-beta.26.

- **Lỗi bạn gặp:** chọn Chất lượng **Rất cao** (2560 × 1440, 60 khung/giây) rồi xuất MP4 thì báo "trình duyệt không mã hóa được H.264 ở kích thước này". Bộ mã hóa H.264 của SketchUp trên máy đó từ chối cỡ này và không còn ffmpeg dự phòng. **Nguyên nhân gốc chưa xác định** (suy đoán: bộ mã hóa của máy giới hạn ở khoảng 1080p); đã nhờ bạn bấm nút Kiểm tra video để biết chính xác.
- **Sửa:** theo yêu cầu của bạn, plugin **không tự đổi mức**. Thông báo lỗi nay nêu đúng cỡ bị từ chối ("máy này không mã hóa được H.264 ở 2560 × 1440, 60 khung/giây") và tự dò các mức thấp hơn rồi liệt kê mức máy này xuất MP4 được, ví dụ "MP4 xuất được trên máy này: Cao · 1080p 60 khung; Chuẩn · 1080p; Nhanh · 720p. Hãy chọn một mức đó hoặc chọn WebM." Việc dò chỉ hỏi bộ mã hóa có chấp nhận không, không mã hóa thử.
- **Không sửa được bằng code:** nếu máy không mã hóa được 1440p thì mức Rất cao vẫn không xuất được MP4 (WebM thì có thể).
- **Kiểm tra tự động:** `dev/test_ui.cjs` thêm 2 kiểm tra (máy chỉ mã hóa tới 1920 px: lỗi nêu đúng cỡ, gợi ý Cao và Chuẩn, không gợi ý Rất cao, không lưu file, không tự đổi mức). **Chưa xác minh trong SketchUp thật.**

**0.19.0-beta.26 (sắp xếp lại thư mục mã, không đổi tính năng).** Thay đổi so với 0.19.0-beta.25.

- **Thư mục mã chia theo vai trò** (`runtime/vgd_render/`): `core/` (Ruby: `tree`, `scene`, `model_io`, `phasing`, `mp4_export`), `ui/` (hộp thoại: `dialog.rb / html / css / js`, biểu tượng, `vgd-theme/`), `anim/` (JS thuần: `segments`, `timeline`, `scenes`, `shots`, `mp4mux`, worker kiểm tra video). Ở cấp trên chỉ còn `main`, `version`, `code_files`, `reload`, `vendor/`, `ffmpeg/`. Trước đây 23 file nằm chung một thư mục.
- **Không đổi hành vi:** chỉ di chuyển file và sửa đường dẫn (`code_files.rb`, `require_relative`, đường dẫn script trong HTML, test, `package.py`, công cụ đồng bộ theme).
- **Khi cài đè lên bản cũ:** file cũ ở vị trí cũ (ví dụ `vgd_render/tree.rb`) vẫn còn trên đĩa nhưng không còn được nạp, vô hại. Sau khi cài nên **mở lại SketchUp** một lần (không dùng Tải lại code) để chắc chắn nạp đúng bộ file mới.
- **Chưa xác minh trong SketchUp thật:** nạp plugin, mở hộp thoại, Tải lại code với cấu trúc mới (đã kiểm tra bằng giả lập và Chromium).

**0.19.0-beta.25 (bỏ file ffmpeg đi kèm).** Thay đổi so với 0.19.0-beta.24.

- **Bỏ file nhị phân ffmpeg** (Windows 1,7 MB, macOS 3,4 MB) khỏi plugin; file RBZ nhỏ đi từ 2,6 MB còn khoảng 0,32 MB. MP4 vẫn xuất bằng H.264 ngay trong trình duyệt của SketchUp như trước (bạn đã thử xuất được). **Hệ quả:** máy nào trình duyệt không mã hóa được H.264 ở cỡ video đó thì mục MP4 bị khóa, chỉ còn WebM; trước đây ffmpeg cứu được trường hợp này.
- **Giữ mã dự phòng** theo yêu cầu: `mp4_export.rb`, các hàm `mp4_*`, `exportMp4`, workflow dựng ffmpeg và giấy phép LGPL vẫn nằm trong repo; thiếu file nhị phân thì giao diện tự không dùng nhánh này. Muốn dùng lại thì đặt đủ hai file nhị phân và `SHA256SUMS` vào `runtime/vgd_render/ffmpeg/`, `dev/package.py` sẽ tự đóng gói. Lưu ý: workflow `vgd-render-ffmpeg.yml` sẽ tự ghi lại file nhị phân nếu chạy.
- **Đổi `dev/package.py`:** ffmpeg thành tùy chọn (có đủ hai file thì đóng gói và kiểm SHA-256, không có thì bỏ qua; chỉ có một trong hai thì báo lỗi).
- **Chưa xác minh** trong SketchUp thật: MP4 sau khi bỏ ffmpeg (đã không đổi đường mã H.264 trong trình duyệt). Bounce nảy theo vị trí chuyển sang beta.26.

**0.19.0-beta.24 (nhập thời gian bằng giây, Trượt 4 hướng, Tháo dỡ).** Thay đổi so với 0.19.0-beta.23.

- **Nhập thời lượng mỗi vật và độ trễ bằng giây** (tab Thiết lập, cạnh thanh Nhịp): ô **Mỗi vật (giây)** và **Cách nhau (giây)**. Tổng thời lượng segment = mỗi vật + (số vật − 1) × độ trễ. Độ trễ bằng 0 là đồng loạt, bằng thời lượng mỗi vật là nối tiếp. Kéo thanh Nhịp thì hai ô đổi theo ngay. Bị từ chối (có báo, segment không đổi): mỗi vật ≤ 0, độ trễ âm hoặc lớn hơn mỗi vật, tổng dưới 0,2 giây, hoặc kéo dài quá làm trùng segment khác trên làn. Khi chọn nhiều segment hai ô bị khóa.
- **Trượt 4 hướng** (tab Animation, 13 thẻ): **Trượt từ trái / phải / trước / sau** (Slide), cấu kiện trượt ngang từ phía đó vào chỗ lắp theo trục cố định (trước và sau là chiều sâu của mô hình). Có ô Tự động / nhập tay khoảng cách bay như Rơi xuống.
- **Nút Tháo dỡ** (cuối tab Animation): đảo cả quá trình lắp thành tháo dỡ: mẫu đi vào thành mẫu rời đi cùng hướng (Rơi xuống thành Bay lên, Nâng lên thành Hạ xuống, Bay vào thành Bay ra, Phóng vào thành Thu ra, Trượt thành Trượt ra, Theo Tách rời thành Rời ra), đảo thứ tự cấu kiện, đổi Êm đầu và Êm cuối, và đổi chỗ "hiện trước / hiện sau". Bấm lần nữa để trở về lắp. Chọn nhiều segment thì cùng chuyển về một trạng thái.
- **Chưa làm:** Bounce nảy theo vị trí (overshoot, dự kiến beta.29); **Implode** (chờ ảnh chụp D5 của bạn); mờ dần (Fade), mẫu camera Orbit / Dolly (chưa chọn).
- **Kiểm tra tự động:** `dev/test_anim.cjs` 98, `dev/test_shots.cjs` 20, `dev/test_phasing.rb` 27, `dev/test_ui.cjs` 710. **Chưa xác minh trong SketchUp thật:** cả ba tính năng mới (hình các thẻ Trượt, hướng trước / sau trên mô hình thật, Tháo dỡ khi phát và khi xuất video).

**0.19.0-beta.23 (Pop In / Pop Out, Ease In, easing camera từng shot).** Thay đổi so với 0.19.0-beta.22.

- **Hai mẫu chuyển động mới** (tab Animation, 9 thẻ): **Phóng vào (Pop In)** phóng cấu kiện từ cỡ 0 lên đúng cỡ ngay tại chỗ lắp, **Thu ra (Pop Out)** thu từ đúng cỡ về 0. Cả hai không di chuyển chỗ nên ô khoảng cách bay khóa (ghi "Không bay") và không có mũi tên chiều lắp; vẫn dùng được nhịp, sắp xếp, Rotate, Bounce (Pop In nhún sau khi vào cỡ). Cỡ không về đúng 0 mà 0,001 để hình không suy biến. Mẫu cũ không đổi.
- **Easing mới "Êm đầu" (Ease In)** cho segment: chậm lúc đầu rồi nhanh dần. Bốn kiểu: Êm hai đầu, Đều, Êm cuối, Êm đầu.
- **Easing camera cho từng shot:** khung Thuộc tính shot có ô **Easing camera** (Êm hai đầu mặc định như trước, Đều, Êm đầu, Êm cuối) cho cách camera bay vào shot đó. Lưu cùng scene (trường `ease` của shot; dữ liệu cũ không có thì là Êm hai đầu).
- **Chưa làm:** **Implode** (chờ bạn gửi ảnh chụp D5 để biết đúng cách hiểu); Slide 4 hướng, mờ dần (Fade), mẫu camera Orbit / Dolly (đã đưa vào danh sách ứng viên, chưa chọn).
- **Kiểm tra tự động:** `dev/test_anim.cjs` 90, `dev/test_shots.cjs` 20, `dev/test_phasing.rb` 27, `dev/test_ui.cjs` 696 (thẻ và hình Pop, Pop In / Out giữa chừng nhỏ hơn và không dời chỗ, xong thì đúng cỡ / về gần 0, ô khoảng cách khóa, Ease In ghi vào segment, easing camera chọn / hoàn tác / lưu). **Chưa xác minh trong SketchUp thật:** trông Pop In / Pop Out và camera bay theo từng easing trên model thật, hình minh họa SVG hai thẻ mới.

**0.19.0-beta.22 (thu phóng timeline, shot tại vạch chạy).** Thay đổi so với 0.19.0-beta.21.

- **Alt + cuộn chuột trên timeline = thu phóng trục thời gian** (như D5): cuộn lên phóng to, cuộn xuống thu nhỏ, từ 10 đến 160 pixel mỗi giây (mặc định 40); thời điểm dưới con trỏ đứng yên khi phóng (trừ khi timeline ngắn, không cuộn quá phần nội dung). Cuộn chuột không giữ Alt thì cuộn bình thường. Thu nhỏ thì vạch chia thưa ra (cách 2, 5, 10, 30 giây) cho chữ khỏi chồng nhau. Mức thu phóng không được nhớ sang lần mở sau. Rê chuột vào thước thời gian có gợi ý cách dùng.
- **Add Current View (Alt + C) và + Shot từ scene đặt shot tại vạch chạy** khi bạn đã phát hoặc tua (vạch chạy đang hiện); chưa dùng vạch chạy thì vẫn nối vào cuối như trước. Chỗ đó trùng shot khác thì shot mới sang chỗ trống gần nhất phía sau (đủ 4 giây). Dòng trạng thái ghi shot được đặt ở đâu.
- **Kiểm tra tự động:** `dev/test_shots.cjs` 18, `dev/test_ui.cjs` 685 (Alt + cuộn có và không có Alt, giới hạn 10 và 160, thời điểm dưới con trỏ, vạch chia, bấm thước tua đúng tỉ lệ ở mức đang dùng, shot tại vạch chạy ba trường hợp). **Chưa xác minh trong SketchUp thật:** Alt + cuộn chuột (HtmlDialog có thể giữ cử chỉ này), độ mượt khi thu phóng ở timeline dài.

**0.19.0-beta.21 (xuất MP4 720p báo "Encoding error": đổi mức H.264).** Thay đổi so với 0.19.0-beta.20.

- **Phát hiện từ máy thật:** bản cũ xuất 720p báo "Encoding error" nhưng xuất 1080p được. Nguyên nhân rất có thể là **mức H.264**: khung 1280 × 720 / 30 khung/giây chạm đúng giới hạn của mức 3.1 (3600 macroblock, 108000 macroblock/giây) và bộ mã hóa của máy này từ chối mức đó; 1080p dùng mức 4.0 nên chạy được.
- **Sửa:** thử **mức 4.0 trở lên trước** (mức cao hơn mức tối thiểu vẫn hợp lệ cho người xem), mức thấp sau cùng. Vẫn giữ cách của beta.20: khi bộ mã hóa báo lỗi thì thử cách khác (tối đa 6 cách: bộ mã hóa mặc định ở 4 mức đầu, rồi bộ mã hóa phần mềm ở 2 mức đầu), hết cách thì ffmpeg đi kèm hoặc báo lỗi kèm số cách đã thử, và không dồn khung cho bộ mã hóa.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 674: thêm giả lập máy hỏng ở mức 3.1 (720p xuất được ngay lần đầu bằng mức 4.0); sửa hai kiểm tra thử lại theo thứ tự mới. **Chưa xác minh trong SketchUp thật** (đây là suy luận từ việc 720p hỏng còn 1080p được; nếu 720p vẫn lỗi thì cần gửi lại dòng trạng thái, nó ghi "đã thử N cách").

**0.19.0-beta.20 (sửa lỗi xuất MP4 báo "Encoding error").** Thay đổi so với 0.19.0-beta.19.

- **Lỗi:** bấm xuất MP4 báo "Dựng video thất bại: Encoding error". Đó là lỗi của chính bộ mã hóa H.264 trong trình duyệt (thường là bộ mã hóa phần cứng): máy báo "hỗ trợ" lúc dò nhưng lúc mã hóa thật lại hỏng. Lỗi này không do làn Shot (đã thử dựng MP4 có và không có shot trong Chromium đều đủ khung); nhiều khả năng bản 0.19.0-beta.14 đến beta.19 đều gặp trên máy này.
- **Sửa:** (1) khi bộ mã hóa báo lỗi, tự **thử cách khác** (tối đa 4 cách: bộ mã hóa mặc định rồi bộ mã hóa **phần mềm**, theo hai mức H.264 đầu) rồi mới báo lỗi; trong lúc thử, dòng trạng thái ghi "thử cách khác (2 / 4)". Hết cách mà có ffmpeg đi kèm thì chuyển sang ffmpeg; không thì báo lỗi kèm số cách đã thử và gợi ý chọn WebM hoặc giảm kích thước / khung hình. (2) **Không dồn khung** cho bộ mã hóa: chờ khi hàng đợi quá 12 khung (dồn quá nhiều là một nguyên nhân hay gặp của Encoding error ở bộ mã hóa phần cứng).
- **Chưa xác minh trong SketchUp thật:** bộ mã hóa phần mềm H.264 có sẵn trong trình duyệt của SketchUp hay không (nếu không có thì vẫn báo lỗi và gợi ý WebM). Xuất WebM chưa đổi (vẫn không có bước thử cách khác).
- **Kiểm tra tự động:** `dev/test_ui.cjs` thêm 2: giả lập bộ mã hóa chỉ chạy được ở chế độ phần mềm (tự thử cách kế và xuất được file), và bộ mã hóa hỏng mọi cách (báo lỗi rõ, không lưu file).

**0.19.0-beta.19 (làn Scene / shot, Switch View, camera chạy theo scene).** Thay đổi so với 0.19.0-beta.18. Đây là bản 3 (cuối) trong 3 bản đưa giao diện về kiểu D5.

- **Làn Scene (shot) ngay trên các làn chuyển động, cùng trục thời gian.** Mỗi **shot** là một scene đặt lên timeline (mặc định dài 4 giây, camera bay 2 giây). Nhờ chung trục nên nhìn là biết animation nằm trong scene nào: dưới các làn chuyển động có dải nền mờ theo từng shot, và rê chuột vào một segment thì chú thích ghi "trong scene ..." (theo thời điểm bắt đầu của segment).
- **Switch View** (nút ở thanh timeline) đổi giữa hai chế độ. **Animation** (mặc định): sửa segment như cũ; làn Scene chỉ để xem, bấm vào một shot thì tua tới đầu shot. **Scene**: các nút segment ẩn, làn chuyển động mờ đi, hiện nút **Add Current View**, **+ Shot từ scene**, **Hoàn tác**, **Xóa shot**, **Lưu scene**; cột phải hiện khung **Thuộc tính shot** (scene, bắt đầu, thời lượng, thời gian chuyển). Kéo thân shot để dời, kéo mép phải để đổi thời lượng (làm tròn 0,1 giây; không cho chồng shot khác, báo lý do và giữ nguyên).
- **Add Current View (hoặc Alt + C, ở cả hai chế độ):** lưu góc nhìn và nhóm / tag đang ẩn thành **scene mới** (có trong danh sách Scene bên trái) rồi đặt **shot** của nó ngay sau shot cuối. Là một mục Hoàn tác (bỏ cả scene lẫn shot).
- **Phát, tua và xuất video theo shot:** có shot thì camera **bay mượt** (ease-in-out) từ góc của shot trước sang góc của shot này trong "thời gian chuyển", rồi đứng yên tới hết shot; trước shot đầu giữ góc shot đầu, sau shot cuối giữ góc shot cuối, khoảng trống giữa hai shot giữ góc shot trước. Nhóm / tag ẩn của scene áp dụng **ngay lúc shot bắt đầu (cắt cứng, không mờ dần)**; muốn mờ dần thì dùng hiệu ứng của từng segment. Hiệu ứng segment vẫn chạy bình thường cùng lúc. Video dài bằng cái muộn hơn giữa hiệu ứng cuối và shot cuối (cộng thời gian giữ hình cuối như cũ). Chưa có shot nào thì mọi thứ như trước (video theo góc đang xem, căn vừa khung). Có shot thì video dùng camera phối cảnh giống khung 3D (cùng góc nhìn dọc) nên bố cục khung hơi khác khi tỉ lệ khung video khác tỉ lệ khung 3D; không còn tự căn vừa khung tách rời.
- **Khác D5 (cố ý):** shot nối scene bằng id nên **sửa một scene (nút Cập nhật) thì mọi shot dùng scene đó đổi theo**; D5 thì sửa shot trước không cập nhật shot sau. Xóa scene thì shot của nó bị xóa theo (Hoàn tác lấy lại cả hai). **Ẩn / hiện bằng nút mắt và tag trước đây chỉ là xem; bây giờ khi video / timeline có shot, nhóm ẩn của scene ảnh hưởng cả video.** Đang phát hoặc tua theo shot thì nút mắt tạm không có tác dụng trên 3D (thoát timeline thì trả lại như cũ).
- **Lưu:** shot lưu cùng scene bằng nút **Lưu scene** (khóa `scenes`, thêm mảng `shots`; dữ liệu cũ không có `shots` đọc ra rỗng). Không lưu chung với "Lưu chuyển động". Gửi file .skp sang máy khác vẫn giữ đủ (lưu trong model).
- **Kiểm tra tự động:** `dev/test_shots.cjs` 16 (thêm, dời, đổi thời lượng, thời gian chuyển, nội suy camera, góc ngắn nhất qua ±π, khoảng trống), `dev/test_phasing.rb` 26 (lưu và đọc `shots`, bỏ dòng sai), `dev/test_ui.cjs` (Switch View, Add Current View và Alt + C, tua đúng camera và nhóm ẩn theo shot, phát, sửa / kéo shot, xóa scene kéo theo shot, lưu, nạp, dải nền, quay video thật qua MediaRecorder giả: hướng camera khung đầu / cuối và nhãn của nhóm ẩn). **Chưa xác minh trong SketchUp thật:** Alt + C (HtmlDialog có thể giữ phím), kéo shot bằng chuột, bay camera mượt khi xem trong SketchUp, video dài (quay thời gian thực), và chênh lệch khung hình giữa video và khung 3D khi tỉ lệ khác nhau.
- **Chưa làm:** thu phóng timeline bằng Alt + cuộn chuột, mờ dần cấu kiện theo shot, đặt shot tại vạch chạy (hiện nối vào cuối).

**0.19.0-beta.18 (cột phải kiểu D5, Export nhỏ ở góc, phím Space).** Thay đổi so với 0.19.0-beta.17. Đây là bản 2 trong 3 bản đưa giao diện về kiểu D5 (bản 3 đã có ở 0.19.0-beta.19).

- **Phím Space = phát / tạm dừng timeline** (như nút ▶; nút có ghi chú "phím Space"). Phát tiếp từ chỗ đang dừng, hết timeline thì Space phát lại từ đầu. Không phát khi đang gõ vào ô nhập chữ hoặc đang ở ô chọn (khi đó Space là dấu cách hoặc mở danh sách) và khi giữ Ctrl / Alt / Cmd. Đang đứng ở một nút thì Space vẫn phát và **không** bấm nút đó. Chưa có gì để phát thì không làm gì.
- **Cột phải có hai tab:** **Animation** và **Thiết lập** (nhớ tab đã chọn; mặc định Thiết lập). Tab Animation là bảng **7 thẻ kiểu animation lớn, xếp hai cột, mỗi thẻ có hình minh họa** (khối đang vào / ra khỏi chỗ lắp kèm mũi tên chỉ hướng): Theo Tách rời, Rơi xuống, Nâng lên, Bay vào, Bay lên, Hạ xuống, Bay ra. Thẻ chỉ bấm được khi đã chọn segment trên timeline (chưa chọn thì có dòng hướng dẫn); thẻ của kiểu đang dùng sáng lên. Tab Thiết lập giữ thuộc tính segment (tên, thời điểm, easing, nhịp, khoảng cách, hiện / ẩn, hiệu ứng, cấu kiện) và Tách rời / góc nhìn. Hình minh họa là hình tĩnh (D5 dùng hình động); các kiểu Pop In, Pop Out, Implode chưa có.
- **Export nhỏ ở góc dưới bên phải:** thẻ Xuất dời xuống cạnh phải của dải timeline (dải thời gian ngắn lại cho vừa). Nút **SVG, Ảnh, Video** (và Hủy video) thấy ngay, không phải mở thẻ; bấm tiêu đề "Xuất" để gập. **Tùy chọn xuất…** (màu, kiểu vẽ, đường guide, tốc độ lắp ráp, chất lượng video, kiểm tra video) mở ra thì thẻ lớn lên **phía trên**, phủ lên cột phải, đóng lại thì thu về cỡ nhỏ. Mọi tùy chọn và nút giữ nguyên chức năng. Thu nhỏ dải timeline quá thấp thì thẻ Xuất cuộn bên trong.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 630 (tab cột phải, 7 thẻ có hình và xếp hai cột, thẻ khóa khi chưa chọn segment, đổi mẫu từ thẻ, vị trí thẻ Xuất không che nút Lưu hay dải thời gian, mở / đóng Tùy chọn, Space phát / dừng / không phát trong ô nhập, ô chọn, Ctrl + Space, khi đứng ở nút). **Chưa xác minh trong SketchUp thật:** phím Space (HtmlDialog của SketchUp có thể giữ lại phím trước khi tới hộp thoại; nếu Space không chạy thì cần báo lại), cách hiển thị hình minh họa SVG, và độ vừa của thẻ Xuất ở cỡ cửa sổ nhỏ.

**0.19.0-beta.17 (cột trái kiểu D5: Scene, Tag, Object).** Thay đổi so với 0.19.0-beta.16. Đây là bản 1 trong 3 bản đưa giao diện về kiểu D5 (bản 2: cột phải và Export nhỏ ở góc dưới phải; bản 3: làn Shot).

- **Cột trái xếp dọc đúng thứ tự D5:** **Scene** (danh sách góc camera, mở sẵn), **Tag**, **Object**. Thẻ Cây cũ đổi tên thành tab **Object**, bảng **Thứ tự lắp** thành tab thứ hai của cùng bảng (chọn tab nào được nhớ). Không mất tính năng nào của hai bảng cũ.
- **Tag:** liệt kê các tag có trong mô hình đang xem (theo thứ tự xuất hiện, kèm số mảnh). Nút mắt ẩn / hiện tag **chỉ trong khung 3D của Diagram**: không đổi tag trong SketchUp và không ghi gì vào model. Một mảnh bị ẩn nếu chính nó hoặc nhóm cha của nó mang tag đang ẩn (như SketchUp). Scene **lưu luôn các tag đang ẩn** (theo tên tag); bấm scene thì áp dụng lại. **Hiện tất cả** bỏ cả tag ẩn lẫn nhóm ẩn. Làm mới sơ đồ thì trạng thái ẩn được xóa. Tag tắt sẵn trong SketchUp vẫn không có trong sơ đồ (đúng như cũ).
- **Object:** mỗi nhóm có nút mắt (ẩn / hiện, từ beta.16) và nút **khóa**. Khóa = **không bấm chọn được trên khung 3D** (tia chọn bỏ qua mảnh đó, mảnh phía sau vẫn chọn được), vẫn hiện bình thường, không đổi gì trong model, chỉ trong phiên mở hộp thoại. Nhóm ẩn (mắt hoặc tag) cũng không bấm chọn được. Khóa nhóm cha thì khóa hết nhóm con.
- **Kiểm tra tự động:** `dev/test_scenes.cjs` 14, `dev/test_scene.rb` 39 (tên tag của từng mảnh, gồm tag của nhóm cha), `dev/test_ui.cjs` 609 (bảng Tag, ẩn tag, scene lưu và áp dụng tag, khóa và chọn trên 3D, tab Object / Thứ tự lắp). **Chưa xác minh trong SketchUp thật:** tag thật của model (tên tag đọc bằng `entity.layer.name`), độ chật của cột trái khi mở cả Scene, Tag và Object ở cửa sổ nhỏ (danh sách cuộn bên trong), kéo thả trong tab Thứ tự lắp.

**0.19.0-beta.16 (Scene: lưu và chuyển nhanh góc nhìn).** Thay đổi so với 0.19.0-beta.15.

- **Thẻ Scene** (cột trái, gập sẵn, mở bằng tiêu đề **Scene**): một scene lưu **góc nhìn 3D** (xoay, zoom, pan) và **các nhóm đang ẩn**, kèm **ảnh thu nhỏ**. **+ Scene** lưu từ khung 3D đang xem; bấm một scene để khung 3D về đúng góc và ẩn đúng nhóm; **Cập nhật** ghi đè scene đang chọn theo góc đang xem; **Nhân bản**, **Xóa**, **Hoàn tác**; bấm đúp tên để đổi tên (tên không trùng, không trống); sắp xếp bằng ▲ ▼ hoặc kéo thả hàng. Scene đang khớp góc nhìn hiện tại có dấu ●. **Lưu scene** mới ghi vào model (khóa riêng `VGD_DiagramPhasing/scenes`, không đụng segment; một thao tác, Ctrl+Z hoàn tác được).
- **Nút mắt trong Cây:** ẩn / hiện từng nhóm (hoặc cả nhóm cha) **chỉ trong khung 3D** và ảnh thu nhỏ của scene. Ảnh xuất, video, timeline, bấm chọn vẫn thấy đủ mọi mảnh (chưa đổi hành vi xuất). **Hiện tất cả** bỏ mọi nhóm đang ẩn. Làm mới sơ đồ thì trạng thái ẩn được xóa.
- **Chưa làm (làn Shot đã có từ 0.19.0-beta.19):** nhập từ scene của SketchUp (đã chọn: scene tạo riêng trong Diagram, không đụng scene SketchUp).
- **Kiểm tra tự động:** `dev/test_scenes.cjs` 11 (thêm, cập nhật, đổi tên, xóa, nhân bản, sắp xếp, so khớp góc nhìn), `dev/test_phasing.rb` 24 (lưu scene, nhóm ẩn bằng `persistent_id`, không đụng segment), `dev/test_ui.cjs` 589 (nút mắt, ảnh thu nhỏ khác nhau khi ẩn nhóm, kéo thả hàng, lưu, nạp, dữ liệu hỏng). **Chưa xác minh trong SketchUp thật:** ảnh thu nhỏ (chụp từ khung 3D bằng canvas), kéo thả hàng scene, lưu và đọc lại scene trong model, và độ chật của cột trái khi mở cả ba thẻ ở cửa sổ nhỏ.

**0.19.0-beta.15 (timeline dễ dùng hơn: phủ hết bảng, quét chọn nhiều, kéo bước thả vào).** Thay đổi so với 0.19.0-beta.14.

- **Timeline phủ hết bề ngang.** Thước thời gian và các làn luôn kéo dài đến mép phải của bảng (trước đây dừng ở giữa khi có ít segment); đổi cỡ cửa sổ hoặc kéo thanh chia thì tự vẽ lại.
- **Kéo bước thả vào timeline.** Kéo tiêu đề "Bước N" trong bảng Thứ tự lắp thả lên timeline: tạo MỘT segment cho cả bước, đặt đúng giây và làn nơi thả, tên "Bước N". Chỗ thả đã có segment thì tự sang làn trống gần nhất (không từ chối). Nút **→ TL** ở mỗi bước đưa cả bước vào cuối timeline, dùng khi kéo thả không chạy trong SketchUp (**chưa xác minh trong SketchUp thật**).
- **Quét chọn và chọn nhiều.** Kéo khung từ chỗ trống để chọn mọi segment mà khung chạm tới (giữ Ctrl hoặc Shift để cộng thêm); Ctrl / Shift + bấm để thêm hoặc bỏ từng segment; bấm chỗ trống để bỏ chọn. Với nhóm đang chọn: kéo một segment thì cả nhóm dời cùng khoảng (không đi quá mép trái / làn đầu, đè segment ngoài nhóm thì từ chối cả nhóm); Sao chép, Cắt, Dán, Nhân bản, Xóa áp dụng cho cả nhóm (dán đặt cả nhóm sau cùng, không chồng); đổi mẫu chuyển động, easing, nhịp, hiện / ẩn, Rotate / Bounce áp dụng hàng loạt. Tên, thời điểm, làn và cấu kiện chỉ sửa khi chọn một segment. Solo chỉ cho một segment.
- **Timeline và thứ tự lắp độc lập, có nút đồng bộ.** Segment tạo từ bước nhớ số bước. Khi bảng Thứ tự lắp đổi mà segment không còn giống (khác cấu kiện hoặc bước không còn), segment có viền nét đứt và nút **Cập nhật từ thứ tự (N)** bật; bấm để lấy lại cấu kiện theo bảng (giữ thời gian, làn, mẫu chuyển động, mục ngoài phạm vi; Hoàn tác được). Segment tự tạo không bao giờ bị đổi. Timeline cũ đã lưu từ trước bản này chưa có số bước nên không được đánh dấu lệch; kéo lại bước vào timeline để có.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 86 (hàm thuần chọn nhiều, thả bước, đồng bộ), `dev/test_ui.cjs` 557 (kéo thả thật trong Chromium), `dev/test_phasing.rb` lưu số bước. **Chưa xác minh trong SketchUp thật** (kéo thả HTML5 và sự kiện chuột trong hộp thoại SketchUp).

**0.19.0-beta.14 (MP4 H.264 dựng thẳng trong hộp thoại).** Thay đổi so với 0.19.0-beta.13. Dựa trên kết quả "Kiểm tra video" bạn gửi: SketchUp 2024 (Chrome 112) mã hóa được H.264 bằng WebCodecs.

- **MP4 không còn cần chương trình ngoài.** Nút Video > MP4 vẽ từng khung (đủ khung/giây), mã hóa H.264 Baseline bằng WebCodecs rồi ghép file MP4 bằng bộ ghép tự viết (`mp4mux.js`: hộp ftyp, moov trước mdat nên phát được ngay, thời lượng đúng n / fps). Mức H.264 tự chọn theo kích thước và khung/giây. Có nút **Hủy video** khi đang dựng.
- **Thứ tự dùng:** 1) H.264 trong trình duyệt; 2) ffmpeg đi kèm (beta.10) nếu cỡ video này trình duyệt không mã hóa được; 3) MP4 bị khóa nếu cả hai không có. Thư mục `ffmpeg/` và mã Ruby `mp4_export.rb` vẫn được giữ làm dự phòng (Mac, hoặc máy khác kết quả kiểm tra); **nếu bản này chạy tốt trên SketchUp của bạn có thể bỏ hẳn, RBZ nhẹ đi khoảng 2,3 MB.**
- Định dạng gói của bộ mã hóa được nhận ra theo kết quả thật (có cấu hình avcC kèm theo thì là gói có tiền tố độ dài, không thì Annex B tự đổi), để chạy được cả khi Chrome 112 xử lý tùy chọn `avc.format` khác bản mới.
- **Kiểm tra tự động:** `dev/test_mp4mux.cjs` 10 (cấu trúc hộp MP4, avcC, Annex B), `dev/test_ui.cjs` 527. Với H.264 THẬT do Chromium mã hóa, file MP4 được `ffprobe` đọc: H.264, đúng kích thước, đủ số khung, đúng thời lượng (30 và 60 khung/giây, 568 và 1280 px, cả hai kiểu gói), và chính trình duyệt cũng phát được. CI cài ffprobe để chạy phần này.
- **Chưa xác minh trong SketchUp thật:** bản Chrome 112 trong SketchUp có chạy đúng cả đường `avc` lẫn `annexb` không (cả hai đã thử trong Chromium mới hơn); chạy với video dài hoặc 4K; trên Mac (SketchUp Mac dùng trình duyệt khác: chưa biết có WebCodecs H.264).

**0.19.0-beta.13 (thao tác xem 3D giống SketchUp).** Thay đổi so với 0.19.0-beta.12. Chưa xác minh trong SketchUp thật; chạy thử trong Chromium bằng chuột giả lập.

- **Chuột giữa kéo = xoay** quanh tâm nhìn; **Shift + chuột giữa kéo = pan** (dời tâm nhìn, mô hình đi theo con trỏ); **cuộn = zoom về phía con trỏ** (điểm dưới con trỏ đứng yên); **nhấp đúp chuột giữa = xem vừa toàn bộ** (tâm nhìn về giữa mô hình, độ xa về mặc định, giữ góc đang xem). Rê chuột lên khung 3D để xem gợi ý.
- **Chuột trái không còn xoay** (giống SketchUp): chỉ để bấm chọn khi đặt thứ tự bằng cách bấm trên 3D. **Máy không có chuột giữa (laptop, bàn di chuột) hiện chưa xoay hay pan được**; cần phím thay thế thì báo để làm tiếp.
- **Xoay không bị chặn góc dọc:** kéo qua đỉnh thì camera lật đầu liền mạch (trước đây dừng ở gần đỉnh).
- Chọn một góc nhìn có sẵn (ô Góc nhìn) đưa tâm nhìn về giữa mô hình, nên pan xong không bị lạc. Ảnh và video xuất vẫn tự căn vừa toàn bộ theo góc đang xem; pan và zoom không đổi khung xuất.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 508 (kéo trái không xoay, giữa xoay, Shift + giữa pan đúng quãng, zoom về phía con trỏ, lật qua đỉnh và về lại, nhấp đúp, bấm rồi kéo ngay không bị coi là nhấp đúp). Đã thử bỏ phần zoom về phía con trỏ: test bắt được.
- **Chưa xác minh:** cảm giác tốc độ xoay và pan trên SketchUp thật; chuột giữa trong hộp thoại của SketchUp có nhận đủ sự kiện không (một số chuột / trình điều khiển gửi chuột giữa theo cách khác).

**0.19.0-beta.12 (hiệu ứng phụ Rotate và Bounce).** Thay đổi so với 0.19.0-beta.11. Chưa xác minh trong SketchUp thật; chạy thử trong Chromium (WebGL swiftshader).

- **Hai ô mới trong thuộc tính segment, mục "Hiệu ứng phụ"**, mặc định tắt (model và video cũ không đổi), bật tắt được hoàn tác.
- **Xoay (Rotate):** mỗi cấu kiện bắt đầu lệch một góc từ 30 đến 120 độ (mỗi cấu kiện một góc, một trong hai chiều, cố định nên phát lại hay kéo thanh thời gian đều ra đúng góc đó) quanh trục đứng Z qua tâm của chính nó, rồi xoay dần về góc 0 đúng lúc vào chỗ lắp. Mẫu rời đi (Ascend, Descend, Fly out) thì ngược lại: từ góc 0 xoay dần ra góc ban đầu.
- **Nhún (Bounce):** ngay khi cấu kiện vào chỗ lắp thì phình lên tối đa 8 % rồi về đúng cỡ trong 0,3 giây. Chỉ cho mẫu đi vào; mẫu rời đi không nhún. Timeline dài thêm 0,3 giây khi có Bounce để nhịp cuối không bị cắt.
- Chạy chung một chỗ tính tư thế (`poseParts`) nên hiệu ứng có cả ở khung 3D, video WebM và MP4.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 69, `dev/test_ui.cjs` 494, `dev/test_phasing.rb` 19. Đã thử bỏ phần đặt góc xoay: test bắt được.
- **Chưa làm (để sau, như đã chốt):** Pop In, Pop Out, Implode. **Chưa xác minh:** trông có đẹp không trên model thật (xoay quanh trục Z của từng tấm có thể làm các tấm dài trông lệch), hiệu năng khi có nhiều cấu kiện.

**0.19.0-beta.11 (sửa lỗi của beta.10).** Thay đổi so với 0.19.0-beta.10: sửa `Tải lại code` (bản beta.10 báo cảnh báo "hằng số bị định nghĩa lại" vì chưa dọn module xuất MP4; nay dọn đủ và `dev/test_reload.rb` bắt lỗi này), hộp thoại giả của test có `set_on_closed`. Không đổi hành vi xuất MP4.

**0.19.0-beta.10 (xuất MP4 bằng ffmpeg đi kèm).** Thay đổi so với 0.19.0-beta.9. Mọi thứ mới chạy thử bằng đối tượng giả lập, Chromium và máy chạy CI của GitHub, **chưa xác minh trong SketchUp thật**.

- **Xuất MP4:** chọn MP4 ở nút Video. Cửa sổ vẽ từng khung (đúng thời điểm i / số khung giây nên luôn đủ khung), gửi sang Ruby; Ruby ghép bằng ffmpeg đi kèm rồi chép file về nơi bạn chọn. Có thanh tiến độ trên dòng trạng thái và nút **Hủy video**. Ruby chạy bản sao ffmpeg trong thư mục tạm chỉ có ký tự ASCII, xóa sau khi xong.
- **ffmpeg đi kèm** (`ffmpeg/`, FFmpeg 7.1.1, LGPL 2.1, xem `LGPL_NOTICE.txt`): bản dựng tối giản, không có x264, nên **video do hệ điều hành nén**: Windows 64-bit dùng Media Foundation (`h264_mf`), macOS (Apple Silicon và Intel) dùng VideoToolbox (`h264_videotoolbox`). Windows 1,7 MB, macOS 3,4 MB; RBZ tăng khoảng 2,3 MB. Dựng và thử tự động bằng `.github/workflows/vgd-render-ffmpeg.yml`: máy Windows và macOS của GitHub đã ghép thử 30 khung PNG ra MP4 H.264 đúng thời lượng.
- **Không dùng được thì báo rõ, không hỏng:** hệ khác Windows / macOS hoặc thiếu file thì mục MP4 vẫn như trước (chỉ chọn được khi trình duyệt tự quay được MP4). Windows bản "N" (thiếu Media Feature Pack) hoặc bộ mã hóa lỗi thì thông báo lỗi kèm gợi ý xuất WebM.
- **Kiểm tra tự động:** `dev/test_mp4.rb` 18 (dòng lệnh, kiểm tra khung, tiến độ, Hủy, ffmpeg giả thành công / lỗi, và ffmpeg thật bản Linux với bộ mã hóa mpeg4 khi đặt `VGD_TEST_FFMPEG`), `dev/test_ui.cjs` 478, `dev/test_anim.cjs` 61 (beta.11: `dev/test_reload.rb` 28). Đã thử phá phần dọn trạng thái sau khi xong: test bắt được lỗi.
- **Cần thử trong SketchUp thật (chưa xác minh):** Ruby có chạy được ffmpeg từ thư mục tạm không; macOS có chặn file chạy chưa ký (đã ký tạm) không; Windows có hiện cửa sổ đen không (bản Windows liên kết kiểu cửa sổ nên đáng ra không); đường dẫn lưu có dấu tiếng Việt; thời gian ghép với video dài hoặc 4K; bản macOS Intel chỉ thử qua Rosetta.

**0.19.0-beta.9 (khối ống / bo cong, màu và texture của SketchUp, timeline không lẫn món cũ).** Thay đổi so với 0.19.0-beta.8. Mọi thay đổi này mới chạy thử bằng đối tượng giả lập và Chromium, **chưa xác minh trong SketchUp thật**.

- **Khối dạng ống và bo cong:** nhận khối từ SketchUp trước đây làm tròn tọa độ đến 1 mm (ống nhỏ bị méo) và coi mọi mặt là phẳng (mặt cong hiện thành các nấc răng cưa). Nay tọa độ giữ đến 0,01 mm và mặt cong (cạnh làm mượt / ẩn) gửi kèm pháp tuyến mượt nên vẽ nhẵn. Nguyên nhân là suy luận từ ảnh bạn gửi, chưa kiểm chứng trên model của bạn.
- **Màu và texture của SketchUp:** nhận màu, độ trong suốt và ảnh texture của vật liệu (mặt không tô lấy vật liệu của nhóm / thành phần chứa nó; mặt chỉ tô mặt sau thì lấy mặt sau). Ô mới **Dùng màu và texture của SketchUp** (Tùy chọn xuất > Màu và kiểu vẽ, mặc định bật, được nhớ): tắt thì về màu của bảng màu như trước. Kiểu Khung cạnh không dùng màu. Mảnh đang tô nổi bật (đang lắp) vẫn tô một màu. Giới hạn: mỗi texture tối đa 1,5 MB, tổng 8 MB (quá thì dùng màu trung bình của vật liệu); texture đi qua JPEG nên mất nền trong suốt của ảnh.
- **Timeline chọn món mới:** timeline chỉ còn segment của món đang chọn (segment của món khác vẫn nằm trong model, không bị mất khi lưu); món chưa có segment thì tạo từ các bước như lần đầu; đồng hồ, lựa chọn, lịch sử sửa và dấu "chưa lưu" của món cũ bị xóa. Segment trùng id giữa hai món được đổi id khi lưu.
- **Kiểm tra tự động:** `dev/test_scene.rb` 35, `dev/test_phasing.rb` 18, `dev/test_ui.cjs` 463, `dev/test_anim.cjs` 61. Đã thử phá phần reset timeline: test bắt được lỗi.
- **Cần thử trong SketchUp:** ống / bo cong có nhẵn không; vật liệu màu, trong suốt và texture có đúng không (texture đi qua `Texture#write` và `Face#mesh` với UV, chưa chạy trên SketchUp thật); dung lượng dữ liệu khi mô hình nhiều mặt cong (pháp tuyến và UV làm payload lớn hơn); khối có tỉ lệ không đều (nhóm bị kéo giãn) thì pháp tuyến chỉ gần đúng.

**0.19.0-beta.8 (nút Kiểm tra video, để quyết định cách xuất MP4).** Thay đổi so với 0.19.0-beta.7. Bản này CHƯA xuất được MP4; nó chỉ đo xem máy của bạn làm được cách nào.

- **Bối cảnh:** MP4 hiện bị khóa vì trình duyệt trong SketchUp có vẻ không mã hóa được H.264. Repo `tejaswigowda/ffmpeg-webCLI` chỉ là ứng dụng web (giấy phép GPL-3.0, 288 MB) nạp **ffmpeg.wasm** (`@ffmpeg/core` 0.12.10, GPL-2.0 trở lên, khoảng 31 MB wasm) từ mạng; clone nó vào plugin không giúp gì. Cách dùng được là gói sẵn ba gói npm của ffmpeg.wasm, nhưng cần: thành phần GPL trong RBZ, bằng sáng chế H.264, mã hóa một luồng chậm, và Worker nạp được file cục bộ (chưa biết SketchUp có cho phép không). Chưa đưa gì của ffmpeg vào plugin.
- **Nút Kiểm tra video** (thẻ Xuất > Tùy chọn xuất > Video, cuối nhóm Video): thử thật mã hóa 5 khung bằng H.264 Baseline và High, VP9, VP8, AV1; hỏi MediaRecorder về MP4 và WebM; thử WebAssembly; thử Worker tạo từ blob, từ file, blob nạp file bằng `importScripts`, module nạp file bằng `import`; thử đọc file cục bộ. Cuối báo cáo là **Kết luận**: H.264 trực tiếp (không cần ffmpeg), ffmpeg.wasm khả thi, MP4 chứa VP9, hoặc giữ WebM. Có nút **Sao chép kết quả**; ô kết quả chọn được chữ để Ctrl+C.
- **Không ghi gì vào model, không gửi gì về Ruby.** Thêm file nhỏ `video_probe_worker.js` (một dòng `postMessage`) chỉ để thử Worker từ file; xóa được sau khi chốt hướng.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 445 (Chromium): 7 tình huống kết luận (H.264 báo hỗ trợ nhưng mã hóa thử hỏng thì không tính; Worker blob mà không nạp được file thì ffmpeg.wasm không khả thi...), nút chạy ra báo cáo đủ mục, không gửi lệnh về Ruby. Đã thử phá phần kết luận H.264: test bắt được lỗi. Trong Chromium của môi trường kiểm thử, H.264 mã hóa được, nhưng Worker từ file và đọc file cục bộ bị chặn ("origin null"): SketchUp cũng mở trang từ `file://` nên khả năng cao ffmpeg.wasm gặp lỗi tương tự.
- **Việc cần bạn làm:** cài bản này, mở SketchUp, bấm Kiểm tra video, gửi lại nội dung báo cáo (hoặc ảnh chụp). Chưa có kết quả trong SketchUp thật.

**0.19.0-beta.7 (Solo, chặn chuột phải và bôi đen chữ).** Thay đổi so với 0.19.0-beta.6.

- **Solo:** nút **Solo** trên thanh công cụ timeline chạy riêng segment đang chọn, từ lúc bắt đầu tới lúc kết thúc của nó rồi dừng. Các cấu kiện ngoài segment đứng yên ở chỗ lắp. Bấm Solo lần nữa thì dừng. Bấm Phát, tua, hoặc xóa segment đang solo thì thoát solo. Video luôn chạy cả timeline.
- **Chuột phải:** chặn menu của trình duyệt (View page source, Inspect) trên toàn hộp thoại. Menu riêng của segment trên timeline vẫn mở. Chuột phải để dành cho các tính năng sau này. Hệ quả: trong ô nhập không còn menu chuột phải Dán / Sao chép; dùng Ctrl+V / Ctrl+C.
- **Chuột trái:** không còn bôi đen văn bản (nhấp đúp hay kéo chuột trên chữ). Các ô nhập vẫn chọn được chữ để sửa.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 432 (Chromium): Solo (khóa khi chưa chọn, chạy từ 1 giây, cấu kiện ngoài segment đứng yên, dừng ở cuối segment, thoát khi tua, bấm Phát hoặc xóa segment), chuột phải bị chặn trên 7 vùng khác nhau, bôi đen bị chặn nhưng ô nhập vẫn chọn được. Đã thử phá cả ba phần: 4 test bắt được lỗi.
- **Chưa làm:** mẫu Pop In, Pop Out, Implode (chờ phần co giãn ở 0.21); đồng bộ bảng Thứ tự lắp với timeline.
- **Chưa kiểm tra trong SketchUp thật:** việc chặn menu chuột phải trong `UI::HtmlDialog` (CEF của SketchUp). Phím tắt F12 hoặc Ctrl+U nếu SketchUp có bật thì chưa chặn.

**0.19.0-beta.6 (khoảng cách bay theo đơn vị SketchUp, ẩn / hiện trước và sau).** Thay đổi so với 0.19.0-beta.5. Trong thuộc tính segment thêm:

- **Khoảng cách bay:** ô số kèm đơn vị của file SketchUp đang mở (Model Info > Units: mm, cm, m, in, ft) và ô **Tự động**. Tự động là cách tính cũ (đẩy ra khỏi tâm cộng nửa kích thước cấu kiện). Bỏ tích Tự động thì ô số mở, lấy số tự tính làm điểm xuất phát để sửa; mọi cấu kiện trong segment bay đúng khoảng cách đó. Nhập dấu phẩy hoặc dấu chấm đều được; chữ, số 0, số âm bị từ chối và báo. Mẫu **Theo Tách rời** không dùng ô này (dùng khoảng cách ở mục Tách rời), nên ô bị khóa.
- **Hiện cấu kiện:** hai ô **Trước khi bắt đầu** và **Sau khi kết thúc**. Mặc định như D5: mẫu đi vào ẩn trước, hiện sau; mẫu rời đi hiện sẵn trước.
- **Ruby:** `Dialog.length_unit` đọc đơn vị chiều dài của model và gửi `onUnits` mỗi lần làm mới. Không đọc được thì dùng mm. Dữ liệu 3D và dữ liệu lưu trong model luôn là mm; đơn vị chỉ để hiển thị và nhập.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 418 (Chromium): khóa ô khi dùng Theo Tách rời, nhập 2000 mm bay đúng 2000 mm theo +Z, đổi đơn vị m, ft, in (1,5 m = 1500 mm; 1500 mm hiện 4,92 ft; 10 in = 254 mm), đơn vị lạ bị bỏ qua, nhập chữ và số 0 bị từ chối, ẩn hiện trước và sau. `dev/test_anim.cjs` 61, `dev/test_tree.rb` 68. Đã thử phá phần khoảng cách và đơn vị: 8 test bắt được lỗi.
- **Chưa làm:** mẫu Pop In, Pop Out, Implode; đồng bộ bảng Thứ tự lắp với timeline.
- **Chưa kiểm tra trong SketchUp thật:** `model.options['UnitsOptions']['LengthUnit']` trả đúng mã đơn vị (0 in, 1 ft, 2 mm, 3 cm, 4 m) trên SketchUp 2022 trở lên; chỉ mới thử bằng đối tượng giả lập. Định dạng hiển thị dạng "feet và inch" của SketchUp được hiện thành feet thập phân.

**0.19.0-beta.5 (nhịp, easing, sắp xếp theo trục).** Thay đổi so với 0.19.0-beta.4. Trong thuộc tính segment (cột phải), dưới Mẫu chuyển động, thêm:

- **Easing:** Êm hai đầu (mặc định), Đều, Êm cuối. Đổi đường cong tốc độ của từng cấu kiện.
- **Nhịp:** thanh trượt 0 đến 1. 0 là **nối tiếp** (mỗi cấu kiện chạy riêng, nối đuôi nhau), 1 là **đồng loạt** (cả nhóm cùng bay). Số hiện bên phải thanh; chỉ ghi vào segment khi nhả chuột, để Hoàn tác không bị đầy.
- **Sắp xếp:** Thứ tự nhập, Trục X, Trục Y, Trục Z, Từ tâm ra. Quyết định cấu kiện nào chạy trước khi nhịp không phải đồng loạt. Cấu kiện cùng tọa độ giữ thứ tự nhập.
- **Đảo chiều:** chạy ngược thứ tự đã sắp (ví dụ trục X từ lớn xuống nhỏ). Tôi thêm ô này vì mỗi trục đều cần chiều ngược; D5 cũng có.
- Mỗi thay đổi là một thao tác Hoàn tác được và đánh dấu chưa lưu; giá trị sai bị từ chối chứ không âm thầm đưa về mặc định. Khung 3D, video và dữ liệu lưu trong model đều dùng các trường này sẵn (đã có từ 0.18).
- **Kiểm tra tự động:** `dev/test_ui.cjs` 399 (Chromium): giá trị hiển thị, easing (Đều đi xa hơn Êm hai đầu ở 1/6 thời gian), nhịp 0 và 1, trục X, đảo chiều, trục Z cùng độ cao, Hoàn tác. `dev/test_anim.cjs` 56. Đã thử phá phần đảo chiều: 4 test bắt được lỗi.
- **Chưa làm:** ẩn / hiện trước và sau khi chạy, khoảng cách bay theo đơn vị SketchUp, mẫu Pop In / Pop Out / Implode, đồng bộ bảng Thứ tự lắp.
- **Chưa kiểm tra trong SketchUp thật:** thứ tự trục X, Y, Z theo trục của model trong SketchUp (tính từ tâm từng nhóm, đơn vị mm); chạy trên mô hình lớn.

**0.19.0-beta.4 (giao diện gọn kiểu D5, phát theo timeline, mẫu chuyển động).** Thay đổi so với 0.19.0-beta.3.

- **Gọn hơn, khung 3D to hơn:** chữ và nút nhỏ (12 px), thẻ thấp, cột mặc định hẹp (trái 230, phải 240, timeline 150 px). Cột trái xếp **dọc** hai bảng có tiêu đề gập được: **Cây** và **Thứ tự lắp**. Hai nút ở góc trên phải **ẩn / hiện cột trái và cột phải** (nhớ cho lần mở sau). Công tắc **Số** và **Khung** nhỏ lại, nằm hai góc trên của khung 3D.
- **Thuộc tính ở cột phải:** bảng thuộc tính segment chuyển khỏi dải timeline sang đầu cột phải (như D5), timeline được rộng hết ngang. **Xuất** và **Tùy chọn xuất** gộp thành một thẻ **Xuất** gập (mặc định đóng).
- **Thanh phát:** giữa khung 3D và timeline có nút **Phát / Tạm dừng**, **về đầu**, **tới cuối**, thời gian `0:01.8 / 0:04.0` và nút Đặt lại. Có segment thì Phát chạy theo timeline: **vạch chạy** trên timeline, cấu kiện bay theo nhịp, ẩn hiện trước và sau theo từng segment. Bấm hoặc kéo trên thước thời gian để tua. Một cấu kiện nằm trong nhiều segment thì lấy segment đã bắt đầu gần nhất. Cấu kiện không thuộc segment nào đứng yên ở chỗ lắp. Chưa có segment thì Phát lắp ráp vẫn chạy theo bước cũ.
- **Mẫu chuyển động** (trong thuộc tính segment): **Theo Tách rời** (như cũ), **Rơi xuống** (Drop), **Nâng lên** (Rise), **Bay vào** (Fly in), **Bay lên** (Ascend), **Hạ xuống** (Descend), **Bay ra** (Fly out). Rơi xuống và Nâng lên đi theo trục Z; Bay vào và Bay ra theo hướng từ tâm mô hình; ba mẫu rời đi (Bay lên, Hạ xuống, Bay ra) hiện sẵn ở chỗ lắp rồi rời đi. Khoảng cách tự tính (chưa chỉnh được theo segment).
- **Video theo timeline:** khi có segment, video chạy đúng timeline (cùng bộ tính với khung 3D). Chưa có segment thì video dùng bước lắp như cũ. Các mục tốc độ lắp ráp trong Tùy chọn xuất chỉ còn tác dụng cho trường hợp chưa có segment và khi tạo segment từ bước cũ lần đầu.
- **Sửa khi kiểm tra:** phím nhớ trạng thái gập bảng dùng khóa riêng, trước đó trùng khóa với cỡ thanh chia. Các test "nhớ sau khi mở lại" từng chập chờn vì một đoạn khởi tạo của test đọc `localStorage` quá sớm; đã bỏ.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 388 (Chromium): bảng cột trái gập, thanh phát, tua, phát hết, tạm dừng, vạch chạy, ẩn hiện cột, thẻ Xuất, từng mẫu (hướng và ẩn hiện), video theo timeline. Đã thử phá phần ẩn hiện và vị trí: 2 test bắt được lỗi. `dev/test_anim.cjs` 51, `dev/test_phasing.rb` 13.
- **Chưa làm:** bảng Thứ tự lắp chưa đồng bộ với timeline (sửa bảng sau khi đã có segment thì timeline giữ nguyên); chưa có thanh trượt nhịp, easing, sắp xếp theo trục, khoảng cách, đảo chiều trong giao diện (đã có trong mô hình); mẫu Pop In, Pop Out, Implode.
- **Chưa kiểm tra trong SketchUp thật:** ý nghĩa các mẫu là do tôi định nghĩa theo tên gọi của D5, chưa đối chiếu với D5; phát và tua mượt trong `UI::HtmlDialog` với mô hình lớn; ẩn / hiện cột; kéo thả.

**0.19.0-beta.3 (bố cục kiểu D5: khung 3D lớn, cột và timeline kéo được).** Thay đổi so với 0.19.0-beta.2.

- **Ba cột:** cây và Thứ tự lắp bên trái; **khung 3D lớn nhất** ở giữa; cột phải gồm nhóm **Xuất**, **Tách rời và góc nhìn** và **Tùy chọn xuất** (gập). Dải **Chuyển động** nằm dưới cùng, trải suốt chiều ngang.
- **Kéo giãn:** kéo thanh chia để đổi độ rộng cột trái, cột phải và chiều cao dải timeline. Thanh chia cũng điều khiển được bằng bàn phím (mũi tên, Shift để bước lớn) và nhấp đúp để về mặc định. Cỡ được nhớ cho lần mở sau. Khung 3D luôn còn tối thiểu 240 px.
- **Cỡ cửa sổ:** mặc định 1040 × 780; tối thiểu **800 × 640** (chiều cao giảm từ 760 theo yêu cầu, chiều rộng tối thiểu tăng từ 720 lên 800 để ba cột không chồng nhau).
- **Sửa khi kiểm tra:** giá trị kích thước video bị `NaN` do trùng tên hằng số với giới hạn kích thước xuất (đã đổi tên thanh chia thành `PANEL_*`); thanh "Số" và "Khung" trên khung 3D xuống dòng khi khung hẹp.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 356 (Chromium): bố cục mặc định (khung 3D ≥ 400 × 300 px), kéo từng thanh chia và kiểm tra độ rộng đổi đúng, giới hạn khi kéo quá mức, bàn phím, nhớ cỡ sau khi tải lại, nhấp đúp về mặc định, cỡ 800 × 640 không tràn. Đã phá chiều kéo của thanh chia: 3 test bắt được.
- **Chưa làm (beta.4):** Phát lắp ráp và video vẫn chạy theo bước cũ; bảng Thứ tự lắp chưa đồng bộ với timeline.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước): kéo thanh chia trong `UI::HtmlDialog`.

**0.19.0-beta.2 (timeline chuyển động nhiều làn).** Thay đổi so với 0.19.0-beta.1. Dải **Chuyển động** nằm dưới cùng cửa sổ, trải suốt chiều ngang.

- **Segment trên làn:** mỗi segment là một khối trên làn (Làn 1, 2, 3...). Kéo khối để dời thời điểm và đổi làn (kéo xuống). Kéo mép phải để đổi thời lượng. Không cho chồng lên segment khác trên cùng làn; thao tác bị từ chối sẽ báo lý do và giữ nguyên.
- **Thuộc tính** (bên phải dải): tên, bắt đầu, thời lượng, làn, và danh sách cấu kiện. Một cấu kiện có thể nằm trong nhiều segment. Cấu kiện ngoài phạm vi đang chọn được giữ nguyên khi sửa.
- **Thao tác:** + Segment, Hoàn tác, Sao chép, Cắt, Dán (vào cuối làn đang chọn), Nhân bản (đặt sau các segment của làn), Xóa. Chuột phải trên segment có menu tương tự; bấm đúp để đổi tên.
- **Lưu chuyển động:** chỉ ghi vào model khi bấm nút; ghi trong một thao tác (Ctrl+Z hoàn tác). Cấu kiện không còn trong model được bỏ và báo.
- **Dữ liệu cũ:** lần đầu chưa có segment, dải tự tạo từ các bước hiện có, mỗi bước một làn. Chưa lưu cho tới khi bấm **Lưu chuyển động**. Làm mới khi còn thay đổi chưa lưu thì báo rõ là bỏ thay đổi đó.
- **Cửa sổ:** chiều cao tối thiểu tăng lên 760 px để chứa dải timeline. Ở cỡ hẹp, danh sách cấu kiện trong thuộc tính phải cuộn.
- **Chưa làm (beta.3):** Phát lắp ráp và video vẫn chạy theo bước cũ, chưa đọc segment. Bảng "Thứ tự lắp" chưa hiển thị số segment của mỗi cấu kiện, và vẫn ghi thuộc tính thứ tự cũ, nên chưa đồng bộ với timeline.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 344 (Chromium): hiện segment và làn, dữ liệu cũ tạo từ bước, dữ liệu hỏng khóa lưu, thêm, đổi tên, kéo dời và đổi thời lượng bằng chuột, từ chối khi chồng lên nhau, nhân bản, cắt và dán, xóa và hoàn tác, menu chuột phải, cấu kiện ngoài phạm vi, lưu, cảnh báo làm mới, bố cục 720 và 980. Đã thử phá kiểm tra chồng lấn: 8 test bắt được. `dev/test_anim.cjs` 46, `dev/test_phasing.rb` 12.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước): kéo thả trong `UI::HtmlDialog`, và `persistent_id` giữ qua lần lưu và mở lại.

**0.19.0-beta.1 (lưu segment trong model, tầng dữ liệu).** Thay đổi so với 0.18.0-beta.1. Bản này chưa có giao diện timeline; timeline nằm ở 0.19.0-beta.2.

- **Lưu segment trong model:** thuộc tính `VGD_DiagramPhasing` (một chuỗi JSON). Cấu kiện được định danh bằng `persistent_id`, giữ qua các lần lưu và mở lại.
- **Cấu kiện không tìm thấy** (đã xóa, gộp nhóm, mở file khác) bị bỏ khỏi segment và được đếm; không tự đoán cấu kiện thay thế.
- **Dữ liệu hỏng hoặc định dạng khác:** báo lỗi rõ, model không bị đổi.
- **Ghi trong một thao tác** (Undo được); lỗi thì hủy thao tác.
- **Kiểm tra tự động:** `dev/test_phasing.rb` 9 (đối tượng giả lập): mã hóa và giải mã, cấu kiện thiếu, khứ hồi JSON, định dạng lạ, JSON hỏng, ghi lỗi thì hủy thao tác. Đã thử phá đếm cấu kiện thiếu và thao tác hủy: test bắt được cả hai.
- **Chưa kiểm tra trong SketchUp thật:** `persistent_id` giữ qua lần lưu và mở lại; hành vi khi nhóm hoặc gộp cấu kiện (`onPidChanged`) chưa xử lý, sẽ làm ở beta.2.

**0.18.0-beta.1 (mô hình segment và bộ tính toán chuyển động).** Thay đổi so với 0.17.0-beta.2:

- **Bước 1 của chuyển động kiểu D5:** thêm mô-đun thuần `segments.js` (chưa có giao diện mới). Một **segment** là một nhóm cấu kiện cùng bay theo một nhịp. Mô-đun gồm:
  - **Sắp thứ tự:** theo thứ tự nhập, theo trục X, Y, Z, hoặc từ tâm cụm ra ngoài; có **đảo chiều**. Cấu kiện thiếu tọa độ xếp cuối.
  - **Nhịp:** một thanh trượt từ 0 (nối tiếp, từng cấu kiện chạy riêng) đến 1 (đồng loạt). Cấu kiện cuối luôn kết thúc đúng lúc segment kết thúc, không vượt khỏi thanh thời gian.
  - **Kiểu chuyển động (easing):** Ease In Out (mặc định), Linear, Ease Out (kiểu cũ của Phát lắp ráp).
  - **Ẩn/hiện:** mặc định segment mới **ẩn trước khi bắt đầu** và **hiện sau khi kết thúc**.
- **Bước cũ thành segment:** mỗi bước hiện có được coi là một segment đồng loạt, nên tương thích với cách phát lắp ráp và video cũ. Test kiểm tra vị trí khớp công thức hiện tại tại mọi thời điểm.
- **Chưa đổi hành vi:** Phát lắp ráp, video và ảnh vẫn chạy bằng code cũ. Lưu segment vào model (thuộc tính `VGD_DiagramPhasing`, định danh bằng `persistent_id`) và giao diện timeline chuyển sang 0.19.0.
- **Kiểm tra tự động:** `dev/test_anim.cjs` 29 (Node, không cần trình duyệt): chuẩn hóa dữ liệu lạ, ba kiểu nhịp, thanh trượt ở giữa, bất biến cho 300 trường hợp ngẫu nhiên, sắp theo trục và đảo chiều, easing, hiện/ẩn, tương thích với công thức hiện tại, và hiệu năng 500 cấu kiện. Đã thử phá nhịp, đảo chiều và easing: test bắt được cả ba.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước).

**0.17.0-beta.2 (sửa lỗi khung 3D bị kéo giãn).** Thay đổi so với 0.17.0-beta.1:

- **Sửa lỗi:** khung 3D bị kéo giãn / bóp méo và mô hình lệch khỏi ô khung xuất khi mở hoặc đóng mục Tùy chọn xuất, hoặc khi đổi cỡ cửa sổ từ nhỏ sang lớn. Nguyên nhân: bộ vẽ chỉ được đặt lại khi cửa sổ đổi cỡ, không đặt lại khi chính khung 3D đổi cỡ (ví dụ mở Tùy chọn làm khung thấp từ 532 px xuống 180 px mà bộ vẽ vẫn giữ 532 px). Nay khung 3D được theo dõi bằng `ResizeObserver` nên bộ vẽ luôn khớp cỡ khung.
- **Lộ trình:** thêm `docs/vgd_render/ROADMAP.md` (giao diện kiểu editor video, làm từng đợt, bản phác bố cục, quyết định còn mở). Đợt dựng bố cục mới chờ mẫu tham khảo của chủ dự án.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 312 (thêm: bộ vẽ khớp cỡ khung ở cửa sổ nhỏ, lớn, mở và đóng Tùy chọn xuất; mô hình vẫn giữa ô khung). Đã thử bỏ `ResizeObserver` để chắc test bắt lỗi; đã xem ảnh chụp trước và sau khi sửa.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước).

**0.17.0-beta.1 (tốc độ lắp ráp, công tắc mũi tên).** Thay đổi so với 0.16.0-beta.2:

- **Tốc độ lắp ráp** (Tùy chọn xuất → nhóm "Tốc độ lắp ráp"), dùng chung cho nút **Phát lắp ráp** và **video**, nhớ cho lần mở sau:
  - **Cấu kiện bay vào (giây):** thời gian một cấu kiện bay về chỗ lắp (0,2 đến 10).
  - **Kiểu nối bước:** **Chồng lên nhau** (bước sau bắt đầu khi bước trước chưa bay xong, như các bản trước) hoặc **Nối tiếp** (bước trước bay xong, nghỉ một lúc rồi mới tới bước sau).
  - **Bước sau bắt đầu sau / Nghỉ giữa hai bước (giây):** nhãn đổi theo kiểu nối. Chồng lên nhau: khoảng cách từ lúc bước này bắt đầu tới lúc bước sau bắt đầu. Nối tiếp: khoảng nghỉ sau khi bước trước bay xong (0 đến 10).
  - **Giữ hình cuối video (giây):** thời gian giữ hình lắp xong ở cuối video (0 đến 10).
  - Dòng bên dưới báo ngay tổng thời lượng: "N bước: phát lắp ráp X giây, video Y giây". Nhập số bằng dấu phẩy hoặc dấu chấm; không phải số thì trả lại giá trị cũ; quá giới hạn thì lấy mức giới hạn.
  - **Mặc định giữ đúng tốc độ các bản trước** (bay 0,7 giây, bước sau cách 0,35 giây, chồng lên nhau, giữ hình cuối 2 giây), nên video cũ không đổi. Nút Phát lắp ráp chốt tốc độ lúc bấm phát; đổi cài đặt giữa chừng chỉ áp dụng cho lần phát sau.
- **Công tắc Mũi tên chiều lắp** (cùng nhóm): bật / tắt mũi tên ở **ảnh theo bước**, **video** và **nút Phát lắp ráp** (trước đây nút Phát lắp ráp không có mũi tên; nay có, hiện ở 80% đầu thời gian bay như trong video). Mặc định bật. Tắt giữa lúc đang phát thì mũi tên biến mất ngay.
- **Lưu ý:** Phát lắp ráp, ảnh theo bước và video đọc thứ tự **đã lưu** (bấm **Lưu thứ tự**), như trước.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 307 (Chromium): giá trị mặc định, nhập dấu phẩy / chữ / vượt giới hạn, tổng thời lượng, nhớ sau khi mở lại, đo thời gian phát thật (chồng lên nhau và nối tiếp), vị trí cấu kiện lúc 1 giây ở kiểu nối tiếp, số khung video dựng từng khung đúng theo thời lượng (105 khung và 24 khung ở 30 khung/giây), mũi tên trong phát, ảnh theo bước, video và khi tắt giữa chừng. Đã thử phá kiểu nối tiếp và công tắc mũi tên ở cả bốn nơi để chắc test bắt lỗi; đã xem ảnh chụp nhóm mới.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước).

**0.16.0-beta.2 (nút Đảo thứ tự).** Thay đổi so với 0.16.0-beta.1:

- **Nút Đảo thứ tự** (thẻ Thứ tự lắp, cạnh Hoàn tác và Xóa hết): đảo cả dãy bước, bước đầu thành bước cuối, bước hai thành bước kế cuối... (ví dụ đang lắp từ ngoài vào trong thì bấm một lần để lắp từ trong ra ngoài). Các cấu kiện cùng bước vẫn cùng bước; cấu kiện chưa có thứ tự giữ nguyên. Chỉ sửa trong bảng, chưa ghi vào model cho tới khi bấm **Lưu thứ tự**; Hoàn tác được; đảo hai lần về như cũ. Nút bị khóa khi có dưới 2 bước. Phát lắp ráp, video và ảnh theo bước đọc thứ tự đã lưu, nên bấm **Lưu thứ tự** rồi mới thấy thứ tự mới ở đó.
- **Thanh Khung ở góc khung 3D gọn hơn:** nhãn "Khung xuất" rút thành "Khung" và tên tỉ lệ ngắn lại (16:9, 21:9, Tự do), để không che khung 3D ở cỡ cửa sổ nhỏ nhất.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 281 (thêm: đảo thứ tự đúng bước và số trong cây, nội dung Lưu chỉ gồm nhóm đổi số, Hoàn tác, đảo hai lần, khóa nút khi không có bước). Đã xem ảnh chụp ở cỡ 720 × 560.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước).

**0.16.0-beta.1 (khung xuất, xuất theo góc nhìn, video dựng từng khung).** Thay đổi so với 0.15.0-beta.1:

- **Khung xuất trên khung 3D:** hình chữ nhật đúng tỉ lệ ảnh và video sẽ xuất, căn giữa khung 3D, phần ngoài khung tối đi (kiểu khung render). Nút ở góc dưới bên phải khung 3D: công tắc **Khung** (bật / tắt, nhớ cho lần mở sau) và ô chọn tỉ lệ **16:9, 4:3, 1:1, 9:16, 21:9, Tự do**. Đổi tỉ lệ hoặc đổi cỡ cửa sổ thì khung đổi theo ngay. Chọn "Tự do" thì chuyển sang chất lượng video Tùy chọn để nhập kích thước.
- **Một tỉ lệ chung cho ảnh và video:** ảnh xuất không còn cố định 4:3; cạnh dài 1600 px, cạnh kia theo tỉ lệ (16:9 → 1600 × 900, 4:3 → 1600 × 1200, 1:1 → 1600 × 1600, 9:16 → 900 × 1600, 21:9 → 1600 × 686). Video các mức Nhanh / Chuẩn / Cao / Rất cao lấy cạnh ngắn 720 / 1080 / 1080 / 1440 px, cạnh dài theo tỉ lệ (16:9 vẫn đúng 1280 × 720, 1920 × 1080...). **Lưu ý:** mặc định là 16:9, nên ảnh xuất bản này là 1600 × 900 thay vì 1600 × 1200 như các bản trước (chọn 4:3 để về như cũ). Cỡ nhãn trên ảnh tỉ lệ theo cạnh ngắn của ảnh.
- **Xuất theo góc đang xem:** ảnh theo cụm, ảnh theo bước và video nhìn đúng hướng khung 3D đang xem (ô **Góc nhìn**: Trước trái / Trước phải / Sau trái / Sau phải, hoặc góc đã xoay tay), thay vì góc iso cố định; dùng cho món đồ không thẳng theo trục tọa độ. Hình tự phóng to / thu nhỏ vừa khung (chừa lề cho nhãn, không cắt cấu kiện kể cả khi tách rời xa hay lúc bay vào trong video). Ảnh tổng quan giữ 4 góc chuẩn (trước, phải, trên, iso theo trục) và **thêm ảnh `gocxem`** là góc đang xem.
- **Video dựng từng khung (WebM):** nếu trình duyệt có WebCodecs, mỗi khung được vẽ đúng thời điểm i / fps rồi mã hóa (VP9, hoặc VP8 nếu cần) và ghép thành file WebM, nên video luôn đủ khung/giây và mượt, máy chậm chỉ dựng lâu hơn (có hiện phần trăm). MP4 và máy không có WebCodecs (hoặc không mã hóa được cỡ đó) vẫn quay theo thời gian thực bằng MediaRecorder như trước, có thể giật; khi đó thanh trạng thái nói rõ.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 273 (Chromium): khung xuất (tỉ lệ, căn giữa, trong khung 3D, cỡ nhỏ nhất, công tắc, nhớ), kích thước ảnh theo tỉ lệ (đọc kích thước từ file PNG), cỡ video theo tỉ lệ, hướng nhìn của ảnh xuất và video theo từng Góc nhìn và theo xoay tay, tự căn vừa khung ở nhiều hướng và tỉ lệ, video từng khung ở 30 và 60 khung/giây (mỗi khung một gói, đúng cỡ, đúng thời lượng, đúng EBML, trình duyệt mở được), bộ mã hóa lỗi, và dự phòng quay thời gian thực. Đã đọc file WebM bằng ffprobe: 81 khung ở 30 khung/giây và 162 khung ở 60 khung/giây, đúng số khung, VP9. Đã thử phá hướng xuất và lề tự căn để chắc test bắt lỗi; đã xem ảnh chụp khung xuất, ảnh xuất và một khung hình lấy từ video.
- **Chưa kiểm tra trong SketchUp thật:** trình duyệt trong `UI::HtmlDialog` có WebCodecs (VideoEncoder) không và có mã hóa VP9 / VP8 ở 1080p, 1440p không (không có thì tự quay lại cách cũ), tốc độ dựng ở cỡ lớn, hiển thị khung xuất, và các mục chưa kiểm tra ở các bản trước. MP4 chưa dựng từng khung (vẫn thời gian thực).

**0.15.0-beta.1 (đường guide nét đứt).** Thay đổi so với 0.14.0-beta.1:

- **Đường guide nét đứt:** khi các cấu kiện đang tách rời, vẽ đường nét đứt từ vị trí đang tách về đúng chỗ gắn của nó (kiểu bản vẽ tách rời trục đo). Hiện ở khung 3D khi kéo Tách rời, ảnh tổng quan, ảnh theo bước và video lắp ráp; ảnh theo cụm không vẽ guide. Tách rời bằng 0 thì không có đường nào; video thì đường ngắn dần và biến mất khi cấu kiện vào chỗ.
- **Tùy chọn xuất, nhóm "Đường guide nét đứt":** **Kiểu** (Không có / Một đường ở tâm / Từ các góc, mặc định **Từ các góc**: nối các góc ngoài cùng của ván về chỗ gắn), **Độ đậm** (Mảnh / Vừa / Đậm), **Độ dài nét đứt** (Ngắn / Vừa / Dài). Tắt kiểu thì hai ô còn lại bị khóa. Màu guide theo bảng màu. Mọi lựa chọn được nhớ cho lần mở sau.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 234 (Chromium): giá trị mặc định, số đường theo từng kiểu, đầu đường đúng vị trí đang tách và đầu kia đúng chỗ gắn của chính ván đó (đã thử phá để chắc test bắt lỗi tọa độ), độ đậm và nét đứt, màu theo bảng màu, nhớ lại, ảnh tổng quan / theo cụm / theo bước, khung video. Đã xem ảnh chụp khung 3D và ảnh xuất.
- **Giới hạn:** guide vẽ **phủ lên** hình 3D (không bị mặt ván che như đường ẩn trong bản vẽ kiến trúc), nên kiểu "Từ các góc" với nhiều ván trông khá dày; khi đó dùng "Một đường ở tâm" hoặc giảm độ đậm.
- **Chưa kiểm tra trong SketchUp thật:** hiển thị trong `UI::HtmlDialog`, và các mục chưa kiểm tra ở các bản trước.

**0.14.0-beta.1 (bảng màu, kiểu vẽ, nền trong suốt, chất lượng video).** Thay đổi so với 0.13.0-beta.2:

- **Mục gập "Tùy chọn xuất"** (cột phải, dưới hàng Xuất). Mọi lựa chọn được nhớ cho lần mở sau.
- **Bảng màu** (dùng chung cho khung 3D, ảnh và video): **Mặc định** (như trước: khung 3D và nhãn theo theme giao diện, ảnh nền trắng), **Tối**, **Bản vẽ xanh** (nền xanh đậm, nét trắng), **Gỗ ấm**, **Xanh dương**. Mỗi bảng gồm nền, màu ván, màu cạnh, màu ván đang lắp, màu ván đã lắp, màu nhãn và chữ.
- **Kiểu vẽ:** **Đặc** (như trước, có đổ bóng), **Phẳng** (không đổ bóng), **Khung cạnh** (chỉ vẽ cạnh, mặt ẩn; vẫn bấm chọn được trên khung 3D).
- **Màu riêng:** ô chọn **Màu ván đang lắp** (màu ván đang bay vào, mũi tên và khi trỏ vào dòng cây) và **Màu nhãn** (viền nhãn, đường nối, chấm), ghi đè lên bảng màu; nút **Về màu mặc định** trả lại màu của bảng màu.
- **Nền trong suốt:** tick **Nền trong suốt khi xuất ảnh PNG** thì ảnh PNG không có nền (ghép vào bản vẽ, Canva, Photoshop). Không áp dụng cho JPG và video (JPG, video luôn có nền theo bảng màu).
- **Chất lượng video:** ô **Chất lượng**: **Nhanh** 1280 × 720, 30 khung/giây, 4 Mbps (như trước, mặc định); **Chuẩn** 1920 × 1080, 30, 8 Mbps; **Cao** 1920 × 1080, 60, 14 Mbps; **Rất cao** 2560 × 1440, 60, 24 Mbps; hoặc **Tùy chọn**: chọn tỉ lệ (16:9, 4:3, 1:1, 9:16 dọc, 21:9, Tự do), nhập rộng / cao (320 đến 4096 px, làm tròn thành số chẵn, đổi cạnh này thì cạnh kia đổi theo tỉ lệ), khung/giây (30 hoặc 60) và bitrate (2 đến 30 Mbps). Dòng bên cạnh cho biết cài đặt đang dùng. Cỡ nhãn và chữ trong video tỉ lệ theo cạnh ngắn của khung. Dùng cho cả WebM và MP4. Video quay theo thời gian thực nên mức Cao trở lên trên máy yếu có thể quay giật.
- **Sửa kèm:** dòng chú thích dưới video ("Đang lắp: ...") trước đây tính vị trí theo khung ảnh 1600 × 1200 nên nằm ngoài khung video 1280 × 720 (không thấy); nay nằm đúng đáy khung.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 211 (Chromium): bảng màu, kiểu vẽ (kể cả bấm chọn khi Khung cạnh), màu riêng, đọc điểm ảnh của PNG để kiểm nền trong suốt, mức chất lượng, nhập tay tỉ lệ / kích thước / số chẵn / giới hạn, nhớ lại, và quay video thử với bộ quay giả lập (đúng kích thước, khung/giây, bitrate, chú thích trong khung). Đã thử phá nền trong suốt và việc đổi tỉ lệ để chắc test bắt lỗi; đã xem ảnh chụp giao diện và ảnh xuất ở các bảng màu.
- **Chưa kiểm tra trong SketchUp thật:** trình duyệt trong SketchUp có quay được 1080p / 1440p / 60 khung mượt không (kiểm bằng bộ quay giả lập, không phải bộ quay thật ở kích thước lớn), bố cục mục gập, và các mục chưa kiểm tra ở các bản trước.

**0.13.0-beta.2 (nhãn dạt hai bên, chữ video nhỏ lại).** Thay đổi so với 0.13.0-beta.1:

- **Nhãn có đường dẫn dạt hai bên:** kiểu này nay xếp nhãn thành hai cột sát mép trái và mép phải, chữ **đứng yên**; chỉ đường nối và chấm chạy theo cấu kiện. Áp dụng cho khung 3D, ảnh xuất và video. Nhãn chia đều hai cột theo vị trí ngang của cấu kiện, trong cột xếp theo độ cao để đường nối không bắt chéo, nhãn nào cũng không chồng nhau và nằm trong khung. Tên dài quá 36% bề rộng khung thì cắt bớt (…).
- **Chữ không chạy theo ván:** vị trí nhãn tính theo chỗ LẮP của cấu kiện, nên kéo thanh Tách rời hay phát video thì chữ đứng yên, còn đầu đường nối bay theo cấu kiện (đổi góc nhìn thì nhãn được xếp lại). Ảnh xuất (không chuyển động) xếp theo vị trí hiện tại của cấu kiện.
- **Chữ video nhỏ lại:** nhãn trong video cao khoảng 28 px (cỡ chữ 15,6 px) thay vì 44 px; ảnh xuất giữ 44 px. Đường nối cũng mảnh hơn theo tỉ lệ. Kiểu chấm số và "số. tên" cũng nhỏ lại trong video.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 168 (Chromium): chia cột, sát mép, không chồng, thứ tự theo độ cao, chữ đứng yên khi điểm neo đổi, cắt tên dài, kéo Tách rời trong khung 3D, và quay video thử (chữ không đổi suốt video, đường nối đổi, nhãn nhỏ hơn ảnh). Đã thử phá chế độ "theo chỗ lắp" của video để chắc test bắt lỗi; đã xem khung video chụp từ bộ vẽ thật.
- **Chưa kiểm tra trong SketchUp thật** (như các mục trước). Lưu ý: nhãn sát mép khung nên đường nối khá dài khi mô hình nhỏ trong khung.

**0.13.0-beta.1 (cách đặt thứ tự lắp mới).** Thay đổi so với 0.12.0-beta.1:

- **Một dãy thứ tự chung:** thứ tự lắp nay là MỘT dãy cho mọi cấu kiện có hình học, không còn tính riêng theo từng cấp. Các cấu kiện **cùng số là cùng một bước** (được phép trùng, trước đây báo lỗi). Phát lắp ráp, video, ảnh theo bước và CSV đều theo dãy này; cấu kiện cùng bước bay vào cùng lúc. Nhóm chỉ chứa nhóm con (không có hình học) không cần thứ tự và bị bỏ qua.
- **Thẻ Thứ tự lắp (cột trái, cạnh thẻ Cây):** mỗi bước là một thẻ. Kéo một dòng thả vào **thẻ** thì cùng bước, thả vào **khe giữa hai thẻ** thì thành bước mới, thả vào mục **Chưa có thứ tự** thì bỏ thứ tự. Mỗi thẻ có ▲ ▼ (đổi chỗ bước), **Gộp lên** (nhập vào bước trên); mỗi dòng có **Tách** (ra bước riêng), ✕ (bỏ thứ tự), **+** (thêm vào cuối). Số bước luôn được đánh lại liên tục 1, 2, 3. Thẻ **Cây** vẫn có ô nhập số như cũ và luôn khớp với bảng.
- **Bấm trên khung 3D:** nút **Bấm trên 3D** (trong thẻ Thứ tự lắp) bật chế độ đặt thứ tự bằng cách bấm lần lượt từng cấu kiện: mỗi lần bấm là một bước mới ở cuối, giữ **Shift** khi bấm thì cùng bước với cấu kiện vừa bấm, bấm lại cấu kiện đã có thứ tự thì chuyển nó xuống cuối. Nhãn trên mô hình hiện số bước (chỉ ở cấu kiện đã bấm). Kéo chuột để xoay không bị tính là bấm.
- **Hoàn tác / Xóa hết:** **Hoàn tác** bỏ lần sửa gần nhất trong bảng, lần bấm 3D hoặc lần đề xuất (tối đa 50 lần); **Xóa hết** bỏ thứ tự của mọi cấu kiện (chưa lưu, hoàn tác được). Chỉ khi bấm **Lưu thứ tự** mới ghi vào model (Ctrl+Z hoàn tác được).
- **Đề xuất thứ tự:** nay đề xuất MỘT dãy chung từ dưới lên theo độ cao thấp nhất của cấu kiện; cấu kiện chênh cao không quá khoảng 5 mm cùng một bước (không còn đánh lại từ 1 ở từng lớp, nên cánh tủ không còn bị xếp lẫn với thân). Đây chỉ là gợi ý để sửa tiếp, không biết cấu kiện nào lắp trước về mặt kỹ thuật.
- **Dữ liệu cũ:** thứ tự đã lưu bởi các bản trước vẫn đọc được, nhưng vì trước đây số chỉ cần không trùng trong cùng cấp nên có thể có cấu kiện ở các cấp khác nhau trùng số, nay hiểu là cùng bước. Nếu thấy lẫn, bấm **Đề xuất thứ tự** để lập lại rồi chỉnh.
- **Kiểm tra tự động:** `dev/test_tree.rb` 60, `dev/test_reload.rb` 27, `dev/test_scene.rb` 16, `dev/test_formats.rb` 11, `dev/test_ui.cjs` 157 (Chromium: thẻ, kéo thả thật bằng chuột, các nút, hoàn tác, bấm 3D có Shift và kéo xoay, hạng bước khi phát, bố cục 720 × 560). Đã thử phá hạng bước và việc phân biệt bấm với kéo để chắc test bắt lỗi; đã xem ảnh chụp thẻ mới ở hai theme và cỡ nhỏ nhất.
- **Chưa kiểm tra trong SketchUp thật:** kéo thả (HTML5 drag and drop) trong `UI::HtmlDialog` trên Windows, bấm chọn trên khung 3D, và các mục chưa kiểm tra ở các bản trước. Nếu kéo thả không chạy, dùng các nút ▲ ▼ Gộp lên Tách + hoặc ô nhập ở thẻ Cây.

**0.12.0-beta.1 (bỏ ffmpeg, video MP4 khi máy hỗ trợ).** Thay đổi so với 0.11.0-beta.1:

- **Bỏ hẳn ffmpeg:** không còn xuất PNG chuỗi khung hình, ghép MP4 bằng ffmpeg, mục gập ffmpeg, thanh tiến trình ghép và nút Hủy ở chân cửa sổ. Plugin không còn gọi chương trình ngoài nào. Đường dẫn ffmpeg đã lưu trong cài đặt SketchUp ở các bản trước không còn được dùng (vô hại, không cần xóa).
- **Video:** ô định dạng còn **WebM** và **MP4**, đều quay trực tiếp bằng trình duyệt trong hộp thoại (MediaRecorder), 1280×720, 30 khung/giây. Plugin tự dò trình duyệt quay được định dạng nào: định dạng không quay được thì khóa trong ô chọn, kèm ghi chú "(máy này không hỗ trợ)". Gõ đuôi `.mp4` trong hộp lưu khi máy không hỗ trợ thì báo rõ và không lưu. Phần dò MP4 chưa biết kết quả trên SketchUp của bạn: nếu bị khóa thì dùng WebM.
- **Kiểm tra tự động:** `dev/test_tree.rb` 56, `dev/test_reload.rb` 27, `dev/test_scene.rb` 16, `dev/test_formats.rb` 11, `dev/test_ui.cjs` 119 (Chromium; MP4 được kiểm bằng bộ quay giả lập, vì Chromium kiểm thử không phải trình duyệt của SketchUp). `dev/test_ffmpeg.rb` đã xóa cùng ffmpeg.
- **Chưa kiểm tra trong SketchUp thật:** MP4 có quay được không, WebM trong SketchUp, và các mục của 0.10.5 đến 0.11.0.
- **Các mục phiên bản cũ bên dưới ghi đúng thời điểm của chúng;** phần ffmpeg, PNG chuỗi khung hình trong đó không còn áp dụng.

**0.11.0-beta.1 (công tắc và kiểu hiển thị số).** Thay đổi so với 0.10.6-beta.1:

- **Công tắc Số:** góc trên trái khung 3D có nút gạt **Số** (bấm nút gạt hoặc chữ "Số"). Tắt thì khung 3D, ảnh và video xuất đều không có nhãn số.
- **3 kiểu hiển thị:** **Chấm số** (như trước), **Số. tên** (ví dụ `2. Hông`, tên dài hơn 24 ký tự thì cắt), **Nhãn có đường dẫn** (nhãn dời ra ngoài, nối với cấu kiện bằng đường mảnh kèm chấm; các nhãn tự tránh chồng nhau, nằm trong khung và né thanh điều khiển).
- **Dùng chung:** một lựa chọn cho khung 3D, ảnh (tổng quan, cụm, bước) và video. Lựa chọn được nhớ cho lần mở sau (lưu trong trình duyệt của hộp thoại; không lưu được thì dùng mặc định: bật, chấm số).
- **Sửa kèm:** nhãn trong video trước đây tính vị trí theo khung ảnh 1600 × 1200 nên lệch trên khung video 1280 × 720; nay tính theo đúng khung video.
- **Kiểm tra tự động:** `dev/test_ui.cjs` 131 (Chromium): công tắc, 3 kiểu, không chồng nhau và nằm trong khung, né thanh điều khiển ở cỡ 720 × 560, nhớ lựa chọn, ảnh xuất có / không nhãn / đường dẫn đúng. Đã thử phá phần né vùng cấm để chắc test bắt lỗi; đã xem ảnh chụp ở cỡ 980 × 680 và 720 × 560.
- **Chưa kiểm tra trong SketchUp thật:** hiển thị trong HtmlDialog (phông chữ và độ rộng nhãn), cùng các mục của 0.10.5 và 0.10.6 ở dưới. Nhãn nhiều và dày vẫn có thể chạm nhau trong khung nhỏ (nên phóng to cửa sổ).

**0.10.6-beta.1 (bỏ qua đối tượng ẩn, ghép MP4 chạy nền, CSV an toàn, đối tượng khóa, CI).** Thay đổi so với 0.10.5-beta.1:

- **Đối tượng ẩn:** cây và khung 3D chỉ gồm những gì đang thấy trong SketchUp: bỏ qua đối tượng ẩn (Edit > Hide), đối tượng trên tag đã tắt và trên tag nằm trong thư mục tag đã tắt (kể cả con và mặt bên trong). Muốn đưa vào sơ đồ thì hiện lại rồi bấm **Làm mới**.
- **Ghép MP4 chạy nền:** SketchUp không còn đứng khi ghép. Chân cửa sổ hiện thanh tiến trình, phần trăm và nút **Hủy**; nhóm Xuất bị khóa trong lúc ghép. Hủy, đóng hộp thoại hoặc ffmpeg đứng (120 giây không thêm khung nào) thì ffmpeg bị dừng, file MP4 dở bị xóa, ảnh khung hình được giữ lại. Đang ghép thì không tải lại code. Cách làm: `Process.spawn` ghi tiến trình ra file tạm, bộ hẹn giờ của SketchUp đọc mỗi 0,3 giây (không dùng luồng Ruby).
- **Đối tượng bị khóa:** **Lưu thứ tự** không ghi lên đối tượng bị khóa và báo "Bỏ qua N đối tượng bị khóa (mở khóa rồi lưu lại)".
- **CSV an toàn:** tên bắt đầu bằng `=`, `+`, `-`, `@` được thêm dấu nháy đơn phía trước trong file CSV để Excel không hiểu là công thức. Tên trong model không đổi.
- **CI:** `.github/workflows/vgd-render-tests.yml` chạy test Ruby (cài ffmpeg thật), quy ước repo và giao diện Playwright khi đẩy code có thay đổi trong plugin.
- **Kiểm tra tự động:** `dev/test_tree.rb` 56, `dev/test_reload.rb` 27, `dev/test_scene.rb` 16, `dev/test_formats.rb` 6, `dev/test_ffmpeg.rb` 66 (ffmpeg thật, gồm hủy, ffmpeg đứng, đóng hộp thoại), `dev/test_ui.cjs` 113 (Chromium). Test giao diện đã được thử phá để chắc bắt đúng lỗi; đã xem ảnh chụp trạng thái đang ghép ở cả hai theme.
- **Chưa kiểm tra trong SketchUp thật:** ghép nền trên Windows (`Process.spawn`, `Process.wait2` không chặn, bộ hẹn giờ, có thể thấy cửa sổ dòng lệnh đen trong lúc ghép), cách nhận biết ẩn / tag / thư mục tag (`Layer#visible?`, `Layer#folder`), ghi thuộc tính lên đối tượng khóa, và các mục của 0.10.5-beta.1 (bố cục trong HtmlDialog, nút bật / tắt, icon, giải phóng WebGL).

**0.10.5-beta.1 (rà soát lỗi, theo chuẩn repo, bố cục giao diện).** Thay đổi so với 0.10.4-beta.1:

- **Sửa lỗi tên file:** gõ đuôi viết hoa trong hộp lưu (`Anh.PNG`) không còn làm tên ảnh thành `Anh.PNG-truoc.png`.
- **Sửa lỗi ghép MP4:** tên file hoặc thư mục có dấu `%` (ví dụ `tu 50%`) trước đây làm ffmpeg không mở được chuỗi khung hình; nay ghép được.
- **Đổi file SketchUp khi hộp thoại đang mở:** vùng làm việc cũ không còn trỏ nhầm đối tượng của file mới (phải chọn lại rồi bấm Làm mới).
- **Xuất ảnh và video nhiều lần:** trả hẳn context WebGL sau mỗi lần xuất, để không mất khung 3D chính vì vượt giới hạn của trình duyệt. Chưa kiểm tra trong SketchUp thật.
- **Nút trên thanh VGD RND là nút bật / tắt:** bấm khi hộp thoại đang đóng thì mở, bấm lại thì đóng. Mục menu vẫn chỉ mở.
- **Một danh sách file nạp** (`runtime/vgd_render/code_files.rb`) dùng cho cả lúc mở SketchUp và Tải lại code; có test chặn quên file.
- **Icon** theo quy tắc icon của repo (nét 1,8 px, nét chính than `#292B2D`, điểm nhấn `#B48963`). Chưa xem trên thanh công cụ SketchUp thật.
- **Giao diện:** sắp xếp lại theo nhóm chức năng. Cột trái: Làm mới, Đề xuất thứ tự, Kiểm tra, cây cấu kiện, rồi Lưu thứ tự ngay dưới cây. Cột phải: khung 3D, Tách rời, hàng Phát lắp ráp / Đặt lại và nhóm **Xuất** (SVG, Ảnh, Video; ô chọn định dạng ghép liền với nút), mục gập **Ghép MP4 bằng ffmpeg**. Gợi ý xoay / phóng nằm ở chân cửa sổ cho đến khi có thông báo.
- **Theme:** ô chọn, ô nhập, thanh trượt, ô tick và nút theo token và chuẩn điều khiển chung (`vgd-controls.css`); trước đây dùng token `--vgd-input` không tồn tại nên ô nhập không có nền. Có viền focus 2 px.
- **Cỡ cửa sổ:** tối thiểu 720 × 560 (trước là 360 × 480, ở cỡ nhỏ bố cục bị vỡ). Cỡ mặc định 980 × 680 giữ nguyên.
- **Đồ thị mã nguồn** (`graphify-out/`) loại thư viện three.js (`.graphifyignore`), chỉ còn mã của plugin.
- **Kiểm tra tự động:** `dev/test_tree.rb` 46, `dev/test_reload.rb` 27, `dev/test_scene.rb` 11, `dev/test_formats.rb` 6, `dev/test_ffmpeg.rb` 47 (ffmpeg thật), `dev/test_ui.cjs` 103 (Chromium: gồm bố cục ở 980×680, 720×560, 1280×800, sáng và tối, và giải phóng WebGL). Đã xem ảnh chụp giao diện ở cả hai theme.
- **Chưa kiểm tra trong SketchUp thật** (bố cục trong HtmlDialog, nút bật / tắt, icon, cỡ tối thiểu).

**0.10.4-beta.1 (tách rời theo cụm: hướng, khoảng cách và góc nhìn).** Thay đổi so với 0.10.3-beta.1:

- **Cụm:** chọn "Tất cả" hoặc từng cấu kiện trong danh sách (đánh số theo thứ tự trong model).
- **Hướng tách:** Tự động (đẩy ra từ tâm mô hình), Giữ nguyên (cụm không di chuyển), Trước, Sau, Trái, Phải, Lên, Xuống. Chọn "Tất cả" thì đổi hướng cho mọi cụm; nếu các cụm đang khác hướng, ô hiện "Nhiều hướng".
- **Khoảng cách (mm):** nhập tay khoảng cách tách của cụm đang chọn, hoặc bật **Tự động** để plugin tính. Số mm là khoảng cách khi thanh "Tách rời" ở 100 %.
- **Góc nhìn:** Góc đang xem, Trước trái, Trước phải, Sau trái, Sau phải. Có thể vẫn xoay chuột sau khi chọn.
- **Canh khoảng cách:** tách tự động giờ tính theo kích thước của từng cụm (cộng nửa kích thước theo hướng tách và một khe hở nhỏ 5 % kích thước mô hình), nên các cụm tách ra không còn chồng lên nhau như trước.
- **Ảnh xuất và video** dùng cùng công thức tách nên khớp với khung 3D.
- **Kiểm tra tự động:** Chromium (`dev/test_ui.cjs`, 72/72), gồm danh sách, hướng riêng, "Giữ nguyên", khoảng cách nhập tay, bật/tắt Tự động và góc camera. Đã xem ảnh tủ mẫu 6 tấm tách 100 % trong Chromium: các tấm không chồng nhau.
- **Chưa kiểm tra trong SketchUp thật.**

**0.10.3-beta.1 (bỏ MP4 khi quay trực tiếp; sửa lỗi xuất WebM; báo lỗi ffmpeg chi tiết hơn).** Thay đổi so với 0.10.2-beta.1:

- **Bỏ MP4 trong danh sách video:** trình duyệt SketchUp không quay được MP4, nên tùy chọn này đã bỏ. Danh sách còn **WebM** (quay trực tiếp) và **PNG (chuỗi khung hình)**. Muốn có MP4 thì chọn PNG rồi ghép bằng ffmpeg.
- **Sửa lỗi xuất WebM:** bản 0.10.2-beta.1 gọi hàm lưu video nhưng hàm đó bị thiếu, nên báo `undefined method 'save_video'`. Đã bổ sung và có test.
- **Báo lỗi ffmpeg chi tiết hơn:** khi file không chạy được như ffmpeg, thông báo nêu mã thoát và dòng đầu kết quả, để biết vì sao.
- **Kiểm tra tự động:** ffmpeg thật (`dev/test_ffmpeg.rb`, 43/43), gồm luồng lưu WebM và báo lỗi chi tiết. Chromium (`dev/test_ui.cjs`, 60/60).
- **Chưa kiểm tra trong SketchUp thật.**

**0.10.2-beta.1 (ffmpeg: nhập thư mục, dự phòng MPEG-4; hiện số phiên bản).** Thay đổi so với 0.10.1-beta.1:

- **Nhập thư mục:** ô đường dẫn và nút **Chọn...** nhận cả thư mục chứa ffmpeg, ví dụ `C:\Program Files\ShareX`. Plugin tự tìm `ffmpeg.exe` trong thư mục đó (hoặc trong `bin\`) và nhớ đường dẫn file đã tìm được. Nếu không thấy, thông báo nêu rõ đường dẫn đã kiểm tra.
- **Dự phòng MPEG-4:** một số ffmpeg (ví dụ bản đi kèm phần mềm khác) không có bộ mã hóa `libx264`. Khi đó plugin dùng `mpeg4` và vẫn ghép ra file `.mp4`. Chất lượng và độ nén có thể kém hơn H.264. Nếu ffmpeg không có cả hai, plugin báo rõ và không ghép.
- **Số phiên bản:** dưới logo trong hộp thoại có dòng `Phiên bản …` để biết đang chạy bản nào.
- **Kiểm tra tự động:** ffmpeg thật (`dev/test_ffmpeg.rb`, 37/37): nhập thư mục, dự phòng mpeg4 với ffmpeg giả lập thiếu libx264, trường hợp không có bộ mã hóa nào, số phiên bản gửi về giao diện. Chromium (`dev/test_ui.cjs`, 59/59): nhãn phiên bản dưới logo.
- **Chưa kiểm tra trong SketchUp thật**, đặc biệt đường dẫn thư mục có khoảng trắng và tiếng Việt trên Windows.

**0.10.1-beta.1 (sửa lỗi ô đường dẫn ffmpeg không hiện khi mở).** Thay đổi so với 0.10.0-beta.1:

- **Sửa:** khi mở hộp thoại, đường dẫn ffmpeg đã lưu không được gửi về ô nhập, vì một chuỗi lệnh dừng sớm. Đường dẫn vẫn được dùng khi ghép MP4; chỉ có ô hiển thị bị trống.
- **Kiểm tra thêm:** test đi qua các callback với payload JSON như SketchUp gửi, gồm lưu/chọn ffmpeg, xuất ảnh JPG, xuất khung PNG và ghép MP4 (`dev/test_ffmpeg.rb`, 25/25).
- **Chưa kiểm tra trong SketchUp thật.**

**0.10.0-beta.1 (ô đường dẫn ffmpeg, video khớp thứ tự lắp).** Thay đổi so với 0.9.0-beta.1:

- **Ô đường dẫn ffmpeg:** nhập hoặc dán đường dẫn tới `ffmpeg.exe` rồi bấm **Lưu**. Bấm **Chọn...** để chọn bằng hộp thoại. Plugin kiểm tra file đúng là ffmpeg và có bộ mã hóa `libx264`, rồi nhớ lại cho lần sau. Để trống rồi bấm Lưu để xóa cài đặt.
- **Video khớp với "Phát lắp ráp":** trước đây video gom các cấu kiện cùng số thứ tự bay cùng lúc và ẩn cấu kiện chưa đến bước. Bây giờ video dùng đúng thứ tự và thời gian của bản xem trước: từng cấu kiện bay vào lần lượt theo thứ tự, mọi cấu kiện đều hiện từ đầu. Mũi tên và chú thích "Đang lắp" là phần thêm.
- **Ảnh theo bước** (`buoc-NN`) vẫn gom các cấu kiện cùng số thứ tự vào một bước, như thiết kế.
- **Đã kiểm tra tự động:** Chromium (57/57, gồm thứ tự bay và ô ffmpeg), ffmpeg thật (14/14, gồm lưu, từ chối file sai và xóa đường dẫn), Ruby.
- **Chưa kiểm tra trong SketchUp thật.**

**0.9.0-beta.1 (tự ghép MP4 bằng ffmpeg).** Thay đổi so với 0.8.0-beta.1:

- **Tự ghép:** sau khi xuất chuỗi khung hình PNG, plugin dùng ffmpeg trên máy để ghép thành MP4 (`<tên>.mp4`) trong cùng thư mục. Lệnh ffmpeg được gọi bằng danh sách tham số, không qua shell.
- **Tìm ffmpeg:** plugin dùng ffmpeg trong PATH, hoặc file bạn đã chọn trước đó. Nếu chưa có, plugin hỏi bạn chọn file `ffmpeg.exe` và nhớ lại cho lần sau. Cài ffmpeg một lần, ví dụ từ trang chính thức của ffmpeg.
- **Xác nhận trước khi xóa:** sau khi ghép thành công, plugin hỏi có xóa các ảnh khung hình không. Chỉ xóa đúng các ảnh vừa xuất trong lần đó. Nếu ghép lỗi thì giữ lại ảnh.
- **Ghi đè:** nếu MP4 cùng tên đã có, plugin hỏi trước khi ghi đè.
- **Đã kiểm tra tự động:** ffmpeg thật trên máy kiểm tra (`dev/test_ffmpeg.rb`, 10/10): ghép, xóa đúng file, từ chối và giữ lại ảnh, báo khi chưa có ffmpeg.
- **Chưa kiểm tra trong SketchUp thật**, đặc biệt việc gọi ffmpeg.exe trên Windows và đường dẫn có tiếng Việt.

**0.8.0-beta.1 (video MP4 qua chuỗi khung hình PNG).** Thay đổi so với 0.7.0-beta.1:

- **Chọn PNG (chuỗi khung hình) trong ô định dạng video:** plugin ghi từng khung hình thành file PNG đánh số (`<tên>-khung-00001.png`...), 30 khung mỗi giây, cùng nội dung video lắp ráp. Không cần MediaRecorder, nên chạy được trên mọi phiên bản SketchUp, kể cả khi trình duyệt không quay được MP4.
- **Đổi sang MP4 trên máy:** sau khi xuất, thông báo hiện lệnh ffmpeg. Chạy trong thư mục chứa các khung hình (cần cài ffmpeg một lần):

```bash
ffmpeg -framerate 30 -i lap-rap-khung-%05d.png -c:v libx264 -pix_fmt yuv420p lap-rap.mp4
```

- **Đã kiểm tra:** chuỗi khung hình xuất từ plugin đổi thành MP4 H.264 1280×720 bằng đúng lệnh trên (trong môi trường kiểm tra).
- **Chưa kiểm tra trong SketchUp thật.**

**0.7.0-beta.1 (chọn định dạng khi lưu).** Thay đổi so với 0.6.0-beta.1:

- **Hộp lưu:** xuất ảnh và video mở hộp chọn nơi lưu và tên file. Đuôi file bạn gõ quyết định định dạng: ảnh là `.png` hoặc `.jpg`, video là `.webm` hoặc `.png` (chuỗi khung hình). Không gõ đuôi thì dùng định dạng đã chọn cạnh nút.
- **MP4:** chỉ xuất được khi trình duyệt trong SketchUp hỗ trợ quay MP4. Nếu không, plugin báo rõ và bạn chọn WebM. Plugin không tự đổi sang WebM.
- **Chưa có:** GIF, và chuyển đổi video sang định dạng khác ngoài trình duyệt.
- **Chưa kiểm tra trong SketchUp thật.**

**0.6.0-beta.1 (xuất video lắp ráp).** Thay đổi so với 0.5.0-beta.1:

- **Xuất video:** quay video 1280×720, 30 fps, theo góc iso. Mỗi bước: cấu kiện của bước bay vào chỗ, các bước trước đã xám, bước hiện tại tô cam kèm mũi tên và chú thích. Cuối video giữ hình lắp hoàn chỉnh 2 giây. Mỗi bước khoảng 1,6 giây.
- **Định dạng:** WebM, quay trực tiếp trong SketchUp. File lưu là `<tên>-lap-rap.webm`. MP4 chỉ có khi chọn PNG (chuỗi khung hình) rồi ghép bằng ffmpeg.
- **Chưa kiểm tra trong SketchUp thật:** việc quay video (MediaRecorder) có chạy trong SketchUp 2022 không chưa biết; đã kiểm tra trong Chromium (đầu ra MP4/VP9, đúng trình tự bước).

**0.5.0-beta.1 (xuất theo cụm và theo bước lắp, cảnh báo).** Thay đổi so với 0.4.0-beta.1:

- **Xuất theo cụm:** mỗi nhóm cấp đầu một ảnh iso (`cum-01`, `cum-02`...), chỉ hiện cấu kiện của cụm đó.
- **Xuất theo bước:** mỗi số thứ tự lắp là một bước (`buoc-01`, `buoc-02`...). Cấu kiện đã lắp xám, cấu kiện của bước này tô cam kèm mũi tên chiều lắp, cấu kiện chưa lắp bị ẩn, có chú thích tên bước.
- **Cảnh báo:** nút **Kiểm tra** báo nhóm chưa có thứ tự, ảnh quá 15 nhãn, hoặc bước quá nhiều nhãn. Khi xuất cũng hiện cảnh báo tương tự.
- **Đã kiểm tra tự động:** Chromium 42/42 (gồm xuất đủ ảnh theo góc, cụm, bước, và cảnh báo).
- **Chưa kiểm tra trong SketchUp thật.**

**0.4.0-beta.1 (phạm vi theo đối tượng đã chọn, đề xuất thứ tự, xuất ảnh bằng style mặc định).** Thay đổi so với 0.3.0-beta.1:

</details>
