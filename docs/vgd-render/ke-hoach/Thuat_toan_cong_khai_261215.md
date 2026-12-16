# Kỹ thuật công khai và mã mở cho VGD Render (đối chiếu D5 Render 2.9), 15/12/2026

Theo lời anh: "kèm theo đó tìm repo liên quan đến d5render để tham khảo thêm".
Quy tắc giữ nguyên: VGD Render chỉ render và làm video, không dựng hình (trừ đặt đèn, rải cây cỏ).
Không dịch ngược, không dùng mã của D5; không ghi lại repo nào chứa mã D5 bị lộ, bẻ khóa hay dịch ngược.

## 1. Tóm tắt

1. **D5 không có SDK / API công khai, không có repo mã mở nào của chính D5.** Plugin LiveSync / Sync (SketchUp, Rhino,
   Revit, Blender, Vectorworks, Archicad) đều là bản cài đóng, không có mã. Câu hỏi "có API ngoài (Python, WebSocket)
   không" trên diễn đàn D5 (8/2026) chưa thấy D5 trả lời.
2. Thứ D5 tự công bố về máy vẽ: máy vẽ riêng (không phải Unreal), lấy **path tracing làm nền**, dùng **ReSTIR**,
   **Radiance Cache** và "khử nhiễu nhiều lớp". Trang giấy phép bên thứ ba của D5 liệt kê các thư viện mở họ dùng
   (Embree, OpenVDB, OpenSubdiv, FastNoise2, bgfx, OpenEXR...). Đây chỉ là gợi ý hướng đi, không có mã D5.
3. **Ràng buộc lớn nhất của mình là trình duyệt trong SketchUp**: phải chạy WebGL2 trên Chromium cũ (test_compat của
   plugin giữ mốc Chromium 88 cho SketchUp 2022). Mọi thư viện chỉ chạy **WebGPU** đều loại: oidn-web (khử nhiễu
   OIDN), rayzee (path tracer), three-gpu-pathtracer từ 0.0.29 trở đi.
4. Phần lớn việc đợt A-C làm được bằng **addon có sẵn của three.js r187** (MIT, cùng thư viện plugin đang gói):
   LUTPass, Lensflare, OutlinePass, DecalGeometry, MeshSurfaceSampler, mặt cắt bằng clippingPlanes. Không cần thêm
   thư viện ngoài.
5. Thư viện ngoài đáng cân nhắc (đều giấy phép thoáng): **@takram/three-clouds + three-atmosphere** (MIT, mây thể
   tích, bầu trời vật lý; nặng, cần pmndrs/postprocessing), **n8ao** (ISC, AO êm hơn), **pmndrs/postprocessing**
   (Zlib, có sẵn tia sáng qua mây, lệch màu viền, LUT 3D), **three-realtime-rt** (MIT, ý tưởng khử nhiễu kiểu SVGF
   cho ánh sáng). Mọi thư viện này **chưa thử trong SketchUp**; trước khi dùng phải chạy test_compat (Chromium 88).
6. Không thấy thư viện nào dùng được mà giấy phép là GPL. Một repo có ích nhưng **chưa rõ giấy phép**
   (three-good-godrays): không dùng mã, chỉ đọc ý tưởng.

## 2. Thông tin công khai về D5 (không có mã)

| Nguồn | Nội dung dùng được | Ghi chú |
|---|---|---|
| Trang "D5 Engine" của D5 (d5render.com/posts/d5-engine-real-time-rendering-architectural-visualization) | Máy vẽ riêng, path tracing là nền, ReSTIR + Radiance Cache cho nhiều lần nảy sáng, khử nhiễu nhiều lớp; DX12 và Metal; ngôn ngữ shader riêng CppSL | Không nêu bài báo nào; chỉ tên kỹ thuật |
| Trang giấy phép bên thứ ba (d5render.com/third-party-license) | Embree 4, OpenVDB, OpenSubdiv, OpenEXR, tinyexr (BSD), FastNoise2 (MIT, nhiễu thủ tục cho mây / địa hình), bgfx, meshoptimizer, Draco | Toàn thư viện C++ cho máy bàn, không chạy trong HtmlDialog; FastNoise2 có thể tham khảo cách tạo nhiễu mây |
| Tài liệu người dùng (docs.d5render.com) | Mô tả tính năng, thông số từng bảng | Đã dùng khi lập checklist và kế hoạch |
| Diễn đàn D5, mục API ngoài (forum.d5render.com/t/.../76503) | Người dùng hỏi API Python / WebSocket cho D5 3.1 | Chưa thấy D5 trả lời: coi như không có API công khai |
| Trang LiveSync các phần mềm (forum, docs) | Cách đồng bộ: plugin trong phần mềm dựng hình gửi model sang D5 | Bản cài đóng; VGD Render đã có cơ chế riêng (nút Đồng bộ) |

## 3. Từng tính năng: kỹ thuật công khai, mã mở, độ khó trong HtmlDialog

Độ khó: **Dễ** (vài ngày, addon có sẵn), **Vừa** (cần shader riêng hoặc thư viện ngoài nhỏ), **Khó** (thư viện lớn
hoặc tự viết nhiều, dễ chậm máy yếu). "Đang có" là thứ VGD Render đã dùng trong `render.js`.

| Tính năng (đợt) | Kỹ thuật công khai | Mã mở dùng được (giấy phép) | Đang có | Độ khó |
|---|---|---|---|---|
| Path tracing khi xuất | Path tracing cổ điển (Kajiya 1986); BVH | three-gpu-pathtracer 0.0.28 + three-mesh-bvh (MIT) | Có, beta.41 | Đã xong; bản mới hơn chỉ WebGPU, không nâng được |
| Khử nhiễu path tracing | Lọc À-Trous có dẫn hướng (Dammertz 2010); SVGF (Schied 2017); OIDN (Intel, mạng nơ-ron) | three-realtime-rt (MIT, lọc à-trous + bù thời gian, WebGL2); OIDN gốc (Apache 2.0, C++) và oidn-web (MIT, **chỉ WebGPU**) | Có, beta.44 (lọc giữ cạnh tự viết) | Nâng chất lượng: Vừa (thêm kênh albedo / pháp tuyến cho bộ lọc, tham khảo three-realtime-rt). OIDN trong trình duyệt: không làm được |
| Ánh sáng hắt (GI) khung xem | ReSTIR (Bitterli 2020), Radiance Cache; bản rẻ: SSGI, chiếu sáng nảy một lần trên BVH | three-realtime-rt (MIT); realism-effects (MIT, SSGI, ngừng cập nhật từ 5/2023) | Có, beta.39 (bản đơn giản) | Khó; ReSTIR đầy đủ không hợp WebGL2 |
| AO | GTAO (Jimenez 2016) | GTAOPass của three.js (MIT); n8ao (ISC, ít nhấp nháy) | Có (GTAO) | n8ao: Dễ-Vừa, cần pmndrs/postprocessing |
| Phản chiếu | SSR (Stachowiak 2015, stochastic SSR); CubeCamera / gương phẳng | SSRPass, Reflector của three.js (MIT) | Có (SSR, CubeCamera) | Đã xong |
| Bóng mềm | PCSS (Fernando 2005); bóng đổ cạnh mềm theo kích thước đèn | Mẫu PCSS trong examples của three.js (MIT) | Có, beta.37 | Đã xong |
| Bầu trời, mặt trời | Preetham 1999; Hosek-Wilkie 2012; Bruneton & Neyret 2008; Hillaire 2020 (bầu trời của Unreal) | Sky của three.js (MIT, Preetham); @takram/three-atmosphere (MIT, Bruneton) | Có (Sky) | Nâng lên Bruneton: Vừa-Khó, phải đổi sang pmndrs/postprocessing |
| Mây (beta.54) | Mây thể tích "Nubis" (Schneider, SIGGRAPH 2015 và 2017); mây 2D dán vòm trời | @takram/three-clouds (MIT, 4 lớp, có bản thấp / vừa / cao); FastNoise2 (MIT) để tạo nhiễu | Không | Mây 2D trên vòm: Dễ. Mây thể tích takram: Khó và nặng (đo trên M3 Max: 92 khung/giây bản cao nhờ nâng phân giải theo thời gian, 31 khi tắt); máy văn phòng chạy trong SketchUp có thể không kham nổi |
| Gió, cây đung đưa (beta.54) | Lắc đỉnh trong vertex shader (GPU Gems 3, ch.16, Crytek) | Tự viết, vài chục dòng shader (onBeforeCompile) | Không | Dễ; path tracing phải dừng gió khi xuất |
| Mưa, tuyết (beta.55) | Hạt rơi bằng điểm / vệt (NVIDIA "Rain", Tariq 2007); tuyết phủ theo hướng mặt ngửa | Tự viết (Points hoặc InstancedMesh); bài và mẫu MIT trên diễn đàn three.js | Không | Mưa / tuyết rơi: Dễ-Vừa. Tuyết phủ mặt, mặt ướt: Vừa |
| Tia sáng qua sương (Tyndall, beta.55) | Tán xạ thể tích hậu kỳ (Mitchell, GPU Gems 3 ch.13); dò tia trong không gian màn hình có bản đồ bóng | GodRaysEffect của pmndrs/postprocessing (Zlib); three-good-godrays (**chưa rõ giấy phép**, chỉ đọc ý tưởng) | Không | Vừa; bản hậu kỳ chỉ đúng khi mặt trời trong khung (đã ghi rủi ro trong kế hoạch) |
| Sương mù theo độ cao | Sương phân tích theo độ cao (Quílez, "better fog") | Fog / FogExp2 của three.js + sửa shader | Có (Fog thường) | Dễ |
| DOF | Bokeh theo vòng tròn nhòe | BokehPass của three.js (MIT); path tracer có DOF vật lý | Có | Đã xong |
| Bloom | Bloom nhiều tầng (Jimenez 2014, Call of Duty) | UnrealBloomPass (MIT) | Có | Đã xong |
| Tự phơi sáng (beta.48) | Đo độ sáng trung bình logarit, thích nghi dần (histogram như Unreal) | Tự viết: thu nhỏ khung về 1 điểm (mipmap) rồi đọc; pmndrs/postprocessing có ToneMappingEffect thích nghi (Zlib) | Không | Vừa; ảnh xuất từng mảnh phải khóa một mức phơi sáng |
| Cân bằng trắng (K), Tint | Đổi nhiệt độ màu sang hệ số RGB (đường Planck; Bradford) | Tự viết công thức | Không | Dễ |
| Lóa ống kính, lệch màu viền | Lóa giả hậu kỳ (Chapman); chromatic aberration | Lensflare của three.js (MIT); ChromaticAberrationEffect của pmndrs (Zlib) | Không | Dễ-Vừa; phải biết mặt trời có bị che |
| LUT màu (đợt D) | Bảng màu 3D | LUTPass + LUTCubeLoader của three.js (MIT) | Không | Dễ |
| Viền nét, đất sét (đợt D) | Viền theo pháp tuyến / độ sâu; vật liệu trắng thay hết | OutlinePass (MIT); override material | Không | Dễ |
| Mặt cắt, hộp cắt (beta.53) | Mặt phẳng cắt trên GPU | renderer.clippingPlanes của three.js (lõi, MIT); path tracer phải cắt riêng | Không | Vừa (bóng, phản chiếu, path tracing phải cắt theo). Chỉ cắt trong khung render, không đụng model: hợp quy tắc |
| Ảnh nền trong suốt (beta.50) | Kênh alpha, nền trời ra 0 | Lõi three.js | Không | Dễ-Vừa (viền bloom / phản chiếu) |
| Rải cây cỏ, đặt ngẫu nhiên (beta.52, đợt D) | Lấy mẫu Poisson (Bridson 2007); lấy mẫu trên mặt theo diện tích | MeshSurfaceSampler của three.js (MIT); InstancedMesh | Có (rải vùng, beta.25) | Tỉ lệ từng loại, ngẫu nhiên: Dễ. Rải theo đường có sẵn trong model: Vừa |
| Decal (đợt D) | Chiếu hình lên mặt | DecalGeometry của three.js (MIT) | Không | Vừa; chỉ dán hình, không đổi hình khối |
| Video, khung khóa | Nội suy spline cho camera (Catmull-Rom), easing | CatmullRomCurve3 của three.js (MIT); bộ mã MP4 đã có | Có (đoạn đều nhau) | Dòng thời gian đầy đủ: Khó |
| Thư viện vật liệu, HDRI, mô hình | Vật liệu PBR (glTF, Filament) | Poly Haven, ambientCG (CC0); @pmndrs/assets (CC0) | Có | Đã xong |

Không làm theo quy tắc của anh: **địa hình** (nắn, ảnh độ cao, sơn lớp đất), mọi thứ tạo hay sửa khối.
**Biển / nước** là của D5 3.0, ngoài phạm vi 2.9 (three.js có Water / Water2, MIT, nếu sau này cần).

## 4. Repo mã mở kiểu D5 để tham khảo

Không đọc được API GitHub cho repo ngoài trong phiên này; giấy phép và ngày cập nhật lấy từ npm (registry.npmjs.org)
ngày 15/12/2026, ngày ghi là ngày ra bản mới nhất.

| Repo | Giấy phép | Còn cập nhật | Dùng được gì |
|---|---|---|---|
| github.com/mrdoob/three.js | MIT | Có (r187, 30/10/2026) | Nền của VGD Render; các addon ở mục 3 |
| github.com/gkjohnson/three-gpu-pathtracer | MIT | Có (0.0.31, 9/12/2026) nhưng từ 0.0.29 chỉ WebGPU | Đang dùng 0.0.28 (bản WebGL cuối). Theo dõi để học cách lọc, không nâng bản |
| github.com/gkjohnson/three-mesh-bvh | MIT | Có (0.10.1, 9/12/2026) | Đang dùng 0.9.18; dò tia cho chọn vật, bóng, GI |
| github.com/takram-design-engineering/three-geospatial (gói three-atmosphere, three-clouds) | MIT | Có (5/2026) | Bầu trời vật lý Bruneton, mây thể tích. Chỉ chạy với pmndrs/postprocessing, WebGL2, cần thử Chromium 88 |
| github.com/pmndrs/postprocessing | Zlib (thoáng như MIT) | Có (6.39.6, 11/2026) | Bộ hậu kỳ gộp lượt (nhanh hơn EffectComposer), God rays, lệch màu viền, LUT 3D, tone mapping thích nghi. Đổi sang thì phải viết lại phần hậu kỳ: Khó vừa |
| github.com/N8python/n8ao | ISC | Có (2.1.1, 12/2026) | AO êm, ít nhấp nháy khi xoay |
| github.com/GoldwinXS/three-realtime-rt | MIT | Mới (7-8/2026), một tác giả | Ánh sáng dò tia một lần nảy + khử nhiễu kiểu SVGF trên WebGL2; tham khảo cách khử nhiễu cho khung xem |
| github.com/0beqz/realism-effects | MIT | Ngừng từ 5/2023 | SSGI, TRAA, motion blur; chỉ đọc ý tưởng, không nên dùng nguyên vì không còn sửa |
| github.com/pissang/oidn-web | MIT | 1/2025 | OIDN trên web, **chỉ WebGPU**: không dùng được trong SketchUp |
| github.com/atul-mourya/rayzee-renderer | MIT | Có (12/2026) | Path tracer kiểu D5 trên three.js nhưng **chỉ WebGPU**: chỉ để học |
| github.com/RenderKit/oidn | Apache 2.0 | Có | Khử nhiễu chuẩn công nghiệp (C++); chỉ khi sau này khử nhiễu bằng Ruby / chương trình ngoài |
| github.com/Auburn/FastNoise2 | MIT | Có | Nhiễu thủ tục (D5 cũng liệt kê); tham khảo khi tạo nhiễu mây |
| github.com/ameobea/three-good-godrays | **Chưa rõ** (npm không ghi) | Có (11/2026) | Chỉ đọc ý tưởng tia sáng qua sương; không chép mã khi chưa rõ giấy phép |
| Blender Cycles, Godot, Filament (Google) | Apache 2.0 / MIT / Apache 2.0 | Có | Tài liệu tham khảo kỹ thuật (Filament có tài liệu PBR rất rõ); không dùng mã trực tiếp |

## 5. Gợi ý cho kế hoạch (để anh chọn, chưa làm)

1. Đợt A, B: không cần thư viện mới; dùng addon three.js r187 đã gói.
2. Đợt C, mây (beta.54): em đề nghị làm **mây 2D trên vòm trời** trước (nhẹ, chạy máy nào cũng được); mây thể tích
   takram để tùy chọn đợt D vì nặng và phải đổi bộ hậu kỳ.
3. Khử nhiễu: có thể nâng bộ lọc beta.44 theo cách SVGF (thêm kênh albedo, pháp tuyến), không cần thư viện ngoài.
4. Rủi ro chung: mọi thư viện ngoài phải qua test_compat (Chromium 88) và thử trong SketchUp thật; thêm thư viện thì
   gói RBZ to ra (takram + postprocessing ước vài trăm KB nén) và phải kèm file giấy phép trong `vendor/`.

## 6. Nguồn đã đọc (15/12/2026)

- D5 Engine: https://www.d5render.com/posts/d5-engine-real-time-rendering-architectural-visualization
- Giấy phép bên thứ ba của D5: https://www.d5render.com/third-party-license
- Diễn đàn D5, hỏi API ngoài: https://forum.d5render.com/t/supported-external-api-python-api-websocket-api-or-automation-interface-for-geo-sky-date-time/76503
- LiveSync SketchUp: https://docs.d5render.com/workflow/sketchup/feature-introduction-or-d5-livesync-for-sketchup
- three-clouds: https://www.npmjs.com/package/@takram/three-clouds
- oidn-web: https://awesome.ecosyste.ms/projects/github.com%2Fpissang%2Foidn-web
- three-realtime-rt: https://discourse.threejs.org/t/three-realtime-rt-turn-on-ray-traced-lighting-for-three-js-soft-shadows-1-bounce-gi-temporal-denoise-webgl2/92763
- three-good-godrays: https://github.com/ameobea/three-good-godrays
- Thông tin gói npm (giấy phép, bản, ngày): registry.npmjs.org cho three, three-gpu-pathtracer, three-mesh-bvh,
  @takram/three-clouds, @takram/three-atmosphere, postprocessing, n8ao, realism-effects, oidn-web, rayzee,
  three-realtime-rt, @pmndrs/assets.
- Danh sách addon three.js r187: gói three-0.187.0.tgz (examples/jsm).
- Bài báo nêu tên ở mục 3 là kỹ thuật công khai, em ghi theo hiểu biết, chưa mở lại từng bài.
