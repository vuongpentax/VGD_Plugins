# Tham khảo giao diện D5 Render (Phasing Animation)

Ảnh chụp màn hình từ video hướng dẫn "Phasing Animation Tutorial | D5 Render", do chủ dự án chụp và gửi để làm mẫu cho giao diện VGD Diagram (xem `docs/vgd_diagram/ROADMAP.md`, mục Roadmap v2).

**Chỉ dùng nội bộ để tham khảo.** Đây là ảnh giao diện của phần mềm D5 Render. Không đưa ra công khai hay dùng lại trong sản phẩm.

Mô tả dưới đây viết theo nội dung nhìn thấy trong ảnh. Số ảnh theo thứ tự chủ dự án gửi. Mốc `m:ss` là thời điểm trên thanh thời gian của video.

## Nhóm 1: Bố cục và đối tượng

| Ảnh | Nội dung |
| --- | --- |
| img-11 | Dự án "Phasing animation demo 2". Segment "Pop In" dài 3,8 giây trên Clip 1; làn "Shot 1" 4 giây bên dưới. Bảng bên phải hiện mục Template. Bảng Export: 4k, .mp4, 60 fps. |
| img-12 | Cùng dự án, lúc 00:01:16. Các khối đang bung ra tại một chỗ. |
| img-13 | Scene 1 (Rhino): cây đối tượng gồm Glass, Frame, Pole, Roof Part 3, Beam, Roof Part 2, Roof Part 1; danh sách layer có biểu tượng khóa và mắt; bảng Inspector: Location, Rotation, Size. |
| img-14 | Scene 2: chọn nhiều đối tượng, Inspector hiện "Mixed" cho vị trí (đối tượng khác nhau). Layer 6 đang chọn. |
| img-15 | Inspector vật liệu (Physically Based): Material Template, Base Color, Metallic, UV. |

## Nhóm 2: Thư viện template

| Ảnh | Nội dung |
| --- | --- |
| img-16 | Mục Template > Animation (ghi chú "Limited Free"). Các mẫu: Drop, Rise, Ascend, Descend, Fly in, Fly out, Pop In, Pop Out, Implode, Explode. Mỗi mẫu có ảnh minh họa động. |

## Nhóm 3: Chọn đối tượng cho segment (Edit Objects)

| Ảnh | Nội dung |
| --- | --- |
| img-17 | Dự án "Demo": ba đối tượng Cube, Sphere, Cone; làn Clip 1 và Clip 2; chú thích "A few objects". Danh sách đối tượng hiện ba dòng. |
| img-18 | Cone được chọn trong danh sách. Sphere có viền vàng trong khung xem trước. Bảng "Edit Objects" ở góc phải với nút Done. |
| img-19 | Bảng "Edit Objects": danh sách Cube, Sphere; nút − bên phải mỗi dòng (bỏ đối tượng khỏi segment). |
| img-20 | Bảng "Edit Objects" với ba nhóm trùng tên "Desk Group" (cảnh có bàn ghế). |
| img-21 | Bảng "Edit Objects" có nhiều dòng "untitled" đều được chọn (nền xanh), nút Done. Thanh điều khiển video ở 6:42 / 12:47. |

## Nhóm 4: Timeline và thao tác segment

| Ảnh | Nội dung |
| --- | --- |
| img-22 | Chuột phải trên segment "Pole": Cut, Restore, Duplicate (Ctrl+D), Copy (Ctrl+C), Paste (Ctrl+V), Delete. Bảng bên phải: Cascading, Custom 0,7324, Distance 10 m, Visibility, Effect (Rotate, Bounce). |
| img-23 | Segment "Pole" đang kéo hai đầu để đổi thời lượng (hiện "Pole 1..."). Nút Done ở thanh thời gian. Thời điểm 7:11. |
| img-24 | Timeline phóng to: "Pole 3s" ở làn trên; một segment khác ở làn dưới. Mốc 00:14:25. |
| img-25 | Bảng Inspector của segment Drop: Animation (Ease In Out), Objects (Sort by object list), Time Interval (Cascading, Custom 0,7259), Distance 10 m, Visibility (before the start: tắt; after the end: bật), Effect (Rotate). Các làn: Pole, Pop In, Drop, Ascend, Drop, Drop, Drop. |
| img-26 | Đang phát (7:52): các segment nằm lệch nhau trên nhiều làn, mỗi segment 3 giây. |

## Nhóm 5: Sắp xếp đối tượng

| Ảnh | Nội dung |
| --- | --- |
| img-27 | Zoom vào ô Objects: "Sort by object list", biểu tượng khối và nút cài đặt bên cạnh. |
| img-28 | Mở danh sách: hai lựa chọn "Sort by object list" (đang chọn) và "Sort by world coordinate". |
| img-29 | Cận cảnh danh sách sắp xếp, cùng hai lựa chọn như trên. |
| img-30 | Sort by world coordinate; mục Reverse (đảo chiều); nút X, Y, Z (đang chọn Y). Thời điểm 9:06. |

## Nhóm 6: Trục sắp xếp (video tutorial, không phải giao diện)

Các ảnh này là khung hình của video, thể hiện cách cấu kiện chạy theo từng trục. Ô trục xoay ở góc hiển thị X, Y, Z.

| Ảnh | Nội dung |
| --- | --- |
| img-31 | Trục X (trái) và −X (phải). Thời điểm 9:13. |
| img-32 | Trục Y (trái) và −Y (phải). Thời điểm 9:19. |
| img-33 | Trục Z (trái) và −Z (phải). Thời điểm 9:24. |

## Nhóm 7: Nhịp thời gian và khoảng cách

| Ảnh | Nội dung |
| --- | --- |
| img-34 | Popup "Time Interval": ba kiểu Simultaneous, Cascading (đang chọn), Custom; thanh trượt số 0,7259. Thời điểm 9:30. |
| img-35 | Kiểu Custom đang được chọn; thanh trượt số đang ở 0,2709 (đang kéo). Thời điểm 6:28. |
| img-36 | Popup "Distance": 36 m. Thời điểm 10:17. |
| img-37 | Popup "Distance": 7,5 m (đang kéo). Thời điểm 10:20. |

## Chưa có trong bộ ảnh này

- Mục Effect chi tiết (Rotate: góc, trục, ngẫu nhiên; Bounce).
- Thao tác kéo segment sang làn khác.
- Ảnh các mẫu chuyển động trong lúc chạy (Drop, Rise, Explode...).
- Bảng Export đầy đủ và tùy chọn "Export Camera Movement Path".

Chủ dự án sẽ gửi thêm ảnh; khi đó bổ sung vào bảng trên.

Tổng hợp giao diện và kế hoạch cập nhật dựa trên các ảnh này: xem `docs/vgd_diagram/ROADMAP.md`, mục Roadmap v3.
