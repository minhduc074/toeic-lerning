# Việc cần làm tay (user action required)

Các việc Devin không tự làm được qua MCP/CLI hoặc cần quyết định của user.
Xóa dòng khi đã xong.

## Firebase
- [ ] **Budget alert**: đã đặt $0 ✅ (user xác nhận). Kiểm tra định kỳ email cảnh báo.
- [ ] (Tùy chọn) Xóa project dư `toeic-lerning` (Spark, không dùng): https://console.firebase.google.com/project/toeic-lerning/settings/general → Delete project. Project đang dùng là **<project>**.

## M5 — Release APK lên GitHub (user yêu cầu, không lên Play Store)
- [ ] Khi tới M5: build `app-release.apk` (debug signing hoặc tạo keystore riêng — nếu muốn keystore thật thì cần user tạo password, KHÔNG commit keystore).
- [ ] Tạo GitHub Release + đính kèm APK: cần `gh` CLI auth (`gh auth login`) hoặc user tự tạo release trên web. Devin sẽ chuẩn bị sẵn APK + notes, user chỉ cần duyệt/chạy lệnh.

## Google sign-in trên Web production
- [ ] Đăng nhập Google trên https://<project>.web.app cần test thử bằng tài khoản thật (OAuth consent screen có thể đang ở "Testing" — chỉ cho user được whitelist; nếu lỗi thì vào Google Cloud Console → OAuth consent screen → thêm test user hoặc publish).

## iPhone Safari
- [ ] Test https://<project>.web.app trên Safari iPhone thật khi có thiết bị.
