# Việc cần làm tay (user action required)

Các việc Devin không tự làm được qua MCP/CLI hoặc cần quyết định của user.
Xóa dòng khi đã xong.

## Firebase
- [ ] **Budget alert**: đã đặt $0 ✅ (user xác nhận). Kiểm tra định kỳ email cảnh báo.
- [ ] (Tùy chọn) Xóa project Firebase dư (Spark, không dùng) — tên project + link console xem `AGENTS.local.md` → Delete project.

## M5 — Release APK lên GitHub
- [x] Release APK build OK (53.6MB, debug signing — đủ cho tự học; nếu muốn keystore riêng thì user tự tạo password).
- [x] Devin tự release được qua GitHub API token trong git credential — không cần user làm gì.

## Google sign-in trên Web production
- [ ] Đăng nhập Google trên web production (URL xem `AGENTS.local.md`) cần test thử bằng tài khoản thật (OAuth consent screen có thể đang ở "Testing" — chỉ cho user được whitelist; nếu lỗi thì vào Google Cloud Console → OAuth consent screen → thêm test user hoặc publish).

## iPhone Safari
- [ ] Test web production (URL xem `AGENTS.local.md`) trên Safari iPhone thật khi có thiết bị.
