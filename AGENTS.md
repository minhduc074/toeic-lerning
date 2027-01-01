# AGENTS.md — TOEIC Practice

App luyện TOEIC theo Part (user chọn Part → random câu từ ngân hàng). Mục đích: tự học.
Thiết kế đầy đủ: `docs/DESIGN.md` — đọc trước khi sửa.

**Đọc thêm `AGENTS.local.md` (gitignored, chỉ có local) nếu tồn tại** — chứa URL production,
project id, email owner và các thông tin vận hành nhạy cảm. Repo public: TUYỆT ĐỐI không
commit các giá trị đó vào file tracked; trong tài liệu dùng placeholder `<project>`.

## Trạng thái

- **M0–M2, M4, M5, M6 xong** (2026-12-05). M3+M7: **T01–T10 đã published đủ 7 parts
  (1030 groups, 103/đề)** kèm transcript EN/VI + giải thích reviewed + visual assets
  (P3/P4 graphics, P7 passages, ảnh P1 bản chụp user). `meta/exams` catalog đủ 10 đề,
  `meta/partIndex_1..7` đã sync. Workflow import T04–T10 xem mục dưới.
- Admin M6: đã deploy (URL xem `AGENTS.local.md`); tài khoản owner
  có custom claim `admin`. `meta/partIndex_1..7` đã backfill,
  waveform peaks T01–T03 đã upload.
- App (M4+M5): luyện đủ 7 part — random không lặp (cycle reset), nguồn câu
  mới/trộn/đã làm/câu sai, practice vs test (listening nghe 1 lần, reading đếm ngược
  theo pace thật 22/30/60 s mỗi câu), phím tắt web (M14: wide ≥900px dùng 1-4 chọn,
  WASD/mũi tên điều hướng bài + tab tài liệu/câu hỏi, Ctrl+←/→ tua, guide trong
  AccountSheet; narrow giữ legacy 1-4/A-D, ←/→ tua; Space, Enter),
  review + làm lại câu sai hoặc câu đã làm (pool `attemptedGroupIds` all-time,
  chỉ tích lũy từ khi có tính năng), resume phiên (shared_preferences `pendingSession.v1`),
  streak/today stats ở Home, báo lỗi câu hỏi (collection `reports`).
- M14 điều hướng nâng cao (chưa release): vuốt mobile portrait — shell narrow đổi
  5 tab, practice content/bottom nav đổi bài (P3/P4/P7 content đổi tab
  Tư liệu/Đoạn văn ↔ Câu hỏi, touch/stylus only, edge exclusion, không tự nộp);
  đề Listening phát continuous playlist (visible/playback index tách biệt, bar ghim
  dưới AppBar, không seek/speed, hết playlist không auto-submit, tiến độ audio lưu
  trong PendingSession). Chi tiết `plan.md`.
- M12 xoay ngang: web rộng (≥ 840 px) P3/P4 có graphic dùng split view như P7;
  Android + web mobile có công tắc xoay ngang on/off trong AppBar Practice/Review
  (P3/P4/P7) — bật thì lock landscape và dùng 2 cột (ảnh/passage | câu hỏi + đáp án),
  lưu theo thiết bị (`landscapeMode.v1`), rời màn reset orientation (§19).
- Làm theo đề: Home → `Làm đề Listening/Reading` → chọn test (`source.testId`);
  đủ các part 1–4 hoặc 5–7 theo thứ tự câu, mode test (ẩn đáp án tới khi nộp),
  reading 75', có bảng câu hỏi để nhảy; listening không quay lại và cảnh báo nếu
  bỏ trống. Kết quả lưu 1 session nhiều part (`parts`, `section`, `testId`,
  `partResults`) nhưng stats/progress tách theo từng part.
- Random theo phạm vi đề (2026-12-23): setup phiên Part (Luyện tập + Thi thử) có mục
  `Phạm vi đề` — chọn "Tất cả đề" hoặc nhiều đề (vd Part 5 của H201 + H202). Metadata
  `meta/partIndex_{part}.byTest` map testId → groupIds (CLI `sync-partindex`/`import-test2`
  cập nhật; client fallback query exam groups nếu thiếu, offline lọc gói đã tải).
  `pickGroupIds` chạy trên pool đã lọc; có phạm vi thì không reset cycle `seenGroupIds`.
  Phạm vi được nhớ theo part trên máy (`randomScope.v1.<part>` SharedPreferences, Android + Web).
- Offline (M13, 2026-12-22): Home → icon `download_for_offline` → `Đề tải về`
  (`/offline`) tải gói theo section (Listening/Reading) hoặc "Tải cả đề". Android
  lưu file trong app-private storage (`offline_packs/<testId>_<section>/`); Web lưu
  IndexedDB đã mã hóa AES-256-GCM (key dẫn xuất từ secret trong app — obfuscation).
  `main()` tự nạp gói khi mở app; offline dùng `ContentRepository` fallback gói +
  `PracticeMediaCache` local-first; random offline chỉ rút từ đề đã tải; Practice
  hiện CTA "Làm đề đó" khi group thuộc đề đã tải. Kết quả offline vào outbox
  SharedPreferences, tự sync khi có mạng (`OfflineSyncService`). Web app shell
  offline cần `service_worker.js` + build `flutter build web --no-web-resources-cdn`.
  Chi tiết: `docs/DESIGN.md` §20; test `app/test/offline_*_test.dart`.
- Blue Study UI (v1.8.0): app người học dùng theme `BlueStudyTheme` riêng (admin giữ
  `AppTheme`), shell 5 tab với floating dock trên mobile và sidebar trên layout rộng
  (`isWideLayout`, gồm landscape điện thoại). Auth có login/signup validation + legal;
  Setup/Exam setup là bottom sheet mobile và dialog giữa màn trên wide; Practice
  P1–P7 theo layout design-lab, P3/P4 ghim audio/graphic trên mobile, Result/History
  vào review read-only. Tab trong `IndexedStack` được mount lười để tránh overflow
  offline/catalog trên màn thấp; sidebar compact dưới 520 px chiều cao.
- Home stats: “Tuần này” là tuần lịch Monday–Sunday (không phải rolling 7 ngày);
  `sessionCompletionVersionProvider` bump khi nộp phiên để refresh phiên gần đây,
  lịch sử và biểu đồ tuần ngay cả khi offline. `PracticeSession.source` decode cả
  legacy `new` và enum hiện tại `fresh` (`SessionSourceConverter`). Audio player
  khởi tạo theo `settings.playbackSpeed` và có các mức 0.75/1/1.25/1.5x.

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

- `de-mau/LISTENING/Audio/Audio/`: 540 file `T{tt}-{nn}(-{mm})?.mp3` — 10 đề × 54 file, đã cắt sẵn từng câu/bộ (P1: 01-06, P2: 07-31, P3: 32-69 bộ 3, P4: 70-100 bộ 3). Nguồn 128 kbps stereo.
- `de-mau/LISTENING/LISTENING.pdf` (144 tr), `TRANSCRIPT.pdf` (296 tr), `de-mau/READING/READING.pdf` (304 tr): đều là **PDF scan** → trích bằng model vision.

## Quy ước

- Repo: `origin` = https://github.com/minhduc074/toeic-lerning.git (branch `main`)
- **Workflow: commit sau mỗi feature/fix; push khi xong feature; commit message bằng tiếng Anh.**
- **Platform verification: mọi feature/bug của app người học phải làm và verify trên cả Web lẫn Android. Riêng tính năng/bug admin chỉ làm và verify trên Web.**
- Đơn vị random = question group (bộ câu dùng chung audio/passage).
- MCP: Firebase MCP server ở `.devin/mcp_config.json` (`npx firebase-tools@latest mcp`); cần `firebase login` (và `firebase use` sau này) trước khi tools của nó hoạt động.
- Đơn vị random = question group (bộ câu dùng chung audio/passage).
- Publish/archive phải cập nhật `meta/partIndex_{part}` trong cùng batch.
- File trên Storage là immutable: sửa file thì đổi tên (`-v2`), không ghi đè.
- **Mọi upload lên Storage phải gửi `Cache-Control: public, max-age=31536000, immutable`** (CLI `upload_file` đã mặc định; admin `admin_repository` đã có). Không ghi đè object đã publish (kể cả `upload-audio --force`): trình duyệt web giữ bản cũ tới 1 năm.
- **Chưa chạy `set-cache-control --apply`** (~4050 PATCH, Class A ops; tính vào quota tháng). Chỉ chạy sau khi quota tháng mới reset (từ 2027-01) và đã kiểm tra mức dùng Class A của tháng đó.
- **Không bật Rapid Cache / Anywhere Cache** trên bucket: tính phí, vi phạm rule FREE-ONLY.
- Dữ liệu đề/audio/PDF để trong `data/` (gitignore), không commit.
- Thiết kế UI: token màu ở DESIGN §10; font Be Vietnam Pro bundle trong assets.

## Release Android (APK trên GitHub Releases)

1. Bump `version:` trong `app/pubspec.yaml` (semver+buildNumber, vd `1.0.2+3` — buildNumber
   phải tăng để Android nhận update).
2. `cd app && flutter build apk --release` → output `build/app/outputs/flutter-apk/app-release.apk`.
3. **Đổi tên APK theo format `toeic-practice-v<major>.<minor>.<patch>.apk`**
   (vd `toeic-practice-v1.0.2.apk`) trước khi attach — KHÔNG để tên `app-release.apk` generic.
4. Commit version bump + `git tag -a vX.Y.Z -m "TOEIC Practice vX.Y.Z"` + push main và tag.
5. Tạo release: `"C:/Program Files/GitHub CLI/gh.exe" release create vX.Y.Z <apk-renamed> --title "TOEIC Practice vX.Y.Z" --notes "..."`.
   Đổi asset đã attach: `gh.exe release delete-asset vX.Y.Z <tên-cũ> --yes` rồi `release upload` lại.
   (`gh.exe` có sẵn ở `C:\Program Files\GitHub CLI\` nhưng KHÔNG nằm trên PATH — gọi full path;
   đã login sẵn account owner.)
6. Cập nhật cờ update trong production để APK cũ hiện dialog "Có bản cập nhật mới":
   `cd tools && .venv/Scripts/python.exe -m toeic_tools.cli set-latest-android --version X.Y.Z+B`.
   App Android đọc `meta/appConfig.latestAndroidVersion` một lần mỗi process sau khi đăng nhập;
   quên bước này thì bản cũ không báo update dù release đã có trên GitHub.

## Gotchas Android build (Flutter 3.50)
- Gradle 9.5.0 + AGP 9.3.1 + Kotlin 2.4.20 (template mới của `flutter create` 3.50).
- `kotlin.incremental=false` trong `android/gradle.properties` — bắt buộc trên Windows,
  nếu không gặp lỗi "Could not close incremental caches ... class-fq-name-to-source.tab".
- Emulator `merge_dev35` (Android 15, Play Store) chạy được: `flutter run -d emulator-5554`.


## Tools CLI (chạy từ tools/)
- `.venv/Scripts/python.exe -m toeic_tools.cli ingest-audio --tests t01,t02` — re-encode clip de-mau → 64k mono + manifest + `<clip>.peaks.json` waveform vào `data/de-mau-build/` (gitignored)
- `.venv/Scripts/python.exe -m toeic_tools.cli upload-audio --tests t01,t02,t03` — upload lên Storage `audio/tXX/pY/qZZZ(-ZZZ).mp3`, idempotent (skip file trùng size)
- `.venv/Scripts/python.exe -m toeic_tools.cli sync-p1-images --tests t01,t02,t03` — sau khi upload ảnh P1 thay thế dạng `qNNN-v*.png`, patch `imagePaths` trong Firestore sang object mới nhất; thêm `--dry-run` để xem trước.
- M9: `import-test2` giờ skip-unchanged qua `meta/import_<test>` contentHash (re-import không đổi ≈ 0 writes); `explain-write` skip qua `meta/explain_<test>`; `sync-exams` rebuild `meta/exams` cho exam picker (import tự cập nhật incremental). Practice đọc `meta/partIndex_<part>` — không xoá/sửa các meta doc này thủ công.
- `.venv/Scripts/python.exe -m toeic_tools.cli neutralize-test-ids` — dry-run scan provenance ids; ghi production chỉ với `--no-dry-run --yes` (rewrite `source.testId`/`collection` sang dạng trung lập `Tnn`/`practice` + rebuild `meta/exams`).
- `.venv/Scripts/python.exe -m toeic_tools.cli extract-visuals --tests t01,t02,t03` — crop graphic P3/P4 + TẤT CẢ passage P7 (q147-200, kể cả double/triple passage; spill sang trang sau thành ảnh `-passage2`) vào `data/de-mau-build/images/` + manifest `data/extract2/graphics_tNN.json`. Passage crop là `-v2` (geometry anchor header, xmerge header width). P7 passage text bị app ẩn khi group có imagePaths (text vẫn giữ trong Firestore).
- `.venv/Scripts/python.exe -m toeic_tools.cli sync-graphics --tests t01,t02,t03 --dry-run` rồi bỏ `--dry-run` — upload visual assets immutable + merge `imagePaths`; `audit-visual --tests ... --remote` để kiểm tra.
- `.venv/Scripts/python.exe -m toeic_tools.cli set-latest-android --version 1.8.0+18` — cập nhật `meta/appConfig.latestAndroidVersion` cho update prompt của Android APK.
- Auth cho tools: tái dùng refresh token của `firebase login` (configstore) + client creds đọc từ package firebase-tools — `toeic_tools/gauth.py`, không cần service account.
- Project id/bucket KHÔNG hardcode trong code — `toeic_tools/settings.py` đọc từ env `TOEIC_PROJECT`/`TOEIC_BUCKET` hoặc `tools/toeic_tools/config.local.json` (gitignored, mẫu ở `config.local.example.json`).
- Đã upload: T01–T10 (540 clip) + ảnh P1/P3/P4/P7 — toàn bộ 10 đề đã live.

## Workflow import T04–T10 (v2, deterministic + subagent audit)

Nền đã có sẵn cho cả 10 đề: indra line-OCR 3 PDF (`data/indralines/{listening,transcript,reading}`),
answer keys listening+reading đủ 10 đề (`data/extract/answers_*.json`), covers
(`listen_covers.json`, `read_covers.json`, `transcript_covers.json`).

Pipeline per test (làm end-to-end từng đề, pilot T04 trước):

1. `ingest-audio --tests tNN` + `p1-photos --tests tNN` (crop ảnh P1, vision bbox;
  photos là bước duy nhất còn cần GPU/Ollama — model `qwen3-vl:4b-instruct`).
2. `extract2-run --tests tNN` — parse deterministic listening+reading từ indralines
  (giây, không GPU) → `data/extract2/listen_q_tNN.json` + `read_tNN.json`.
3. `transcript-parse --tests tNN` — parse transcript từ TRANSCRIPT.pdf → `extract2/transcript_tNN.json`.
  Cover detection tự động (trang dense answer-grid `기출 TEST n`), cache ở `extract/transcript_covers.json`.
4. **Subagent audit** (cloud model nhìn ảnh render PDF, quality tốt hơn OCR/local VL):
  verify+fix trực tiếp file extract2 json — listening questions, reading questions/passages,
  transcript (đặc biệt truncation đầu/cuối hội thoại P3/P4 + group missing do capture boundary).
  KHÔNG re-run parser sau khi subagent sửa tay (parser sẽ ghi đè).
5. `import-test2 tNN --dry-run` kiểm coverage (kỳ vọng 6/25/13/10/30/4/15 = 103 groups,
  transcript 54/54) rồi `import-test2 tNN` thật → published.
6. `upload-audio --tests tNN` + upload images + `sync-p1-images --tests tNN` + `sync-partindex`; với visual assets: `extract-visuals` + `sync-graphics`.
7. Explain (hướng subagent, KHÔNG dùng LLM local): `explain-in --tests tNN` export input
  từ Firestore → `data/explain_in/tNN/*.json`; subagents sinh transcriptVi + explanation EN/VI
  + vocab → `data/explain/tNN/*.json` (format xem file mẫu t01–t03); `explain-write --tests tNN`
  merge vào Firestore (status draft); bulk-approve ở admin dashboard → reviewed.
8. Verify app Web + Android: làm đề tNN, audio/ảnh/transcript/giải thích.

Lưu ý: `import-test2` đọc trực tiếp `data/extract2/*.json` — nếu subagent sửa json xong
thì import luôn, không chạy lại bước 2–3. `explain-in` skip file đã có (xóa file nếu muốn regenerate).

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
- **Hosting cache**: không dùng `immutable` vì file Flutter web không hash tên
  (`main.dart.js` giữ nguyên qua các build). App và admin giữ `no-cache` mặc định;
  ảnh, font, shader và WASM được cache 1 giờ (`public, max-age=3600,
  must-revalidate`) theo cấu hình `firebase.json`. Entry points luôn revalidate
  để nhận code mới sau deploy. Thay đổi header có hiệu lực sau khi deploy Hosting.
  Rescue `?v=2` trong `index.html`/`flutter_bootstrap.js` xử lý browser kẹt bản cũ.
- **Android cleartext**: `android/app/src/main/res/xml/network_security_config.xml` cho phép 127.0.0.1 — bắt buộc vì just_audio `LockCachingAudioSource` stream qua proxy loopback.

## Lệnh

- App: `cd app && flutter run` · `flutter test` · `flutter build web --no-web-resources-cdn` · `dart run build_runner build` (sau khi sửa freezed model)
  - App người học **phải** build web bằng `--no-web-resources-cdn` để CanvasKit nằm cùng origin và được service worker cache (mở app offline). Admin build web giữ lệnh riêng bên dưới.
- Test web local có SPA rewrite: `firebase serve --only hosting:app --port 5055` (sau `flutter build web --no-web-resources-cdn`)
- Admin web: `flutter build web -t lib/main_admin.dart -o build/web_admin` rồi
  `firebase serve --only hosting:admin --port 5056`; sau build **bắt buộc** patch
  `build/web_admin/index.html` (`<title>` và `apple-mobile-web-app-title`) và `build/web_admin/manifest.json`
  (`name`, `short_name`) thành `TOEIC Admin` vì hai entrypoint đang dùng chung `web/index.html` và `web/manifest.json`.
  Thiếu bước manifest thì khi cài PWA trên Android app admin hiện tên "TOEIC".
- Deploy: `firebase deploy --only hosting:app` · admin: `firebase deploy --only hosting:admin` · guide: `firebase deploy --only hosting:guide`
- Trang hướng dẫn tải (guide, site hosting thứ 3 — URL trung lập xem `AGENTS.local.md`):
  HTML/JS tĩnh trong `download-guide/public/`, detect thiết bị + link APK mới nhất
  qua GitHub releases API. Trước MỖI deploy phải chạy
  `cd tools && .venv/Scripts/python.exe -m toeic_tools.cli gen-guide-config`
  để sinh lại `download-guide/public/guide-config.js` (gitignored, chứa webAppUrl —
  lý do repo không commit project id). QR trong app (`core/ui/share_app_qr.dart`,
  const `kDownloadGuideUrl`) trỏ tới site này; entry: login screen, AccountSheet,
  card cài app ở Library tab.
- `.venv/Scripts/python.exe -m toeic_tools.cli recut --dry-run` rồi bỏ `--dry-run` — xử lý các group admin đánh dấu "Cần cắt lại": cắt [start,end] từ clip de-mau gốc, encode+peaks, upload object versioned `-vN`, update audioPath, xoá marker (status vẫn review, admin duyệt lại tay).
- Release APK Android: bump `app/pubspec.yaml` version `x.y.z+build`, build+upload GitHub Release, rồi set `meta/appConfig.latestAndroidVersion` = đúng chuỗi đó — app Android tự nhắc update (checker ở `core/update/update_checker.dart`).
- Admin claim: `cd tools && .venv/Scripts/python.exe -m toeic_tools.cli set-admin --email <email>`
  (thêm `--revoke` để gỡ; user cần refresh ID token/đăng nhập lại)
- Tools: `python -m toeic_tools <command> --test-id <id>` (từ `tools/`, venv `.venv/Scripts/python.exe`)
- Pipeline nền: `.venv/Scripts/python.exe -m toeic_tools.pipeline` từ `tools/` — checkpoint theo trang, chạy lại an toàn

## Backlog: transcript structural truncations (M7 follow-up)

Đã fix 3 case đã biết (2026-12-06) bằng `MANUAL_TRANSCRIPT_PATCHES` trong
`parse_transcript.py` (wired vào `transcript-parse`, áp one-off vào extract2
jsons + re-import): `t01-p3-q062-064` (page boundary), `t03-p3-q041-043`
(bare `M` speaker line), `t03-p3-q068-070` (lowercase `w` speaker label).
Nếu phát hiện case mới: soi raw indralines, thêm entry vào patch table,
patch extract2 json rồi re-import test đó — contentHash chỉ ghi group thay đổi.
Explain pipeline: `explain-in` → subagents sinh `data/explain/tNN` →
`explain-check --tests tNN` (audit offline trước khi ghi) → `explain-write`
(hash-skip) → approve ở admin.
