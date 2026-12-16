# Tham khảo D5 Render (đọc sâu, chỉ file chữ) - 15/12/2026

Nguồn: phiên Claude Code trên máy VGD đọc D:\SOFTWARE\INSTALL\D5 Render (D5 3.1.1 đã cài; release notes tới 2.9.1). Chỉ file ngôn ngữ en *.json và vài file cấu hình chữ. Không mở exe/dll/pak/shader, không đọc mã JS/HTML. Chỉ tên gọi và bố cục để tham khảo. Bản gốc: C:\Users\PC\Desktop\D5_tham_khao_261215.md (mục 8-12).
Lưu ý: máy anh là 3.1, mốc làm là D5 2.9; mục chỉ có ở 3.x thì bỏ. Quy tắc: không dựng hình (bỏ Terrain, Ocean, City), trừ đặt đèn và rải cây cỏ.

## Chuột (D5 2.9+, Free mode)
Trái kéo xoay; phải kéo nhìn quanh; lăn zoom; giữ con lăn pan; lăn khi đang di chuyển chỉnh tốc độ; Shift nhanh, Space chậm; Alt đổi preset điều hướng. Q/E không có trong file chữ (anh chốt Q giữ như cũ = xuống).

## Phím tắt đọc được
F9 ẩn/hiện mọi panel; F2 realtime thấp (Smooth); F12 hủy render preview; Ctrl+S lưu; Esc thoát/hủy; Alt+C thêm view hiện tại (Video); Alt+lăn zoom timeline; Tab đổi nhóm khi tìm thư viện; G chọn theo model/group; X đổi chọn vật liệu/model khi tạo vùng rải; Ctrl/Alt thêm/trừ vùng chọn; Shift khi kéo = copy theo trục; Alt khi brush = tẩy; WASD xem thử Tour.
Tên hành động gán phím: Forward/Back/Left/Right/Up/Down, Speed Up/Slow Down, Pan, Rotate, Look Around, Dolly Zoom, FOV, Lock Navigation, Back to Previous View, Jump to Target; Light/Wireframe/Clay; Precise/Smooth; Render Preview; Path Tracing On/Off; Perspective/Two-Point/Top/Bottom/Front/Back/Left/Right/Parallel/Isometric; Move-Rotate-Scale; Brush/Eraser, Radius, Density; Point/Spot/Strip/Rect/Disc Light, Camera; ẩn-hiện sidebar trái/phải; Focus, Hide, Lock, Select All; Video Play/Pause, Add Keyframe, Add View/Shot.

## Bố cục
- Thanh trên: Menu, Import, Assets | Add Lights, Path, Tools (vẽ cây), Particles, Sections, Camera | Image, Panorama, Video, Render Queue, Setting.
- Thanh viewport: Navigation, Display (Light/Wireframe/Clay, Realtime Quality Precise/Smooth), Exposure, Depth of Field (Set Focus/Follow Focus), View; thống kê GPU/VRAM/Lights/Faces; Path Tracing có Samples, Bounces.
- Sidebar trái: Scene List, Layer, Object, Assets, Shot List.
- Sidebar phải theo đối tượng: Transform, Material, Light, Camera, Environment/Effect, Render settings, Scatter, Seasons.

## Thông số
- Sky: Geo Sky / HDRI / Custom. Geo Sky: Month, Day, Longitude, Latitude, North Offset, Sunlight Intensity, Sun Disk Radius, Moonlight, Starlight. HDRI: Light, Skylight, Background, Rotate, Flip, Temperature, Saturation, Area of Effect (Skylight/Background/All). Ambient Light Compensation.
- Mặt trời: Intensity, Disk Radius, Color Temperature, Altitude, Azimuth, Follow HDRI, Softness.
- Mây: Amount, Speed, Direction, Height, Thickness, Density, Cast Shadow, Random Seed, presets (Cumulus, Stratus, Clear Blue Sky...). Sương: Fog, Volume Light, Height, Falloff, Start Distance, Density. Gió: Strength, Direction. Mưa/tuyết: Strength, Puddle, Snow Flake Size.
- Hậu kỳ: Auto Exposure, Exposure, Contrast, Highlight, Shadow, White Balance, Tint, Saturation, Bloom, Lens Flare, Vignette, Chromatic Aberration, LUT (Intensity), Color Grading (Global/Shadows/Midtones/Highlights), AO (Radius, Blend), Z Depth, Outline.
- Camera: Projection (Perspective/Two-point/Parallel), Aspect Ratio, FOV, Focal Length, Clipping Plane, DOF (Focus Distance, Blur), Eye Level, Roll. Render ảnh: Image/Panorama, Aspect Ratio, Channels (Sky Mask, AO, Material ID, Reflection, Z Depth), EXR.
- Video: Clips, Shot (Add Current View, Update View), Export (4K/2K/1080p/720p, Video/Sequence, Frame Rate), Watermark, Animation templates.
- Đèn: Intensity (cd/lm), Cone Angle, Attenuation Radius, Source Radius, Softness, Visible in Reflection, Gobo, IES. Loại: Point, Spot, Strip, Rect, Disc.
- Rải cây: Scatter Area, Presets, Probability, Select by Material/Model, Seed, Draw Plants (Radius, Density). Tối đa 15 asset/preset. Seasons: Date, Global Tint.
- Vật liệu: Base Color, Normal, Specular, Roughness, Metallic, AO, Opacity, Refraction, Clear Coat, Emissive, UV Stretch/Offset/Rotate; loại Water, Grass, Foliage, SSS...
- Mặc định đọc được: camera modeling 50 mm; rải AI scale 80-120, xoay ±20, lệch ±80; Preference: GI Best Quality/Performance, ACEScg hay Linear-sRGB, Auto Save. Không có giá trị mặc định cho đèn/hậu kỳ/thời tiết/camera.
