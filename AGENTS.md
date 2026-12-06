# AGENTS.md — TOEIC Practice

App luyện TOEIC theo Part (user chọn Part → random câu từ ngân hàng). Mục đích: tự học.
Thiết kế đầy đủ: `docs/DESIGN.md` — đọc trước khi sửa.

**Đọc thêm `AGENTS.local.md` (gitignored, chỉ có local) nếu tồn tại** — chứa URL production,
project id, email owner và các thông tin vận hành nhạy cảm. Repo public: TUYỆT ĐỐI không
commit các giá trị đó vào file tracked; trong tài liệu dùng placeholder `<project>`.

## Trạng thái

- **M0–M2, M4, M5, M6 xong** (2026-12-05). M3 pipeline đang chạy nền (extract T01–T03,
  xem `data/pipeline.log`). Tiếp theo: kiểm tra P5–P7 khi reading data có trên
  Firestore.
- Admin M6: đã deploy (URL xem `AGENTS.local.md`); tài khoản owner
  có custom claim `admin`. Bank hiện có T01+T02 published (195 groups),
  `meta/partIndex_1..7` đã backfill, waveform peaks T01–T03 đã upload.
- App (M4+M5): luyện đủ 7 part — random không lặp (cycle reset), nguồn câu
  mới/trộn/câu sai, practice vs test (listening nghe 1 lần, reading đếm ngược
  theo pace thật 22/30/60 s mỗi câu), phím tắt web (1-4/A-D, Space, ←/→, Enter),
  review + làm lại câu sai, resume phiên (shared_preferences `pendingSession.v1`),
  streak/today stats ở Home, báo lỗi câu hỏi (collection `reports`).
- Làm theo đề: Home → `Làm đề Listening/Reading` → chọn test (`source.testId`);
  đủ các part 1–4 hoặc 5–7 theo thứ tự câu, mode test (ẩn đáp án tới khi nộp),
  reading 75', có bảng câu hỏi để nhảy; listening không quay lại và cảnh báo nếu
  bỏ trống. Kết quả lưu 1 session nhiều part (`parts`, `section`, `testId`,
  `partResults`) nhưng stats/progress tách theo từng part.

## Stack

- `app/`: 1 project Flutter, 2 entrypoint
  - `lib/main.dart`: app người học — Android + Web (web dành cho người dùng iPhone, Safari/PWA)
  - `lib/main_admin.dart`: admin — chỉ Web
  - Riverpod, go_router, **freezed models** (4.x, `@Freezed(fromJson: true, toJson: true)` + redirect `=> _$XFromJson(json);`, codegen: `dart run build_runner build`), just_audio
- Firebase: Auth (Google, custom claim `admin`), Firestore, Storage (gói Blaze, bucket US), Hosting 2 site. **Không dùng Cloud Functions ở MVP.**
- `tools/toeic_tools/`: CLI Python (split, extract-pdf, merge, validate, import, generate, explain, recut, set-admin)
  - faster-whisper `large-v3` trên CUDA (RTX 4060 8 GB)
  - LLM local qua Ollama (vision + text ~7–8B Q4)
  - Không chạy Whisper và LLM đồng thời (giới hạn VRAM)

## Dữ liệu đề mẫu (de-mau/, gitignore)

- `de-mau/LISTENING/Audio/Audio/`: 540 file `E26-T{tt}-{nn}(-{mm})?.mp3` — 10 đề × 54 file, đã cắt sẵn từng câu/bộ (P1: 01-06, P2: 07-31, P3: 32-69 bộ 3, P4: 70-100 bộ 3). Nguồn 128 kbps stereo.
- `de-mau/LISTENING/LISTENING ETS 2026.pdf` (144 tr), `TRANSCRIPT.pdf` (296 tr), `de-mau/READING/READING ETS 2026.pdf` (304 tr): đều là **PDF scan** → trích bằng model vision.

## Quy ước

- Repo: `origin` = https://github.com/minhduc074/toeic-lerning.git (branch `main`)
- **Workflow: commit sau mỗi feature/fix; push khi xong feature; commit message bằng tiếng Anh.**
- **Platform verification: mọi feature/bug của app người học phải làm và verify trên cả Web lẫn Android. Riêng tính năng/bug admin chỉ làm và verify trên Web.**
- Đơn vị random = question group (bộ câu dùng chung audio/passage).
- MCP: Firebase MCP server ở `.devin/mcp_config.json` (`npx firebase-tools@latest mcp`); cần `firebase login` (và `firebase use` sau này) trước khi tools của nó hoạt động.
- Đơn vị random = question group (bộ câu dùng chung audio/passage).
- Publish/archive phải cập nhật `meta/partIndex_{part}` trong cùng batch.
- File trên Storage là immutable: sửa file thì đổi tên (`-v2`), không ghi đè.
- Dữ liệu đề/audio/PDF để trong `data/` (gitignore), không commit.
- Thiết kế UI: token màu ở DESIGN §10; font Be Vietnam Pro bundle trong assets.

## Gotchas Android build (Flutter 3.50)
- Gradle 9.5.0 + AGP 9.3.1 + Kotlin 2.4.20 (template mới của `flutter create` 3.50).
- `kotlin.incremental=false` trong `android/gradle.properties` — bắt buộc trên Windows,
  nếu không gặp lỗi "Could not close incremental caches ... class-fq-name-to-source.tab".
- Emulator `merge_dev35` (Android 15, Play Store) chạy được: `flutter run -d emulator-5554`.


## Tools CLI (chạy từ tools/)
- `.venv/Scripts/python.exe -m toeic_tools.cli ingest-audio --tests t01,t02` — re-encode clip de-mau → 64k mono + manifest + `<clip>.peaks.json` waveform vào `data/de-mau-build/` (gitignored)
- `.venv/Scripts/python.exe -m toeic_tools.cli upload-audio --tests t01,t02,t03` — upload lên Storage `audio/tXX/pY/qZZZ(-ZZZ).mp3`, idempotent (skip file trùng size)
- `.venv/Scripts/python.exe -m toeic_tools.cli sync-p1-images --tests t01,t02,t03` — sau khi upload ảnh P1 thay thế dạng `qNNN-v*.png`, patch `imagePaths` trong Firestore sang object mới nhất; thêm `--dry-run` để xem trước.
- Auth cho tools: tái dùng refresh token của `firebase login` (configstore) + client creds đọc từ package firebase-tools — `toeic_tools/gauth.py`, không cần service account.
- Project id/bucket KHÔNG hardcode trong code — `toeic_tools/settings.py` đọc từ env `TOEIC_PROJECT`/`TOEIC_BUCKET` hoặc `tools/toeic_tools/config.local.json` (gitignored, mẫu ở `config.local.example.json`).
- Đã upload: T01–T03 (162 clip, 61 MB). T04–T10 chờ extract xong mới upload.

## Môi trường (đã cài ở M0)

- Flutter 3.50.2 / Dart 3.14.2, Android SDK, JDK 21, Python 3.10, Node 24, ffmpeg 9.1, git.
- `firebase` CLI: đã cài + login tài khoản owner (xem `AGENTS.local.md`). Project Firebase (Blaze) — id không commit vào repo; `.firebaserc` default trỏ sẵn (file này gitignored).
- `flutterfire`: `%LOCALAPPDATA%\Pub\Cache\bin\flutterfire.bat` (pub cache **không** nằm trên PATH).
- Ollama 0.40 (`%LOCALAPPDATA%\Programs\Ollama`, đã có trên PATH). Models: `qwen3-vl:8b` (vision), `qwen3:8b` (text).
- `tools/.venv`: deps theo `tools/requirements.txt`.
- **FREE-ONLY**: bucket `<project>.firebasestorage.app` @ us-west1 (đủ free tier). Importer phải idempotent (skip file đã có), không upload `raw/` mặc định, cảnh báo khi bucket >4GB — chi tiết bảng quota ở DESIGN §5.2.
- **faster-whisper CUDA**: ctranslate2 không tìm được cuBLAS/cuDNN qua PATH → đã copy `nvidia\{cublas,cudnn,cuda_nvrtc}\bin\*.dll` vào `tools/.venv/Lib/site-packages/ctranslate2/`. Làm lại sau khi recreate venv / reinstall ctranslate2. Đã verify `small.en` GPU (clip 19s → 2.8s).
- Firebase: Firestore (default, nam5) + Storage rules đã deploy; hosting 2 site: app (**đã deploy bản M4+M5**) + admin — URL cụ thể xem `AGENTS.local.md`.
- **Storage CORS đã set** (`cors.json`, PATCH bucket qua `storage.googleapis.com/storage/v1/b/<bucket>` — cần thiết cho Image.network trên web).
- **Hosting cache**: KHÔNG cache immutable — file Flutter web không hash trong tên
  (`main.dart.js` giữ nguyên tên qua các build) nên immutable làm browser kẹt bản cũ
  vĩnh viễn. Hiện set `no-cache` cho mọi file + rescue `?v=2` trong index.html/
  flutter_bootstrap.js (cache-key mới cho client đã kẹt; xoá được sau khi user đã
  load bản mới). Lần đầu gặp: user thấy UI M1 "sắp ra mắt ở M4" dù hosting đã đúng.
- **Android cleartext**: `android/app/src/main/res/xml/network_security_config.xml` cho phép 127.0.0.1 — bắt buộc vì just_audio `LockCachingAudioSource` stream qua proxy loopback.

## Lệnh

- App: `cd app && flutter run` · `flutter test` · `flutter build web` · `dart run build_runner build` (sau khi sửa freezed model)
- Test web local có SPA rewrite: `firebase serve --only hosting:app --port 5055` (sau `flutter build web`)
- Admin web: `flutter build web -t lib/main_admin.dart -o build/web_admin` rồi
  `firebase serve --only hosting:admin --port 5056`; sau build có thể patch title
  `build/web_admin/index.html` thành `TOEIC Admin` vì hai entrypoint đang dùng chung `web/index.html`.
- Deploy: `firebase deploy --only hosting:app` · admin: `firebase deploy --only hosting:admin`
- Admin claim: `cd tools && .venv/Scripts/python.exe -m toeic_tools.cli set-admin --email <email>`
  (thêm `--revoke` để gỡ; user cần refresh ID token/đăng nhập lại)
- Tools: `python -m toeic_tools <command> --test-id <id>` (từ `tools/`, venv `.venv/Scripts/python.exe`)
- Pipeline nền: `.venv/Scripts/python.exe -m toeic_tools.pipeline` từ `tools/` — checkpoint theo trang, chạy lại an toàn

## Backlog: transcript structural truncations (M7 follow-up)

Một số transcript P3/P4 vẫn thiếu lượt thoại ở đầu/cuối do capture boundary của
parser dừng sớm tại hangul/noise. Đã biết: `t01-p3-q062-064` (thiếu lượt W/M —
subagent đã khôi phục khi dịch từ `data/indralines/transcript/p020-021.json`,
nên transcriptVi đầy đủ hơn transcript EN), `t03-p3-q041-043` (chỉ 3 lines),
`t03-p3-q068-070`. Fix đúng: soi print từng case trong raw indralines rồi patch
`capture_conversation` hoặc manual patch table trong parse_transcript.
TranscriptVi hiện tại vẫn dùng được vì subagents đã dịch theo nội dung khôi phục.
