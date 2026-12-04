# VGD Cabinet 4.5.5

- **Thư mục theo chuẩn repo:** trong repository, mã chạy chuyển từ `cabinet_work/` sang `runtime/` và test, công cụ đóng gói chuyển từ `cabinet_dev/` sang `dev/` (giống các plugin VGD khác). Đường dẫn trong script đóng gói, cài thử, test và tài liệu đã đổi theo.
- Không đổi hành vi: file trong gói RBZ, thư mục cài (`vgd_cabinet.rb` và `vgd_cabinet/`), menu, toolbar, giao diện, dữ liệu trong model, preset và thư viện giữ nguyên.

Kiểm tra: tự động. Toàn bộ test Cabinet (Ruby WASM, DOM, payload, giao diện, preview, mô tả, danh sách file đóng gói) đạt trước và sau khi đổi tên; test quy ước chung của repo đạt. `dev/test_deploy.py` cần PowerShell trên Windows nên chưa chạy được, đường dẫn trong `dev/sync_sketchup_2022.ps1` mới chỉ đổi, chưa chạy thử. Chưa thử trong SketchUp thật.
