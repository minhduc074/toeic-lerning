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
- Audio listening kèm waveform, transcript + giải thích song ngữ Anh–Việt
- Review + làm lại câu sai, thống kê streak/tiến độ theo ngày
- Resume phiên đang làm dở, phím tắt trên web
- Admin web riêng để duyệt ngân hàng câu hỏi, import, xử lý báo lỗi

### Stack

- **App**: Flutter (Android + Web), Riverpod, go_router, freezed, just_audio —
  trong `app/` (2 entrypoint: `lib/main.dart` cho người học, `lib/main_admin.dart` cho admin)
- **Backend**: Firebase (Auth, Firestore, Storage, Hosting) — không server riêng
- **Tools**: Python CLI trong `tools/` — pipeline trích xuất đề từ PDF scan bằng
  faster-whisper (CUDA) + LLM local qua Ollama

### Cấu trúc repo

```
app/      Flutter project (người học + admin)
tools/    Python CLI: ingest/extract/import/generate/explain pipeline
docs/     Thiết kế chi tiết (DESIGN.md) + ghi chú pipeline
```

Chi tiết kỹ thuật cho người phát triển: xem `AGENTS.md` và `docs/DESIGN.md`.

### Dữ liệu đề thi

Repo **không** chứa đề, audio hay PDF. Nội dung đề TOEIC thuộc bản quyền của
ETS/nhà xuất bản và không được phân phối ở đây — app chỉ là vỏ luyện tập,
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
- Listening audio with waveform, transcripts and bilingual English–Vietnamese explanations
- Wrong-answer review and retry, streak/daily progress stats
- Session resume, keyboard shortcuts on web
- Separate admin web app for bank curation, import review and report handling

### Stack

- **App**: Flutter (Android + Web), Riverpod, go_router, freezed, just_audio —
  in `app/` (two entrypoints: `lib/main.dart` for learners, `lib/main_admin.dart` for admin)
- **Backend**: Firebase (Auth, Firestore, Storage, Hosting) — serverless
- **Tools**: Python CLI in `tools/` — extraction pipeline from scanned PDFs using
  faster-whisper (CUDA) + local LLMs via Ollama

### Repository layout

```
app/      Flutter project (learner + admin)
tools/    Python CLI: ingest/extract/import/generate/explain pipeline
docs/     Detailed design (DESIGN.md) + pipeline notes
```

Developer documentation: see `AGENTS.md` and `docs/DESIGN.md`.

### Exam content

This repository does **not** contain any exam papers, audio or PDFs. TOEIC exam
content is copyrighted by ETS/publishers and is not distributed here — the app is
just a practice shell; users are responsible for their own data sources.

### License

[CC BY-NC 4.0](LICENSE) — free to use and modify for **non-commercial purposes**
(personal study) with attribution; **commercial use is not permitted**. The Be Vietnam
Pro font in `app/assets/fonts/` is licensed separately under the
[OFL](app/assets/fonts/OFL.txt).
