# TOEIC Practice

**[Tiếng Việt](#tiếng-việt) · [English](#english)**

---

## Tiếng Việt

App luyện thi TOEIC cá nhân: chọn Part → luyện câu random từ ngân hàng câu hỏi,
hoặc làm nguyên đề Listening/Reading theo format thi thật. Mục đích: tự học.

### Tính năng

- Luyện đủ 7 part (Listening P1–P4, Reading P5–P7), random không lặp
- Hai chế độ: practice (xem đáp án/giải thích ngay) và test (chấm cuối phiên,
  đếm ngược theo pace thi thật)
- Làm nguyên đề Listening/Reading theo thứ tự câu như đề thật
- Audio listening, transcript + giải thích song ngữ Anh–Việt; waveform trong admin import review
- Review + làm lại câu sai, thống kê streak/tiến độ theo ngày
- Bảng xếp hạng theo đề + độ khó từng câu (từ lần làm đầu của người học)
- Giải thích hiện ngay sau khi trả lời, có toggle ẩn/hiện, nhớ ngôn ngữ EN/VI
- Resume phiên đang làm dở, phím tắt trên web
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
| M8 Mở rộng | Một phần | Đã có: `recut`, APK update check, ảnh/biểu đồ P3/P4/P7, leaderboard + difficulty. Còn: `generate`, thống kê charts, màn câu sai chuyên biệt, settings/dark-mode toggle |
| M9 Tối ưu Firestore | Xong | Practice đọc `partIndex`, `meta/exams`, import/explain skip unchanged qua contentHash |
| M10 Cache & giảm request | Đã lên kế hoạch | Phase 0 đo baseline, Phase 1 content version + cache-first + cache media/kết quả/leaderboard (xem `docs/DESIGN.md` §17) |

### TODO ưu tiên

- [ ] M10: đo baseline reads/writes trên Web + APK, rồi triển khai Phase 1 (`docs/DESIGN.md` §17)
- [ ] M8 còn lại: `generate` (sinh câu mới), thống kê charts, màn câu sai chuyên biệt, settings/dark-mode toggle
- [ ] Hoàn thiện admin/editor cho M7: edit `transcriptVi`, approve từng group, preserve explanation fields khi lưu
- [ ] Patch các transcript P3/P4 còn thiếu lượt thoại do capture boundary (quy trình `MANUAL_TRANSCRIPT_PATCHES`)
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
- Practice mode (instant answers/explanations) vs test mode (graded at the end,
  real exam pacing countdown)
- Full-test mode following the real question order of each exam
- Listening audio, transcripts and bilingual English–Vietnamese explanations; waveform in admin import review
- Wrong-answer review and retry, streak/daily progress stats
- Per-exam leaderboard and per-question difficulty (from learners' first attempts)
- Explanations shown right after answering, with a hide toggle and EN/VI language memory
- Session resume, keyboard shortcuts on web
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
| M8 Expansion | Partial | Done: `recut`, APK update check, P3/P4/P7 images/graphics, leaderboard + difficulty. Remaining: `generate`, charted stats, dedicated wrong-answer screen, settings/dark-mode toggle |
| M9 Firestore optimization | Done | Practice reads `partIndex`, `meta/exams` catalog, import/explain skip unchanged writes via contentHash |
| M10 Caching & request reduction | Planned | Phase 0 measure baseline, Phase 1 content version + cache-first + media/result/leaderboard caching (see `docs/DESIGN.md` §17) |

### Priority TODO

- [ ] M10: measure baseline reads/writes on Web + APK, then implement Phase 1 (`docs/DESIGN.md` §17)
- [ ] Remaining M8 items: `generate` (new question synthesis), charted stats, dedicated wrong-answer screen, settings/dark-mode toggle
- [ ] Finish the M7 admin/editor flow: edit `transcriptVi`, approve individual groups, preserve explanation fields on save
- [ ] Patch remaining P3/P4 transcript truncations caused by capture boundaries (`MANUAL_TRANSCRIPT_PATCHES` workflow)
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
