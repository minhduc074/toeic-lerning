# M3 extract-pdf — thiết kế chi tiết + tiến độ

> File này là nguồn truth cho pipeline trích xuất. Cập nhật khi làm xong mỗi bước.

## Cấu trúc PDF đã xác minh (bằng mắt, qua data/inspect/*.png)

### Chung
- Sách Hàn Quốc, ETS 2026, 10 đề. Trang scan 612x792pt, không text layer.
- Mỗi đề trong mỗi PDF bắt đầu bằng trang bìa: chữ lớn "LC/RC 기출 TEST NN".
- Tab lề phải ghi "TEST n", số trang in dưới đáy dạng "TEST 1  21" (listening) hoặc số trang thuần (transcript/reading bắt đầu từ 20).
- **Đánh số câu hỏi: listening 1-100, reading 101-200** (P5 bắt đầu câu 101).

### LISTENING ETS 2026.pdf (144 trang, ~14.4 trang/đề)
- p+0: bìa "LC 기출 TEST NN"
- p+1: hướng dẫn + ảnh VÍ DỤ (bỏ qua)
- p+2..p+4: **P1 photos** — 2 ảnh lớn mỗi trang, đánh số "1.".."6." ở góc trên trái ảnh. Ảnh chiếm phần lớn trang.
- tiếp theo: P2 directions + số câu 7-31 (không nội dung — audio only)
- P3/P4: câu hỏi in + 4 options (A)-(D) mỗi câu, 3 câu/bộ chung audio. P3 q32-70, P4 q71-100.

### TRANSCRIPT.pdf (296 trang)
- **Trang 1-3 (0-indexed: p1,p2 + có thể p3): BẢNG ĐÁP ÁN LISTENING cả 10 đề** — panel "기출 TEST n", grid `N (X)` 5 cột, 100 câu/đề. p1 = TEST 1-4, p2 = TEST 5-8, TEST 9-10 chưa xác minh (có thể p3 hoặc cùng trang).
- Trang transcript body: mỗi câu hỏi in lại EN Q+options, **đáp án đúng tô màu đỏ/hồng**, kèm dịch Hàn + 해설 (giải thích) + 어휘 (từ vựng) + khung script có superscript số câu (vd ⁸⁹I've scheduled...). Phức tạp, trộn Hàn-Anh.
- **QUYẾT ĐỊNH: MVP bỏ qua trích transcript body.** Lấy đáp án từ bảng key (sạch, rẻ). Transcript/explain bổ sung ở M7 theo DESIGN §7.5/§8.5 — nguồn chính là Whisper trên clip + LLM dịch/giải thích song ngữ, không cần parse các trang trộn Hàn–Anh trong MVP.

### READING ETS 2026.pdf (304 trang, ~30 trang/đề)
- Bìa "RC 기출 TEST NN", rồi READING TEST directions + PART 5 directions.
- P5 (101-130): **2 cột, 4 câu/cột = 8 câu/trang**, format `NNN. câu hỏi ------` + (A)-(D) xuống dòng. ~4 trang.
- P6 (131-146): 4 đoạn × 4 câu, đoạn văn có chỗ trống đánh số.
- P7 (147-200): đoạn đọc single/multi + câu hỏi.
- **CHƯA XÁC MINH: vị trí đáp án reading** — có thể cuối mỗi đề trong READING pdf, hoặc không có (nếu không có thì phải parse trang giải thích hoặc dùng LLM suy luận — KHÔNG ưu tiên). Cần kiểm tra các trang cuối pdf (p290-303).

## Thiết kế pipeline

```
extract-keys    → vision đọc 2-3 trang bảng đáp án → answers_listening.json (10 đề × 100 câu)
extract-listen  → per test: P1 bbox ảnh (3 trang) + P3/P4 questions (~9-10 trang) → listening_tXX.json + crops images/tXX/p1/q00N.jpg
extract-read    → per test: P5/P6/P7 (~29 trang) → reading_tXX.json
merge-validate  → ghép answers + questions thành questionGroups docs, validate schema → build/firestore/tXX/*.json
import          → ghi Firestore questionGroups (status draft) + upload ảnh P1
```

### Nguyên tắc
- **Checkpoint per page**: mỗi trang trích xong ghi `data/extract/<test>/<pdf>_pNNN.json` — resume được, không bao giờ trích lại trang đã có.
- Vision prompt yêu cầu JSON thuần, retry 2 lần (config.toml llm.max_retries).
- Bbox ảnh P1: vision trả tọa độ PIXEL trên ảnh render 150dpi → crop từ bản 300dpi (scale x2).
- Validate pydantic strict: số câu đủ, option đủ A-D, answer ∈ ABCD, q_no đúng dải part.
- Chạy tuần tự từng trang (8GB VRAM, 1 model). Ước ~30-60s/trang warm.

## Tiến độ
- [x] Khảo sát cấu trúc PDF (file này)
- [~] extract-keys: code xong, đang test. LƯU Ý: trang key quá dày cho 1 call → crop quadrant (2x2), mỗi panel 1 đề. Ground truth TEST1: q1=B q2=D q50=C q100=A (đối chiếu ảnh data/inspect/tra_p001.png)
- [ ] Xác minh vị trí đáp án reading
- [ ] extract-listen T01
- [ ] extract-read T01
- [ ] merge + validate + import T01
- [ ] T02, T03

## Quyết định dở dang / mở
- Transcript body + giải thích Hàn→Việt: để sau; M7 dùng pipeline explain song ngữ đã thiết kế ở DESIGN §7.5/§8.5.
- P2: MVP không cần trích gì ngoài đáp án (audio-only); transcript P2 ở M7 sinh từ audio bằng Whisper, không lấy từ PDF scan.

## Notes cho session tiếp theo (context compaction)
- extract-keys ĐÃ VERIFY: TEST1-4 đủ 100/100 đáp án, khớp ground truth. Cache tại data/extract/keys/.
- ĐANG CHẠY NỀN: extract-test t01 — covers xong (t01=p0, end p14), P1 bbox đang chạy. **CẦN VERIFY TRỰC QUAN crops q001-q006.jpg** (bbox từ vision có thể chặt sai — vd p002 photo1 bbox [260,65,645,485] trông hẹp hơn ảnh thật; nếu crop hỏng: tăng context trong prompt hoặc padding bbox ~10%) (shell log: data/extract_t01.log). Checkpoint per trang trong data/extract/listen/t01/ + read/t01/ + probe/. Nếu process chết cứ chạy lại `python -m toeic_tools.cli extract-test t01` từ tools/ — resume tự động.
- merge_import.py + import chưa chạy lần nào — expect bugs. Sau khi extract xong: build_groups(test, answers, listen_qs, photos, read_data, read_answers) → validate_groups → firestore_write('questionGroups/<id>', fields).
- answers_listening.json CHƯA được ghi (extract-keys test chạy trực tiếp không qua CLI). Cần chạy lại extract-keys qua CLI hoặc đọc cache keys_p001_*.json.
- Chưa xác minh: đáp án reading nằm đâu (probe_reading_keys quét 30 trang cuối READING pdf — chưa chạy). Nếu không có, fallback: trang giải thích reading (nếu có trong pdf) hoặc hỏi user.
- Ảnh P1 crop vào data/de-mau-build/images/tXX/p1/qNNN.jpg — upload lên images/tXX/p1/ bằng storage_io.upload_tree.
- Tốc độ vision: ~2 phút/panel key dày; trang câu hỏi có thể 1-3 phút. Full test ~1.5-2.5h. RTX 4060 chạy liên tục được.
- M4 chưa bắt đầu: cần viết session setup, random algorithm (docs/DESIGN.md §6), player just_audio, màn P1-P4, result. Models freezed đã sẵn sàng (QuestionGroup.fromDoc).

## Status update (2026-12-05 ~16:35)
- **Pipeline driver** `tools/toeic_tools/pipeline.py` runs everything sequentially per test T01-T03:
  reading keys -> extract-test -> upload images -> import listening -> import reading.
- **Watchdog** `tools/watchdog.py` re-runs pipeline up to 3x after first completion
  (self-healing; all steps checkpointed/idempotent). Logs: data/pipeline.log + data/watchdog.log.
- Reading keys FIRST attempt died from VRAM contention (two vision models at once crash
  ollama server — NEVER run concurrent GPU jobs). Watchdog re-runs will retry it.
- `vision_json` now retries network-level failures (server disconnect) with backoff.
- import-test now skips invalid groups per-group instead of interactive abort.
- Web production deployed WITH M4: https://<project>.web.app (hosting target is `app`,
  deploy: `firebase deploy --only hosting:app`).
- Release APK builds fine: app-release.apk 53.6MB (debug signing, fine for self-study).
- M4 verified on emulator: P1 loop + P2 loop both correct end-to-end.
- 4b-instruct model pulled (qwen3-vl:4b-instruct) but UNTESTED — benchmark attempt crashed
  the server due to concurrency. Could be tested AFTER pipeline finishes for speed comparison.


## Status update 2 (2026-12-05 ~18:30) — model switch + deterministic covers
- **Model switched to qwen3-vl:4b-instruct**: ~25x faster than 8b (10-20s vs 8-10min/page),
  identical quality on verified samples. 8b is a thinking model - chain-of-thought dominated cost.
- **Prompt bug fixed**: "ignore directions boxes" made model return empty arrays for any page
  with a directions box. New prompt never mentions directions.
- **Sparse question-only pages** (P7 double-passage questions on separate pages): combined
  passages+questions prompt makes model bail -> QUESTIONS_FALLBACK_PROMPT second pass +
  retry-on-empty x3 in extract_read_page.
- **Cover detection is now deterministic** (no vision): cover pages are near-blank decorative
  title pages. page_ink_ratios() at dpi 40; listening covers ink < 0.015 (stride 14: T1@0 T2@14
  T3@28...), reading covers = first of consecutive low-ink groups (< 0.02): T1@0 T2@29 ... keys@299.
- Reading answer keys: ALL 10 tests x 100 answers extracted to data/extract/answers_reading.json.
- t01 listening IMPORTED 54/54 groups. t01 reading: 85/100 questions as of now, fallback
  recovering sparse pages.
- CUDA OOM happened once from concurrent benchmark testing - NEVER run extra vision jobs
  while pipeline runs (same model concurrency is OK but VRAM spikes with 16k ctx; now 8192).
- KNOWN REMAINING ISSUES: (1) passage ref extraction sometimes null for multi-passage sets -
  merge may fail to group some P7 doubles; consider inferring refs from question ranges.
  (2) t02+ extraction unverified at this commit point.

## Collection grouping (2026-12-05 ~19:00)
- All 10 tests on this machine belong to the **ETS 2026** collection. Every questionGroup
  doc carries `collection: "ets2026"` (top-level field, queryable) - merge_import writes it
  automatically; the 113 already-imported t01 docs were backfilled via Firestore REST PATCH.
- testId naming inside source stays `E26-T01..T10` (E26 = ETS 2026); audio/image storage paths
  unchanged (t01..t10). When new books arrive, use a new collection slug (e.g. `ets2024`).
