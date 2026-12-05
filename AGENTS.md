# AGENTS.md — TOEIC Practice

App luyện TOEIC theo Part (user chọn Part → random câu từ ngân hàng). Mục đích: tự học.
Thiết kế đầy đủ: `docs/DESIGN.md` — đọc trước khi sửa.

## Trạng thái

- Plan đã chốt, **chưa có code**. Mốc tiếp theo: M0 Setup (xem DESIGN §13).

## Stack

- `app/`: 1 project Flutter, 2 entrypoint
  - `lib/main.dart`: app người học — Android + Web (web dành cho người dùng iPhone, Safari/PWA)
  - `lib/main_admin.dart`: admin — chỉ Web
  - Riverpod, go_router, freezed, just_audio
- Firebase: Auth (Google, custom claim `admin`), Firestore, Storage (gói Blaze, bucket US), Hosting 2 site. **Không dùng Cloud Functions ở MVP.**
- `tools/toeic_tools/`: CLI Python (split, extract-pdf, merge, validate, import, generate, explain, recut, set-admin)
  - faster-whisper `large-v3` trên CUDA (RTX 4060 8 GB)
  - LLM local qua Ollama (vision + text ~7–8B Q4)
  - Không chạy Whisper và LLM đồng thời (giới hạn VRAM)

## Dữ liệu đề mẫu (de-mau/, gitignore)

- `de-mau/LISTENING/Audio/Audio/`: 540 file `E26-T{tt}-{nn}(-{mm})?.mp3` — 10 đề × 54 file, đã cắt sẵn từng câu/bộ (P1: 01-06, P2: 07-31, P3: 32-69 bộ 3, P4: 70-100 bộ 3). Nguồn 128 kbps stereo.
- `de-mau/LISTENING/LISTENING ETS 2026.pdf` (144 tr), `TRANSCRIPT.pdf` (296 tr), `de-mau/READING/READING ETS 2026.pdf` (304 tr): đều là **PDF scan** → trích bằng model vision.

## Quy ước

- Repo: `origin` = https://github.com/minhduc074/toeic-lerning.git
- MCP: Firebase MCP server ở `.devin/mcp_config.json` (`npx firebase-tools@latest mcp`); cần `firebase login` (và `firebase use` sau này) trước khi tools của nó hoạt động.
- Đơn vị random = question group (bộ câu dùng chung audio/passage).
- Publish/archive phải cập nhật `meta/partIndex_{part}` trong cùng batch.
- File trên Storage là immutable: sửa file thì đổi tên (`-v2`), không ghi đè.
- Dữ liệu đề/audio/PDF để trong `data/` (gitignore), không commit.
- Thiết kế UI: token màu ở DESIGN §10; font Be Vietnam Pro bundle trong assets.

## Môi trường (đã có)

- Flutter 3.38 / Dart 3.10, Android SDK, JDK 21, Python 3.10, Node 24, ffmpeg 9.1, git.
- Cần cài: firebase-tools, flutterfire_cli, Ollama, Python venv cho tools, CUDA 12 + cuDNN 9 DLL.

## Lệnh (dự kiến — cập nhật khi đã tạo project)

- App: `cd app && flutter run` · `flutter build web` · `flutter build web -t lib/main_admin.dart -o build/web_admin`
- Deploy: `firebase deploy --only hosting:app,hosting:admin,firestore:rules,storage`
- Tools: `python -m toeic_tools <command> --test-id <id>`
