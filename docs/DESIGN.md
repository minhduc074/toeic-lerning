# TOEIC Practice — Design & Plan

> Trạng thái: **plan đã chốt, chưa code**. Cập nhật: 2026-12-05.

## 0. Mục tiêu & phạm vi

- App luyện TOEIC **theo Part**: user chọn Part → app tự chọn câu **random** trong ngân hàng câu hỏi.
- Mục đích: **code để tự học**, 1 người dùng chính → ưu tiên đơn giản, dễ hiểu, chi phí ≈ 0.
- Nền tảng người học: **Android (Flutter)** + **Web (Flutter Web)** — bản web dành cho người dùng **iPhone** (Safari / PWA). Không build iOS native.
- Admin: **Flutter Web** (duyệt / sửa / publish câu hỏi).
- Backend: **Firebase** — Auth, Firestore, Storage, Hosting. **Không dùng Cloud Functions ở MVP.**
- Nội dung: tool Python local — nhập audio đã cắt sẵn hoặc tự cắt audio 45' (Whisper GPU), trích đề từ PDF và sinh câu hỏi bằng **LLM local trên RTX 4060**.
- **Ngân hàng mẫu** (`de-mau/`, gitignore): Bộ đề scan — **10 đề Listening** (audio **đã cắt sẵn** `T{tt}-{nn}(-{mm})?.mp3`, 54 file/đề, 128 kbps stereo) + `LISTENING.pdf` (144 tr), `TRANSCRIPT.pdf` (296 tr), `READING.pdf` (304 tr). Cả 3 PDF đều là **bản scan** (không text layer, không font, ~1.5 MB/trang) → `extract-pdf` đi nhánh **vision** là chính, TRANSCRIPT.pdf cung cấp script P1–P4.

## 1. Quyết định chính

| Hạng mục | Quyết định | Lý do |
|---|---|---|
| Client | 1 project Flutter, 2 entrypoint: `main.dart` (người học: Android + Web), `main_admin.dart` (admin: Web) | Chung models/repo/theme, ít boilerplate |
| Web hosting | Flutter Web build tĩnh → **Firebase Hosting**, 2 site (`app`, `admin`) | Free quota; Next.js cần SSR (App Hosting/Functions) → có thể tốn phí |
| Dữ liệu câu hỏi | **Firestore** (metadata, text, đáp án) | Query, rules, offline cache |
| File | **Firebase Storage** (audio, ảnh, audio gốc) | Theo yêu cầu |
| Pricing | **Blaze** (bắt buộc cho Storage từ 10/2024), bucket ở `us-central1`/`us-east1`/`us-west1` để hưởng no-cost quota, budget alert 1 USD | |
| Logic server | Không Functions. Importer/admin cập nhật `meta/partIndex_*` khi publish; client cập nhật stats bằng transaction | 1 user, bớt Node/TS |
| ASR | `faster-whisper` `large-v3` float16 trên RTX 4060 (8 GB) | Word timestamps chính xác |
| LLM | **Local qua Ollama**: model vision (Qwen-VL ~7–8B Q4) + model text (~7–8B Q4) | Miễn phí, chạy offline |
| State / routing | Riverpod, go_router | |
| Models | **freezed 4.x** | Dart đã nâng lên 3.14.2; codegen: `dart run build_runner build` |
| Audio | just_audio (+ audio_session trên Android) | Chạy cả Android và Web |

## 2. Kiến trúc

```
 ┌─────────────── tools/toeic_tools (Python, local, GPU) ───────────────┐
 │ audio 45' ─► split (faster-whisper + ffmpeg) ─┐                       │
 │ PDF đề    ─► extract-pdf (PyMuPDF + Ollama VL)├─► merge ─► validate ─► import
 │ Ollama    ─► generate / explain ──────────────┘                       │
 └──────────────────────────────────────────────────────────┬───────────┘
                                                            ▼
 ┌──────────────────────────── Firebase ────────────────────────────────┐
 │ Auth (Google; custom claim admin)                                     │
 │ Firestore: questionGroups, meta/partIndex_{part}, users/..., reports  │
 │ Storage:   raw/  audio/  images/                                      │
 │ Hosting:   <project>.web.app (người học) | <admin-site>.web.app       │
 └───────────────▲───────────────────────────────▲──────────────────────┘
                 │                               │
   app/ lib/main.dart (Android + Web/iPhone)   app/ lib/main_admin.dart (Web)
```

## 3. Cấu trúc thư mục

```
english/
├─ app/                          # 1 project Flutter (android, web)
│  ├─ lib/
│  │  ├─ main.dart               # app người học
│  │  ├─ main_admin.dart         # admin web
│  │  ├─ core/                   # models (freezed), repositories, firebase, theme, router, utils
│  │  ├─ features/               # auth, home, session_setup, practice, result, stats, mistakes, settings
│  │  └─ admin/                  # dashboard, import_review, bank, editor, reports
│  ├─ assets/fonts/              # Be Vietnam Pro (bundle, không fetch runtime)
│  └─ web/                       # index.html (splash loader), manifest.json (PWA), icons
├─ tools/toeic_tools/            # CLI Python
│  ├─ split.py  extract_pdf.py  merge.py  validate.py  importer.py
│  ├─ generate.py  explain.py  recut.py  set_admin.py
│  ├─ schema.py                  # pydantic: ContentGroup, Question, Manifest...
│  ├─ llm.py                     # client Ollama (structured output)
│  ├─ prompts/                   # prompt templates theo part
│  └─ config.toml                # model names, paths, bitrate, project id
├─ data/                         # input/output local (gitignore): <testId>/{audio,pdf,build}
├─ firebase.json  .firebaserc  firestore.rules  firestore.indexes.json  storage.rules  cors.json
├─ docs/DESIGN.md
└─ AGENTS.md
```

## 4. Tham chiếu format TOEIC (Listening & Reading, 200 câu)

| Part | Tên | Số câu / đề | Câu/group | Đáp án | Media |
|---|---|---|---|---|---|
| 1 | Photographs | 6 | 1 | A–D (chỉ nghe) | ảnh + audio |
| 2 | Question–Response | 25 | 1 | A–C (chỉ nghe) | audio |
| 3 | Conversations | 39 (13 bộ) | 3 | A–D (in sẵn) | audio (+ biểu đồ ở vài bộ) |
| 4 | Talks | 30 (10 bộ) | 3 | A–D (in sẵn) | audio (+ biểu đồ) |
| 5 | Incomplete Sentences | 30 | 1 | A–D | text |
| 6 | Text Completion | 16 (4 đoạn) | 4 | A–D | passage |
| 7 | Reading Comprehension | 54 | 2–5 | A–D | 1–3 passage (+ ảnh) |

**Đơn vị random = question group** (bộ câu dùng chung audio/passage). P1/P2/P5: 1 câu = 1 group.

## 5. Data model

### 5.1 Firestore

```
questionGroups/{groupId}                 # groupId = "<testId>_p<part>_q<start>" hoặc "gen_<ulid>"
  part: 1..7
  status: "draft" | "review" | "published" | "archived"
  audioPath?: "audio/t01/p3/q032-034.mp3"
  imagePaths: ["images/t01/p3/q062-064.png"]
  passages: [{ type: "email"|"article"|"notice"|..., title?, body /*markdown*/ }]
  transcript?: "W: Hi, I'm calling about..."   # script EN (P1–P4)
  transcriptVi?: "W: Chào, tôi gọi để..."       # bản dịch VI, cùng ngắt đoạn/speaker với transcript
  explanationStatus?: "draft" | "reviewed"      # absent = chưa sinh; learner chỉ hiện khi reviewed
  explanationModel?: "qwen3:8b"
  explanationUpdatedAt
  questions: [                            # embed (≤5) → 1 read / group
    { no: 32,
      prompt: "What are the speakers discussing?",      # P1/P2: rỗng (chỉ nghe)
      options: [{ key: "A", text: "..." }, ...],        # P1/P2: text từ transcript, ẩn tới khi trả lời
      answer: "B",
      explanation?: "...", explanationVi?: "...",       # EN/VI; phạm vi theo part xem §8.5
      vocab?: [{ word, meaningVi }],
      tags: ["inference", "grammar:tense"] }
  ]
  questionCount: 3
  source: { kind: "test"|"generated", testId?, qStart?, qEnd? }
  difficulty: 1..5
  createdAt, updatedAt, updatedBy

meta/partIndex_{part}                    # chỉ group published; importer/admin cập nhật khi publish/archive
  groupIds: [...], count, updatedAt      # ~40k id vẫn < 1 MB

meta/appConfig                           # cấu hình client nhỏ, đọc khi signed-in
  latestAndroidVersion: "1.1.0+2"        # maintainer update tay mỗi lần release APK

users/{uid}
  displayName, photoUrl
  settings: { playbackSpeed, explanationLang: "vi"|"en", theme: "system"|"light"|"dark", showOnLeaderboard: true }
  stats: { byPart: { "1": { answered, correct }, ... }, streak, lastActiveDate }

users/{uid}/partProgress/{part}
  seenGroupIds: [...]                         # cycle hiện tại, reset khi hết bank
  attemptedGroupIds: [...]                     # all-time từ khi có ôn câu đã làm, không reset cycle
  wrongQuestionKeys: ["<groupId>#32", ...]
  cycle: 0

users/{uid}/sessions/{sessionId}
  part, mode: "practice"|"test", source: "fresh"|"mixed"|"wrong"|"attempted"|"exam"  # legacy: "new"
  groupIds: [...], answers: { "<groupId>#32": "B" }
  correct, total, durationSec, startedAt, finishedAt

reports/{id}                             # báo câu sai/lỗi
  groupId, questionNo, message, uid, status: "open"|"resolved", createdAt

examLeaderboards/{testId}_{section}/entries/{uid}   # bảng xếp hạng làm theo đề (chỉ phiên đủ 100 câu)
  correct, total, durationSec, sessionId, anonymous, displayName?, photoUrl?, updatedAt
  # 1 entry/user/board = bài tốt nhất (correct desc, durationSec asc). Điểm tính ở client.
  # anonymous=true → displayName/photoUrl bị xoá khỏi doc (toggle ở màn xếp hạng).

studyGroups/{gid} (+ rounds/{rid}/participants/{uid}), groupCodes/{code}   # học nhóm — xem §18

questionStats/{groupId}#{no}             # độ khó: aggregate lần trả lời ĐẦU của mỗi user
  attempts, correct, updatedAt           # hệ số chỉ hiện khi attempts >= 3
  answers/{uid}: { correct, at }         # marker để mỗi user chỉ được đếm 1 lần
```

### 5.2 Storage

```
raw/{testId}/full.mp3                    # audio gốc (để recut)
audio/{testId}/p{part}/q032-034.mp3      # mono, 64 kbps, loudnorm
audio/gen/{groupId}.mp3                  # (tương lai: TTS cho câu generated)
images/{testId}/p{part}/q001.jpg
```

- Upload với `Cache-Control: public, max-age=31536000, immutable`. Sửa file → **đổi tên** (`-v2`), không ghi đè.
- `cors.json` cho bucket (Flutter Web load ảnh cần CORS).
- Ước tính dung lượng: ~70 MB/đề (clip + raw) → 20 đề ≈ 1.5 GB (trong no-cost 5 GB).

**Chính sách FREE-ONLY (Blaze, Always Free):** bucket `<project>.firebasestorage.app` ở **us-west1** (đã kiểm tra 2026-12-05) → đủ điều kiện free tier. **Nếu sắp vượt hạn mức thì dừng/tối ưu, không chạy quá.** (Project id/bucket thật không commit vào repo — xem `AGENTS.local.md` / `tools/toeic_tools/config.local.json`.)

| Dịch vụ | Free quota (Blaze no-cost) | Ước tính dùng | Ghi chú |
|---|---|---|---|
| Storage — dung lượng | 5 GB | ~0.3 GB cho 10 đề (clip 64k + ảnh); **không upload `raw/` mặc định** | Quota gộp cho us-east1/west1/central1 |
| Storage — Class A ops | 5.000 ops/tháng | ~600 upload lượt đầu; re-import **bắt buộc idempotent** (skip file đã có) | Class A = upload/delete/list |
| Storage — Class B ops | 50.000 ops/tháng | reads — không đáng kể | |
| Storage — egress | 100 GB/tháng (NA → mọi đích trừ AU/CN) | ~25 MB/audio-session | Stream audio về VN nằm trong quota này |
| Firestore | 1 GiB, 50k read + 20k write/ngày, 10 GiB egress/tháng | ~2.000 doc vài MB; ~40 read + ~10 write/session | Dư rất xa |
| Hosting | 10 GB, 360 MB/ngày | ~15 MB × 2 site | |
| Auth | Không giới hạn (Google/Email) | 1 user | |

**Rào chắn:**
1. Budget alert $1 trong console (bước tay, bắt buộc) — cơ chế chặn cuối cùng.
2. `import` in dung lượng sẽ upload trước khi chạy; cảnh báo nếu tổng bucket > 4 GB; mặc định `--keep-raw-local` (không upload audio gốc); bỏ qua file đã tồn tại (idempotent).
3. Lệnh `usage` (M3): in dung lượng bucket + số doc Firestore để theo dõi định kỳ.
4. Khi gần quota: nén ảnh về JPEG/WebP q80 ≤1200px, hạ bitrate audio 48 kbps, xoá media của group `archived`/`draft`, xoá `raw/` trên Storage nếu đã up.

## 6. Thuật toán chọn câu random

```
startSession(part, size, mode, source):
  1. index    = get meta/partIndex_{part}                   # 1 read (cache)
  2. progress = get users/{uid}/partProgress/{part}         # 1 read
  3. pool =
       source == wrong     ? groups chứa wrongQuestionKeys
     : source == attempted ? index.groupIds ∩ attemptedGroupIds
     : source == fresh   ? index.groupIds − seenGroupIds
     : index.groupIds    (ưu tiên chưa làm, trộn thêm đã làm)
     nếu |pool| < size: lấy hết pool, phần thiếu bù từ đã làm (cycle++ nếu đã làm hết bank)
  4. pick = FisherYates(pool).take(size)                    # size tính theo group
  5. groups = query where(documentId, whereIn: chunk ≤ 30)
  6. resolve download URL audio/ảnh; prefetch group kế tiếp
  7. lưu state đang làm local (resume khi thoát app / reload web)

finishSession (transaction / batch):
  set   sessions/{id}
  update partProgress: seenGroupIds ∪= pick;
    attemptedGroupIds ∪= các group có ≥1 câu được trả lời (không reset theo cycle);
    wrongQuestionKeys: thêm sai, bỏ câu đã làm đúng lại
  update users.stats (increment), streak
```

**Setup phiên:**

| | P1 / P2 / P5 | P3 / P4 / P6 / P7 |
|---|---|---|
| Số lượng | 5 / 10 / 20 / 30 câu | 3 / 5 / 10 bộ |

- Mode: **Practice** (hiện đáp án ngay sau mỗi câu/bộ; transcript/giải thích chỉ mở khi user bấm) | **Test** (đếm giờ, chấm cuối; audio chỉ phát 1 lần, khoá tua).
- Nguồn: **Mới** | **Trộn** | **Đã làm** | **Câu sai**.
- **Đã làm:** làm lại ngẫu nhiên các group đã trả lời ít nhất một câu, không phân biệt
  đúng sai; với group nhiều câu thì ôn lại cả group để giữ ngữ cảnh audio/passage.
  Pool này chỉ tích lũy từ khi có tính năng (không backfill session cũ) và không bị
  reset khi `seenGroupIds` sang cycle mới.
- **Phạm vi đề (random):** setup sheet cho chọn "Tất cả đề" hoặc một/nhiều đề (vd Part 5
  của H201 + H202), áp dụng cho cả Luyện tập và Thi thử. `meta/partIndex_{part}` có thêm
  `byTest: {testId: [groupIds]}`; app lọc pool theo các đề đã chọn (nếu metadata cũ chưa có
  `byTest` thì fallback đọc exam groups của đề đó; offline lọc từ các gói đã tải). Khi có
  phạm vi, `fresh` không reset `seenGroupIds` toàn part (tránh xoá tiến độ đề ngoài phạm vi).
  Phạm vi được nhớ theo từng part trên thiết bị (`SharedPreferences` key
  `randomScope.v1.<part>`, hoạt động cả Android lẫn Web); chọn "Tất cả đề" thì xoá key.
  Phạm vi đã lưu bị bỏ qua nếu đề không còn trong danh sách hiện tại.
- Ghi chú: đáp án nằm trong doc mà client đọc được — chấp nhận được cho app tự học.

## 7. Content pipeline (`tools/toeic_tools`)

### 7.1 CLI

```
python -m toeic_tools ingest-audio --dir "de-mau/LISTENING/Audio/Audio" --test-id T01 [--transcribe]
python -m toeic_tools split        --input data/t01/audio/full.mp3 --test-id t01   # nguồn audio NGUYÊN đề
python -m toeic_tools extract-pdf  --input "de-mau/LISTENING/LISTENING.pdf" --test-id T01 [--pages 1-40]
python -m toeic_tools extract-pdf  --input "de-mau/READING/READING.pdf" --part 5-7
python -m toeic_tools extract-pdf  --input "de-mau/LISTENING/TRANSCRIPT.pdf" --transcript-only
python -m toeic_tools merge        --test-id t01
python -m toeic_tools validate     --test-id t01
python -m toeic_tools import       --test-id t01 --project <dev|prod> [--publish]
python -m toeic_tools generate     --part 5 --count 50 [--tags grammar:tense] [--difficulty 3]
python -m toeic_tools explain      --test-id t01 [--only-missing] [--write]  # transcript EN/VI + giải thích EN/VI
python -m toeic_tools recut        --test-id t01 --segment q032-034 --start 812.1 --end 869.4
python -m toeic_tools set-admin    --email you@gmail.com --project <dev|prod>
```

Output trung gian ở `data/<testId>/build/` (JSON + clip + ảnh), để chạy lại từng bước mà không phải làm lại từ đầu.

### 7.2a `ingest-audio` — đề mẫu đã cắt sẵn (nguồn chính)

Bộ `de-mau` đã có clip riêng từng câu/bộ theo pattern `T{tt}-{nn}(-{mm})?.mp3`
(1 câu: P1/P2; dải `nn-mm`: bộ 3 câu P3/P4). Cho mỗi `--test-id`:

1. Lọc file theo tiền tố, phân loại part theo số câu: 1–6 → P1, 7–31 → P2, 32–69 → P3, 70–100 → P4.
2. Re-encode: mono, loudnorm, 64 kbps mp3 + `peaks.json`.
3. `--transcribe` (tuỳ chọn): faster-whisper `medium.en` int8 float16 trên từng clip (clip ngắn < 90 s → model nhỏ là đủ, VRAM ~2 GB) để lấy text phương án P1/P2 và kiểm chứng transcript. Không bật thì lấy transcript từ `TRANSCRIPT.pdf` (bước extract-pdf).
4. Kiểm tra: đủ 54 file/đề, dải số liên tục, độ dài hợp lý → `manifest.json` giống format của `split` (§7.2b), `confidence` = null khi không transcribe.

### 7.2b `split` — audio 45' nguyên đề (nguồn khác, dùng sau)

1. ffmpeg → wav 16 kHz mono.
2. `faster-whisper large-v3`, `device="cuda"`, `compute_type="float16"`, `word_timestamps=True`, `vad_filter=True` (giảm hallucination ở các khoảng lặng của P2).
3. Tìm mốc bằng regex trên word stream (chấp nhận cả số và chữ: "32" / "thirty-two"):
   - đầu part: `Part (one|two|three|four)`, `Directions`
   - P1/P2: `Number (\d+)`
   - P3/P4: `Questions (\d+) (through|to) (\d+) refer to the following (conversation|talk|announcement|...)`
4. Snap điểm cắt về khoảng lặng gần nhất (ffmpeg `silencedetect`), padding ~250 ms; bỏ phần Directions.
5. Xuất clip: `loudnorm`, mono, 64 kbps mp3 + `peaks.json` (waveform cho admin).
6. Kiểm tra: P1=6, P2=25, P3=13 bộ, P4=10 bộ (100 câu). Cảnh báo khi thiếu/trùng số câu, độ dài bất thường (P2 > 40 s, P3/P4 > 150 s), confidence thấp.
7. Tách text phương án (A)(B)(C)(D) của P1/P2 và transcript P3/P4 từ kết quả Whisper.
8. Output `manifest.json`:
   ```json
   { "testId": "t01", "segments": [
     { "part": 3, "qStart": 32, "qEnd": 34, "start": 812.4, "end": 869.1,
       "file": "p3/q032-034.mp3", "peaks": "p3/q032-034.peaks.json",
       "transcript": "...", "optionsFromAudio": null,
       "confidence": 0.93, "warnings": [] } ] }
   ```

### 7.3 `extract-pdf` — trích đề từ PDF (LLM local)

Thực tế với bộ `de-mau`: cả 3 PDF đều là **scan** → nhánh **vision** là đường chính; vẫn giữ nhánh text-layer làm fallback cho nguồn PDF số khác.

- **Mỗi trang tự phát hiện có text layer hay không** (PyMuPDF `get_text` > N ký tự):
  - Có text (PDF số): `get_text("dict")` → model **text** cấu trúc hoá thành JSON.
  - Scan (de-mau): render ~150 DPI (đủ đọc, ít token hơn) → model **vision** → JSON.
- **Phân loại trang trước khi đọc**: quét nhanh bằng text layer hoặc 1 ảnh nhỏ → loại trang (đề P1–P4 / đề P5–P7 / answer key / transcript). 10 đề trong 1 PDF → cần map trang ↔ testId trước (mỗi đề bắt đầu trang "LISTENING TEST"/"READING TEST").
- **Nguồn:**
  - `LISTENING.pdf` (144 tr, 10 đề): câu hỏi + phương án P1–P4, ảnh P1, biểu đồ P3/P4, answer key.
  - `TRANSCRIPT.pdf` (296 tr): script P1–P4 (điền `transcript`, text phương án P1/P2), gợi ý dịch.
  - `READING.pdf` (304 tr, 10 đề): P5/P6/P7 — câu hỏi, phương án, passages, ảnh P7, answer key.
- Ảnh P1 / biểu đồ / ảnh P7: lấy **bbox** từ model vision (grounding) → crop từ trang gốc 300 DPI; kiểm tra kích thước/tỉ lệ hợp lý, sai thì sửa trong admin.
- Xử lý theo trang / khối câu để context nhỏ (≤ 8k token, hợp 8 GB VRAM). Scan 100% → throughput thấp: gói trang theo batch, có checkpoint resume theo trang trong `build/`.
- Structured output: Ollama `format=<JSON schema>` sinh từ pydantic. Validate fail → retry tối đa 2 lần, kèm thông báo lỗi.
- Đối chiếu: số câu liên tục, đúng số phương án theo part (P1, P3–P7: A–D; P2: A–C), mọi câu đều có đáp án trong answer key.

### 7.4 `merge` / `validate` / `import`

- `merge`: ghép manifest audio + kết quả PDF (câu hỏi, đáp án, transcript) theo `testId` + số câu → `ContentGroup[]`. Với đề mẫu: `ingest-audio` + 2 extract (đề + transcript) cho Listening, 1 extract cho Reading.
- `validate`: pydantic + rule theo part (số câu/group, số phương án, P1–P4 phải có audio, P1 phải có ảnh, ...). Xuất báo cáo `report.md`.
- `import` (firebase-admin):
  - upload `raw/`, clip, ảnh (set Cache-Control);
  - ghi `questionGroups` status `draft` (hoặc `published` khi có `--publish`);
  - cập nhật `meta/partIndex_*` cho group published. **Idempotent** theo groupId.

### 7.5 `generate` / `explain` (LLM local)

- `generate`: prompt template theo part, bám format đề chuẩn (P5: ngữ pháp/từ vựng; P6: passage 4 chỗ trống, có 1 câu chèn câu; P7: email/notice/article/chat + 2–5 câu, có dạng double/triple passage). Sinh theo batch nhỏ, validate, khử trùng lặp (so prompt chuẩn hoá) → import `draft` (`source.kind = "generated"`).
- `explain`: pipeline **offline/batch**, không gọi LLM từ client. Output mặc định vào `data/explain/` để inspect; chỉ ghi Firestore khi có `--write`.
  1. **Transcript listening (P1–P4)**: lấy EN từ transcript đã trích nếu có; với bộ đề hiện tại dùng faster-whisper trên từng clip làm nguồn chính, đối chiếu số câu/tên file và độ dài audio để phát hiện lỗi. Sau đó model text dịch sang VI, giữ ngắt dòng tương ứng; nếu transcript nguồn có speaker labels (`W:`, `M:`) thì giữ nguyên, không tự suy đoán speaker khi Whisper không tách được.
  2. **Giải thích**: P3/P4/P5/P6/P7 sinh `explanation` (EN) + `explanationVi` cho từng câu; input gồm transcript/passage, prompt, options và đáp án đúng. Có thể kèm `vocab`, `tags` như hiện tại. Multi-question group sinh 1 call/group để giữ context; P5 có thể batch 5–10 câu/call rồi tách ra cache từng group.
  3. Validate structured output: đủ question number, EN/VI không rỗng, giải thích phải khớp `answer` (nhắc đúng option hoặc quote answer text, không mâu thuẫn), `transcriptVi` giữ số đoạn và speaker labels (nếu có) trong ngưỡng cho phép; fail → retry tối đa 2 lần rồi đánh dấu lỗi.
  4. Chạy theo phase để tránh tranh VRAM: Whisper transcribe batch trước (skip clip đã có transcript cache), unload Whisper; sau đó mới chạy Ollama translate/explain. Không chạy hai phase song song.
  5. Idempotent/cache theo hash(input + promptVersion + model). Mặc định `--only-missing`, không ghi đè text admin đã sửa; `--force` mới regenerate.
  6. Khi `--write`: read-modify-write `questions` theo `no`, cập nhật `transcript`/`transcriptVi` + explanation fields và set `explanationStatus = "draft"`, `explanationModel`, `explanationUpdatedAt`. Không đổi `status` của group. Admin duyệt trong editor/bank rồi chuyển `reviewed`; learner app chỉ hiện nội dung `reviewed` (xem §8.5).

Output local một group (`data/explain/<testId>/<groupId>.json`):

```json
{
  "inputHash": "...",
  "promptVersion": "explain.v1",
  "model": "qwen3:8b",
  "transcript": "W: ...\nM: ...",
  "transcriptVi": "W: ...\nM: ...",
  "questions": [
    { "no": 32, "explanation": "...", "explanationVi": "...", "vocab": [], "tags": [] }
  ]
}
```

- Chất lượng model 7–8B có hạn → **bắt buộc duyệt ở admin** trước khi đánh dấu `reviewed`.
- Backfill chỉ thêm text trong Firestore (ước < 15 MB cho 10 đề), không upload media mới; write volume nằm xa trong free quota nhưng vẫn chạy batch/idempotent như importer.

### 7.6 LLM local — cấu hình

- Runtime: **Ollama** (Windows, CUDA), `http://localhost:11434`.
- Model (đặt trong `config.toml`, chọn bản mới nhất Ollama hỗ trợ lúc làm M0):
  - vision: họ Qwen-VL ~7–8B, quant Q4 (~6 GB VRAM)
  - text: ~7–8B instruct, quant Q4
- **VRAM 8 GB → không chạy song song Whisper và LLM.** Tool chạy tuần tự; gọi Ollama với `keep_alive=0` (hoặc unload) trước khi chạy Whisper.
- Benchmark ở M0: chạy thử 5 trang PDF + 1 file audio ngắn, ghi lại thời gian và độ chính xác vào `AGENTS.md`.

### 7.7 Ảnh/biểu đồ trong P3/P4/P7

Một số câu P3/P4 có **graphic** đi kèm (prompt thường bắt đầu “Look at the graphic...”) và một số passage P7 là form/chat/email/webpage/advertisement có layout hoặc hình ảnh không thể hiện đủ bằng OCR text.

Trạng thái hiện tại:

- `extract-visuals --tests tNN` crop visual assets từ PDF gốc 300 DPI và ghi manifest `data/extract2/graphics_tNN.json` (gitignored):
  - P3/P4: detect deterministic các câu có prompt `Look at the graphic`, crop bằng vision-grounding trên column crop rồi map về đúng question group;
  - P7: crop các single-passage visual q147–175 theo type (`chat`, `email`, `form`, `memo`, `webpage`, `flyer`, `advertisement`, `notice`, `review`, `other`) dựa trên vùng OCR + padding để giữ border/layout.
- Asset là object immutable dạng `images/<testId>/p<part>/q<question>-graphic-v1.png` hoặc `q<start>-<end>-passage-v1.png`; crop cải tiến phải bump `-v2`, không overwrite.
- `sync-graphics --tests tNN` upload đúng các file trong manifest, không overwrite object remote khác size, rồi merge `imagePaths` vào Firestore. `--dry-run` kiểm tra trước.
- `audit-visual --tests tNN [--remote]` đối chiếu visual group kỳ vọng với manifest, local crop, Firestore và Storage.
- Admin import review cho phép gắn/thay/bỏ ảnh ở P1/P3/P4/P7; re-import preserve `imagePaths` đã curate cho mọi part.
- T01–T03 đã backfill production: 15 nhóm P3/P4 graphic và 25 nhóm P7 visual single-passage.

Còn lại/cần cẩn thận:

- P7 multi-passage q176–200 chưa có extractor placement-aware; các nhóm này thường là email/article text nhưng vẫn cần audit thủ công khi gặp form/map/invoice phức tạp.
- P7 crop hiện hiển thị ở group-level phía trên passage text. Nếu thứ tự inline trong passage quan trọng, thiết kế field placement riêng trước khi migrate; không nhét vị trí vào tên file.
- Plain `article` P7 hiện không tự crop vì đa số là text-first; nếu article có bản đồ/biểu đồ thật, admin có thể gắn ảnh thủ công hoặc mở rộng audit sau.
- Admin import review vẫn là bước approve cuối cho asset mới.

## 8. App người học (Android + Web/iPhone)

### 8.1 Flow

```
Login (Google) → Home → chọn Part → Session setup (bottom sheet) → Practice → Result → Review
                  ├→ Thống kê     ├→ Câu sai     └→ Cài đặt
```

### 8.2 Wireframes

**Home (mobile)**
```
┌──────────────────────────────┐
│ Chào Minh        🔥 5 ngày    │
│ ┌ Hôm nay: 32 câu · 78% ───┐ │
│ LISTENING                     │
│ ┌──────┐ ┌──────┐            │
│ │ P1   │ │ P2   │  tên part,  │
│ │ 82%  │ │ 71%  │  % đúng,    │
│ └──────┘ └──────┘  đã làm/tổng│
│ ┌──────┐ ┌──────┐            │
│ │ P3   │ │ P4   │            │
│ READING                       │
│ ┌P5┐ ┌P6┐ ┌P7┐               │
│ [Ôn câu sai (24)]            │
├──────────────────────────────┤
│  Home    Thống kê     Tôi     │
└──────────────────────────────┘
```

**Practice P3/P4 (mobile)**
```
┌──────────────────────────────┐
│ ✕  Part 3   Bộ 2/5   ⏱ 03:12 │
│ ▓▓▓▓▓░░░░░░░░                │
│ ┌ ▶ ━━━━●──── 0:24/0:58 1.0x┐│  ← player sticky
│ [biểu đồ nếu có]             │
│ 32. What are the speakers... │
│  (A) ...   (B) ...           │
│  (C) ...   (D) ...           │
│ 33. ...                      │
│ 34. ...                      │
│ [Transcript ▾] [Giải thích ▾]│  ← sau khi trả lời (Practice)
│        [ ◀ ]  ⚑  [ Tiếp ▶ ]  │
└──────────────────────────────┘
```

**P7 desktop (≥ 1024 px)**
```
┌────────────────────────────┬─────────────────────────┐
│ Passage 1 (email)          │ 147. What is the purpose│
│ ...                        │  (A) ... (B) ...        │
│ Passage 2 (form)           │ 148. ...                │
│ ... (cuộn độc lập)         │ [◀]  [Tiếp ▶]           │
└────────────────────────────┴─────────────────────────┘
```
Mobile: tab "Đoạn văn | Câu hỏi" hoặc bottom sheet kéo được.

### 8.3 Hành vi theo Part

| Part | Hiển thị | Sau khi trả lời |
|---|---|---|
| P1 | Ảnh + player + 4 nút A–D (không có text) | Hiện text 4 phương án; nút **Transcript EN/VI** |
| P2 | Player + 3 nút A–C | Hiện câu hỏi + 3 phương án; nút **Transcript EN/VI** |
| P3/P4 | Player sticky + biểu đồ + 3 câu (web rộng: biểu đồ | câu hỏi như P7) | Nút **Transcript EN/VI** + **Giải thích EN/VI** từng câu |
| P5 | Câu có chỗ trống + 4 phương án | Điền đáp án vào chỗ trống; nút **Giải thích EN/VI** |
| P6 | Passage có chỗ trống đánh số; bấm chỗ trống → nhảy tới câu | Nút **Giải thích EN/VI** từng chỗ trống |
| P7 | Passage(s) + ảnh/form/invoice nếu có + câu hỏi (desktop: split view) | Nút **Giải thích EN/VI** + vocab |

- **Result**: điểm, % đúng, thời gian, lưới câu ✓/✗, nút *Xem lại*, *Làm lại câu sai*, *Phiên mới*.
- **Làm theo đề**: từ Home chọn full **Listening** (P1–P4) hoặc **Reading** (P5–P7) của một `source.testId`; nhóm theo đúng thứ tự câu. Đây là test mode: đáp án/giải thích chỉ hiện sau khi bấm **Nộp bài**; Reading 75 phút, được quay lại và có bảng câu hỏi để nhảy nhanh; Listening nghe 1 lần, không quay lại, cảnh báo khi qua bộ còn câu trống. Nếu đề đang nhập thiếu câu, picker hiện `x/100` và xác nhận trước khi làm bản thiếu. Session lưu `section/testId/parts/partResults`; progress + stats vẫn tách theo từng part. Có thể nhập **Từ câu – Đến câu** (vd Listening 1–49, Reading 101–150) trước khi chọn đề: chỉ làm các câu trong khoảng, cùng quy tắc test mode; bộ câu vắt qua biên chỉ hỏi phần trong khoảng. Phiên không đủ 100 câu không xếp hạng.
- **Thống kê**: % đúng theo part, theo thời gian, theo tag; lịch sử phiên.
- **Câu sai**: danh sách theo part → luyện lại (`source = wrong`).
- **Báo lỗi**: nút ⚑ → tạo `reports`.
- **Phím tắt (web)**: trên viewport wide (≥ 900 px) dùng keymap M14 — `1–4`/numpad chọn đáp án, `A`/`←` bài trước, `D`/`→` bài sau, `W`/`↑` tab tài liệu, `S`/`↓` tab câu hỏi, `Space` play/pause, `Ctrl+←/→` tua 5 s, `Enter` tiếp/nộp; shell wide đổi 5 tab chính bằng arrows/WASD. Viewport narrow giữ legacy: `1–4`/`A–D` chọn, `←/→` tua 5 s. Guide "Phím tắt" trong AccountSheet (chỉ web wide). `F` đánh dấu, `T` mở transcript và `E` mở giải thích vẫn **chưa implement**.
- **Vuốt (mobile portrait)**: shell narrow vuốt trái/phải đổi 5 tab chính (không wrap). Practice: vuốt content đổi bài trước/sau — riêng P3/P4/P7 đổi tab Tư liệu/Đoạn văn ↔ Câu hỏi; vuốt trên bottom nav đổi bài. Chỉ touch/stylus, có edge exclusion, không bao giờ tự nộp bài/pop review. P3/P4 có graphic trên mobile portrait dùng tab `Tư liệu`/`Câu hỏi` giống pattern P7.
- **Listening chạy liên tục**: làm đề Listening phát playlist nối toàn bộ clip qua `ConcatenatingAudioSource`, bar ghim dưới AppBar (play/pause + vị trí đang phát, không seek/speed). UI ban đầu follow audio; user điều hướng tự do thì audio vẫn chạy, hiện pill "Về câu đang phát". Hết playlist không auto-submit. Tiến độ audio (`audioGroupIndex`/`audioPositionMs`/`audioCompleted`) lưu trong `PendingSession`, resume không autoplay. Bỏ cảnh báo không-quay-lại khi continuous active; question map mở cho listening continuous. Chi tiết `plan.md` §6.
- **Xoay ngang (mobile Android + web)**: công tắc trong AppBar Practice/Review (chỉ P3/P4/P7, ẩn trên web desktop ≥ 840 px) — bật thì lock landscape (Android: `SystemChrome`; web: `screen.orientation.lock` nếu trình duyệt hỗ trợ, không thì gợi ý xoay máy), P3/P4/P7 dùng 2 cột như web; lưu theo thiết bị, rời màn thì reset orientation (§19).
- **Mobile compact**: AppBar 36 dp, tiêu đề nhỏ; part có audio gộp player thành 1 dòng mỏng (slider mảnh, thời gian inline) với nút **Trước** bên trái và **Tiếp theo** bên phải; bỏ bottom nav cho part có audio để câu hỏi/đáp án chiếm tối đa diện tích (P3/P4 landscape split ảnh 40% | câu hỏi 60%; P7/reading bottom bar gọn).
- **Audio**: tốc độ 0.75–1.25x (Practice); Test thì khoá. Android cache bằng `LockCachingAudioSource`; Web dựa vào HTTP cache.

### 8.4 Web cho iPhone (Safari / PWA)

- **Mobile-first**: layout giống Android ở 360–430 px; tablet/desktop mở rộng theo breakpoint.
- **PWA**: `manifest.json`, icon, `display: standalone`, theme color; trang hướng dẫn "Thêm vào Màn hình chính". Mở dạng PWA ổn định storage hơn tab Safari thường.
- **Audio iOS**: Safari chặn autoplay → lần phát đầu phải do user tap (nút Play lớn / nút "Bắt đầu" ở Test mode unlock audio). Không auto-chuyển clip khi chưa có tương tác.
- **Google sign-in trên Safari**: dùng popup gọi trực tiếp từ sự kiện tap. Nếu dùng redirect thì set `authDomain` = domain Hosting (`<project>.web.app`) để tránh lỗi storage partitioning; thêm domain vào Authorized domains / OAuth redirect URIs.
- **Renderer**: mặc định của Flutter (CanvasKit; skwasm nếu trình duyệt hỗ trợ WasmGC). Bundle khá nặng (vài MB) → splash loader trong `index.html`, cache Hosting cho asset có hash.
- **Font**: bundle Be Vietnam Pro trong assets (đủ dấu tiếng Việt, không phụ thuộc mạng).
- **Firestore web**: bật persistent cache. Tiến độ chính nằm trên Firestore, nên Safari có xoá storage local cũng không mất dữ liệu.
- **Test trên iPhone thật**: `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080`, mở `http://<IP-máy>:8080` cùng Wi-Fi (Google login cần domain hợp lệ → test login trên bản deploy preview channel của Hosting).

### 8.5 Giải thích theo yêu cầu (song ngữ)

**Nguyên tắc:** nội dung học thêm không tự bật. App không gọi LLM runtime; transcript/giải thích được sinh offline (§7.5), lưu trong `questionGroups`, admin duyệt rồi client chỉ reveal khi user bấm.

| Part | Nội dung user có thể mở |
|---|---|
| P1/P2 | Transcript EN + VI của audio. Không bắt buộc giải thích từng câu. |
| P3/P4 | Transcript EN + VI của cả bộ audio + giải thích EN + VI cho từng câu. |
| P5 | Giải thích EN + VI cho từng câu. |
| P6/P7 | Giải thích EN + VI cho từng câu; vocab nếu có. |

**Khi nào unlock:**

- Practice: `Giải thích` của một câu unlock ngay sau khi user trả lời câu đó. `Transcript` là tài liệu của cả group; nếu group còn câu chưa trả lời, lần mở đầu tiên hiện xác nhận spoiler (“Transcript có thể gợi ý đáp án các câu còn lại”) rồi vẫn cho xem vì đây là mode tự học.
- Test mode và làm theo đề: chỉ hiện trong review sau khi nộp bài.
- Màn review/câu sai: luôn sẵn sàng.

**UI:**

- Sau khi unlock, transcript là một expansion card ở cuối group; giải thích là action `Giải thích` ngay dưới từng câu. Trạng thái đúng/sai vẫn hiện ngay, còn nội dung chỉ mở sau khi user bấm.
- Panel có segmented control `VI | EN`, mặc định theo `users.settings.explanationLang`. Nếu thiếu ngôn ngữ đang chọn thì fallback sang ngôn ngữ còn lại và hiện ghi chú nhỏ (ví dụ “Chưa có bản tiếng Việt”).
- P3/P4 dùng cùng schema giải thích EN/VI với reading để UI và settings thống nhất.
- Client chỉ render nội dung khi `explanationStatus == "reviewed"`; bản `draft` do LLM sinh chỉ hiện trong admin. Vì đáp án vốn đã nằm trong doc client đọc được, đây là cổng chất lượng/UX, không phải security boundary.
- Nếu part đáng lẽ có nhưng dữ liệu chưa được sinh/duyệt: nút ở trạng thái disabled hoặc empty state “Chưa có giải thích/transcript”; không cố gọi sinh trực tiếp và không chặn flow luyện tập.

**Implementation slices cho M7:**

1. Schema/model: thêm `transcriptVi`, `explanationStatus`, metadata generation vào model Flutter + pydantic; backward-compatible với doc cũ.
2. Tool `explain`: transcription/translation/explanation prompts, validation, cache local, `--write` idempotent.
3. Admin: filter thiếu/draft, editor song ngữ, approve từng group hoặc hàng loạt sau spot-check.
4. Learner app: unlock rules, expansion UI, toggle VI/EN, fallback, phím tắt `T`/`E`.
5. Backfill T01 rồi verify trên Web + Android. Nội dung explanation đã có trước rollout vẫn giữ trong Firestore nhưng chỉ hiện sau khi admin approve/backfill `explanationStatus = "reviewed"`.

### 8.6 Android APK update check (implemented 2026-12-06)

Mục tiêu: APK sideload không có update channel của store, nên app tự nhắc khi có bản mới.

- Chỉ chạy trên Android; web/iOS no-op. Không chặn app nếu offline, lỗi parse hoặc thiếu config.
- Link release cố định `https://github.com/minhduc074/toeic-lerning/releases/latest` (redirect tới release mới nhất), nên Firestore chỉ cần một field: `meta/appConfig.latestAndroidVersion`.
- Sau mỗi APK release: bump `app/pubspec.yaml` (`version: x.y.z+build`), upload asset lên GitHub Release, rồi update tay `latestAndroidVersion` thành đúng chuỗi `x.y.z+build`.
- Khi mở app vào Home (sau sign-in vì rules `meta` yêu cầu auth), đọc `meta/appConfig` một lần/process. Parse version local bằng `package_info_plus`; so sánh semantic version trước, nếu cùng version thì so sánh build number.
- Nếu bản trên Firestore mới hơn: hiện dialog có thể bỏ qua — `Để sau` hoặc `Tải trên GitHub` (mở release link bằng `url_launcher`). Hiện tối đa một lần mỗi lần mở app; không cần lưu trạng thái server-side.
- Không auto-download/auto-install; user vẫn tải APK và cài đè thủ công. Bản đầu tiên có feature này không thể nhắc user đang ở APK cũ — cơ chế chỉ hiệu quả từ release kế tiếp sau khi user đã cài bản có checker.

## 9. Admin web (`main_admin.dart`)

Vào được khi user có custom claim `admin: true` (set bằng `set-admin`).

| Màn hình | Chức năng |
|---|---|
| Dashboard | Số group theo part × status, report mới, câu có tỉ lệ sai cao (từ sessions) |
| Import review | Chọn `testId` → danh sách segment + cảnh báo; nghe clip + waveform (peaks), transcript, sửa đáp án, gắn/thay ảnh; *Approve* / *Cần cắt lại* (ghi mốc gợi ý → chạy `recut` local) |
| Question bank | Lọc part/status/test/tag/độ khó/nguồn/explanationStatus hoặc thiếu transcript/giải thích, tìm text, publish/archive hàng loạt (cập nhật `partIndex` cùng batch), approve hàng loạt nội dung đã spot-check |
| Editor | Form động theo part: audio/ảnh, passages markdown, 1–5 câu, transcript EN/VI, giải thích EN/VI, vocab; preview giống app người học; nút approve chuyển `explanationStatus = "reviewed"` |
| Reports | Xử lý câu bị báo lỗi |

## 10. Design system

| Token | Light | Dark | Ghi chú |
|---|---|---|---|
| primary | `#4F46E5` | `#818CF8` | Nút, focus ring |
| listening | `#0D9488` | `#2DD4BF` | Accent P1–P4 |
| reading | `#D97706` | `#FBBF24` | Accent P5–P7 |
| correct | `#16A34A` | `#4ADE80` | Luôn kèm icon ✓ |
| wrong | `#DC2626` | `#F87171` | Luôn kèm icon ✗ |
| bg / surface | `#F8FAFC` / `#FFFFFF` | `#0F172A` / `#1E293B` | |
| text / muted | `#0F172A` / `#475569` | `#F1F5F9` / `#94A3B8` | Contrast ≥ 4.5:1 |

- Font: **Be Vietnam Pro** (UI + passage). Passage 16–17 sp, line-height 1.6, max ~70 ký tự/dòng.
- Bo góc 12–16, shadow nhẹ; nút đáp án ≥ 48 dp; animation 150–250 ms, tôn trọng reduced-motion.
- Breakpoints (`LayoutBuilder`): < 600 mobile (bottom nav) · 600–1024 tablet (navigation rail) · ≥ 1024 desktop (split view).
- Icon: Material Symbols / Lucide, không dùng emoji làm icon.
- Material 3 `ColorScheme` + `ThemeExtension` cho token riêng (listening/reading/correct/wrong).

## 11. Security rules (tóm tắt)

```
questionGroups/{id}: read  nếu signed-in && (resource.data.status == "published" || isAdmin)
                     write nếu isAdmin
meta/{id}:           read  nếu signed-in; write nếu isAdmin
users/{uid}/**:      read/write nếu request.auth.uid == uid
  sessions/{id}:     create (không update/delete)
reports/{id}:        create nếu signed-in (uid == auth.uid); read/update nếu isAdmin

storage audio/**, images/**: read nếu signed-in; write nếu isAdmin
storage raw/**:              read/write nếu isAdmin
isAdmin = request.auth.token.admin == true
```
Test rules bằng Firebase Emulator Suite.

## 12. Môi trường

| Đã có (kiểm tra 2026-12-05) | Cần cài ở M0 |
|---|---|
| Flutter 3.50.2 / Dart 3.14.2, Android SDK + NDK, JDK 21 | `firebase-tools` (`npm i -g firebase-tools`) |
| Python 3.10, Node 24, git | `flutterfire_cli` (`dart pub global activate flutterfire_cli`) |
| ffmpeg 9.1 | Python venv: `faster-whisper`, `pymupdf`, `firebase-admin`, `pydantic`, `ollama` (client), `typer` |
| RTX 4060 8 GB (driver 621) | CUDA 12 + cuDNN 9 runtime DLL cho faster-whisper (pip `nvidia-cublas-cu12`/`nvidia-cudnn-cu12` + PATH, hoặc bộ DLL standalone) — **dễ lỗi nhất, test riêng** |
| | Ollama for Windows + pull model vision & text |

Firebase: 2 project `toeic-dev` / `toeic-prod` (hoặc 1 project nếu muốn gọn), Blaze, bucket US, budget alert.

## 13. Lộ trình

| Mốc | Việc | Done khi | Học được |
|---|---|---|---|
| **M0 Setup** | Firebase project (Blaze, bucket US, budget alert, Auth Google); cài CLI; venv; Ollama + model; test Whisper GPU + LLM với mẫu nhỏ; `flutter create --platforms android,web` + `flutterfire configure` | App trống chạy Android + Chrome; Whisper CUDA OK; Ollama trả JSON đúng schema | Firebase console, môi trường GPU |
| **M1 Core** | Models (freezed), repositories, theme/tokens, router, Google login (Android + Web), rules + emulator, Hosting deploy bản trống | Login → Home rỗng trên Android, Chrome, Safari iPhone | Riverpod, go_router, rules |
| **M2 Audio ingest** | `ingest-audio` (đề cắt sẵn) + báo cáo; `split` chỉ là stub/later | 1 đề → 54 file chuẩn hoá + manifest | ffmpeg, pipeline xử lý batch |
| **M3 PDF + import** | `extract-pdf` (đề L/R + transcript), `merge`, `validate`, `import`, `set-admin`, `usage` (báo cáo quota), set CORS | Đề T01 đầy đủ (P1–P7) lên Firestore dev | LLM vision local, structured output, firebase-admin |
| **M4 App: Listening** | Home, session setup, random + progress, player, P1–P4, Result | Luyện P1–P4 dữ liệu thật trên Android + iPhone web | Audio, state, transaction |
| **M5 App: Reading** | P5/P6/P7, split view desktop, Test mode, resume, PWA | Đủ 7 part trên Android + Web | Responsive, PWA |
| **M6 Admin** | Import review (waveform), bank, editor, publish/archive + partIndex, reports; deploy site admin | Duyệt + publish 1 đề hoàn toàn bằng UI | Flutter web, CustomPainter |
| **M7 Giải thích theo yêu cầu** | `explain` offline: transcript EN/VI cho P1–P4 + giải thích EN/VI cho P3–P7; `explanationStatus` + approve ở admin; UI reveal theo yêu cầu và toggle ngôn ngữ | T01 có transcript/giải thích reviewed; user chỉ thấy sau khi bấm; verify Android + Web | Prompt/validation song ngữ |
| **M8 Mở rộng** | `generate`, Thống kê (fl_chart), Câu sai, dark mode, `recut`, Android APK update check (§8.6), ảnh/biểu đồ P3/P4/P7 (§7.7) | — | Prompt engineering |
| **M9 Tối ưu Firestore reads** | Fix 4 điểm amplification ở §16 — **nên làm trước khi import đủ 10 đề / có user thật** | Practice start ≤ ~15 reads; mở chọn đề ~1 read; re-import pass không đổi gì ≈ 0 writes | Firestore billing, query design |
| **M10 Cache & giảm request** | Phase 1 Firestore content version + cache-first đã triển khai; đo baseline/so sánh reads và cache media/kết quả/leaderboard còn lại (§17) | Đo reads 5 kịch bản trên Web + Android; không stale sau khi admin publish | Firestore cache semantics, Storage quota |
| **M11 Học nhóm** | Nhóm + mã tham gia, bài nhóm theo dải câu, nghe loa trưởng nhóm, kết quả nhóm có ẩn/hiện điểm (§18) | 2 tài khoản làm chung 1 bài trên Web + Android, thấy điểm của nhau khi bật hiện | Firestore rules nhiều bên, realtime listener |
| **M12 Xoay ngang** | Công tắc xoay ngang trong màn làm bài; P3/P4/P7 dùng bố cục 2 cột như web: ảnh/đoạn văn một bên, câu hỏi + đáp án một bên (§19) | Android + Web mobile: bật → xoay ngang + 2 cột; tắt → như cũ | Orientation lock (Android/web), layout responsive |
| **M13 Tải đề offline** | Tải section/cả đề về Android/Web, random offline từ gói đã tải, kết quả vào outbox và tự sync khi có mạng (§20) | Airplane mode vẫn mở app, làm đề đã tải và sync lại được trên Web + Android | IndexedDB/encryption, local media cache, offline sync |
| **Blue Study UI** | Port design-lab Blue Study vào app người học: shell 5 tab, auth/setup/practice/result, dark mode, floating dock/sidebar | Đã release trong v1.8.x; admin giữ theme cũ | Responsive layout, motion tokens, theme isolation |
| **M14 Điều hướng nâng cao** | Keyboard navigation cho web màn hình rộng, swipe mobile portrait, continuous listening exam audio | **Đã implement** (chưa release); còn manual verification web/Android — xem `plan.md` §8 | Gesture conflict, keyboard focus, audio playlist/session state |

M2–M3 (Python) độc lập với M1 (Flutter) → có thể làm song song.

## 14. Rủi ro & ghi chú

- **cuDNN/CUDA trên Windows** cho faster-whisper hay lỗi thiếu DLL → xử lý xong ở M0 trước khi viết `split`.
- **VRAM 8 GB**: không chạy đồng thời Whisper + LLM; LLM vision Q4 ~6 GB, context nhỏ.
- **Độ chính xác LLM 7–8B** khi trích PDF scan/sinh câu hỏi có hạn → luôn qua bước `validate` + duyệt admin.
- **LLM dịch/giải thích hallucinate** hoặc mâu thuẫn đáp án → prompt phải kèm đáp án đúng và context đầy đủ, validate bắt buộc nhắc đúng option/answer text, `explanationStatus` chặn nội dung chưa duyệt hiện trong app.
- **Whisper nhận sai số câu** ("fourteen" vs "forty") → đối chiếu thứ tự + tổng số, cảnh báo thay vì đoán. Với đề mẫu đã cắt sẵn thì tên file là mốc tin cậy, Whisper chỉ dùng để lấy text.
- **PDF scan nặng** (~1.5 MB/trang, 10 đề/cuốn) → trích vision sẽ chậm; có checkpoint resume, chạy từng đề một.
- **Safari iOS**: autoplay, popup login, storage eviction → đã có cách xử lý ở §8.4; test trên máy thật mỗi mốc.
- **Chi phí**: user yêu cầu free-only — đã xác minh bucket us-west1 đủ điều kiện free tier + chính sách/rào chắn ở §5.2. Rủi ro còn lại: Class A ops nếu re-import nhiều lần (đã chặn bằng idempotent), egress nếu nhiều user (app tự học → không vấn đề).
- Nội dung chỉ dùng cá nhân để tự học, không phát hành công khai.

## 15. Còn mở

- ~~PDF đề là text layer hay scan?~~ → Đã kiểm tra: **cả 3 đều là scan** (144/296/304 trang, không font, không text layer).
- ~~Có đề mẫu?~~ → Có: 10 đề L + 10 đề R trong `de-mau/`.
- Dùng 1 hay 2 project Firebase (dev/prod)?
- Tên model Ollama cụ thể: chốt ở M0 sau benchmark.
- Repo Git: `origin` = https://github.com/minhduc074/toeic-lerning.git
- MCP: Firebase MCP server cấu hình tại `.devin/mcp_config.json` (stdio `npx firebase-tools@latest mcp`; cần `firebase login` trước khi dùng).

## 16. Tech debt: Firestore read amplification (điều tra 2026-12-05)

**Bối cảnh:** ~13.4k reads + ~5.3k writes trong 1 ngày dev duy nhất (12-05), trong khi usage
thật chỉ 19 câu trả lời / 6 sessions. Không phải bug loop — là chi phí cấu trúc × số lần
dev-iteration. Free tier 50k reads/day: dev 1 ngày đã ăn ~27%. Khi bank đủ 10 đề
(~1000 groups) các con số scan còn nhân thêm ~3 lần nữa → **fix trước khi import xong 10 đề**.

### Chi phí hiện tại theo thao tác (bank T01–T03 = 309 groups)

| Thao tác | Reads hiện tại | Reads đúng thiết kế |
|---|---|---|
| Bắt đầu phiên practice (5–10 câu) | scan cả part: P5=90, P2=75, P7=45, P3=39, P4=30, P1=18, P6=12 | ~2 + số group được chọn (§6) |
| Mở màn chọn đề (`examCatalog`) | scan toàn bộ test-groups published = 309 | 1 (doc `meta/exams`) |
| Làm đề full section | ~54 (listening) / ~49 (reading) — chấp nhận được, cần tải đủ đề | như cũ |
| Load admin bank screen | stream toàn bộ collection = 309 / lần load app | query theo test/part đang xem |
| `import-test2` mỗi pass / test | ~100 pre-reads + ~100 writes (kể cả không đổi) | ~1–2 reads, chỉ write doc thay đổi |
| `import-test2 --prune` | list toàn bộ collection (~300) mỗi lần | như cũ (hiếm khi chạy) |
| `explain-write` mỗi pass | read-modify-write mỗi group (~300) | skip group đã có hash khớp |
| Listener amplification | tab admin đang mở lúc import → mỗi doc bị ghi = +1 read về listener | đóng tab / không stream cả collection |

### Việc cần làm (M9) — trạng thái: đã implement (2026-12-06)

1. ✅ **Practice start đúng DESIGN §6** — `publishedGroupIds()` đọc `meta/partIndex_{part}`
   (1 read, fallback scan nếu legacy chưa có index) + progress (1 read) → `pickGroupIds`
   sample trên IDs → `groupsByIds` chỉ fetch các group được chọn. `source == wrong` map
   wrongQuestionKeys → groupIds trước khi fetch, không scan. `partIndex` có `byTest`
   để chọn phạm vi đề random không cần thêm read (cache key `:v2` để làm mới metadata cũ).
2. ✅ **`examCatalog` → `meta/exams`**: doc `meta/exams` dạng
   `{tests: {<testId>: {sections: {listening|reading: {groupCount, questionCount, partCount}}}}}`.
   App đọc 1 doc (fallback scan nếu doc chưa tồn tại). Được cập nhật: `import-test2`
   (incremental, skip write nếu entry không đổi), admin save/publish/archive/markNeedsRecut
   trong cùng batch (re-query test bị ảnh hưởng — admin writes hiếm), `sync-exams` CLI
   cho repair scan toàn bộ.
3. ✅ **`import-test2` skip-unchanged**: `contentHash` = sha256 canonical JSON (strip
   status/imagePaths/explanation/vocab/transcriptVi/timestamps/recut). `meta/import_<test>`
   giữ map id→hash — re-import đọc 1 meta doc; group không đổi bỏ qua cả read lẫn write.
   Bootstrap: lần đầu với bank cũ, so hash remote doc (canonical strip cùng field) —
   khớp thì ghi hash, không rewrite. Verify T01: wrote 0/103, partIndex 0 writes.
   `explain-write` cũng có hash snapshot ở `meta/explain_<test>` — output không đổi thì
   skip không cần đọc group; group fail thì không ghi snapshot để lần sau retry.
4. ✅ **Admin bank query server-side**: bank mặc định lọc test đầu (t01) và push equality
   filters (part/status/test/sourceKind/difficulty/explanationStatus) xuống Firestore query
   thay vì stream toàn collection; chọn "Tất cả" vẫn scan như cũ (opt-in).
   `recentSessions` siết 500→150 + orderBy finishedAt desc. Dashboard/import review/editor
   vẫn stream cả collection — nên đóng tab admin khi chạy import batch lớn.

### Verify khi fix

- Đếm reads bằng Cloud Monitoring API (metric `firestore.googleapis.com/document/read_count`,
  align theo giờ — token firebase CLI dùng được, xem cách query trong shell history 12-05).
- Target: practice start P5 ≤ 12 reads; mở chọn đề = 1–2 reads; re-import pass không đổi gì
  ≈ 0 writes; admin reload ≤ 50 reads.

## 17. Cache & giảm request (plan 2026-12-09)

**Mục tiêu:** giảm Firestore reads/writes và Storage ops/egress cho APK và Web, nhưng nội dung đã publish không được cũ kéo dài.

**Tình trạng triển khai (2026-12-10):** Phase 1 mục 1–3 đã làm. `meta/contentVersion`
được tăng nguyên tử cùng batch ở admin; CLI tăng version sau khi hoàn tất các
ghi nội dung. Listener version cập nhật cache policy ngay khi có publish mới.
`meta/partIndex_*`, `meta/exams` và nhóm câu được đọc cache-first khi
cache stamp khớp version; cache miss/version mới thì đọc server rồi cập nhật stamp.
Nếu server không tới được, dùng version đã lưu và dữ liệu cache đã xác nhận trước
đó. Khi `meta/contentVersion` chưa tồn tại, client coi version ban đầu là `0`.
Progress, stats, leaderboard và user doc giữ `get()` mặc định: server-first khi
online, dùng persistent cache khi offline; transaction vẫn chạy server-side.

**Đính chính:** bật persistence không giảm lượt đọc khi online — `get()` mặc định lấy từ server và tính phí từng document. Chỉ đọc với `Source.cache` mới không tốn lượt đọc. Storage bucket `*.firebasestorage.app` ở `us-west1` nằm trong vùng free: 50K download ops và 100 GB egress/**tháng** (không theo ngày). Mỗi file audio/ảnh là 1 op.

### Nguồn request baseline trước cache-first (ước lượng từ code; chưa đo)

- Practice start: 1 partIndex + 1 progress + N groups (N = số câu trong phiên).
- Resume: N groups mỗi lần mở app. Đề full section: ~54–100 groups mỗi lần chạy.
- Màn kết quả: 1 read/câu (`questionStats`). Leaderboard: 20 + 1 + 2 count mỗi lần mở.
- Mở app: 1 read + 1 write (`ensureUserDoc`).
- Kết thúc phiên 10 câu: ~12 reads + ~23 writes (marker + counter `questionStats` mỗi câu, progress, session, user).
- Media: không qua Firestore. Ảnh chỉ cache RAM; audio Android không giới hạn dung lượng; Blob URL web không revoke; URL `getDownloadURL` chỉ cache trong phiên.

**Lưu ý:** chọn ngẫu nhiên trên pool ~1000 group nên cache theo group ít trúng ở phiên mới. Lợi ích chính: đề full lặp lại, resume, retry, màn kết quả, leaderboard. Persistence dùng chung cho mọi tài khoản trên máy → xóa khi đăng xuất/đổi tài khoản, hoặc không cache dữ liệu theo user.

### Phase 0 — đo trước (chưa làm)

- Bộ đếm reads/writes theo thao tác (debug build), đối chiếu Cloud Monitoring `document/read_count`. Baseline riêng cho Web và APK.
- Kịch bản: practice lạnh, practice ấm, đề full lặp lại, mở leaderboard, kết thúc phiên.

### Phase 1 — không đổi kiến trúc

1. **Content version — xong:** `meta/contentVersion` = `{version: int}`. Admin Dart tăng trong cùng batch; CLI writers `import-test`, `import-test2`, `explain-write`, `sync-graphics`, `recut`, `sync-p1-images`, `approve-explain`, `sync-partindex`, `sync-exams`, và `neutralize-test-ids` tăng version sau khi nội dung/metadata được ghi.
2. **Cache-first — xong:** `Source.cache` cho `partIndex`, `meta/exams`, groups theo id, fallback scan và đề full. Lưu version stamp cục bộ theo document/query; chỉ cache hit nếu version khớp và query result đầy đủ, nếu cache thiếu/evicted thì fallback server. Không cần `clearPersistence()`.
3. **User data — xong:** progress, question stats, leaderboard và `ensureUserDoc` không dùng cache-first; `get()` vẫn lấy server khi online và fallback cache khi offline. Transaction yêu cầu server.
4. **Màn kết quả:** giữ `questionStats` trong bộ nhớ theo phiên, TTL ngắn, không tải lại khi quay về. **Chưa làm.**
5. **Leaderboard:** giữ top 20 khoảng 5 phút; invalidate sau submit. **Chưa làm.**
6. **`ensureUserDoc`:** bỏ ghi `lastActiveAt` nếu đã ghi trong ngày (lưu prefs). **Chưa làm.**
7. **Media:**
   - Android: lưu ảnh xuống đĩa như audio. Thêm LRU giới hạn dung lượng (đề xuất 300 MB, cần chốt).
   - Lưu bền URL từ `getDownloadURL` (token ổn định trừ khi revoke).
   - Web: xác nhận HTTP cache hoạt động với header `immutable` qua CORS. Revoke Blob URL khi evict.
   **Chưa được kiểm chứng end-to-end.**
8. **Writes** (ưu tiên thấp): gom marker `questionStats` theo group thay vì theo câu. Ngân sách ghi hiện đủ cho ~800 phiên/ngày. **Chưa làm.**

### Phase 2 — chỉ làm nếu Phase 1 chưa đủ

Bundle JSON theo test/part trên Storage (versioned, immutable). App tải theo part → reads content từ Firestore = 0; Firestore chỉ giữ progress/stats. Đánh đổi: publish phải sinh bundle, thêm code, cần đo kích thước.

### Client guard

Wrapper đếm reads và giới hạn cục bộ mỗi phiên. Không chặn được quota toàn project. Kill switch qua `meta/appConfig` chỉ có hiệu lực khi app đã cập nhật và đọc flag.

### Rủi ro

- Nội dung cũ đến khi version đổi (chấp nhận được).
- Progress không cache-first nên đa thiết bị vẫn đúng.
- Đổi tài khoản trên cùng máy phải xóa cache.
- Safari có thể xóa IndexedDB → chỉ mất cache, không mất dữ liệu.

### Kiểm chứng

- Chrome + emulator `merge_dev35`: offline, đổi version, đăng xuất/đăng nhập tài khoản khác.
- So sánh số reads trước/sau cho 5 kịch bản Phase 0.
- **Chưa chạy sau khi triển khai cache-first;** cần verify Web + Android và đo reads trước khi coi M10 hoàn tất.

### Ngoài phạm vi

- Theo dõi băng thông Hosting riêng; cấu hình `firebase.json` giữ shell Flutter
  revalidate, còn asset tĩnh (ảnh/font/shader/WASM) cache 1 giờ trên app/admin.
  Header production cập nhật sau lần deploy Hosting tiếp theo.

### Còn mở

- Giới hạn cache media Android (đề xuất 300 MB).
- Có làm Phase 2 hay không, quyết định sau khi có số liệu Phase 0/1.

## 18. Làm bài theo nhóm (M11, implement 2026-12-13)

**Mục tiêu:** user tạo nhóm, người khác tham gia bằng mã; trưởng nhóm chọn đề + dải câu
cho cả nhóm làm; thành viên tự nghe audio trên máy hoặc nghe loa máy trưởng nhóm (ngồi
cùng phòng); xong bài xem được số câu đúng của người khác (mỗi người tự chọn hiện điểm,
mặc định ẩn); nhóm được lưu để lần sau vào nhanh.

### Quyết định

- **Nghe loa trưởng nhóm** = ngồi cùng phòng: máy trưởng nhóm phát loa, máy thành viên
  không tải audio. **Không đồng bộ realtime khi làm bài** — thành viên tự bấm Trước/Tiếp.
- **Số câu** = dải câu liên tiếp trong 1 section của 1 đề (picker Từ câu–Đến câu như Làm đề)
  + chip nhanh theo Part: P1 1–6, P2 7–31, P3 32–70, P4 71–100, P5 101–130, P6 131–146,
  P7 147–200.
- **Ẩn điểm** = ẩn với tất cả, kể cả trưởng nhóm; khi ẩn thì điểm **không nằm trong doc
  chung** (như bảng xếp hạng ẩn tên).
- **Đồng bộ + làm sau**: trưởng nhóm bấm Bắt đầu, ai vào sau vẫn làm được (tự nghe) tới khi
  trưởng nhóm đóng bài.
- Không Cloud Functions, không push notification: realtime chỉ ở phòng chờ và bảng kết quả.
- Tính năng nằm sau khoá `examsUnlocked` như Làm đề.

### Data model

```
studyGroups/{gid}
  name, ownerUid, code, memberUids[], activeRoundId?, createdAt, updatedAt
  members: {uid: {name, photoUrl, joinedAt, viaCode}}      # ≤ 50 thành viên
groupCodes/{code}                     # tra mã → nhóm; get-only cho người ngoài
  groupId, ownerUid, name, ownerName
studyGroups/{gid}/rounds/{rid}        # 1 bài nhóm; mỗi nhóm 1 bài mở, giữ ≤ 20 bài
  testId, section, qStart, qEnd, groupIds[], questionCount
  leaderAudio: bool                   # trưởng nhóm phát loa (chỉ listening)
  status: lobby|running|closed, createdBy, createdAt, startedAt?, closedAt?
studyGroups/{gid}/rounds/{rid}/participants/{uid}
  name, photoUrl, audioMode: own|speaker|host, status: joined|doing|submitted
  total, sessionId?, joinedAt, submittedAt?
  showScore: false (mặc định), correct?, durationSec?      # chỉ có khi showScore
```

- Phiên cá nhân vẫn lưu `users/{uid}/sessions` (+ `studyGroupId`, `roundId`); progress/stats
  theo part không đổi. Bật lại "hiện điểm" sau khi mở lại app → đọc điểm từ session của mình.
- Index: `studyGroups` `memberUids` CONTAINS + `updatedAt` DESC (Home/“Nhóm của tôi”).
- Mã tham gia 6 chữ số (leading zero là một phần của mã); tạo bằng transaction trên
  `groupCodes/{code}`, trùng thì thử lại.

### Rules

- `studyGroups`: đọc/list chỉ thành viên (query phải có `memberUids array-contains uid`).
  Create: `ownerUid == uid`, `memberUids == [uid]`. Owner sửa mọi field (chuyển quyền chỉ
  sang thành viên). **Join**: chỉ thêm chính mình vào `memberUids` + `members.<uid>` với
  `viaCode == code` hiện tại → đổi mã chặn được người bị kick. **Leave**: thành viên (không
  phải owner) chỉ bỏ chính mình. Delete: owner.
- `groupCodes`: get nếu signed-in, không list; create/delete bởi owner của nhóm tương ứng.
- `rounds`: thành viên đọc; owner create/update/delete.
- `participants/{uid}`: thành viên đọc; chủ doc create khi bài chưa đóng, update (nộp bài,
  bật/tắt điểm); `showScore == false` ⇒ không có `correct`/`durationSec`. Owner nhóm được
  delete (dọn khi xoá nhóm/bài cũ).

### Luồng

1. **Nhóm**: tạo; tham gia bằng mã hoặc link web `/groups/join/:code` (Android nhập mã;
   nút copy mã). Owner: đổi tên, kick, đổi mã, chuyển quyền, xoá nhóm (client xoá batch
   rounds/participants + code doc).
2. **Tạo bài** (owner): chọn đề (`meta/exams`) → section → dải câu; listening có công tắc
   "Phát audio trên máy tôi cho cả phòng" (`leaderAudio`). `groupIds` cố định lúc tạo.
3. **Phòng chờ**: participants live; thành viên chọn *Tự nghe trên máy* / *Nghe loa trưởng
   nhóm* (chỉ khi `leaderAudio`). Owner bấm **Bắt đầu** → `running` → ai đang ở phòng chờ
   tự vào bài.
4. **Làm bài**:
   - `own`: như Làm đề (nghe 1 lần, không quay lại; reading 75' scale theo dải). Đồng hồ tính
     từ lúc người đó vào bài; vào muộn vẫn làm từ đầu.
   - `speaker` (thành viên nghe loa): không player, không tải audio (vẫn tải ảnh); tự bấm
     Trước/Tiếp, được quay lại + bảng câu hỏi (vì trưởng nhóm có thể tua/lùi); đồng hồ chỉ
     đếm lên. Nút **Chuyển sang tự nghe** giữa chừng: từ bộ hiện tại tải audio, nghe 1 lần.
   - `host` (máy trưởng nhóm khi `leaderAudio`): player đầy đủ như Practice (tua, ←/→,
     phát lại, tốc độ), được lùi bộ + bảng câu hỏi; tự chuyển bộ ~1.5 s sau khi hết clip
     (clip đề mẫu đã chứa khoảng lặng trả lời: P2 ~5 s, P3/P4 ~8 s/câu — đo bằng
     `silencedetect` trên T01-07, T01-32-34), có *Tắt tự chuyển* / *Tiếp ngay*. Trưởng nhóm
     vẫn trả lời + nộp như thành viên. Bài không bật `leaderAudio` → trưởng nhóm là `own`.
   - Reading: mọi người `own`.
5. **Nộp**: lưu session như cũ rồi ghi participant `submitted` (`showScore=false`, không điểm).
6. **Kết quả bài nhóm**: mở sau khi mình nộp hoặc bài đã đóng; tên, trạng thái, số câu đúng
   hoặc "Ẩn"; sắp xếp theo điểm trong số người hiện điểm. Công tắc **Hiện điểm của tôi**
   (mặc định tắt): bật ghi `correct/durationSec`, tắt `FieldValue.delete()`.
7. **Đóng bài** (owner): `closed`, không ai vào thêm; người đang làm nhận nhắc nộp.
8. **Lịch sử**: màn nhóm hiện 10 bài gần nhất + kết quả.
9. **Home**: card "Học nhóm" — tối đa 3 nhóm gần nhất, badge "Đang làm bài" khi có bài
   mở (1 tap vào phòng chờ), nút Tạo / Tham gia.

- Xếp hạng đề: chỉ bài đủ 100 câu ở chế độ `own` được vào leaderboard; `speaker`/`host`
  (có thể tua) không xếp hạng.
- Máy chỉ giữ 1 phiên dở (`pendingSession.v1`): vào bài nhóm khi đang có phiên dở cá nhân
  → hỏi trước khi ghi đè. Resume giữ cả `studyGroupId/roundId/audioMode`.

### Code

- `core/models/study_group.dart` (freezed: StudyGroup, GroupMember, GroupRound,
  RoundParticipant + mã tham gia, preset dải câu, sắp xếp kết quả).
- `core/firebase/study_group_repository.dart`.
- `features/groups/`: `groups_screen`, `join_group_screen`, `group_round_screen`,
  `round_setup_sheet`, `group_providers`.
- `SessionController.startGroupRound()`; `PracticeState` có `studyGroupId/roundId/groupAudioRole`;
  `finish()` ghi participant; preload bỏ audio khi `speaker`.
- Router: `/groups`, `/groups/join/:code`, `/groups/:gid`, `/groups/:gid/rounds/:rid`;
  `/groups` thuộc `_lockedRoutes`.

### Chi phí & rủi ro

- Mỗi người vài write/bài (vào bài, nộp, bật/tắt điểm) + listener phòng chờ/kết quả; rules
  `get()` membership tính thêm 1 read/request. Xa quota free.
- Host trên Safari iPhone có thể bị chặn tự phát khi tự chuyển clip → còn nút "nhấn để phát";
  khuyên host dùng Android/laptop.
- Không push: thành viên phải mở màn nhóm mới thấy bài đang mở.

### Các bước (commit mỗi bước, verify Web + Android)

1. Models + repository + rules + index + unit test logic thuần; test rules trên emulator.
2. Quản lý nhóm: tạo/tham gia/rời/kick/đổi mã/chuyển quyền/xoá, card Home, link mời web.
3. Tạo bài → phòng chờ → Bắt đầu → làm bài `own` (listening + reading) → nộp → resume.
4. Chế độ loa: player đầy đủ cho host (tua, lùi bộ, tự chuyển); `speaker` không player +
   điều hướng tự do + bảng câu hỏi + chuyển sang tự nghe.
5. Màn kết quả + hiện/ẩn điểm, đóng bài, lịch sử.
6. Verify 2 tài khoản (Chrome thường + ẩn danh, emulator `merge_dev35`), deploy rules/index/
   hosting, cập nhật docs, release APK + `latestAndroidVersion`.

## 19. Xoay ngang màn hình (M12, implement 2026-12-22)

**Mục tiêu:** người dùng tự bật/tắt chế độ xoay ngang khi làm bài. Khi bật, màn hình
chuyển sang landscape và P3/P4/P7 dùng bố cục 2 cột như UI web: hình ảnh/đoạn văn một
bên, câu hỏi + đáp án một bên. P1/P2/P5/P6 giữ nguyên bố cục (chỉ xoay màn hình).

### Quyết định

- **Công tắc on/off** trong AppBar màn Practice/Review, chỉ hiện với P3/P4/P7 (nơi bố cục
  2 cột có tác dụng): icon `screen_rotation` (đang tắt) / `screen_lock_rotation` (đang bật),
  tooltip "Xoay ngang" / "Tắt xoay ngang". Web desktop (≥ 840 px) đã có 2 cột sẵn → ẩn
  công tắc; chỉ hiện trên mobile/narrow viewport.
- **Lưu theo thiết bị** (`SharedPreferences` key `landscapeMode.v1`, mặc định tắt): phụ
  thuộc kích thước/cảm biến máy nên không ghi Firestore (khác `explanationLang`).
- **Bố cục khi bật** (viewport ngang, `width > height`):
  - P3/P4: player audio vẫn ghim trên (giữ nguyên như hiện tại); phần dưới dùng `_SplitView`:
    ảnh graphic bên trái (flex 11), câu hỏi + đáp án bên phải (flex 9) — tái dùng đúng
    split view của web (đã làm cho P3/P4 web, giống P7 desktop).
  - P7: `_SplitView` với ảnh scan/passages bên trái, câu hỏi bên phải; bỏ tabs
    "Đoạn văn | Câu hỏi" và `_ImageOnTop` kể cả khi có nhiều ảnh (multi-passage). Không có
    ảnh → passage text bên trái như desktop.
  - P1/P2/P5/P6: không đổi.
  - Landscape phone chiều cao thấp (~360–412 px): giữ AppBar + nav bar; player có thể compact
    hơn; hai pane cuộn độc lập, padding dọc giảm.
- **Xoay màn hình:**
  - Android: bật → `SystemChrome.setPreferredOrientations([landscapeLeft,
    landscapeRight])`; tắt hoặc rời màn Practice/Review → trả lại `[]` (theo cảm biến như
    mặc định). Áp dụng ở `PracticeScreen` (group round dùng chung màn này nên cũng có).
  - Web: thử `screen.orientation.lock('landscape')` qua `package:web`; trình duyệt chỉ cho
    lock khi fullscreen/PWA (Chrome Android), iOS Safari không hỗ trợ → bắt lỗi, không chặn.
    Không lock được: hiện gợi ý "Xoay ngang điện thoại"; layout tự chuyển 2 cột khi viewport
    ngang. Nếu người dùng xoay máy trong khi công tắc tắt → giữ layout dọc cũ (chỉ bật 2 cột
    khi công tắc on).
- **Trạng thái công tắc** áp dụng cho mọi phiên practice/review sau đó trên máy; tắt giữa
  chừng → xoay lại + layout về như cũ ngay.
- **Chỉ ảnh hưởng khi đang ở màn Practice/Review**: rời màn → reset orientation, không để
  app kẹt landscape ở Home/Result.

### Code

- `features/practice/landscape_mode.dart`: `landscapeModeProvider` (Notifier<bool>, đọc/ghi
  `SharedPreferences`), `applyLandscapeOrientation(bool)` (SystemChrome + conditional import
  `orientation_lock_web.dart` / `orientation_lock_stub.dart` dùng `package:web`).
- `practice_screen.dart`: chuyển thành `ConsumerStatefulWidget` (hoặc wrapper) để apply/reset
  orientation theo provider + lifecycle; AppBar thêm IconButton toggle cho part 3/4/7.
- `group_view.dart`: thêm cờ `landscapeSplit` = `landscapeMode && width > height` (hoặc
  `kIsWeb && width >= 840` như hiện tại); `_ListeningContent` dùng `_SplitView` cho P3/P4
  khi `landscapeSplit`; nhánh P7 dùng `_SplitView` khi `landscapeSplit` thay vì tabs.
- Test: unit test điều kiện layout; widget test 800×400 với landscape bật/tắt cho P3, P4, P7;
  verify Android emulator `merge_dev35` + web mobile viewport.

### Rủi ro & lưu ý

- iOS Safari không lock được orientation → chỉ gợi ý xoay tay; PWA standalone có thể khác.
- `SystemChrome` ảnh hưởng toàn app → bắt buộc reset trong `dispose` (kể cả khi thoát nhanh
  bằng back/close).
- Landscape phone thiếu chiều cao: player + AppBar + NavBar có thể chiếm gần hết nếu không
  compact; cần kiểm tra screenshot thật trước khi coi là xong.
- Web desktop đã 2 cột sẵn → không cần công tắc; tránh nhầm với mobile landscape.

## 20. Tải đề làm offline (Android + Web, implement 2026-12-22)

**Mục tiêu:** tải một section (Listening/Reading) của đề về máy để làm khi không có mạng;
random offline chỉ rút câu từ các đề đã tải; khi random trúng câu thuộc đề đã tải hiện nút
**"Làm đề đó"**; kết quả làm offline được lưu máy và tự đồng bộ khi có mạng lại.

### Quyết định

- **Không thêm CLI/bundle server:** app tự tải published groups từ Firestore + media từ
  Storage (`downloadUrl` + HTTP GET), rồi lưu local. Không sửa rules/Storage objects.
- **Gói theo section** (`testId` + `listening|reading`), có nút **Tải cả đề** (2 gói tuần tự).
- **Android:** `ApplicationSupportDirectory/offline_packs/<testId>_<section>/` gồm
  `manifest.json` + `media/<sha256(path)>.<ext>`; ghi vào `.tmp_*` rồi rename; audio phát
  bằng `file://`, ảnh đọc bytes.
- **Web:** IndexedDB `toeic_offline_v1` store `packs`, key `<testId>:<section>`; record gồm
  `keyId`, `indexCipher` (nonce 12B + AES-256-GCM của manifest JSON) và `data` Blob (các media
  entry mã hóa AES-256-GCM nối tiếp, index lưu offset/length; giải mã lazy từng entry). Key =
  `SHA-256(app secret + testId + section)`; đây là **obfuscation** (key nằm trong app, đáp án
  vốn ở client), GCM đảm bảo toàn vẹn. Gói lỗi/đổi format bị bỏ qua → tải lại.
- **Auto-load lúc mở app:** `main()` tạo store + `OfflinePackRepository`, `await init()` trước
  `runApp`; web chỉ giải mã index (không giải mã media), Android đọc manifest + dọn `.tmp`.
- **Phân giải nội dung:** `ContentRepository` — online ưu tiên Firestore (cache-first), lỗi/offline
  dùng gói; `publishedExamGroups`, `publishedGroupIds`, `groupsByIds`, `examCatalog` đều fallback
  gói; `PracticeMediaCache` luôn thử local trước rồi mới remote; resume/exam/random dùng chung.
- **Random offline + CTA:** pool offline = group IDs của gói đã tải cho part; nếu group hiện tại
  thuộc đề đã tải và không phải đang làm chính đề đó → banner `Câu này thuộc <đề> · <section>`
  + nút **Làm đề đó** (confirm nếu phiên đang có câu trả lời).
- **Kết quả offline:** `SessionController.finish` thử `saveSession`; lỗi → thêm `PendingResult`
  vào outbox SharedPreferences theo uid, cập nhật progress local, set `savedOffline` (Result hiện
  "Đã lưu trên máy · sẽ tự đồng bộ khi có mạng."). `OfflineSyncService` flush khi mở app /
  online trở lại / app resume; sau đó submit leaderboard + questionStats (best effort).
- **Offline gate:** snapshot `AppUser` local (fallback cho `appUserProvider`), snapshot
  `partProgress` local (fallback khi offline), `ensureUserDoc` bỏ qua lỗi; auth dựa vào Firebase
  Auth persistence.
- **Web app shell:** `web/service_worker.js` (network-first, cache fallback cùng origin; precache
  core + CanvasKit local + font) + đăng ký trong `web/flutter_bootstrap.js`; build app bằng
  `flutter build web --no-web-resources-cdn` để CanvasKit nằm cùng origin và được cache offline.
- **Cập nhật gói:** so `contentVersion` của gói với `meta/contentVersion` khi online → badge
  "Có bản mới" + nút cập nhật; tải lại thay bản cũ atomically.

### Code

- `app/lib/core/offline/`: `offline_pack.dart`, `offline_pack_crypto.dart`,
  `offline_pack_store.dart`, `offline_pack_store_{io,web,stub}.dart`,
  `offline_pack_store_factory.dart`, `offline_pack_repository.dart`,
  `offline_content_repository.dart`, `offline_progress.dart`, `offline_progress_service.dart`,
  `offline_sync.dart`, `connectivity.dart`, `user_snapshot.dart`, `offline_providers.dart`.
- `app/lib/features/offline/`: `offline_packs_screen.dart`, `offline_packs_controller.dart`.
- Sửa: `main.dart` (init/override/sync trigger/snapshot), `core/firebase/providers.dart`
  (`appUserProvider` snapshot fallback), `group_repository.dart` (server-fresh exam fetch +
  contentVersion), `media_cache.dart` (local-first + `clearMemory`), `session_controller.dart`
  (offline pool/CTA/finish outbox), `practice_screen.dart` (CTA), `result_screen.dart` (banner),
  `home_screen.dart` (mục ĐỀ ĐÃ TẢI, banner sync, effective stats), `exam_setup.dart` (badge/offline),
  `app_router.dart` (`/offline`), `web/service_worker.js`, `web/flutter_bootstrap.js`.
- Không cần sửa `tools/`, `firestore.rules`, `storage.rules`.

### Kiểm chứng (2026-12-22)

- Unit/widget: `test/offline_pack_test.dart`, `offline_content_test.dart`, `offline_sync_test.dart`,
  `offline_media_test.dart`, `offline_store_io_test.dart`, `offline_ui_test.dart`,
  `offline_web_store_test.dart` (`@TestOn('browser')`).
- Web (Chrome headless + CDP, build `--no-web-resources-cdn`): tải H2-01 Listening (20.9 MB) →
  reload offline hoàn toàn (service worker + IndexedDB) → Home tự hiện ĐỀ ĐÃ TẢI → mở đề offline
  (ảnh + audio phát) → random offline + CTA "Làm đề đó" → nộp bài offline (banner lưu máy) →
  online trở lại → tự sync; Firestore `users/{uid}` stats/progress nhận đúng 5 câu (1 đúng).
- Android (emulator API 35, APK release): tải H2-01 Listening (20.9 MB) → airplane mode →
  force-stop/mở lại → Home hiện ĐỀ ĐÃ TẢI → mở đề offline (ảnh + audio) → random offline + CTA →
  nộp bài offline (banner lưu máy) → tắt airplane mode → Home cập nhật 20 câu (đồng bộ thành công).

### Rủi ro / lưu ý

- Dung lượng: Listening ~21 MB/đề; Reading có ảnh P7 crop 2–5 MB/ảnh (~50 MB/đề). Chưa nén lại
  ảnh khi tải; có thể thêm bước re-encode sau nếu cần.
- Web: Safari có thể xoá IndexedDB/Cache khi thiếu bộ nhớ → khuyên cài PWA; SW chỉ cache app
  shell (network-first) nên khi online luôn nhận bản mới; offline dùng bản cache gần nhất.
- `contentVersion` toàn cục → một đề đổi có thể làm mọi gói hiện "Có bản mới" (chấp nhận).
- Mã hóa web chỉ là obfuscation, không phải security boundary; APK lưu plaintext trong app-private
  storage (chỉ HTTPS khi tải).
- Offline không hỗ trợ học nhóm, bảng xếp hạng realtime, báo lỗi câu hỏi; leaderboard/questionStats
  của phiên offline được đẩy khi sync.
