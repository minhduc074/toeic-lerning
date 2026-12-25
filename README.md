# TOEIC Practice

**[Tiếng Việt](#tiếng-việt) · [English](#english)**

---

## Tiếng Việt

App luyện thi TOEIC cá nhân: chọn Part → luyện câu random từ ngân hàng câu hỏi,
hoặc làm nguyên đề Listening/Reading theo format thi thật. Mục đích: tự học.

### Tính năng

- Luyện đủ 7 part (Listening P1–P4, Reading P5–P7), random không lặp
- Chọn phạm vi đề cho phiên random: tất cả đề hoặc một/nhiều đề cụ thể, nhớ theo part trên thiết bị
- Hai chế độ: practice (xem đáp án/giải thích ngay) và test (chấm cuối phiên,
  đếm ngược theo pace thi thật)
- Làm nguyên đề Listening/Reading theo thứ tự câu như đề thật
- Học nhóm: tạo/tham gia nhóm, làm chung một bài, nghe loa trưởng nhóm, xem kết quả nhóm
- Tải đề offline trên Android/Web, random offline từ đề đã tải, tự đồng bộ kết quả khi có mạng
- Audio listening, transcript + giải thích song ngữ Anh–Việt; waveform trong admin import review
- Giải thích hiện ngay sau khi trả lời, có toggle ẩn/hiện, nhớ ngôn ngữ EN/VI
- Review + làm lại câu sai, thống kê streak/tiến độ theo ngày
- Bảng xếp hạng theo đề + độ khó từng câu (từ lần làm đầu của người học)
- Giao diện Blue Study responsive: floating dock trên mobile, sidebar trên màn rộng, dark mode theo setting
- Xoay ngang tùy chọn cho P3/P4/P7 trên Android và web mobile
- Vuốt ngang trên mobile: chuyển 5 tab chính, chuyển bài/câu và chuyển tab Tư liệu/Câu hỏi ở P3/P4/P7
- Phím tắt web màn hình rộng: mũi tên/WASD chuyển tab và câu, 1–4 chọn đáp án; hướng dẫn nằm trong Tài khoản
- Listening exam phát audio liên tục cả đề; điều hướng tự do, audio tiếp tục khi xem câu khác
- Resume phiên đang làm dở, phím tắt cơ bản trên web
- App Android tự kiểm tra bản cập nhật (APK phát hành qua GitHub Releases)
- Admin web riêng để duyệt ngân hàng câu hỏi, import, xử lý báo lỗi

### Trạng thái & roadmap

| Mốc | Trạng thái | Ghi chú |
|---|---|---|
| M0–M2 Setup, core app, audio ingest | Xong | Firebase, auth, theme, pipeline audio cho đề đã cắt sẵn |
| M3 PDF + import | Xong | T01–T10 đã published đủ 7 parts (1030 groups, 103/đề) kèm ảnh P1, graphic P3/P4, passage P7 |
| M4 Listening practice | Xong | P1–P4, player, random/progress, result |
| M5 Reading practice | Xong | P5–P7, test mode, resume, PWA |
| M6 Admin console | Xong | Import review, question bank, editor, publish/archive, reports |
| M7 Transcript + giải thích song ngữ | Xong | Đủ 10 đề: transcript EN/VI + giải thích reviewed; pipeline `explain-in` → subagent → `explain-check` → `explain-write` |
| M8 Mở rộng | Một phần | Đã có: `recut`, APK update check, ảnh/biểu đồ P3/P4/P7, leaderboard + difficulty. Còn: `generate`, thống kê charts, màn câu sai chuyên biệt |
| M9 Tối ưu Firestore | Xong | Practice đọc `partIndex`, `meta/exams`, import/explain skip unchanged qua contentHash |
| M10 Cache & giảm request | Một phần | Đã có content version + cache-first; còn đo baseline, cache kết quả/leaderboard, verify media cache và tối ưu writes (`docs/DESIGN.md` §17) |
| M11 Học nhóm | Xong | Nhóm + mã tham gia, bài nhóm theo dải câu, nghe loa trưởng nhóm, kết quả nhóm (`docs/DESIGN.md` §18) |
| M12 Xoay ngang | Xong | Toggle xoay ngang P3/P4/P7 trên Android/web mobile, split view 2 cột (`docs/DESIGN.md` §19) |
| M13 Tải đề offline | Xong | Tải section/cả đề, local pack Android/Web IndexedDB, random offline, outbox sync (`docs/DESIGN.md` §20) |
| Blue Study UI | Xong | v1.8.x: shell 5 tab, auth/setup/practice/result restyle, dark mode, floating dock/sidebar |
| M14 Điều hướng nâng cao | Xong | Keyboard web màn hình rộng, swipe mobile, tab P3/P4/P7, continuous listening audio; chi tiết trong `plan.md` |

### TODO ưu tiên

- [ ] Kiểm tra thủ công M14 trên Chrome/Safari/Android: cử chỉ vuốt, phím tắt, audio listening liền mạch và resume
- [ ] M10 còn lại: đo baseline reads/writes trên Web + APK, cache kết quả/leaderboard, verify media cache end-to-end, giảm writes không cần thiết
- [ ] M8 còn lại: `generate` (sinh câu mới), thống kê charts, màn câu sai chuyên biệt
- [ ] Hoàn thiện admin/editor cho M7: edit `transcriptVi`, approve từng group, preserve explanation fields khi lưu
- [ ] Patch các transcript P3/P4 còn thiếu lượt thoại do capture boundary (quy trình `MANUAL_TRANSCRIPT_PATCHES`)
- [ ] Audit contrast, font scale, reduced motion và hành vi Android edge-to-edge/predictive back trên thiết bị thật
- [ ] Verify Google sign-in production và Safari/PWA trên iPhone thật

### Stack

- **App**: Flutter (Android + Web), Riverpod, go_router, freezed, just_audio —
  trong `app/` (2 entrypoint: `lib/main.dart` cho người học, `lib/main_admin.dart` cho admin)
- **Backend**: Firebase (Auth, Firestore, Storage, Hosting) — không server riêng
- **Tools**: Python CLI trong `tools/` — pipeline trích xuất đề từ PDF scan bằng
  faster-whisper (CUDA) + LLM local qua Ollama

### Cấu trúc repo

```
app/      Flutter project (người học + admin)
tools/    Python CLI: ingest/extract/import/explain-write pipeline
docs/     Thiết kế chi tiết (DESIGN.md) + ghi chú pipeline
plan.md   Plan hiện hành cho UX điều hướng và backlog
```

Chi tiết kỹ thuật cho người phát triển: xem `AGENTS.md` và `docs/DESIGN.md`.

### Dữ liệu đề thi

Repo **không** chứa đề, audio hay PDF. Nội dung đề thuộc bản quyền của
chủ sở hữu/nhà xuất bản và không được phân phối ở đây — app chỉ là vỏ luyện tập,
người dùng tự chịu trách nhiệm về nguồn dữ liệu của mình.

### Giấy phép

[CC BY-NC 4.0](LICENSE) — được dùng/sửa **miễn phí cho mục đích phi thương mại**
(học tập cá nhân), ghi credit nguồn; **cấm sử dụng thương mại**. Font Be Vietnam Pro
trong `app/assets/fonts/` theo giấy phép riêng [OFL](app/assets/fonts/OFL.txt).

---

## English

Personal TOEIC practice app: pick a part → drill random questions from a question
bank, or sit a full Listening/Reading test in the real exam format. Built for self-study.

### Features

- All 7 parts (Listening P1–P4, Reading P5–P7), non-repeating random drill cycles
- Exam scope selection for random drills: all exams or one/multiple specific exams, remembered per part on the device
- Practice mode (instant answers/explanations) vs test mode (graded at the end,
  real exam pacing countdown)
- Full-test mode following the real question order of each exam
- Study groups: create/join groups, work through the same exercise, host-speaker audio, group results
- Offline exam downloads on Android/Web, offline random drills from downloaded exams, automatic result sync when back online
- Listening audio, transcripts and bilingual English–Vietnamese explanations; waveform in admin import review
- Explanations shown right after answering, with a hide toggle and EN/VI language memory
- Wrong-answer review and retry, streak/daily progress stats
- Per-exam leaderboard and per-question difficulty (from learners' first attempts)
- Responsive Blue Study UI: floating dock on mobile, sidebar on wide layouts, configurable dark mode
- Optional landscape mode for P3/P4/P7 on Android and mobile web
- Mobile horizontal swipes: switch the 5 main tabs, move between question groups, and switch Material/Questions tabs in P3/P4/P7
- Wide-web keyboard shortcuts: arrows/WASD for tabs and questions, 1–4 for answers; a shortcut guide lives in Account
- Continuous listening exam audio; navigate freely while audio keeps playing in exam order
- Session resume, basic keyboard shortcuts on web
- Android app self-checks for updates (APKs distributed via GitHub Releases)
- Separate admin web app for bank curation, import review and report handling

### Status & roadmap

| Milestone | Status | Notes |
|---|---|---|
| M0–M2 Setup, core app, audio ingest | Done | Firebase, auth, theme, audio pipeline for pre-cut exams |
| M3 PDF + import | Done | T01–T10 published across all 7 parts (1030 groups, 103/exam) with P1 photos, P3/P4 graphics, P7 passages |
| M4 Listening practice | Done | P1–P4, player, random/progress, result flow |
| M5 Reading practice | Done | P5–P7, test mode, resume, PWA |
| M6 Admin console | Done | Import review, question bank, editor, publish/archive, reports |
| M7 Bilingual transcripts + explanations | Done | All 10 exams: EN/VI transcripts + reviewed explanations; pipeline `explain-in` → subagent → `explain-check` → `explain-write` |
| M8 Expansion | Partial | Done: `recut`, APK update check, P3/P4/P7 images/graphics, leaderboard + difficulty. Remaining: `generate`, charted stats, dedicated wrong-answer screen |
| M9 Firestore optimization | Done | Practice reads `partIndex`, `meta/exams` catalog, import/explain skip unchanged writes via contentHash |
| M10 Caching & request reduction | Partial | Content version + cache-first are implemented; remaining work includes baseline measurement, result/leaderboard caching, media-cache verification and write reduction (`docs/DESIGN.md` §17) |
| M11 Study groups | Done | Groups + join codes, shared exercises by question range, host-speaker audio, group results (`docs/DESIGN.md` §18) |
| M12 Landscape mode | Done | Optional landscape toggle for P3/P4/P7 on Android/mobile web with two-column split view (`docs/DESIGN.md` §19) |
| M13 Offline exam packs | Done | Section/full-exam downloads, local packs on Android/Web IndexedDB, offline random drills, outbox sync (`docs/DESIGN.md` §20) |
| Blue Study UI | Done | v1.8.x: five-tab shell, auth/setup/practice/result restyle, dark mode, floating dock/sidebar |
| M14 Advanced navigation UX | Done | Wide-web keyboard navigation, mobile swipes, P3/P4/P7 tabs, continuous listening audio; details in `plan.md` |

### Priority TODO

- [ ] Manually verify M14 on Chrome/Safari/Android: swipe gestures, keyboard shortcuts, continuous listening audio and resume
- [ ] Remaining M10 items: measure baseline reads/writes on Web + APK, cache results/leaderboard, verify media caching end-to-end, reduce unnecessary writes
- [ ] Remaining M8 items: `generate` (new question synthesis), charted stats, dedicated wrong-answer screen
- [ ] Finish the M7 admin/editor flow: edit `transcriptVi`, approve individual groups, preserve explanation fields on save
- [ ] Patch remaining P3/P4 transcript truncations caused by capture boundaries (`MANUAL_TRANSCRIPT_PATCHES` workflow)
- [ ] Audit contrast, font scaling, reduced motion and Android edge-to-edge/predictive-back behavior on real devices
- [ ] Verify production Google sign-in and Safari/PWA on a real iPhone

### Stack

- **App**: Flutter (Android + Web), Riverpod, go_router, freezed, just_audio —
  in `app/` (two entrypoints: `lib/main.dart` for learners, `lib/main_admin.dart` for admin)
- **Backend**: Firebase (Auth, Firestore, Storage, Hosting) — serverless
- **Tools**: Python CLI in `tools/` — extraction pipeline from scanned PDFs using
  faster-whisper (CUDA) + local LLMs via Ollama

### Repository layout

```
app/      Flutter project (learner + admin)
tools/    Python CLI: ingest/extract/import/explain-write pipeline
docs/     Detailed design (DESIGN.md) + pipeline notes
plan.md   Current plan for navigation UX and backlog
```

Developer documentation: see `AGENTS.md` and `docs/DESIGN.md`.

### Exam content

This repository does **not** contain any exam papers, audio or PDFs. Exam
content is copyrighted by its owners/publishers and is not distributed here — the app is
just a practice shell; users are responsible for their own data sources.

### License

[CC BY-NC 4.0](LICENSE) — free to use and modify for **non-commercial purposes**
(personal study) with attribution; **commercial use is not permitted**. The Be Vietnam
Pro font in `app/assets/fonts/` is licensed separately under the
[OFL](app/assets/fonts/OFL.txt).
