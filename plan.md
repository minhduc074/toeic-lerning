# Plan hiện hành — TOEIC Practice

> **Cập nhật:** 2026-12-25
>
> **Trạng thái:** M14 đã implement; backlog còn lại ở §2.
>
> **Phạm vi:** app người học (`app/lib/main.dart`, `app/lib/features/**`, `app/lib/core/**`, test + docs). Không đổi admin, rules, tools trừ khi ghi rõ.
>
> File này thay thế plan “Blue Study” cũ. Plan đó đã được triển khai trong v1.8.0; nội dung chi tiết vẫn nằm trong git history nếu cần tra cứu.

---

## 1. Snapshot hiện tại

### 1.1 Đã release / đã có trên `main`

- Dữ liệu T01–T10 đã published đủ 7 part, có ảnh P1, graphic P3/P4, passage P7, transcript EN/VI và giải thích reviewed.
- Luyện random đủ 7 part, practice/test mode, resume phiên, review, làm lại câu sai.
- Làm theo đề Listening/Reading, question map, exam timer và leaderboard.
- Học nhóm (M11), xoay ngang P3/P4/P7 (M12), tải đề offline + outbox sync (M13).
- Random theo phạm vi đề, nhớ scope theo part trên thiết bị.
- Blue Study UI v1.8.x: shell 5 tab, floating dock/sidebar, auth, setup, practice, result/review, dark mode theo setting, Android update checker.
- M14 Điều hướng nâng cao đã implement: keyboard web wide + guide trong AccountSheet, swipe mobile, tab Tư liệu/Câu hỏi P3/P4/P7, continuous listening exam audio.
- v1.8.2 đã tag/release; automation ghi `latestAndroidVersion` đã có.

### 1.2 Thay đổi vừa release trong v1.8.2

- `HorizontalScrollArea` cho strip phạm vi đề: mouse wheel, mouse drag, scrollbar trên web.
- Tab Luyện tập truyền scope hiện tại vào setup sheet và đồng bộ ngược khi đổi trong sheet.
- Sắp xếp/rút gọn label phạm vi đề; bỏ dòng lặp lại khi đã chọn scope.
- Test tương ứng trong `horizontal_scroll_area_test.dart` và `setup_sheet_test.dart`.

**Quy tắc:** các thay đổi này đã đóng gói trong v1.8.2; không revert/không trộn lại khi implement M14.

---

## 2. Backlog cũ cần carry-forward

Các mục này đã tồn tại từ trước nhưng README/plan cũ chưa phản ánh đầy đủ.

| Nhóm | Còn lại | Ghi chú |
|---|---|---|
| M8 Mở rộng | `generate` sinh câu mới; thống kê charts; màn câu sai chuyên biệt | Dark mode/settings đã có trong Blue Study |
| M10 Cache/giảm request | Đo baseline Web + Android; cache `questionStats` trong phiên; cache leaderboard ngắn; giảm ghi `lastActiveAt`; verify media cache end-to-end; cân nhắc gom writes `questionStats` | Phase cache-first/content version đã làm |
| M7/Admin editor | Edit `transcriptVi`, approve từng group, preserve explanation fields khi lưu | Không làm trong M14 |
| Transcript data | Patch các transcript P3/P4 còn thiếu lượt thoại do capture boundary | Workflow `MANUAL_TRANSCRIPT_PATCHES` |
| Quality/accessibility | Audit contrast, font scale 1.3/2.0, reduced motion toàn app; kiểm tra edge-to-edge/predictive back/haptics trên Android thật | Một phần foundation đã có, cần verify hệ thống |
| Production manual | Verify Google sign-in production và Safari/PWA trên iPhone thật | Vẫn nằm trong `docs/TODO-MANUAL.md` |
| Docs sau implementation | Cập nhật `docs/DESIGN.md` và `AGENTS.md` khi keyboard/swipe/continuous audio được implement | Đã làm cùng đợt implement M14 |

---

## 3. M14 — Điều hướng nâng cao — ĐÃ IMPLEMENT

M14 gồm 3 workstream, cả 3 đã implement (commits `b7a68b5` keyboard, shell swipe, practice swipe + tabs, `ce42061` continuous listening):

1. **Keyboard navigation trên web màn hình rộng** — xong. Keymap thực tế ở `app/lib/core/input/keyboard_nav.dart`; guide trong AccountSheet (`keyboard_shortcut_guide.dart`). Khác plan nhỏ: shell wide web cũng dùng arrows/WASD đổi 5 tab chính theo yêu cầu user; narrow web giữ legacy (A–D chọn đáp án, arrows tua audio).
2. **Swipe navigation trên mobile portrait** — xong. `SwipeNavigationSurface` reusable (`app/lib/core/ui/swipe_navigation_surface.dart`): touch/stylus only, edge exclusion, không wrap, không submit. Shell narrow swipe đổi 5 tab; practice swipe content đổi group (P3/P4/P7 đổi tab), bottom nav swipe đổi group; P3/P4 có tab `Tư liệu`/`Câu hỏi` reuse pattern P7.
3. **Continuous listening exam audio** — xong. `continuous_listening.dart` controller + `ContinuousAudioEngine` abstraction; bar `continuous_listening_bar.dart` ghim dưới AppBar; playlist `ConcatenatingAudioSource` từ group bắt đầu; visible/playback index tách biệt, pill "Về câu đang phát"; hết playlist không auto-submit; persist `audioGroupIndex`/`audioPositionMs`/`audioCompleted` trong `PendingSession`, resume không autoplay; bỏ cảnh báo không-quay-lại khi continuous active; question map mở cho listening continuous.

Đã chốt khi implement: pause được phép và vẫn xếp hạng (vì không seek/nghe lại); label tab P3/P4 là `Tư liệu`; breakpoint keyboard wide là 900 px.

Còn lại của M14: **manual verification** trên web thật (autoplay fallback, slight gap giữa clips, edge swipe Safari) và Android (edge gesture conflict, offline continuous audio) — xem §8; chưa release.

---

## 4. Keyboard navigation cho web màn hình rộng

### 4.1 Cách hiểu yêu cầu

Trong plan này, “chuyển tab” được hiểu là **tab tài liệu/câu hỏi trong màn làm bài**:

- P7: `Đoạn văn` ↔ `Câu hỏi`.
- P3/P4 sau khi bổ sung tab: `Đề/Tư liệu` ↔ `Câu hỏi`.

Không dùng phím mũi tên/WASD trần để đổi 5 tab chính của shell, vì ở Home các phím lên/xuống còn vai trò scroll và các trường nhập liệu cần keyboard navigation chuẩn. Nếu muốn shortcut cho tab chính, cần một quyết định riêng (ví dụ `Ctrl+Alt+←/→` hoặc phím `[`/`]`).

### 4.2 Keymap đề xuất trong Practice/Review trên web wide

| Phím | Hành vi đề xuất |
|---|---|
| `1`, `2`, `3`, `4` | Chọn đáp án A/B/C/D cho câu chưa trả lời đầu tiên trong group |
| Numpad `1`–`4` | Giống phím số thường |
| `←` hoặc `A` | Câu/bài trước |
| `→` hoặc `D` | Câu/bài tiếp theo |
| `↑` hoặc `W` | Chuyển sang tab tài liệu (`Đề`/`Đoạn văn`) nếu có |
| `↓` hoặc `S` | Chuyển sang tab `Câu hỏi` nếu có |
| `Space` | Play/pause audio hiện tại |
| `Ctrl+←` / `Ctrl+→` | Tua audio ±5 giây khi player cho phép seek |
| `Enter` / Numpad Enter | Giống nút primary: tiếp theo/nộp/xong theo trạng thái hiện tại |

Không thêm `F`, `T`, `E` trong slice đầu. Các phím này đã từng nằm trong DESIGN nhưng chưa implement; có thể xem xét sau khi keymap mới ổn định.

### 4.3 Xung đột phải xử lý rõ

1. **A–D hiện đang chọn đáp án.** Nếu `A`/`D` dùng để điều hướng thì không thể giữ đồng thời `A` = đáp án A và `A` = lùi câu.

   **Đề xuất:** trên web wide, đáp án chỉ chọn bằng `1–4`; `A/W/S/D` dành cho điều hướng. Layout narrow giữ behavior legacy trong giai đoạn đầu để giảm regression.
2. **`←/→` hiện đang tua audio.** Trên web wide, `←/→` đổi thành chuyển câu/bài; tua audio chuyển sang `Ctrl+←/→`. Layout narrow giữ behavior legacy trong giai đoạn đầu.
3. **Text input và dialog/sheet:** không bắt phím khi focus đang ở `TextField`, report dialog, bottom sheet, menu, hoặc khi có Ctrl/Alt/Meta/Shift không đúng keymap.
4. **Slider/audio focus:** nếu slider đang focus và Flutter tự xử lý phím mũi tên, không override hành vi accessibility đó. Cần widget test hoặc manual test.
5. **Giữ phím:** slice đầu chỉ xử lý `KeyDownEvent`, không xử lý repeat để tránh nhảy nhiều câu ngoài ý muốn.
6. **Cuối group:** điều hướng bằng phím không tự submit/exit; vẫn dùng đúng logic nút primary và confirmation hiện có.

### 4.4 Scope kích hoạt

- Chỉ web (`kIsWeb`) và viewport wide `>= 900 px` ở slice đầu.
- Chỉ trong `PracticeScreen`/review khi session đã `ready`.
- Không áp dụng trong admin.
- Không áp dụng khi đang nhập liệu hoặc dialog/bottom sheet mở.
- Android desktop/keyboard ngoài không nằm trong scope slice đầu, nhưng keymap nên đủ tổng quát để mở rộng sau.

### 4.5 Implementation plan

1. Tạo keymap/mapper test được, ví dụ `app/lib/core/input/practice_keymap.dart`:
   - input: logical key, modifiers, context flags (`hasMaterialTabs`, `canSeek`, `review`, `canAdvance`);
   - output: intent (`answerA`, `previousGroup`, `nextGroup`, `materialTab`, `questionsTab`, `toggleAudio`, `seekBack`, `seekForward`, `primaryNext`).
2. Refactor `_Shortcuts` trong `practice_screen.dart` sang mapper này thay vì hard-code trực tiếp.
3. Lift/control tab state cho P7 (và P3/P4 sau này):
   - hiện `DefaultTabController` nằm trong `GroupView`, parent không điều khiển được;
   - cần controlled `TabController` hoặc callback/inherited controller;
   - behavior khi đổi group được chốt ở §9; đề xuất giữ tab hiện tại nếu group mới cũng có tabs.
4. Tách logic navigation khỏi key handler: phím chỉ gọi cùng intent với nút Trước/Tiếp, không duplicate rules.
5. Cập nhật `KeyboardHintChip` hiện có nhưng chưa dùng, hoặc xóa nếu không cần sau khi guide ở AccountSheet hoàn thiện.
6. Thêm guide nhỏ trong AccountSheet:
   - vị trí sau phần audio/giải thích hoặc trước divider cuối;
   - chỉ hiện trên web wide;
   - dạng collapsible/compact card `Phím tắt`;
   - liệt kê keymap thật sau khi chốt;
   - không đụng hidden unlock `account-name`.
7. Cập nhật docs sau implementation: DESIGN §8.3, AGENTS và README roadmap.

### 4.6 Tests cho keyboard

Widget/unit tests tối thiểu:

- `1–4` và numpad chọn đúng option theo câu chưa trả lời đầu tiên.
- `A/←` lùi, `D/→` tiến trên viewport wide.
- `W/↑` mở tab tài liệu, `S/↓` mở tab câu hỏi trong P7.
- Không điều hướng trên narrow viewport legacy.
- `Ctrl+←/→` seek audio khi `canSeek`; `←/→` không còn seek trong wide mapping.
- Không bắt phím trong `TextField`/dialog; ignore Ctrl/Alt/Meta/Shift không hợp lệ.
- Practice mode chưa trả lời hết không tiến khi `canAdvance == false`.
- Ở group cuối không auto-submit khi nhấn next ngoài điều kiện nút primary hiện có.
- Review dùng cùng navigation nhưng không chọn đáp án.

---

## 5. Swipe navigation trên mobile portrait

### 5.1 Nguyên tắc

- Swipe là shortcut, không thay thế nút/dock/question map/keyboard.
- Touch/stylus only; không nhận mouse drag trên web/desktop.
- Không wrap ở tab đầu/cuối hoặc group đầu/cuối.
- Swipe không bao giờ tự nộp bài, không tự pop khỏi review.
- Reduced motion giảm animation snapback nhưng vẫn cho gesture do user chủ động điều khiển.
- Haptic nhẹ khi commit trên Android.

Ngưỡng đề xuất ban đầu: commit khi kéo ngang ≥72 dp, hoặc fling ≥650 dp/s và quãng kéo ≥32 dp; vertical scroll vẫn thắng nếu hướng kéo nghiêng dọc. Tránh vùng sát mép khoảng 28 dp để giảm conflict với system/browser back gesture.

### 5.2 Main shell

- Chỉ mobile narrow portrait.
- Vuốt trái/phải đổi tab theo thứ tự hiện có: `Tổng quan → Làm theo đề → Luyện tập → Học nhóm → Thư viện`.
- Không wrap ở hai đầu.
- Floating dock vẫn là cách điều hướng chính; lý tưởng là badge/indicator đồng bộ với page position.
- Wide layout/sidebar không swipe bằng mouse; touchscreen laptop có thể cân nhắc sau.
- Horizontal scope chips phải ưu tiên gesture/scroll của chính nó, không kích hoạt đổi tab ngoài ý muốn.

Implementation đề xuất: `PageView` hoặc pager kiểm soát cho content mobile, nhưng phải giữ lazy mount/state retention hiện có của `IndexedStack`. Verify state/scroll từng tab trước khi chọn implementation cuối.

### 5.3 Practice/Review

Đơn vị điều hướng là **question group**, không phải từng câu lẻ.

| Part/layout mobile portrait | Swipe trong content | Swipe trên bottom nav của bài |
|---|---|---|
| P1/P2/P5/P6 | Chuyển group trước/sau | Chuyển group trước/sau |
| P3/P4 không có graphic | Chuyển group trước/sau | Chuyển group trước/sau |
| P3/P4 có graphic | Đổi tab `Đề` ↔ `Câu hỏi` | Chuyển group trước/sau |
| P7 | Đổi tab `Đoạn văn` ↔ `Câu hỏi` | Chuyển group trước/sau |
| Wide/landscape split | Không ưu tiên swipe trong 2 pane | Có thể swipe trên bottom nav; nút/keyboard là chính |
| Review | Cùng navigation, tự do hai chiều | Cùng navigation |

Quy tắc:

- Không dùng `PageView` cho practice vì `GroupView` autoplay audio khi mount; render trước group kế có thể load/play audio ngoài ý muốn.
- Dùng custom recognizer/release-based swipe: khi thả tay đủ threshold mới gọi cùng logic nút Trước/Tiếp.
- Practice mode chưa trả lời hết group thì không cho tiến; hiện feedback nhẹ.
- Ở group cuối, swipe tiến không submit; nút Nộp/Xong vẫn là hành động tường minh.
- Legacy listening exam giữ rule cũ cho tới khi continuous listening mode hoàn thành.
- Review không tự pop ở group cuối.

### 5.4 Tabs cho P3/P4

- Khi group P3/P4 có graphic, mobile portrait chuyển graphic sang tab `Đề`/`Tư liệu` và câu hỏi sang tab `Câu hỏi`.
- Audio player vẫn ghim trên cùng, không nằm trong tab.
- Wide/landscape vẫn split 2 cột như hiện tại.
- P7 giữ label hiện có (`Đoạn văn`/`Câu hỏi`) và reuse component tab.

Trade-off: user phải qua lại giữa graphic và câu hỏi, nhưng mobile hiện bị graphic chiếm nhiều chiều cao; tab giúp vùng câu hỏi lớn hơn và khớp với yêu cầu swipe.

### 5.5 Gesture conflict/priority

1. Audio seek slider thắng trong hit region của slider.
2. Ảnh đang zoom thắng; ở scale 1x thì vertical scroll vẫn ưu tiên, horizontal swipe cần test kỹ.
3. Horizontal chip strips thắng shell tab swipe.
4. `TabBarView` trong P3/P4/P7 thắng group swipe trong content.
5. Bottom sheets/dialogs không nhận shell/practice swipe.
6. System/browser back swipe ở mép ngoài không thể chặn hoàn toàn; app phải tránh vùng mép và verify trên Android gesture navigation + Safari/Chrome iOS.

### 5.6 Implementation slices cho swipe

1. `SwipeNavigationSurface` reusable: touch/stylus only, threshold/velocity/edge config, callbacks previous/next.
2. Main shell pager + state preservation + tests.
3. Practice group swipe + bottom nav swipe + tests.
4. P3/P4 tabs reuse P7 pattern + tests layout.
5. Update docs và manual verification.

---

## 6. Continuous listening exam audio

Đây là thay đổi lớn nhất và không nên làm cùng slice keyboard/swipe cơ bản.

### 6.1 UX model

Tách hai vị trí:

- `visibleGroupIndex`: group user đang nhìn/trả lời.
- `playbackGroupIndex`: group mà audio listening đang phát.

Flow:

1. Bắt đầu Listening exam → app chuẩn bị playlist audio theo đúng thứ tự đề.
2. Audio chạy liên tục qua các clip. Ban đầu UI follow audio.
3. User có thể swipe/nút/question map sang group khác; audio không dừng và không đổi thứ tự.
4. Nếu visible khác playback, hiện pill/banner: `Đang phát: câu x–y · Chạm để quay về`.
5. Tap pill quay về group đang phát và bật lại follow-audio.
6. Audio hết toàn đề → không auto-submit; hiện trạng thái đã nghe hết và cho user kiểm tra/nộp.

### 6.2 Player

- Player continuous nằm ngoài `GroupView`, ghim dưới AppBar.
- Có play/pause, label vị trí đang phát, progress tuyến tính.
- Không seek, không speed control trong exam continuous mode.
- Nếu browser chặn autoplay: hiện CTA rõ `Nhấn phát để bắt đầu Listening`.
- Embedded audio player trong từng `GroupView` phải ẩn trong continuous mode.

### 6.3 Question map

- Listening exam continuous nên có question map giống reading.
- Question map thể hiện ít nhất: câu đang xem, câu đang phát, câu đã trả lời.
- User được quay lại và sửa đáp án đến khi nộp; bỏ modal cảnh báo không-quay-lại hiện tại trong continuous mode.

### 6.4 Implementation notes

- Dùng `AudioPlayer.setAudioSources` + dynamic `addAudioSource` của just_audio; không dùng API deprecated.
- Audio preload theo `playbackGroupIndex`; image/passage preload vẫn theo `visibleGroupIndex`.
- just_audio playlist gapless trên Android/iOS/macOS nhưng web có thể có slight gap; phải verify. Nếu không chấp nhận được, cân nhắc backend pre-merge audio nguyên đề + offset metadata như một phase riêng.
- Resume cần lưu backward-compatible vào `PendingSession`: `audioGroupIndex`, `audioPositionMs`, trạng thái completed/followAudio.
- Resume không autoplay bất ngờ; hiện nút tiếp tục nghe.
- App background/interruption cần pause để user không mất đoạn audio.
- Không áp dụng cho review/practice thường trong slice đầu. Group round host/speaker cũng tách riêng vì vai trò audio khác.

### 6.5 Product decision còn mở

- Có cho pause hay không? Đề xuất có, vì đây là app tự học và điện thoại có thể bị gián đoạn.
- Leaderboard có tính phiên pause/free navigation không? Đề xuất mặc định vẫn tính nếu không cho seek/nghe lại; nếu muốn nghiêm ngặt thì flag `continuousAudioPaused`/`freeNavUsed` và loại khỏi leaderboard hoặc tách board.

---

## 7. Thứ tự implement đề xuất

| Slice | Nội dung | Commit message gợi ý | Verify gate |
|---|---|---|---|
| 1 | Keyboard keymap web wide + AccountSheet shortcut guide — **xong** (`b7a68b5`) | `Add wide-web keyboard navigation for practice` | keyboard tests pass; còn manual web regression |
| 2 | Main shell swipe mobile portrait — **xong** | `Add swipe navigation to the mobile home shell` | shell tests pass; còn Android/Safari edge manual |
| 3 | Practice group swipe + bottom nav swipe + P3/P4 tabs — **xong** | `Add swipe navigation to practice layouts` | practice/group layout tests pass; còn zoom/slider/chips manual |
| 4 | Continuous listening exam audio — **xong** (`ce42061`) | `Add continuous audio playback for listening exams` | audio controller tests pass; còn offline/web/Android manual |
| 5 | QA/docs/release — **đang làm** | `Verify navigation UX on web and Android` | analyze/test/build xong; docs đang cập nhật; manual matrix + release chưa làm |

---

## 8. Verification matrix chung

### Automated

- `cd app && flutter analyze`
- `cd app && flutter test`
- Test mới cho keymap, tab control, swipe recognizer, shell pager, continuous audio controller.
- Regression các test hiện có: exam, group layout, landscape, offline, setup sheet, horizontal scroll area.

### Web manual

- Chrome desktop wide: 1440×810, 1920×1080, 900×700.
- Narrow regression: 899×700, 390×844 mobile emulation.
- Không bắt phím trong input/dialog; browser shortcuts vẫn hoạt động khi có modifier.
- Safari iPhone/PWA: edge swipe, autoplay audio, offline, viewport rotation.
- Kiểm tra slight gap giữa audio clips trong continuous playlist.

### Android manual

- Emulator `merge_dev35` và máy thật nếu có.
- Gesture navigation/back edge không conflict nghiêm trọng.
- Haptics, reduced motion, font scale, landscape toggle.
- Offline airplane mode với continuous listening: gói đã tải phải phát không gián đoạn.
- Audio interruption/background/resume.

---

## 9. Quyết định đã chốt khi implement M14

1. **“Chuyển tab”** là tab tài liệu/câu hỏi trong practice. Ngoài plan ban đầu, user yêu cầu shell wide web cũng đổi 5 tab chính bằng arrows/WASD — đã implement ở `main_shell.dart`.
2. **Web wide bỏ A–D làm phím chọn đáp án:** `1–4` chọn đáp án, `A/W/S/D` điều hướng. Narrow web giữ legacy.
3. **Breakpoint wide cho keyboard: 900 px.**
4. **Đổi group giữ tab hiện tại** nếu group mới cũng có tabs; nếu không thì reset.
5. **Label tab P3/P4: `Tư liệu`**.
6. **Continuous listening cho pause và vẫn xếp hạng** vì không cho seek/nghe lại. Nếu sau này muốn nghiêm ngặt hơn thì thêm flag `continuousAudioPaused`/`freeNavUsed` và tách leaderboard.

---

## 10. Không nằm trong M14

- Không thêm swipe-to-delete trong offline/history/leaderboard.
- Không đổi gesture bottom sheet/fullscreen image trong slice đầu.
- Không làm continuous audio cho group round host/speaker.
- Không backend pre-merge audio nguyên đề trừ khi playlist clips không đạt trên web.
- Không đổi admin UI/theme.
- Không đổi dữ liệu Firestore/Storage ngoài metadata cần thiết nếu sau này chọn pre-merge audio.

---

*Hết plan hiện hành. Chờ user duyệt trước khi implement M14.*
