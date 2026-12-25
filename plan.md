# Plan — Port giao diện “Blue Study” vào app Flutter (app/lib)

> **Trạng thái:** Draft, **chưa sửa code** — chờ duyệt.
> **Ngày lập:** 2026-12-25
> **Nguồn chân lý thiết kế:** `design-lab/` (`styles/app.css`, `styles/auth.css`, `styles/design-pages.css`, `home.html`, `auth.html`, `setup.html`, `p1.html`, `p3.html`, `p7.html`, `result.html`, `review.html`, `style-tile.html`, `motion.html`, `scripts/app.js`, `scripts/auth.js`, `scripts/theme-init.js`, `tests/lab.spec.js`) + `docs/DESIGN.md` + `AGENTS.md`.
> **Phạm vi code:** app người học (`app/lib/main.dart`, `app/lib/core/**`, `app/lib/features/**`, `app/web/**`, `app/android/app/src/main/res/**`, `app/test/**`).
> **Không đụng:** `app/lib/main_admin.dart`, `app/lib/admin/**`, admin theme (`AppTheme.light()/dark()` giữ nguyên), `tools/**` (trừ quyết định mở ở §11), rules/index.

---

## 0. Tóm tắt điều hành

- Port **Blue Study** (light + dark) vào toàn bộ app người học: Login/Sign up, Home 5 tab, Setup, Practice P1–P7, Result/Review, Groups, Offline, Leaderboard.
- Giữ nguyên **palette Blue Study**, **Be Vietnam Pro**, quy ước đơn vị **P1/P2/P5 = “câu”, P3/P4/P6/P7 = “bài”**, motion token **140/180/240/300/760ms** + `ease-out`/`ease-soft`/`ease-spring` + reduced motion.
- Home mobile dùng **floating dock bo tròn có notch + badge tròn nổi chạy theo tab (spring)**; wide ≥ 900px dùng **sidebar 5 tab**, ẩn bottom nav.
- Home chỉ còn **Hôm nay / Tiếp tục phiên / Tuần này / Phiên gần đây**; các mục còn lại chuyển thành tab **Làm theo đề / Luyện tập / Học nhóm / Thư viện**.
- P3/P4 mobile: **audio + graphic ghim cố định phía trên**, chỉ câu hỏi + transcript scroll bên dưới; wide vẫn **split 2 cột**.
- Không phá các feature hiện có: landscape mode, offline packs/outbox, phím tắt web, resume, report, exam mode, group rounds, leaderboard ẩn danh, update checker.
- **Admin giữ nguyên màu/theme/layout** bằng cách tách theme learner khỏi `AppTheme.light()/dark()`.
- Các tính năng có trên UI design nhưng chưa có code được liệt kê riêng ở **§8** và đã gắn vào phase tương ứng.

---

## 1. Phase 0 — Audit app Flutter hiện tại & map design → code

### 1.1 Kiến trúc hiện tại (đã kiểm tra)

| Hạng mục | Hiện tại |
|---|---|
| Entrypoint learner | `app/lib/main.dart` → `ToeicApp` → `MaterialApp.router(theme: AppTheme.light(), darkTheme: AppTheme.dark())` |
| Entrypoint admin | `app/lib/main_admin.dart` → `AdminApp` → dùng chung `AppTheme.light()/dark()` |
| Theme | `app/lib/core/theme/app_theme.dart`: `AppTokens` chỉ có 4 màu (`listening`, `reading`, `correct`, `wrong`), palette cũ (`#4F46E5`, `#0D9488`, `#D97706`…), chưa có motion/component theme |
| Router | `app/lib/core/router/app_router.dart` (go_router), `_lockedRoutes` chặn `/practice/`, `/review/`, `/result`, `/leaderboard/`, `/groups`, `/offline` khi chưa `examsUnlocked` |
| State | Riverpod 3 (`NotifierProvider`, `StreamProvider`, `FutureProvider`), freezed models, SharedPreferences |
| Audio | `features/practice/audio_player_widget.dart` (`just_audio`, `LockCachingAudioSource`, `activeAudio`, `audioPending`, one-play, speed 0.75–1.25) |
| Practice | `practice_screen.dart` (AppBar compact 36dp, shortcuts, clock, report, question map, landscape toggle, exam submit bar) + `group_view.dart` (layout theo part, audio loader, speaker/host, zoom, transcript, feedback) |
| Theme mode | `AppThemeMode` có trong `UserSettings` nhưng **chưa được wire** vào `MaterialApp` |
| Session history | `users/{uid}/sessions` được ghi trong `ProgressRepository.saveSession`; client **chưa đọc** lịch sử (chỉ admin `recentSessions`) |
| Auth | `login_screen.dart`: Google + email login/create toggle; chưa validate, chưa confirm/terms, chưa quên mật khẩu, chưa 2 cột |
| Assets | Be Vietnam Pro đã bundle trong `app/assets/fonts/`; chưa có SVG icons của design-lab |

### 1.2 Map từng màn design → file/widget hiện tại

| Design lab | Flutter hiện tại | Khoảng cách chính | Phase |
|---|---|---|---|
| `style-tile.html` | `core/theme/app_theme.dart` | Thiếu token Blue Study, typography scale, radius/shadow, component themes | 1 |
| `motion.html` | chưa có | Thiếu motion tokens, reveal/shake/ring/sheet/page transition, reduced motion helper | 1 |
| `home.html` — shell 5 tab + bottom nav + sidebar | `features/home/home_screen.dart` (một `ListView` duy nhất, AppBar) | Chưa có tab/dock/sidebar; Home đang chứa cả exam/part/groups/packs | 2 (mobile) / 3 (wide) |
| `home.html` — panel Home | `_TodayCard`, `_ResumeCard`, `_PendingSyncCard` | Thiếu hero gradient + ring, weekly chart, recent sessions; chưa có “phút hôm nay” | 2 |
| `home.html` — panel Làm theo đề | `_ExamCards` + `showExamSetup` | Thiếu “Đề gần đây” (tiến độ theo đề), card tổng hợp bảng xếp hạng | 2 |
| `home.html` — panel Luyện tập | `_PartGrid` + `_pickWrongPart` | Card part thiếu tên/mô tả/progress; thiếu scope chips đầu tab; tổng số câu/bài theo part chưa có | 2 |
| `home.html` — panel Học nhóm | `features/groups/groups_screen.dart` | Đã có logic tạo/tham gia/nhóm; cần tab + card/badge “Đang mở”, restyle | 2 |
| `home.html` — panel Thư viện | `_InstalledPacksCard` + `features/offline/offline_packs_screen.dart` | Cần tab Thư viện (packs, quản lý/tải, leaderboard, cài PWA); pending sync chuyển về đây | 2 |
| `auth.html` | `features/auth/login_screen.dart` | Chưa validate/confirm/terms/eye/forgot/2 cột/Google button đúng thiết kế | 2 (mobile) / 3 (wide) |
| `setup.html` | `features/practice/setup_sheet.dart` | Logic đủ; thiếu badge/close/presets/mode cards/footer summary, đơn vị sai (`bộ`/`đoạn`), sheet chưa responsive wide | 2 / 3 |
| `p1.html` | `group_view.dart` + `audio_player_widget.dart` + `QuestionTile` | Chưa có layout 2 cột P1 wide; audio/option/feedback/transcript chưa Blue Study; placeholder P1/P2 chưa có | 2 / 3 |
| `p3.html` | `_ListeningContent`, `_ImageOnTop` | Mobile chưa có khối audio + graphic ghim tách khỏi vùng scroll đúng thiết kế; wide audio đang nằm ngoài split; thiếu full audio card | 2 / 3 |
| `p7.html` | `GroupView` tabs/`_ImageOnTop` | Mobile 1 ảnh đang `_ImageOnTop` thay vì tabs; passage/image card, tip, zoom chưa Blue Study | 2 / 3 |
| `result.html` | `features/practice/result_screen.dart` | Chưa ring/count-up, chưa 2 cột wide, chưa hero/pills/stat grid; còn giữ các nút exam/group/offline | 2 / 3 |
| `review.html` | `PracticeScreen(review: true)` | Thiếu badge “Đã nộp”, review banner, transcript mở sẵn; restyle | 2 |
| (không có HTML) Groups/Offline/Leaderboard/Exam setup/Group round | `groups_screen.dart`, `group_round_screen.dart`, `join_group_screen.dart`, `round_setup_sheet.dart`, `offline_packs_screen.dart`, `leaderboard_screen.dart`, `exam_setup.dart` | Chưa Blue Study; dùng component chung để restyle, giữ nguyên logic/chuỗi test | 2 / 3 |
| `index.html`, `lab.js`, `lab.css`, `tests/lab.spec.js` | không port | Chỉ dùng làm checklist hành vi/acceptance | — |

### 1.3 Routes hiện tại (giữ nguyên, bổ sung nhỏ)

```
/login                      LoginScreen
/                           HomeScreen (?setup=<part>, ?exam=listening|reading)
/groups                     GroupsScreen
/offline                    OfflinePacksScreen
/groups/join/:code          JoinGroupByCodeScreen
/groups/:gid                GroupDetailScreen
/groups/:gid/rounds/:rid    GroupRoundScreen
/practice/:part             PracticeScreen(part)
/review/:part               PracticeScreen(part, review: true)
/result                     ResultScreen
/leaderboard/:testId/:section LeaderboardScreen
```

Dự kiến thêm: `/history`, `/history/:sessionId` (hoặc `/result/:sessionId` — xem §11) cho “Lịch sử / Phiên gần đây”. `/groups`, `/offline` vẫn giữ để deep link và test; tab trong Home dùng chung widget.

### 1.4 Dữ liệu / provider hiện có và thiếu

| Nhu cầu UI | Hiện có | Thiếu / cần thêm |
|---|---|---|
| Hôm nay: câu đã làm, % đúng, chuỗi | `UserStats.todayStats(now)`, `currentStreak` | “phút hôm nay” (derive từ sessions `durationSec`) |
| Tuần này | `stats.streak`, `stats.today` | 7 ngày gần đây (số câu/ngày), mục tiêu tuần (mặc định 100 câu) |
| Phiên gần đây / Lịch sử | `ProgressRepository.saveSession` ghi `sessions`; có `getSession` | Hàm query `recentSessions(uid, limit)` + provider; mở lại phiên đã lưu |
| Đề gần đây | `examCatalogProvider`, sessions exam | Tiến độ/điểm gần nhất theo `testId + section` |
| Bảng xếp hạng tóm tắt | `LeaderboardRepository.mine/rankOf/top` | Provider chọn board gần nhất + rank/score |
| Tổng câu/bài mỗi part | `bankCountsProvider` (group count), `PartIndex.groupIds` | Tổng câu hỏi theo part (xem §11) |
| Offline packs | `installedOfflinePacksProvider`, `offlinePackRepositoryProvider` | Tab Thư viện dùng lại; chuyển pending sync về đây |
| Học nhóm | `myStudyGroupsProvider`, `StudyGroup.activeRoundId` | Tab dùng lại; badge “Đang mở” |
| Theme mode | `UserSettings.theme` (`system/light/dark`) | Wire vào `MaterialApp`; account sheet để đổi |

### 1.5 Test hiện có (29 file) — các file chắc chắn bị ảnh hưởng

- `app/test/widget_test.dart`: assert `AppTokens` màu cũ (`0xFF0D9488`…), text login “Đăng nhập bằng Google”, fake `AuthRepository` (sẽ thiếu method mới).
- `app/test/home_screen_test.dart`: assert Home cũ (`LÀM THEO ĐỀ`, `LISTENING`, tap `account_circle_outlined` + `account-name` 10 lần, locked notice).
- `app/test/group_layout_test.dart`: assert P1 wide “image on top”, P3 wide non-web “image on top”, P3/P4 wide web split qua `VerticalDivider`, P7 tabs/split/scroll.
- `app/test/reading_view_test.dart`: tìm `find.text('(A)')` — design mới dùng letter badge `A` (không ngoặc).
- `app/test/setup_sheet_test.dart`: text help/scope; sẽ thêm preset/summary/unit/close.
- `app/test/practice_landscape_test.dart`: tooltip `Xoay ngang` / `Tắt xoay ngang` — **phải giữ nguyên tooltip**.
- `app/test/offline_ui_test.dart`: Home đang assert `1 kết quả đang chờ đồng bộ`, `ĐỀ ĐÃ TẢI`, expand `T01 · Listening` — các mục này sẽ chuyển sang tab Thư viện.
- `app/test/exam_screen_test.dart`, `exam_setup_test.dart`, `exam_test.dart`, `exam_unlock_test.dart`: giữ logic/chuỗi, kiểm tra lại sau restyle.
- `app/test/group_detail_test.dart`, `study_group_test.dart`, `group_layout_test.dart`: giữ logic nhóm; restyle không đổi chuỗi test.
- `app/test/admin_editor_test.dart`: admin **không đổi**, phải tiếp tục pass.

---

## 2. Nguyên tắc bất biến & quy ước

### 2.1 Palette Blue Study (giữ đúng từ `design-lab/styles/app.css`)

| Token | Light | Dark |
|---|---|---|
| `bg` | `#F2F7FF` | `#081222` |
| `bgElevated` | `#F8FBFF` | `#0C182B` |
| `surface` | `#FFFFFF` | `#111F36` |
| `surface2` | `#EAF2FF` | `#1A2B48` |
| `surface3` | `#DCE9FF` | `#243A5E` |
| `border` | `#DCE7F7` | `#243B5C` |
| `borderStrong` | `#B9CFF0` | `#36557F` |
| `text` | `#10203A` | `#F2F7FF` |
| `text2` | `#4A5D7A` | `#B4C4DC` |
| `text3` | `#6E809D` | `#8397B5` |
| `textOnAccent` | `#FFFFFF` | `#081222` |
| `primary` | `#2F6BFF` | `#60A5FA` |
| `primaryStrong` | `#1D4ED8` | `#93C5FD` |
| `primarySoft` | `#EAF2FF` | `rgba(96,165,250,0.16)` |
| `primaryBorder` | `#BFD6FF` | `rgba(96,165,250,0.42)` |
| `listening` | `#1D4ED8` | `#60A5FA` |
| `listeningBright` | `#3B82F6` | `#60A5FA` |
| `listeningSoft` | `#E8F1FF` | `rgba(96,165,250,0.15)` |
| `listeningBorder` | `#C2D9FF` | `rgba(96,165,250,0.36)` |
| `reading` | `#0369A1` | `#38BDF8` |
| `readingBright` | `#38BDF8` | `#7DD3FC` |
| `readingSoft` | `#E6F6FE` | `rgba(56,189,248,0.14)` |
| `readingBorder` | `#B9E3F8` | `rgba(56,189,248,0.36)` |
| `correct` | `#15803D` | `#4ADE80` |
| `correctBright` | `#22C55E` | `#4ADE80` |
| `correctSoft` | `#E9F9EF` | `rgba(74,222,128,0.14)` |
| `correctBorder` | `#B9E6C9` | `rgba(74,222,128,0.36)` |
| `wrong` | `#B91C1C` | `#F87171` |
| `wrongBright` | `#EF4444` | `#F87171` |
| `wrongSoft` | `#FDECEC` | `rgba(248,113,113,0.14)` |
| `wrongBorder` | `#F3C1C1` | `rgba(248,113,113,0.36)` |
| `warning` | `#B45309` | `#FBBF24` |
| `heroGradient` | `135deg #2F6BFF → #3B82F6 55% → #38BDF8 120%` | `135deg #1D4ED8 → #2563EB 55% → #0EA5E9 120%` |
| `brandMarkGradient` | `140deg #60A5FA → #2F6BFF 55% → #1D4ED8 120%` | giống light |
| `streak` | text `#C2410C`, icon `#EA580C` | text `#FDBA74`, icon `#EA580C` |

- Font: **Be Vietnam Pro** (đã bundle: Regular/Medium/SemiBold/Bold/Italic).
- Typography: display 36/1.12/700; h1 28/1.2/700; h2 22/1.25/600; h3 18/1.35/600; body-lg 16/1.55; body 15/1.5; body-sm 13/1.45; caption 12/1.4; overline 11/1.2/600/0.11em uppercase; passage 16.5/1.68; số dùng `FontFeature.tabularFigures()`.
- Radius: 8 / 10 / 14 / 18 / 24 / full. Spacing: 4 / 8 / 12 / 16 / 20 / 24 / 32 / 40.
- Shadow light: `sm 0 1 2 rgba(24,58,120,.06) + 0 1 1 rgba(24,58,120,.04)`; `md 0 2 4 .05 + 0 16 34 -16 .22`; `lg 0 26 68 -28 .32`. Dark: `sm 0 1 2 rgba(0,0,0,.32)`; `md 0 2 4 .28 + 0 18 40 -20 .65`; `lg 0 28 80 -30 .8`.
- Focus ring: light `0 0 0 3px rgba(47,107,255,.28)`; dark `0 0 0 3px rgba(96,165,250,.40)`.

### 2.2 Quy ước đơn vị

```dart
// core/utils/units.dart
String unitForPart(int part) =>
    switch (part) { 3 || 4 || 6 || 7 => 'bài', _ => 'câu' };
```

- **P1/P2/P5 → “câu”; P3/P4/P6/P7 → “bài”** cho mọi số đếm đơn vị phiên: setup (“Số bài mỗi phiên”, preset “3 bài”, summary “5 bài · Luyện tập · Tất cả đề”), header practice (“Part 3 · Bài 1/5”), footer (“Bài trước / Bài tiếp theo / Bài 1/5”), progress part card (“Đã làm 8/39 bài”), resume card (“Bài 2/5”), kết quả retry (“Làm lại câu sai (3 câu)” — **câu hỏi luôn là “câu”**).
- Các chỗ đang sai cần sửa: `home_screen.dart` `_Part.unit` (`bộ`/`đoạn`), `setup_sheet.dart` `groupWord` (`bộ hội thoại/bài nói`, `đoạn`), `practice_screen.dart` title `'Bộ'` cho P3/P4/P6/P7, `_primaryNav`/footer label.
- Ngoại lệ: dải câu trong Làm theo đề / Học nhóm (DESIGN §18) vẫn dùng “câu” vì là số câu hỏi (vd “câu 1–49”).
- Kích thước bộ câu trong subtitle setup/practice: P3/P4 “3 câu mỗi bài”, P6 “4 câu mỗi bài”, P7 “2–5 câu mỗi bài” (lấy từ group questions nếu có; fallback theo part).

### 2.3 Motion token & reduced motion

| Token | Giá trị | Dùng cho |
|---|---|---|
| `micro` | 140ms | press, chip, icon |
| `fast` | 180ms | hover, chọn đáp án, border |
| `base` | 240ms | feedback, tab, chuyển câu, page transition |
| `panel` | 300ms | bottom sheet / modal |
| `score` | 760ms | vòng điểm, count-up |
| `navBadge` | 360ms | badge bottom nav |
| `reveal` | 420ms | card vào màn (stagger 42ms) |
| `easeOut` | `Cubic(0.22, 1, 0.36, 1)` | vào mượt |
| `easeSoft` | `Cubic(0.4, 0, 0.2, 1)` | màu/nền |
| `easeSpring` | `Cubic(0.34, 1.56, 0.64, 1)` | tick, badge, pop |

- Helper `AppMotion.of(context)` đọc `MediaQuery.disableAnimationsOf(context)` (và có override trong test); khi reduced motion: duration = `Duration.zero`, ring set thẳng giá trị cuối, reveal opacity 1/translate 0, shake tắt, badge nhảy tức thời, sheet/dialog/page transition không animate.
- Không dùng loop vô hạn, blur động, shadow động.

### 2.4 Admin giữ nguyên

- **Không sửa** `AppTheme.light()`, `AppTheme.dark()`, `_lightScheme`, `_darkScheme`, `AppTokens` legacy values dùng bởi admin.
- Thêm `AppTheme.learnerLight()` / `AppTheme.learnerDark()` (hoặc `BlueStudyTheme.light()/dark()`) chỉ dùng ở `main.dart`.
- `main_admin.dart` và `admin/**` không đổi; admin test + build web admin phải pass như cũ.

---

## 3. Phase 1 — Theme foundation

### 3.1 File thêm/sửa

**Thêm**
- `app/lib/core/theme/blue_study_theme.dart` — `BlueStudyTheme.light()/dark()`, `ColorScheme`, component themes, typography, shadows, gradients, `BlueStudyTokens`/mở rộng `AppTokens`.
- `app/lib/core/theme/app_motion.dart` — `AppDurations`, `AppCurves`, `AppMotion`.
- `app/lib/core/theme/app_breakpoints.dart` — `kWideBreakpoint = 900`, `kPracticeSplitBreakpoint = 840` (xem §11), `kAuthWideBreakpoint = 900`.
- `app/lib/core/ui/app_icons.dart` — `AppIcon` dùng SVG bundle (hoặc Material fallback).
- `app/lib/core/ui/buttons.dart` — `AppButton`, `AppIconButton`, `TapScale`.
- `app/lib/core/ui/surfaces.dart` — `AppCard`, `AppBadge`, `AppChip`, `AppProgressBar`, `AppAvatar`, `StreakPill`, `SectionHeader`, `EmptyState`, `AppDialog`.
- `app/lib/core/ui/inputs.dart` — `AppTextField`, `AppCheckbox`, `AppSegmented`, `AppStepper`, `AppModeCard`.
- `app/lib/core/ui/motion_widgets.dart` — `Reveal`, `StaggeredReveal`, `Shake`, `PopIn`.
- `app/lib/core/ui/app_ring.dart` — `AppRing` (760ms, count-up).
- `app/lib/core/ui/app_sheet.dart` — `showAppSheet` (mobile bottom sheet / wide centered modal).
- `app/lib/core/ui/app_splash.dart` — splash trong app khi auth đang restore (tuỳ chọn, xem §11).
- `app/assets/icons/*.svg` — tách từ `design-lab/assets/icons.svg` (google, headphones, home, target, sparkles, groups, download-cloud, book-open, flame, play, pause, flag, x, clock, grid, rotate, translate, expand, chart, list, plus, key, mail, lock, eye, eye-off, check-circle, x-circle, chevron-right/down, arrow-left/right, replay, info, volume, user…).
- `app/android/app/src/main/res/values/colors.xml` — `blue_study_bg #F2F7FF`, `blue_study_surface #FFFFFF`, `blue_study_primary #2F6BFF`.
- `app/android/app/src/main/res/values-night/colors.xml` — `blue_study_bg #081222`, `blue_study_surface #111F36`, `blue_study_primary #60A5FA`.
- `app/android/app/src/main/res/values-v31/styles.xml` — Android 12+ `windowSplashScreenBackground` light/dark.

**Sửa**
- `app/lib/core/theme/app_theme.dart` — mở rộng `AppTokens` (các field Blue Study ở §2.1; 4 field cũ giữ legacy cho admin), thêm `AppTheme.learnerLight()/learnerDark()`; `AppTheme.light()/dark()` giữ nguyên.
- `app/lib/main.dart` — dùng `learnerLight/learnerDark`; wire `themeMode` từ `appUserProvider.settings.theme`; (Phase 4 thêm SystemChrome).
- `app/pubspec.yaml` — thêm `flutter_svg` (bản stable đã publish ≥ 7 ngày) + asset `assets/icons/` (nếu duyệt phương án SVG; xem §11).
- `app/web/index.html` — `theme-color #2F6BFF`, splash bg `#F2F7FF` / dark `#081222`, bar `#2F6BFF` / `rgba(47,107,255,.15)`, reduced-motion static; (nếu thêm SVG asset thì không cần precache ở đây).
- `app/web/manifest.json` — `background_color #F2F7FF`, `theme_color #2F6BFF`.
- `app/web/service_worker.js` — bump `CACHE_NAME` khi đổi shell/assets; thêm asset icon mới vào `CORE` nếu cần offline.
- `app/android/app/src/main/res/drawable/launch_background.xml`, `drawable-v21/launch_background.xml` — dùng `@color/blue_study_bg`.
- `app/android/app/src/main/res/values/styles.xml`, `values-night/styles.xml` — `NormalTheme` background `@color/blue_study_bg`; `LaunchTheme` giữ NoTitleBar.
- `app/test/widget_test.dart` — cập nhật assert token sang learner theme; thêm test token light/dark.

### 3.2 Nội dung theme

1. **`AppTokens` mở rộng**: thêm `bg, bgElevated, surface, surface2, surface3, border, borderStrong, text, text2, text3, onAccent, primary, primaryStrong, primarySoft, primaryBorder, listeningBright, listeningSoft, listeningBorder, readingBright, readingSoft, readingBorder, correctBright, correctSoft, correctBorder, wrongBright, wrongSoft, wrongBorder, warning, heroGradient, focusColor`. `copyWith`/`lerp` cập nhật đủ field.
2. **ColorScheme learner**:
   - Light: `primary #2F6BFF`, `onPrimary #FFFFFF`, `primaryContainer #EAF2FF`, `onPrimaryContainer #1D4ED8`, `secondary #1D4ED8`, `onSecondary #FFFFFF`, `secondaryContainer #E8F1FF`, `tertiary #0369A1`, `surface #FFFFFF`, `onSurface #10203A`, `surfaceContainerLowest #F2F7FF`, `surfaceContainerLow #F8FBFF`, `surfaceContainer #EAF2FF`, `surfaceContainerHigh #DCE9FF`, `outline #B9CFF0`, `outlineVariant #DCE7F7`, `error #B91C1C`, `onError #FFFFFF`, `shadow rgba(24,58,120,.22)`.
   - Dark: tương ứng palette dark; `onPrimary #081222`; `primaryContainer rgba(96,165,250,.16)`; `secondary #60A5FA`; `tertiary #38BDF8`; `surface #111F36`; `onSurface #F2F7FF`; `surfaceContainerLowest #081222`; `surfaceContainerLow #0C182B`; `surfaceContainer #1A2B48`; `surfaceContainerHigh #243A5E`; `outline #36557F`; `outlineVariant #243B5C`; `error #F87171`; `onError #081222`.
3. **Component themes learner**:
   - `AppBarTheme`: background transparent/bg, elevation 0, scrolledUnderElevation 0, title 13.5/600, icon 20, `systemOverlayStyle` theo theme (Phase 4).
   - `CardThemeData`: surface, elevation 0, radius 18, border `border`, margin 0 (dùng `AppCard` cho shadow chính xác).
   - `InputDecorationTheme`: filled bg, border `border`, focus `primary` + focus ring, error `wrong`, radius 14, content padding, hint `text3`, label `text2`.
   - Button themes: `FilledButton`/`OutlinedButton`/`TextButton`/`IconButton` shapes/height/typography khớp `.btn`, `.btn-primary/secondary/outline/ghost/danger`, `.btn-sm`, `.btn-lg`; gradient primary dùng `AppButton`.
   - `ChipThemeData`, `SegmentedButtonThemeData`, `BottomSheetThemeData` (surface, radius 26 top, handle `borderStrong`, barrier `rgba(12,16,28,.48)`), `DialogThemeData` (surface, radius 24, title 18/700), `SnackBarThemeData` (floating, radius 14, surface2/text), `TabBarThemeData`, `SliderThemeData`, `ProgressIndicatorThemeData`, `DividerThemeData`, `TooltipThemeData`, `PopupMenuThemeData`.
4. **Typography**: `TextTheme` map từ §2.1; thêm extension `context.passageStyle`, `context.numStyle`, `context.overlineStyle`.
5. **Motion**: `app_motion.dart`; `PageTransitionsTheme` learner với `BlueStudyPageTransitionsBuilder`: mobile fade + slide ngang 18px / 240ms easeOut; wide ≥ 900 chỉ fade 240ms; reduced motion trả child ngay. GoRouter `context.push` dùng MaterialPage → tự áp dụng.
6. **Shared widgets** (hành vi chi tiết):
   - `AppButton`: variants `primary` (gradient `primary→primaryStrong`, shadow `0 10 22 -12 rgba(37,99,235,.8)`), `secondary` (primarySoft/primaryBorder/primaryStrong), `outline` (surface/borderStrong/text), `ghost` (text2), `danger` (wrongSoft/wrongBorder/wrong); sizes `sm` 36h/12px, `md` 46h/18px, `lg` 52h/16h radius; press scale 0.98 (180ms); disabled opacity .45; loading spinner.
   - `AppIconButton`: 40×40 radius 12, surface variant, danger variant, press scale .94.
   - `AppCard`: surface, border, radius 18, shadow sm, optional padding; `AppSectionHeader` (dot 7px + title 12/700/0.1em uppercase + count 11.5 text3); `AppBadge` variants listening/reading/primary/correct/wrong (26h radius full, 11.5/600); `AppChip` (34h radius full, selected primarySoft/primaryBorder/primaryStrong, sm 28h); `AppProgressBar` (6h, 5h/4h variants, colors); `AppAvatar` 38 circle primarySoft/primaryBorder/primaryStrong; `StreakPill` (34h, flame icon, màu streak); `EmptyState`.
   - `AppTextField`: label 12/600 text2, leading icon 18 text3 → primary khi focus, height 48 (auth) / 46, password eye 36, error 11.5 wrong + invalid border/ring, help 11.5 text3; `AppCheckbox` 18px radius 6, check spring 180ms, invalid border wrong; `AppSegmented` surface2 bg radius 14 padding 4, segment 38h radius 10, active surface + primaryStrong + shadow sm; `AppStepper` buttons 46 radius 14, value box bg/border radius 14, number 24/700 + unit 12 text3; `AppModeCard` 2-col card 1.5px border, selected primary + primarySoft + 3px glow, tick 20 circle primary spring, icon 34 tile, title 13.5/600, desc 11.5 text3.
   - `showAppSheet`: mobile < 900 → bottom sheet (radius 26 top, max 92dvh, handle 38×4 mobile, padding 20, footer safe-area); wide ≥ 900 → centered dialog (max 540/560, radius 26, max 88dvh/760, handle ẩn, padding 22/24). Animation 300ms easeOut slide+fade; reduced motion instant; `MediaQuery.viewInsets` đẩy sheet khi bàn phím mở; `isScrollControlled`.
   - `AppRing`: `CustomPaint` track/value; 760ms `easeOutCubic` (`1-(1-t)^3`), count-up label; reduced motion set final; sizes 86/112/140; stroke 7/9; colors: hero white on translucent track, result `correctBright` (≥80%), `readingBright` (≥50%), `wrongBright` (<50%) — chờ chốt ngưỡng §11.
   - `Reveal` (opacity 0→1, translateY 10→0, 420ms easeOut, delay `i*42ms`, chạy 1 lần khi mount/tab đổi, reduced → hiển thị ngay); `Shake` (360ms easeSoft, translateX 0/-4/4/-3/2, tắt reduced); `PopIn` (360ms easeSpring scale .72→1).
7. **Splash**:
   - Web: cập nhật màu/CSS trong `web/index.html`, manifest; giữ `#splash` loader, font system fallback, reduced-motion bar tĩnh.
   - Android: màu light/dark + `launch_background` + `values-v31` splash bg; `NormalTheme` window background.
   - In-app: `AppSplash` (brand mark + bar) hiển thị khi `authStateProvider.isLoading` (nếu duyệt), reduced motion tĩnh.
8. **Admin**: `AppTheme.light()/dark()` không đổi; kiểm tra `admin_editor_test.dart` + build web admin ở Phase 5.

### 3.3 Verify Phase 1

- `cd app && flutter analyze && flutter test test/widget_test.dart` (sau khi cập nhật test token).
- Test mới `blue_study_theme_test.dart`: assert đủ token light/dark (primary/bg/surface/text/listening/reading/correct/wrong…), ColorScheme, font family, motion durations/curves, reduced motion trả 0.
- `flutter test test/admin_editor_test.dart` pass; `flutter build web -t lib/main_admin.dart -o build/web_admin` build được (chưa deploy).
- `flutter build web --no-web-resources-cdn` build được; mở `firebase serve --only hosting:app --port 5055` xem splash màu mới (light/dark), manifest.
- Android: `flutter run -d emulator-5554` xem launch background sáng/tối (chưa cần UI mới).

---

## 4. Phase 2 — Web mobile (thứ tự làm)

Thứ tự bắt buộc: **2.1 Home shell + bottom nav + tabs → 2.2 Auth → 2.3 Setup → 2.4 Practice → 2.5 Result/Review → 2.6 Groups/Offline/Leaderboard/Exam setup/Group round**.

### 2.1 Home shell: 5 tab + floating bottom nav + nội dung từng tab

**File thêm**
- `app/lib/features/home/home_providers.dart` — `recentSessionsProvider`, `weekActivityProvider`, `recentExamsProvider`, `leaderboardSummaryProvider`, `partQuestionTotalsProvider` (hoặc `partProgressTotalsProvider`).
- `app/lib/features/home/widgets/home_header.dart`
- `app/lib/features/home/widgets/today_hero.dart`
- `app/lib/features/home/widgets/resume_card.dart`
- `app/lib/features/home/widgets/weekly_card.dart`
- `app/lib/features/home/widgets/recent_sessions_card.dart`
- `app/lib/features/home/widgets/exam_tab.dart`
- `app/lib/features/home/widgets/practice_tab.dart`
- `app/lib/features/home/widgets/groups_tab.dart`
- `app/lib/features/home/widgets/library_tab.dart`
- `app/lib/features/home/widgets/account_sheet.dart`
- `app/lib/features/home/widgets/legal_sheet.dart`
- `app/lib/features/home/session_history_screen.dart`
- `app/lib/features/home/session_detail_screen.dart` (hoặc `session_result_screen.dart`)
- `app/lib/core/ui/app_bottom_nav.dart`
- `app/lib/core/ui/app_sidebar.dart`
- `app/lib/core/utils/date_format.dart` — format “Thứ tư · 24/12”, “Hôm nay · 08:42”, “Hôm qua · 12:10”, `mm:ss`.
- `app/lib/core/utils/units.dart` — `unitForPart`, `groupSizeLabel`.
- `app/lib/features/leaderboard/leaderboard_providers.dart` — provider dùng chung cho summary card.
- `app/lib/features/leaderboard/widgets/leaderboard_summary_card.dart` (hoặc trong home widgets).

**File sửa**
- `app/lib/features/home/home_screen.dart` — rewrite thành shell: tab state (`HomeTab { home, exam, practice, groups, library }`), `IndexedStack`, header, bottom nav/sidebar, `?tab=`, `?setup=`, `?exam=`, account sheet, update checker, locked notice, giữ 10-tap unlock.
- `app/lib/core/firebase/progress_repository.dart` — thêm `recentSessions(uid, {limit = 50})` query `users/{uid}/sessions` orderBy `finishedAt` desc limit 50 (single-field index tự động; fallback cache/offline).
- `app/lib/core/firebase/leaderboard_repository.dart` — thêm helper nếu cần (`myRank(board, uid)` gộp mine + rankOf).
- `app/lib/core/firebase/providers.dart` — export provider mới (nếu đặt tại đây).
- `app/lib/core/router/app_router.dart` — thêm `/history`, `/history/:sessionId`; thêm `/history` vào `_lockedRoutes`; giữ redirect `/login`.
- `app/lib/features/groups/groups_screen.dart` — tách `GroupsTab` (list + create/join + tip) để Home tab và `GroupsScreen` dùng chung; giữ route `/groups`.
- `app/lib/features/offline/offline_packs_screen.dart` — giữ nguyên screen cho `/offline`; có thể tách `InstalledPacksList` dùng chung với Library tab.
- `app/lib/features/practice/session_controller.dart` — thêm `loadFinished(PracticeSession, List<QuestionGroup>)` (nếu làm history review) — xem §8.
- `app/lib/features/exam/exam_setup.dart` — thêm optional `initialTestId` cho “Đề gần đây” (nếu cần).
- `app/test/home_screen_test.dart`, `app/test/offline_ui_test.dart` — cập nhật theo tab mới.

**Hành vi chi tiết**
1. **Tab state & URL**: `HomeTab` 5 giá trị; `?tab=exam|practice|groups|library`; đổi tab cập nhật query (web reload giữ tab), scroll về đầu, chạy lại `Reveal` stagger; `IndexedStack` giữ scroll từng tab; back Android từ tab khác về Home (Phase 4 `PopScope`, có thể làm sớm).
2. **Header**: sticky, blur 14 + bg 88%, border-bottom 55%; trái: brand mark 36 (mobile) + overline ngày + h1 “Chào <tên>”; phải: `StreakPill` + avatar 38 (tap mở `AccountSheet`); title/overline đổi theo tab: Home (“Chào Minh”, “Thứ tư · 24/12”), Làm theo đề (“Làm theo đề”, “Thi thử full section”), Luyện tập (“Luyện tập”, “Luyện theo từng Part”), Học nhóm (“Học nhóm”, “N nhóm đang học”), Thư viện (“Thư viện”, “Đề tải về & tiện ích”).
3. **AccountSheet**: bottom sheet (mobile) / modal (wide) gồm: avatar + tên + email (key `account-name`, **giữ 10-tap unlock** trong 2s mỗi tap), streak; mục Theme (Hệ thống/Sáng/Tối) ghi `settings.theme`; Explanation language VI/EN; “Cài lên màn hình chính” (web); “Tải APK Android” (web); “Điều khoản sử dụng” / “Chính sách bảo mật” mở `LegalSheet`; “Đăng xuất”. Khi locked: vẫn mở được AccountSheet để unlock.
4. **Bottom nav (mobile < 900)**:
   - `bottom-nav` padding `24px 12px (8 + safeAreaBottom)`, nền transparent; dock height 64, radius 24, surface, border, shadow md, 5 item bằng nhau.
   - Item: icon 21 + label 10 (selected 700, pop 260ms), selected ẩn icon gốc (opacity 0, scale .6), label ellipsis; semantics `tab`, `selected`; vùng chạm ≥ 48.
   - Badge 46×46, top -21, vòng tròn surface, border 3 `primary`, shadow `0 8 18 -6 rgba(47,107,255,.5) + 0 2 6 rgba(24,58,120,.1)`; icon `primaryStrong` 22, opacity 0→1 + scale .55/rotate -18° → 1/0° (opacity 160ms easeSoft, transform 260ms easeSpring); halo tròn `bg` inset -11 tạo **notch cutout** trên dock (dùng `CustomClipper`/`CustomPainter` cắt notch hoặc halo `bg` + vẽ lại border; đảm bảo không clip badge).
   - Vị trí badge: x = center của item − 23; lần đầu đặt không animate; đổi tab animate 360ms `easeSpring`; resize/font load đặt lại không animate; reduced motion nhảy tức thời.
   - Không hiển thị bottom nav trên wide ≥ 900.
5. **Sidebar (wide ≥ 900 — làm Phase 3, dựng sẵn widget Phase 2)**:
   - Rộng 236 (≥1500: 256), `bgElevated`, border-right, padding 22/16/18, scroll nếu thấp.
   - Brand mark 36 + “TOEIC Practice” / “Blue Study”; section label “Học tập” (Tổng quan, Làm theo đề, Luyện tập, Học nhóm) + “Thư viện” (Thư viện + count packs); active `primarySoft`/`primaryStrong`; hover `surface2`.
   - Footer: user card (avatar, tên, “Chuỗi N ngày”, chevron; tap mở AccountSheet) + version “TOEIC Practice v<x.y.z>” (lấy `package_info_plus`, fallback `1.7.1`); ẩn bottom nav.
6. **Tab Home** — chỉ 4 mục:
   - `TodayHero`: card gradient hero, radius 24, padding 18 (wide 22/24), decorative radial circle trắng 22%; trái: overline “Hôm nay” trắng 82%, big “19 câu đã làm” (28/34px, small 14/500), stats chips (check “26% đúng”, clock “12 phút”, flame “5 ngày” — màu flame `#EA580C`/trắng); phải: `AppRing` 86 (wide 112) màu trắng, label “26%” + “đúng”; empty state khi 0 câu: “0 câu đã làm” + “Bắt đầu luyện hôm nay” (không vỡ layout).
   - `ResumeCard`: nếu `pendingSessionProvider` có dữ liệu: icon play tile 40, title `Tiếp tục Part 3 · Bài 2/5` (dùng `unitForPart`), meta `Luyện tập · 3/12 câu đã trả lời`; nút “Tiếp tục” (secondary sm) + “Bỏ” (ghost, giữ confirm nếu cần); giữ logic `resume()` + push `/practice/part` hiện tại; ẩn nếu không có phiên.
   - `WeeklyCard`: surface card padding 16 radius 18; head: overline “Tuần này”, title “5/7 ngày học”, badge primary “42 câu”; 7 cột bars (T2…CN hoặc 7 ngày gần nhất — chốt §11) track 64h surface2 radius 8, fill listeningBright opacity .72 (hôm nay primary opacity 1), value trên bar, day dưới; foot “Mục tiêu tuần 42/100 câu” + “42%”; progress bar; dữ liệu từ `weekActivityProvider` (query sessions 50 gần nhất, fallback 0 khi offline/lỗi; overlay pending results nếu được).
   - `RecentSessionsCard`: section head “Phiên gần đây” + “Lịch sử” (tap `/history`); list-card surface/border radius 18: tối đa 5 rows: leading tile 34 (P3 listening / P5 reading), title “Part 3 · Luyện tập” / “Đề H01 · Listening” / “Bài nhóm · …”, meta “Hôm nay · 08:42 · 12/15 câu”, trailing badge % (correct/reading/wrong) + chevron; tap row → `/history/:sessionId`; empty state “Chưa có phiên nào — bắt đầu một phiên luyện tập.”; loading skeleton; lỗi ẩn/empty.
   - **Không còn** trên Home: exam cards, part grids, groups card, installed packs card, wrong button, pending sync card (chuyển sang tab tương ứng). Pending sync card → tab Thư viện (giữ feature; xem §11).
7. **Tab Làm theo đề**:
   - Intro “Thi thử full section” + mô tả.
   - 2 exam card lớn (grid 2 cột ≥ 560/900, mobile 1 cột): Listening (icon headphones, “Làm đề Listening”, “P1–P4 · 100 câu · nghe 1 lần”), Reading (book-open, “Làm đề Reading”, “P5–P7 · 100 câu · 75 phút”); tap `showExamSetup(context, section)`; giữ unlock gate.
   - Section “Đề gần đây” + count “H01–H10” (từ `examCatalogProvider`): list rows từ `recentExamsProvider` (kết hợp catalog + session exam gần nhất + offline packs): leading H01 listening/reading, title “H01 · Listening”, meta “100 câu · nghe 1 lần · chưa làm / đã làm 72% / đã tải offline”, trailing badge “Mới” / “72%” / “Sẵn sàng”; tap mở `showExamSetup(context, section, initialTestId: testId)` (hoặc start trực tiếp nếu đủ câu & offline — chốt §11; mặc định mở sheet preselect để giữ confirm thiếu câu).
   - Leaderboard summary card: icon chart, title “Bảng xếp hạng”, meta “H01 Listening · hạng #12 · 860 điểm” (từ `leaderboardSummaryProvider`: board của phiên exam rankable gần nhất; nếu chưa có → “Làm đề để lên bảng xếp hạng” mở exam setup); tap → `/leaderboard/:testId/:section`.
8. **Tab Luyện tập**:
   - Intro “Luyện theo Part” + mô tả.
   - Scope chips row (horizontal scroll): “Tất cả đề” + test labels (từ `partScopeTestsProvider`/`examCatalog`); state `practiceTabScopeProvider` (mặc định rỗng = tất cả); chọn chip → dùng làm scope khởi tạo cho `showSessionSetup` lần kế tiếp (và setup vẫn ghi `ScopeStore` như cũ; không phá restore scope đã lưu — xem §11).
   - Section Listening (dot + title listening + “4 part”) grid 2 cột: P1–P4; section Reading (dot + title reading + “3 part”): P5, P6, P7 (P7 span 2 cột).
   - Part card: badge Pn 32 (listeningSoft/listening hoặc readingSoft/reading), percent accuracy 13/700, name 13.5/600, desc 11.5 text3, foot progress 5h + label “Đã làm X/Y <unit>” + percent; tap `showSessionSetup(part)`; dữ liệu `PartStats` + `partQuestionTotalsProvider` (fallback nếu thiếu tổng: chỉ hiện “Đã làm X <unit>”).
   - Wrong card “Ôn câu sai”: tile replay, title, meta “N câu đã làm sai · làm đúng sẽ được gỡ”, chevron; tap mở bottom sheet chọn part có câu sai (logic `_pickWrongPart`) rồi `showSessionSetup(part, source: wrong)`; ẩn/disable nếu 0 câu sai.
9. **Tab Học nhóm**:
   - Intro “Nhóm của bạn” + mô tả.
   - `GroupsTab`: list group cards (tile groups primarySoft, title, meta “N thành viên · Bài nhóm đang mở / Chưa có bài mới”, badge “Đang mở” nếu `activeRoundId != null`, chevron; tile đổi readingSoft/reading cho nhóm reading nếu muốn — theo design card 2); tap `/groups/:gid`; empty state “Học cùng nhau vui hơn” + 2 nút; buttons “Tạo nhóm” (primary + plus) và “Tham gia bằng mã” (secondary + key) dùng lại `_createGroup`/`_joinGroup`; tip card “Mời bạn bè bằng mã 6 ký tự…”.
   - Giữ `GroupsScreen` route `/groups` (dùng `GroupsTab` + AppBar/FAB) để deep link/test cũ không vỡ; group detail/round/join giữ nguyên logic, restyle Phase 2.6.
10. **Tab Thư viện**:
    - Intro “Đề tải về & tiện ích” + mô tả.
    - Section “Đề đã tải” + count “N gói · X MB”; list-card các pack đã tải: leading H01 listening/reading, title “H01 · Listening”, meta “20.9 MB · audio + ảnh P1” / “48.1 MB · passage P7 + ảnh”, progress 100%, badge “Sẵn sàng” correct; tap pack → startExam offline + push `/practice/<part>` (giữ logic `_InstalledPacksCard`); empty state “Chưa tải đề nào”.
    - Buttons grid 2 cột: “Quản lý đề tải” (secondary, download-cloud) → `/offline`; “Tải đề mới” (outline, download) → `/offline`.
    - `PendingSyncCard` (nếu có pending results): “N kết quả đang chờ đồng bộ” + “Đồng bộ ngay” (giữ logic `_syncPendingResults`).
    - Section “Bảng xếp hạng” + summary card (dùng chung `LeaderboardSummaryCard`).
    - Tip card PWA: “Cài TOEIC Practice lên màn hình chính…” + nút “Cài lên màn hình chính” (web) mở `showInstallGuide`; Android hiển thị hướng dẫn/APK nếu phù hợp.
11. **Locked gate**: nếu `!examsUnlocked`, mọi tab nội dung hiển thị `_LockedNotice` (giữ “Chưa có dữ liệu” / “Dữ liệu đang được nhập — quay lại sau nhé.”); AccountSheet vẫn mở được để 10-tap unlock; sau unlock Home rebuild hiện nội dung (giữ test hành vi unlock, cập nhật cách tap).
12. **Pending session/exam query**: `/?setup=part` → chọn tab Home + mở setup sheet sau frame; `/?exam=section` → chọn tab Làm theo đề + mở exam setup nếu unlocked (giữ logic cũ); `Result “Phiên mới”` điều hướng về đúng query này.

### 2.2 Auth (Login + Sign up)

**File thêm**
- `app/lib/features/auth/auth_validators.dart` — validate email/password/confirm/terms (pure, test được).
- `app/lib/features/auth/widgets/auth_brand_panel.dart` — panel trái wide.
- `app/lib/features/auth/widgets/auth_legal_sheet.dart` (hoặc dùng chung `legal_sheet.dart` ở home).

**File sửa**
- `app/lib/features/auth/login_screen.dart` — rewrite responsive (giữ tên class `LoginScreen` để router/test hiện tại không đổi import; có thể thêm `AuthScreen` alias).
- `app/lib/core/firebase/auth_repository.dart` — thêm `Future<void> sendPasswordResetEmail(String email)`; optional `Future<void> sendEmailVerification()` sau create.
- `app/lib/core/router/app_router.dart` — hỗ trợ `/login?mode=signup` (hoặc internal state; chốt §11); không chặn legal sheet (dùng modal, không thêm route).
- `app/test/widget_test.dart` — cập nhật text/fake repo.

**Layout & hành vi**
- Mobile < 900: `auth-app` bg; `auth-main` padding 22/18/36 + radial primarySoft top; card max 440, surface, border, radius 26, padding 24/20/22, shadow md; head: mobile brand (mark 30 + “TOEIC Practice”), illustration 76 circle primarySoft + dashed ring, h1 26 primaryStrong, sub 12.5 text3; fields 48h bg/border radius 14, leading mail/lock, eye 36; lỗi 11.5 wrong; status box primarySoft/correctSoft/wrongSoft; submit 50h radius 15 gradient; divider “hoặc”; Google button 48h outline (icon Google SVG); switch link; legal 10.5 text3.
- Wide ≥ 900: grid `0.95fr / 1.05fr`; trái brand panel gradient 150deg + 2 vòng tròn trắng mờ, brand top, overline “Blue Study”, h2 clamp 28–42/1.12/700, p 14/1.55 trắng 84%, 3 feature cards (Luyện đủ 7 Part / Thi thử full section / Học offline) với icon tile 34, footer © 2026; phải `auth-main` center padding 32, card max 460 padding 34/32/28 radius 28; ẩn mobile brand/illustration; head canh trái, h1 30.
- Mode login/signup: tiêu đề “Đăng nhập”/“Tạo tài khoản”; sub tương ứng; chuyển mode clear lỗi/status, focus input đầu; cập nhật document title (web) nếu được; nút switch “Chưa có tài khoản? Đăng ký ngay” ↔ “Đã có tài khoản? Đăng nhập”.
- Validate đúng message design:
  - Email rỗng: “Vui lòng nhập email.”; sai định dạng: “Email chưa đúng định dạng.”
  - Password < 6: “Mật khẩu cần ít nhất 6 ký tự.”
  - Confirm khác password: “Mật khẩu nhập lại chưa khớp.”
  - Terms chưa tick: “Vui lòng đồng ý với điều khoản để tiếp tục.”
  - Status tổng: “Vui lòng kiểm tra lại các trường còn thiếu.”
  - Clear lỗi/status khi nhập lại.
- Hiện/ẩn mật khẩu cho từng field (eye/eye-off, aria label, giữ focus).
- Quên mật khẩu: mở dialog/sheet nhập email (prefill nếu hợp lệ) → gọi `sendPasswordResetEmail`; validate email; trạng thái thành công/lỗi; chưa có email → lỗi “Vui lòng nhập email.”.
- Signup: gọi `createUserWithEmailAndPassword`; optional gửi email xác minh (`sendEmailVerification`, không chặn đăng nhập); terms bắt buộc; link Điều khoản/Chính sách mở `LegalSheet` (nội dung placeholder chờ duyệt — §11).
- Google: `signInWithGoogle` (web popup, Android plugin); busy state; map lỗi FirebaseAuthException sang tiếng Việt (`user-not-found`, `wrong-password`, `invalid-credential`, `invalid-email`, `email-already-in-use`, `weak-password`, `network-request-failed`, `too-many-requests`, `popup-closed-by-user`, `operation-not-allowed`), fallback message gốc.
- Busy: disable submit + loading; status box; SafeArea + scroll + `viewInsets`; autofill hints; `TextInputAction.next/done`; Enter submit.
- Giữ redirect `from` của router sau khi login thành công.

### 2.3 Setup (bottom sheet / wide modal)

**File sửa**
- `app/lib/features/practice/setup_sheet.dart` — dùng `showAppSheet`, widget Blue Study, sửa đơn vị, thêm preset/close/summary/mode card; giữ nguyên signature `showSessionSetup(context, part, {source})` và `partScopeTestsProvider`.
- `app/lib/features/practice/widgets/setup_controls.dart` (optional) — stepper/mode card nếu tách.
- `app/test/setup_sheet_test.dart` — cập nhật text/unit nếu cần; giữ test scope restore.

**UI & logic**
- Header: title “Luyện Part N” (hoặc “Thi thử Part N” theo mode? giữ “Luyện Part N” như design), badge `P N` (listening/reading), subtitle “Conversations · 3 câu mỗi bài” (lấy tên part + số câu/group); nút close icon 40.
- Số lượng: label “Số <unit> mỗi phiên” + hint “Tối đa 50”; stepper − / value 24 + unit / +; preset chips `3 / 5 / 10 / 20 <unit>` (selected sync, tap set count, kẹp 1..50); count min 1 max 50.
- Nguồn câu hỏi: segmented “Câu mới / Trộn / Câu sai (N)”; disable “Câu sai” khi N=0; help text động (giữ nội dung hiện có + scope-aware); `SessionSource` values giữ nguyên.
- Phạm vi đề: label + hint summary; horizontal chips “Tất cả đề” + test short labels (tooltip full title); multi-select logic hiện có (chọn test bỏ “Tất cả đề”; bỏ hết tự về “Tất cả đề”); help “Chỉ rút câu từ: …” / “Rút câu từ tất cả đề có Part N.”; giữ `ScopeStore.load/save`, lọc stale, `_touched`; thêm loading/error gọn; nhận scope khởi tạo từ Practice tab nếu có (chốt §11).
- Chế độ: 2 `AppModeCard` (Luyện tập / Thi thử) icon book-open/clock, title, desc; help dưới động (practice: “Biết đáp án ngay sau mỗi câu, nghe lại thoải mái.”; test listening: “Không xem đáp án đến khi nộp bài, audio nghe 1 lần.”; test reading: “Không xem đáp án đến khi nộp bài, được quay lại sửa đáp án.”).
- Footer: summary “N <unit> · Luyện tập/Thi thử · Tất cả đề / H01, H02”; nút primary lg full “Bắt đầu” (icon play); giữ `start(...)`, `context.pop()`, `context.push('/practice/part')`.
- Mobile: bottom sheet max 92dvh, handle, body scroll, footer cố định + safe area; Wide ≥ 900: modal giữa max 540, radius 26, handle ẩn, padding 22/24, max 88dvh/760.

### 2.4 Practice P1–P7 (+ Review shell)

**File thêm**
- `app/lib/features/practice/widgets/practice_topbar.dart`
- `app/lib/features/practice/widgets/practice_footer.dart`
- `app/lib/features/practice/widgets/question_card.dart` — `QuestionCard`, `AnswerOption`, `FeedbackBox`, `ExplainPanel`.
- `app/lib/features/practice/widgets/transcript_card.dart`
- `app/lib/features/practice/widgets/media_card.dart` — `MediaCard`, `GroupImage`, `ImageViewer` (full-screen zoom), `ZoomableImage`.
- `app/lib/features/practice/widgets/question_map_sheet.dart`
- `app/lib/features/practice/widgets/practice_skeleton.dart` (optional loading).

**File sửa**
- `app/lib/features/practice/practice_screen.dart` — dùng topbar/footer mới; giữ toàn bộ logic shortcuts, clock, report, question map, landscape toggle, exam submit bar, make-exam banner, host/speaker controls, quit/submit confirm, switch exam.
- `app/lib/features/practice/group_view.dart` — refactor layout theo part (P1/P2/P3/P4/P5/P6/P7), pinned media P3/P4, P7 tabs, split wide, transcript card, zoom; giữ public API (`GroupView` props) và các widget `QuestionTile`, `OptionButton`, `FeedbackLine`, `BlankChip`, `GroupImage`, `optionLetters` để test/import cũ không vỡ (có thể re-export từ widgets).
- `app/lib/features/practice/audio_player_widget.dart` — restyle full/compact, giữ nguyên logic/streams/tooltips/activeAudio/audioPending.
- `app/lib/features/practice/passage_widgets.dart` — restyle `PassageCard`, `BlankText`; giữ `parseBlanks` và API.
- `app/lib/features/practice/landscape_mode.dart` — giữ nguyên logic; chỉ kiểm tra breakpoint/tooltip.
- `app/lib/features/practice/session_controller.dart` — chỉ thêm nếu làm history/review (mục 8); không đổi hành vi start/answer/finish.
- `app/test/reading_view_test.dart`, `group_layout_test.dart`, `practice_landscape_test.dart`, `exam_screen_test.dart` — cập nhật finder/layout expectation.

**Chi tiết UI & layout**
1. **Topbar** (`PracticeTopbar`):
   - Cao ~44–52dp (compact < 480dp: icon 34, timer 28, ẩn subtitle, title 13); nền bg 90% + blur 14, border-bottom 55%, safe area top.
   - Trái: close icon (review: “Đóng”, practice: “Thoát” → confirm quit như cũ).
   - Title: `Part N · <Câu|Bài> i/total` (dùng `unitForPart`); review prefix “Xem lại · ”; exam prefix `examLabel · ` (vd “H01 · Listening · ”); subtitle: part name + group size (“Conversations · 3 câu mỗi bài” / “Photographs · Nghe mô tả ảnh” / “Reading · 2 câu mỗi bài”); ellipsis.
   - Phải: `TimerPill` (icon clock/hourglass + mm:ss, tabular; warn khi remaining ≤ 5 phút hoặc quá giờ: wrongSoft/wrongBorder/wrong; giữ tooltip); question map icon (practice/review/reading exam/speaker/host — không hiện trong listening exam test mode để tránh vi phạm không quay lại); speaker/host controls giữ nguyên icon + tooltip; landscape toggle (P3/P4/P7, ẩn web ≥840 — tooltip `Xoay ngang`/`Tắt xoay ngang`); report flag (`Báo lỗi câu hỏi`); review badge “Đã nộp” (primary).
   - Progress 3px dưới topbar: accent listeningBright/readingBright; exam dùng answers/total; bo góc phải.
2. **Footer** (`PracticeFooter`):
   - Fixed bottom, safe area, bg 90% + blur 14, border-top 65%, padding 9/14/(10+safe).
   - Trái: ghost “Câu trước”/“Bài trước” + arrow-left (disabled khi không back; logic `_showBackNav/_canGoBack` giữ nguyên).
   - Giữa: caption `i/total` (tabular); exam có nút “Nộp” (outline compact) khi chưa phải group cuối; speaker/host controls giữ.
   - Phải: primary “Câu tiếp theo”/“Bài tiếp theo”/“Tiếp theo”/“Tiếp ngay”/“Nộp bài”/“Kết thúc”/“Xong” (theo logic `_primaryNav`), disabled khi `canAdvance` false; min-width 112.
   - Landscape phone thấp: giảm padding/height, có thể dùng compact audio.
3. **Question card & option**:
   - Card surface, border, radius 18, shadow sm, padding 14, gap 10; answered border pha primary nhẹ.
   - Header: q-no pill 30×26 radius 8 surface2/text2/11.5 bold; q-text 14/1.5/500; P5 dùng `BlankText` inline; P1/P2 prompt rỗng → “Câu N” / prompt chuẩn (giữ).
   - Option: min-height 46 (mobile dùng ≥48 vùng chạm), padding 8/10, radius 13, bg bg, border 1.5 border; hover/selected primary; letter badge 28×28 radius 9 surface/border/text2 bold — hiển thị `A` (không ngoặc); text 13/1.4; P1/P2 chưa trả lời: placeholder “Nghe và chọn” italic text3; đã trả lời: hiện text phương án (nếu có).
   - Trạng thái: selected (primarySoft, border primary, letter primary nền trắng); correct (correctSoft/correct, letter correct, icon check-circle); wrong (wrongSoft/wrong, letter wrong, icon x-circle; **shake 360ms** một lần, tắt reduced); dimmed opacity .55; disabled; semantics `button`, `selected`.
   - FeedbackBox: surface bg (correctSoft/wrongSoft), border, radius 12, padding 10/11; icon 18 + text 12.5/600 (“Chính xác!” / “Sai — đáp án là (B)” / “Chưa trả lời — đáp án là (B)”); link “Giải thích” (chevron xoay 180°, 180ms); fade-slide 240ms.
   - ExplainPanel: “Vì sao?” overline 10.5/700/0.08em text3; nội dung 12.5/1.55 text2; toggle VI/EN nhỏ (surface2, 26h); fallback ngôn ngữ + ghi chú; vocab chips; lưu `explanationLang` như hiện tại; giữ hành vi chỉ hiện khi đã reveal; không đổi logic reviewed-gate hiện có (ghi chú ở §12).
4. **TranscriptCard**:
   - Card surface/border/radius 18/shadow sm; toggle row: tile 34 translate, title “Transcript” 13/600, sub 11 text3 (“EN / VI · mở sau khi trả lời” / “EN / VI · có thể gợi ý đáp án các câu còn lại” / “EN / VI · đã mở”), chevron xoay.
   - Body border-top, padding 11/13/13; tools: overline “Nội dung audio”/“Hội thoại” + VI/EN toggle (surface2, 26h); text 12.5/1.6 text2; speaker bold min-width 42; bản dịch (nếu có) hiển thị dòng phụ 11.5 text3 (hoặc toggle EN/VI — giữ toggle như hiện tại).
   - Unlock: practice hiện card khi group đã trả lời (hoặc theo DESIGN §8.5 sau câu đầu + confirm spoiler — chốt §11); test mode chỉ trong review; review mở sẵn body.
5. **MediaCard & zoom**:
   - Card radius 18, border, shadow sm; image contain, bg trắng (dark `#E8EEF8`), max-height 340 (P3 mobile 210); zoom button 34×34 radius 10 rgba(15,20,32,.72) + icon expand, bottom 44/right 10; caption row 11 text3 “Graphic · Câu 65–67” / “Passage 1 · Email” + “Chạm để phóng to”.
   - Tap ảnh/nút zoom → `ImageViewer` full-screen (nền đen, `InteractiveViewer` min 1 max 4, nút đóng, caption); vẫn giữ pinch-zoom inline (không chặn scroll khi chưa zoom — giữ `_PinchScaleGestureRecognizer` hiện tại).
6. **Audio player**:
   - Full card: surface, border, radius 16, shadow sm, padding 9/11; play 40 circle primary/primaryStrong, icon 18 trắng; track 5px surface2, fill gradient primary→readingBright; meta 10.5 text3 tabular (time / duration + mô tả “Nghe và chọn đáp án”/“Conversation · 2 người nói”/“Nghe lại tự do”); speed button 11/600 bg bg border radius 8 + chevron (menu 0.75/1.0/1.25).
   - One-play: text “Nghe 1 lần — tập trung nhé” / “Đã nghe xong”; disable play sau khi xong; ẩn seek/speed.
   - Compact variant giữ cho landscape thấp/host nếu cần; giữ `activeAudio`, `audioPending`, `LockCachingAudioSource`, autoplay fallback tooltip, `onCompleted`.
7. **Layout theo part** (breakpoint: mobile < 840/900; wide web ≥ 840 split cho P3/P4/P7; P1 wide ≥ 900; landscapeMode phone → split):
   - **P1**:
     - Mobile: scroll: audio card → media card ảnh → question card → transcript; footer fixed.
     - Wide (web ≥ 900): `p1-wide` 2 cột `1.15fr / 0.85fr`, gap 22: trái audio + image; phải question + transcript; footer fixed dưới cùng.
   - **P2**: không ảnh; single column max 720: audio → question (3 đáp án A–C) → transcript; wide giữ single column (hoặc audio + question 2 cột? design không có mẫu — giữ single max 720 cho an toàn).
   - **P3/P4**:
     - **Mobile**: `p3-scroll` = Column không scroll toàn bộ: **pinned header** (`pane-left`: audio card full + media card graphic nếu có, max-height 210, padding 10/14, bg, border-bottom, shadow nhẹ) + **Expanded ListView** (`pane-right`: question cards + transcript, padding 12/14/20, gap 10). Chỉ phần dưới scroll; audio + graphic đứng yên (verify bằng widget test scroll).
     - Không có graphic: pinned header chỉ audio. Speaker role: pinned banner “Nghe loa trưởng nhóm” + graphic (nếu có), không player; questions scroll. Host: full player pinned, giữ auto-advance.
     - **Wide/split** (`isWeb && width >= 840` hoặc `landscapeMode && width > height`): Row `1.08fr / 0.92fr`, gap 20; trái pane scroll độc lập: audio sticky top + graphic; phải pane scroll: questions + transcript; footer fixed.
   - **P5**: single column max 760: question card (prompt chứa blank chip) + options + feedback/explain; không transcript.
   - **P6**: mobile stacked: passage card (blank chips) → questions; wide ≥ 840 split: passage trái / questions phải; tap blank `_scrollTo(qno)` giữ nguyên; blank chip màu primarySoft/primaryBorder/primaryStrong.
   - **P7**:
     - **Mobile**: luôn có tabs trên cùng (`p7-tabs`: surface2, radius 14, padding 4; tab 36h radius 10, active surface/primaryStrong/shadow sm): “Đoạn văn” (icon book-open) và “Câu hỏi (answered/total)” (icon list); panel trái: media cards (ảnh scan) hoặc passage cards + tip card “Đọc tiêu đề và dòng đầu tiên…” (static, nếu duyệt); panel phải: question cards + transcript. Thay đổi so với hiện tại: ảnh đơn cũng vào tab thay vì `_ImageOnTop`.
     - **Wide/split**: bỏ tabs; trái passage/images (scroll), phải questions (scroll); giữ multi-image scroll; landscapeMode P7 split như hiện tại.
   - **Review**: dùng cùng layout; topbar badge “Đã nộp”; `ReviewBanner` (primarySoft, info icon, “Đang xem lại — đáp án và giải thích đã mở. Bạn có thể nghe lại thoải mái.”) ở đầu pane câu hỏi; tất cả reveal; transcript card mở sẵn; audio replay tự do; footer “Bài trước / Bài tiếp theo” / “Xong”.
   - **Exam/group modes**: giữ nguyên hành vi: listening exam không back, cảnh báo bỏ trống, submit bar, question map, timer; host/speaker, auto-advance, make-exam banner, switch exam; report dialog; quit confirm.
8. **Shortcuts**: giữ nguyên `_Shortcuts` (1–4/A–D, Space, ←/→, Enter); đảm bảo focus không bị mất khi topbar/footer đổi; bổ sung `T`/`E`? (DESIGN §8.3 có nhắc nhưng code hiện chưa có — không làm trong port này, ghi chú §12).
9. **Landscape**: giữ nguyên `landscapeModeProvider`, `applyLandscapeOrientation`, reset trong `dispose`, tooltip test; kiểm tra layout phone 800×400/700×360 không overflow (audio compact, padding giảm, pinned/split đúng).

### 2.5 Result & Review

**File thêm**
- `app/lib/features/practice/widgets/result_view.dart` — `ResultView` dùng chung cho live result và historical session (nếu làm history).
- `app/lib/features/practice/widgets/score_ring.dart` (hoặc dùng `AppRing`).
- `app/lib/features/practice/widgets/review_banner.dart`.

**File sửa**
- `app/lib/features/practice/result_screen.dart` — dùng `ResultView`; giữ toàn bộ logic/nút hiện có.
- `app/lib/features/practice/practice_screen.dart` — review badge/banner/transcript expanded.
- `app/test/result_screen_test.dart` (mới), `review_screen_test.dart` (mới).

**UI Result**
- Header kiểu `HomeHeader` (không sidebar): overline “Kết quả · Luyện tập / Thi thử / Làm theo đề / Làm bài nhóm”, h1 `Kết quả Part 3` / `Kết quả Listening · H01` / `Kết quả bài nhóm · …`; nút home icon surface bên phải; content max 1100, padding 26 wide / 14 mobile.
- Mobile: cột; Wide ≥ 900: `result-grid` 2 cột `0.9fr / 1.1fr`, areas:
  ```
  hero    detail
  stats   detail
  actions detail
  ```
  gap 14/26.
- Hero: surface card radius 24, border, shadow sm, padding 18 (wide 24); `AppRing` 112 (wide 140) màu correct/reading/wrong + count-up 760ms; summary: overline “Part 3 · Conversations”, title động (“Bạn làm tốt lắm!” ≥80%, “Khá lắm!” ≥60%, “Cần luyện thêm” <60%), meta “12/15 câu đúng · 08:42 · Luyện tập”; pills (check “12 đúng”, x “3 sai”, clock “08:42”).
- Giữ banners: `saveFailed` “Không lưu được kết quả (mất mạng?)” wrong; `savedOffline` “Đã lưu trên máy · sẽ tự đồng bộ khi có mạng.” correct; exam part chips P1: x/y…
- Stats grid 3 cột: Câu đúng (correct), Câu sai (wrong), Trung bình / câu (`durationSec / total` → `35s` hoặc `1p05s`); surface cards radius 14.
- Detail: title “Chi tiết — chạm để xem lại” + count “N câu”; q-grid wrap chips 58×50 (wide 64×54) radius 12: correct/wrong soft+border, icon check/x + qno 12.5 bold, band label Dễ/TB/Khó 9px màu correct/reading/wrong; tap `ctrl.goTo(i)` + push `/review/${s.part}` (giữ).
- Actions: primary lg full “Xem lại” (list icon); secondary full “Làm lại câu sai (N câu)” (replay, giữ logic `start` groups wrong); row 2 cột: outline “Phiên mới” (sparkles) + ghost “Trang chủ” (home); giữ nút “Kết quả nhóm” (group) và “Bảng xếp hạng” (exam) — đặt trên/dưới actions dạng card/button secondary; giữ điều hướng `/?setup=part` / `/?exam=section` và `ctrl.reset()`.
- Review: topbar badge “Đã nộp”; banner; answers revealed; transcript mở sẵn; giải thích hoạt động như review; giữ nút report/flag, question map, landscape toggle.

### 2.6 Groups / Offline / Leaderboard / Exam setup / Group round

**File sửa**
- `app/lib/features/groups/groups_screen.dart` — `GroupsTab` + `GroupsScreen` wrapper; restyle card/detail/invite/member list; giữ toàn bộ dialog/logic (`_createGroup`, `_joinGroup`, `_renameGroup`, `_rotateCode`, `_transferOwnership`, `_removeMember`, `_deleteGroup`).
- `app/lib/features/groups/group_round_screen.dart` — restyle status card, history, lobby/result; giữ logic/polling/actions.
- `app/lib/features/groups/join_group_screen.dart` — restyle invite card.
- `app/lib/features/groups/round_setup_sheet.dart` — dùng `showAppSheet` + shared controls; giữ toàn bộ logic range/part preset/leaderAudio/validation.
- `app/lib/features/offline/offline_packs_screen.dart` — restyle header/cards/progress/buttons/offline banner/storage; **giữ nguyên chuỗi/tooltip test** (`Đề tải về`, `Đã tải · 10.0 MB`, `Chưa tải`, `Chưa tải · cần mạng`, `Đang offline`, `Đã tải offline`, `Xoá đề đã tải`, icon `Icons.cloud_done`…).
- `app/lib/features/leaderboard/leaderboard_screen.dart` — restyle (header, my rank card, rank rows, anonymous switch); giữ logic `_setShowName`, provider; thêm summary card dùng chung.
- `app/lib/features/exam/exam_setup.dart` — dùng `showAppSheet` + shared inputs/buttons; giữ chuỗi test (`Làm toàn bộ Listening.`, `Chỉ làm câu 1–49. Chọn đề bên dưới để bắt đầu.`, `Câu bắt đầu phải nhỏ hơn hoặc bằng câu kết thúc.`, `Chọn trong khoảng câu 1–100.`, `Cả đề`, `Đề luyện 01`, `Đủ 100 câu thi`); thêm optional `initialTestId` cho tab Làm theo đề.
- `app/lib/features/home/install_guide.dart` — restyle dialog (dùng `AppDialog`/theme).
- `app/lib/core/update/update_checker.dart` — chỉ kiểm tra dialog theo theme mới (không đổi logic).

**Yêu cầu**
- Các màn không có mock HTML riêng dùng component Blue Study: `AppCard`, `AppButton`, `AppChip`, `AppBadge`, `SectionHeader`, `AppSheet`, `AppTextField`, `AppDialog`; giữ nguyên toàn bộ nghiệp vụ, routes, chuỗi test quan trọng.
- Group round vẫn dùng `PracticeScreen` (đã restyle) nên tự động đồng bộ giao diện; kiểm tra host/speaker UI.
- Offline screen vẫn là nơi tải/xoá/cập nhật; Library tab chỉ tóm tắt + điều hướng.

### 2.7 Verify Phase 2

- `cd app && flutter analyze && flutter test` (sau khi cập nhật test bị ảnh hưởng; các test mới Phase 2 pass).
- `flutter build web --no-web-resources-cdn` + `firebase serve --only hosting:app --port 5055`.
- Chrome mobile 390×844 light + dark:
  - Auth: login/signup validate, eye toggle, quên mật khẩu, Google, switch mode, legal sheet.
  - Home 5 tab: bottom dock badge chạy + icon swap + notch; đổi tab header đổi; Home chỉ 4 mục; Làm theo đề; Luyện tập; Học nhóm; Thư viện; account sheet; unlock 10 tap; logout/login lại.
  - Setup: stepper/preset/scope/source/mode/summary; P3 hiện “bài”, P5 “câu”; scope nhớ theo part.
  - Practice: P1 (placeholder/reveal), P2, P3/P4 pinned (scroll câu hỏi, audio + graphic đứng yên), P5 blank, P6 blank, P7 tabs; transcript/explain; zoom; audio; shortcuts; report; landscape toggle mobile web (P3/P4/P7) + reset khi rời màn.
  - Result/Review: ring 760ms, chips band, xem lại, làm lại câu sai, phiên mới, trang chủ; exam result giữ leaderboard/group/offline banner.
  - Groups/Offline/Leaderboard: tạo/tham gia nhóm; tải gói + offline reload; xếp hạng + ẩn danh.
  - Resume phiên (reload web giữa phiên) + exam mode (listening 1 lần, reading 75').
- Commit theo từng mục 2.1 → 2.6 (message tiếng Anh), push khi xong feature.

---

## 5. Phase 3 — Web 16:9 (wide)

### 5.1 Breakpoint & layout

- `kWideBreakpoint = 900` cho: sidebar/bottom nav, Home 2 cột, Auth 2 cột, Result 2 cột, Setup/Exam/Account modal giữa, P1 wide split.
- `kPracticeSplitBreakpoint = 840` giữ cho P3/P4/P7 split (theo M12 hiện có; design CSS dùng 900 — chốt §11). Landscape phone dùng `landscapeMode && width > height` như cũ.
- ≥1500: sidebar 256, content max 1360, padding 44, header padding 28/44/18, h1 29.

### 5.2 Từng màn wide

1. **Home shell**: `.app` grid `236px | 1fr` (≥1500 256); sidebar hiện, bottom nav ẩn; `app-main` height 100dvh scroll; header sticky padding 22/32/16 (≥1500 28/44/18), title 26 (29), ẩn mobile brand; content max 1280 (1360), padding 0 32 40 (0 44 48).
2. **Home tab 2 cột**: `home-wide-grid` `1.1fr / 0.9fr`, gap 26, align start; trái: TodayHero (padding 22/24, ring 112, big 34) + ResumeCard; phải: WeeklyCard + RecentSessionsCard; section spacing; tab panel khác max 1040 (`panel-wrap`), padding-top 22; exam cards large min-height 176 padding 20; part grid gap 14, cards min-height 124/106; group actions row (buttons flex 1).
3. **Practice wide**:
   - Topbar padding 10/24/8, gap 12, title 15, sub 11.5.
   - `practice-scroll` overflow hidden; split panes scroll độc lập; `practice-split` max-width 1400, padding 16/28/18, gap 20, columns `1.08fr / 0.92fr`; P1 `1.15fr / 0.85fr` gap 22 padding 18/28/20.
   - P3/P4: trái audio sticky top + graphic; phải questions; audio player full trong pane trái (không còn thanh audio full-width phía trên).
   - P7: tabs ẩn; cả 2 pane hiện; multi-image/passages trái, questions phải.
   - P6: split passage/questions như hiện tại; P5/P2 single max 720/760 căn giữa.
   - Footer fixed bottom full width (design p1/p3/p7 footer ngoài scroll); hoặc trong pane nếu cần — chốt theo design: fixed bottom.
4. **Result wide**: grid areas như §2.5; ring 140, pct 34, title 23; q-chip 64×54; content max 1100 padding-top 26.
5. **Auth wide**: §2.2; `auth-app` 2 cột, brand panel hiện, card 460, padding 34/32/28, radius 28, head trái, h1 30.
6. **Sheets/modals wide**: Setup max 540, Exam max 560 (hoặc 540), Account/Legal max 480–540, radius 26, handle ẩn, padding 22/24, max-height min(88dvh, 760px).
7. **Library/Exam/Practice/Groups tabs**: panel max 1040; exam grid 2 cột lớn; part grid 2 cột (P7 span 2); group actions row; library links 2 cột.

### 5.3 Verify Phase 3

- `flutter test` + `flutter build web --no-web-resources-cdn` + serve.
- Chrome 1440×810, 1920×1080, 1280×720, 900×700, 899×700 (light/dark):
  - Sidebar hiện/ẩn đúng; bottom nav ẩn ≥900; Home 2 cột; tab content không tràn; sidebar scroll khi thấp.
  - P1/P3/P4/P7 split 2 cột, pane scroll độc lập, audio sticky; P5/P2 căn giữa; P6 split.
  - Result 2 cột; Auth 2 cột; Setup/Exam modal giữa.
  - Kiểm tra lại landscapeMode trên web mobile (vẫn hoạt động; toggle ẩn ở web ≥840).

---

## 6. Phase 4 — Android parity

### 6.1 File thêm/sửa

- `app/lib/main.dart` — `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)`; initial overlay style; `AnnotatedRegion<SystemUiOverlayStyle>`/theme overlay theo light/dark.
- `app/lib/core/ui/haptics.dart` (mới) — `AppHaptics.tap/select/success/warn` (no-op trên web, bọc `HapticFeedback`).
- `app/lib/features/home/home_screen.dart` — `PopScope` (back từ tab khác về Home; back ở Home thoát), bottom nav safe area; haptic đổi tab.
- `app/lib/core/ui/app_bottom_nav.dart` — safe area + notch/cutout; haptic.
- `app/lib/features/practice/practice_screen.dart` / widgets — SafeArea topbar/footer, cutout, landscape compact, haptic chọn đáp án/đúng/sai (nhẹ).
- `app/lib/features/auth/login_screen.dart` — SafeArea + IME; haptic nhẹ khi submit.
- `app/lib/features/practice/setup_sheet.dart`, `exam_setup.dart`, `round_setup_sheet.dart`, `account_sheet.dart` — SafeArea + `viewInsets`.
- `app/lib/features/practice/landscape_mode.dart` — giữ nguyên logic; verify reset orientation trong mọi nhánh thoát (back, predictive back, close).
- `app/lib/core/theme/blue_study_theme.dart` — `appBarTheme.systemOverlayStyle`, `systemNavigationBarColor` transparent, `systemNavigationBarIconBrightness`, `systemStatusBarContrastEnforced: false` (Android 10+), `systemNavigationBarContrastEnforced: false`.
- `app/android/app/src/main/AndroidManifest.xml` — thêm `android:enableOnBackInvokedCallback="true"`; cân nhắc `android:windowLayoutInDisplayCutoutMode="shortEdges"` trong style (hoặc theme).
- `app/android/app/src/main/res/values/styles.xml`, `values-night/styles.xml` — `windowLayoutInDisplayCutoutMode`, `windowDrawsSystemBarBackgrounds`, `statusBarColor`/`navigationBarColor` transparent (v21+), `windowLightStatusBar` light / dark.
- `app/android/app/src/main/res/values-v31/styles.xml` — splash bg, status/nav transparent.
- `app/android/app/src/main/kotlin/.../MainActivity.kt` — chỉ sửa nếu cần `WindowCompat.setDecorFitsSystemWindows(window, false)` (Flutter 3.50 targetSdk 35 thường đã edge-to-edge mặc định; kiểm tra trước).
- `app/android/app/build.gradle.kts` — kiểm tra `targetSdk`/`compileSdk` (không đổi nếu không cần).
- Tests: `safe_area_test.dart`, `predictive_back_test.dart` (widget), `landscape_mode_test.dart` (mở rộng), `haptics_test.dart` (mock).

### 6.2 Hành vi Android

- **Edge-to-edge**: nội dung vẽ dưới status/nav bar; mọi màn dùng `SafeArea`/`MediaQuery.viewPadding` (topbar, footer, bottom nav, auth, sheets, dialogs, result, groups, offline, leaderboard). Status bar trong suốt, icon tối trên nền sáng / sáng trên nền tối; nav bar trong suốt, tắt contrast enforcement; kiểm tra light/dark + màn hình có cutout.
- **Haptics**: đổi tab (`selectionClick`), chọn đáp án (`selectionClick`), sai (`lightImpact`/`mediumImpact` — “rung nhẹ”), đúng (`lightImpact`), bắt đầu phiên (`mediumImpact`), copy mã nhóm (`lightImpact`); không rung khi reduced motion? (giữ rung nhẹ theo thiết kế; có thể tắt nếu người dùng tắt rung hệ thống — Android tự xử lý). Web no-op.
- **Predictive back (Android 13+/15)**: bật `enableOnBackInvokedCallback`; `PopScope` trong HomeShell: tab ≠ home → về home; tab home → thoát; Practice quit confirm; sheets/dialogs dismiss; Result/Review/Auth back đúng chiều; kiểm tra cử chỉ vuốt back trên emulator `merge_dev35` (không kẹt landscape/orientation, không mất phiên).
- **Landscape**: giữ nguyên M12: toggle P3/P4/P7 trong topbar (ẩn web ≥840), lock landscape Android, reset orientation trong `dispose`; P3/P4 pinned portrait vs split landscape; P1/P2/P5/P6 không đổi bố cục; footer/audio compact khi height thấp; bottom nav ẩn trong practice; Home landscape phone (<900) vẫn bottom nav, ≥900 sidebar; xoay khi đang mở sheet/dialog không vỡ.
- **Splash**: cold start light/dark đúng màu; Android 12+ splash; không nháy trắng.
- **Font scale/reduced motion Android**: kiểm tra “Remove animations” (reduced motion) và font scale 1.3/2.0 (Phase 5).

### 6.3 Verify Phase 4

- `flutter run -d emulator-5554` (merge_dev35, Android 15):
  - Light/dark: status/nav bar trong suốt, icon đúng, safe area cutout, bottom nav không bị nav bar che, practice footer/topbar không bị che.
  - Haptics cảm nhận được (hoặc log/test).
  - Predictive back: Home tab → back về Home; Home → thoát; Practice quit; sheet/dialog; review/result.
  - Landscape toggle P3/P4/P7: bật → xoay + split; tắt/rời màn → reset; xoay máy khi tắt toggle không tự split; P1/P2/P5/P6 giữ layout.
  - P3/P4 pinned portrait: scroll câu hỏi, audio + graphic đứng yên.
  - Offline airplane mode: Home/Library/Offline/Practice offline/resume/outbox sync như cũ.
  - Splash cold start sáng/tối.
- `flutter build apk --release` build thành công (chưa release ở phase này; release ở Phase 5).

---

## 7. Phase 5 — QA, verify, deploy

### 7.1 Cập nhật test hiện có

| File | Thay đổi dự kiến |
|---|---|
| `app/test/widget_test.dart` | Assert token Blue Study trên `AppTheme.learnerLight()/learnerDark()`; text login mới (`Tiếp tục với Google`, `Email`, `Mật khẩu`); fake `AuthRepository` thêm `sendPasswordResetEmail` (và `sendEmailVerification` nếu thêm); giữ test anonymous sign-in. |
| `app/test/home_screen_test.dart` | Home 5 tab; unlock 10 tap qua avatar → `AccountSheet` (`account-name`); locked notice vẫn hiện; bỏ assert `LÀM THEO ĐỀ`/`LISTENING` trên tab Home (chuyển sang tab Làm theo đề/Luyện tập); thêm test đổi tab/header. |
| `app/test/group_layout_test.dart` | P1 wide web → split (không còn “image on top”); P3/P4 wide web split; P3/P4 wide non-web giữ `_ImageOnTop` hoặc theo quyết định split; P7 single-image mobile dùng tabs (nếu chốt); `VerticalDivider` giữ trong `_SplitView` để giảm churn test; giữ test landscape/scroll. |
| `app/test/reading_view_test.dart` | `find.text('(A)')` → `find.text('A')` (letter badge); giữ `131 pleased`, `across after` rich text; test mode không lộ “đáp án là”. |
| `app/test/setup_sheet_test.dart` | Giữ scope restore; cập nhật text help/summary/unit; thêm test preset/stepper/mode card/close/wide modal (nếu test được). |
| `app/test/practice_landscape_test.dart` | Giữ tooltip `Xoay ngang`/`Tắt xoay ngang`; thêm test topbar/footer không overflow ở 400×800/800×400. |
| `app/test/offline_ui_test.dart` | `ĐỀ ĐÃ TẢI` + pending sync chuyển sang tab Thư viện; cập nhật flow mở tab; giữ test OfflinePacksScreen strings/tooltips/offline CTA. |
| `app/test/exam_setup_test.dart`, `exam_screen_test.dart` | Giữ chuỗi test; cập nhật nếu option letter/topbar thay đổi; thêm test “Đề gần đây” nếu cần. |
| `app/test/group_detail_test.dart`, `study_group_test.dart` | Chạy lại; chỉ sửa nếu text/widget tìm kiếm đổi (giữ chuỗi cũ). |
| `app/test/admin_editor_test.dart` | **Không sửa**, phải pass (admin theme cũ). |
| Các test còn lại (`exam_test`, `exam_unlock`, `leaderboard_stats`, `session_*`, `pick_groups`, `offline_*`, `media_cache`, `parse_blanks`, `part_index`, `update_checker`, `group_layout` phần scroll…) | Phải pass; nếu fail do layout/finder thì sửa tối thiểu, không đổi logic. |

### 7.2 Test mới

- `blue_study_theme_test.dart`: token light/dark, ColorScheme, typography, motion durations/curves, reduced motion.
- `bottom_nav_test.dart`: 5 tab, badge x đổi theo tab, spring/instant reduced, notch không clip, tap target.
- `home_tabs_test.dart`: Home chỉ 4 mục; tab Làm theo đề/Luyện tập/Học nhóm/Thư viện; header đổi; `?setup`/`?exam`; locked gate.
- `home_activity_test.dart`: weekly chart từ sessions (7 ngày), recent sessions, empty/error/offline fallback, pending sync ở Thư viện.
- `auth_validation_test.dart`: các message validate; `auth_screen_test.dart`: eye toggle, mode switch, forgot password, terms, Google fake, busy, wide 2 cột.
- `setup_units_test.dart`: P1/P2/P5 “câu”, P3/P4/P6/P7 “bài”; presets; mode cards; summary.
- `practice_pinned_media_test.dart`: P3/P4 mobile scroll questions → audio/graphic y không đổi; P3 wide split; P1 wide split; P7 tabs/split; landscape 800×400.
- `question_card_test.dart`: option states, placeholder P1/P2, shake (và tắt reduced), feedback/explain VI/EN fallback, transcript spoiler/unlock.
- `result_screen_test.dart`: ring 760ms + reduced instant, title theo %, chips band, actions, exam/group/offline banners.
- `review_screen_test.dart`: badge “Đã nộp”, banner, transcript expanded, answer revealed.
- `session_history_test.dart`: query recentSessions mock, derive week, mở session detail/review (nếu làm), offline/lỗi.
- `library_tab_test.dart`, `groups_tab_test.dart`, `leaderboard_summary_test.dart`.
- `motion_test.dart`: Reveal stagger/reduced, Shake, PopIn, AppSheet duration/reduced.
- `font_scale_test.dart`: pump các màn chính ở textScaler 1.3/2.0, không overflow (home, auth, setup, practice option, result, bottom nav).

### 7.3 Contrast, font scale, reduced motion

- **Contrast audit** (script/manual WCAG 2.1): kiểm tra các cặp chính light/dark. Cảnh báo sớm từ token:
  - `text3 #6E809D` trên `bg #F2F7FF` ≈ **3.7:1** — không đạt 4.5:1 cho caption 11–12px. Đề xuất: giữ nguyên các token bắt buộc (primary/bg/surface/text/listening/reading); chỉnh `text3` light tối hơn (vd `#5A6C88`/`#5C6E8A`, cần đo lại) hoặc chỉ dùng `text3` cho chữ ≥ 18px/đậm; ưu tiên chỉnh `text3` cho AA (chốt §11).
  - `primary #2F6BFF` làm chữ trên `bg #F2F7FF` ≈ 4.2:1; `white` trên gradient `#3B82F6` ≈ 3.6:1 (nút 14px bold chưa đủ “large”). Đề xuất: chữ/link dùng `primaryStrong #1D4ED8`; nút primary dùng gradient `primary → primaryStrong` với điểm giữa tối hơn hoặc tăng cỡ/độ đậm thành large, hoặc dùng nền `primaryStrong` cho text trắng; đo lại bằng công cụ.
  - `correct/wrong/reading/listening` trên nền soft tương ứng: đo lại; luôn kèm icon (không chỉ màu).
- **Font scale**: Android/Web 1.0, 1.3, 2.0; kiểm tra overflow bottom nav labels, part cards, auth fields, setup mode cards, option rows, result chips, sidebar; dùng `Flexible`/`Wrap`/`ellipsis`/`FittedBox` hợp lý; không cắt chữ.
- **Reduced motion**: bật `prefers-reduced-motion` (web) / “Remove animations” (Android) / `MediaQuery(disableAnimations: true)`; verify ring final ngay, reveal hiện ngay, shake tắt, badge nhảy, sheet/dialog/page transition tức thời; widget tests.

### 7.4 Verify thủ công Web + Android

**Web**
1. `cd app && flutter analyze && flutter test`
2. `flutter build web --no-web-resources-cdn`
3. `firebase serve --only hosting:app --port 5055`
4. Chrome DevTools:
   - 390×844 light/dark + reduced motion: Auth (login/signup/forgot/Google/legal), Home 5 tab + badge animation + header, Setup, P1/P2/P3/P4/P5/P6/P7, P3/P4 pinned scroll, P7 tabs, zoom, audio, transcript/explain, Result/Review, Groups, Offline (download → reload offline → practice offline → sync), Leaderboard, history/recent, account sheet/theme, resume, report, exam mode (listening 1 lần/reading 75'/question map/submit confirm), shortcuts 1–4/A–D/Space/←/→/Enter.
   - 1440×810 + 1920×1080 light/dark: sidebar, Home 2 cột, Practice split, Result 2 cột, Auth 2 cột, modal giữa, không overflow.
   - Mobile web landscape toggle P3/P4/P7 (nếu trình duyệt hỗ trợ lock hoặc gợi ý xoay).
   - Safari/iPhone (nếu có máy): PWA standalone, Google popup, audio autoplay tap, offline PWA.
5. Service worker: sau build mới, hard reload; kiểm tra offline reload vẫn mở app (index/manifest/assets/icons được cache).

**Android**
1. `flutter run -d emulator-5554` (merge_dev35, Android 15) — debug.
2. Light/dark; edge-to-edge/status/nav bar; cutout; font scale 1.3/2.0; reduced motion; haptics.
3. Predictive back: Home tab → Home; Home → thoát; Practice quit; sheet/dialog; result/review.
4. P3/P4 pinned portrait; P7 tabs; landscape toggle P3/P4/P7 + reset; P1/P2/P5/P6 layout; phone 800×400.
5. Offline airplane mode: tải gói, reload app, làm đề offline, outbox sync; resume; report; exam mode; shortcuts bàn phím ngoài (nếu có).
6. Splash cold start light/dark.
7. `flutter build apk --release`; cài APK release lên emulator/máy thật kiểm tra lại luồng chính + update checker (sau khi bump version).

**Admin regression**
- `flutter test test/admin_editor_test.dart` pass.
- `flutter build web -t lib/main_admin.dart -o build/web_admin`; patch title + manifest thành “TOEIC Admin” theo AGENTS; `firebase serve --only hosting:admin --port 5056`; xác nhận giao diện/màu admin không đổi.

### 7.5 Commit, deploy, release

- Commit sau mỗi feature/phase, message tiếng Anh (theo AGENTS); push khi xong feature.
- Cập nhật tài liệu: `docs/DESIGN.md` thêm mục “Blue Study UI port” (token/motion/route/history), `AGENTS.md` cập nhật trạng thái (nếu cần) — không commit secrets/`AGENTS.local.md`.
- Khi được duyệt deploy:
  1. `cd app && flutter build web --no-web-resources-cdn`
  2. `firebase deploy --only hosting:app` (admin không đổi, chỉ deploy nếu cần)
  3. Bump `version:` trong `app/pubspec.yaml` (semver + buildNumber tăng).
  4. `flutter build apk --release` → đổi tên `toeic-practice-vX.Y.Z.apk`.
  5. Commit version bump + `git tag -a vX.Y.Z -m "TOEIC Practice vX.Y.Z"` + push main/tag.
  6. `"C:/Program Files/GitHub CLI/gh.exe" release create vX.Y.Z toeic-practice-vX.Y.Z.apk --title ... --notes ...`
  7. Cập nhật `meta/appConfig.latestAndroidVersion` = đúng chuỗi `x.y.z+build` (theo AGENTS; không hardcode project id vào file tracked).
- **Definition of done**: tất cả test pass; Web + Android verify đủ checklist; admin không đổi; không còn overflow ở font scale 2.0; reduced motion đạt; contrast đạt (sau quyết định §11); web đã deploy; APK release đã tạo + update checker hoạt động.

---

## 8. Các tính năng có trên UI design nhưng chưa có code (plan riêng)

| # | Tính năng trên UI | Design ref | Hiện trạng code | Cách làm | Phase |
|---|---|---|---|---|---|
| 1 | Bottom nav floating dock + notch + badge chạy spring; 5 tab | `home.html` `.bottom-nav/.nav-dock/.nav-badge`, `app.js` `updateNavBadge` | Chưa có; Home là 1 ListView | `AppBottomNav` + `CustomClipper` notch + badge `AnimationController` 360ms easeSpring; `IndexedStack` 5 tab; `HomeTab` enum | 2 |
| 2 | Sidebar wide 5 tab + user card + version | `home.html` `.sidebar`, `app.css` @media ≥900 | Chưa có | `AppSidebar` hiện ≥900, ẩn bottom nav; version từ `package_info_plus` | 2/3 |
| 3 | Hero “Hôm nay” gradient + ring + phút + streak | `home.html` `.today-hero/.today-ring` | `_TodayCard` text + primaryContainer | `TodayHero` + `AppRing` 760ms; phút derive từ sessions hôm nay; empty state | 2 |
| 4 | “Tuần này”: 7 bar + mục tiêu tuần 42/100 + progress | `home.html` `.weekly-card` | Chưa có | `recentSessionsProvider` (query 50 sessions) → `weekActivityProvider`; hằng số `kWeeklyGoalQuestions = 100`; overlay pending results | 2 |
| 5 | “Phiên gần đây” + “Lịch sử” + mở lại phiên | `home.html` `.recent-card`, `.list-row` | Chưa đọc sessions; Result chỉ đọc state hiện tại | `ProgressRepository.recentSessions`; `/history` list; `/history/:sessionId` detail (summary + xem lại nếu tải được groups); fallback chỉ summary khi thiếu groups/offline | 2 |
| 6 | Tab Làm theo đề: “Đề gần đây” (tiến độ/offline) + card bảng xếp hạng | `home.html` panel exam | Có exam cards + exam setup; chưa có list tiến độ, summary leaderboard | `recentExamsProvider` (catalog + session exam gần nhất + offline packs); `leaderboardSummaryProvider` (board gần nhất + `mine/rankOf`) | 2 |
| 7 | Tab Luyện tập: scope chips đầu tab; part cards đầy đủ tên/mô tả/progress “X/Y bài/câu” | `home.html` panel practice | `_PartCard` chỉ badge + %; thiếu tổng câu/bài | `partQuestionTotalsProvider` (xem §11); scope state `practiceTabScopeProvider` seed vào setup; unit helper | 2 |
| 8 | Tab Học nhóm: card nhóm + badge “Đang mở” + tip + nút tạo/tham gia | `home.html` panel groups | Có GroupsScreen logic; Home chỉ card link | Tách `GroupsTab`; giữ logic create/join; restyle | 2 |
| 9 | Tab Thư viện: packs đã tải, quản lý/tải mới, leaderboard, cài PWA, pending sync | `home.html` panel library | Có OfflinePacksScreen + `_InstalledPacksCard` + pending sync ở Home | `LibraryTab` + reuse installed packs; chuyển pending sync về đây; link `/offline`; `showInstallGuide` | 2 |
| 10 | Auth: validate email/password/confirm/terms, eye toggle, quên mật khẩu, Google button, switch mode, 2 cột wide | `auth.html`, `auth.css`, `auth.js` | LoginScreen đơn giản, chưa validate/forgot/terms/2 cột | Rewrite `LoginScreen` + `auth_validators.dart`; `AuthRepository.sendPasswordResetEmail`; `AuthBrandPanel`; `LegalSheet` | 2/3 |
| 11 | Account/Settings sheet: theme system/light/dark, explanation lang, install, APK, sign out, 10-tap unlock | `home.html` avatar + sidebar user card | PopupMenuButton chỉ sign out/install/APK/unlock; `AppThemeMode` chưa wire | `AccountSheet` + wire `themeMode` vào `MaterialApp`; giữ key `account-name` + 10-tap unlock | 2 |
| 12 | Dark mode theo setting | `app.css` `[data-theme=dark]` | Theme dark có nhưng chưa wire `themeMode`; nhiều màn chưa dùng token | `AppTheme.learnerDark()` + `themeMode` từ `appUserProvider.settings.theme`; test light/dark | 1/2 |
| 13 | P3/P4 mobile pinned audio + graphic | `p3.html`, `app.css` `@media (max-width:899px) .p3-scroll` | `_ImageOnTop` + audio pinned ngoài; gần đúng nhưng chưa tách pinned header rõ | Refactor `GroupView` P3/P4: pinned header (audio + graphic) + Expanded scroll questions/transcript; test scroll y | 2 |
| 14 | P1 wide 2 cột | `p1.html` `.p1-wide` | P1 wide đang image-on-top | `_SplitView` P1 wide ≥900 web: audio+image | question+transcript | 2/3 |
| 15 | P7 mobile tabs cho mọi ảnh (kể cả 1 ảnh) + tip card | `p7.html` | 1 ảnh dùng `_ImageOnTop`, nhiều ảnh mới tabs | Luôn tabs mobile cho P7; tip card tĩnh; giữ wide split | 2 |
| 16 | Zoom button + full-screen image viewer | `p1/p3/p7.html` `.zoom` | Chỉ pinch zoom inline | `MediaCard` + `ImageViewer` dialog (InteractiveViewer, close, caption) | 2 |
| 17 | Transcript unlock theo DESIGN §8.5 + spoiler confirm + review mở sẵn | `p3.html` transcript card, `review.html` | Đang ẩn transcript đến khi trả lời hết group; review collapsed | Chốt §11: hiện card sau câu đầu (hoặc giữ hiện tại), confirm spoiler lần đầu khi còn câu chưa trả lời; review expanded | 2 |
| 18 | Question map cho practice/review | `p3/p7.html` icon grid | Chỉ reading exam/speaker/host | Hiện grid ở practice/review (trừ listening exam test); restyle sheet | 2 |
| 19 | Result ring/count-up, title động, band chips, 2 cột wide | `result.html` | Result cũ text % + chips | `ResultView` + `AppRing` + grid responsive; giữ banners/buttons | 2/3 |
| 20 | Review badge “Đã nộp” + banner + transcript mở sẵn | `review.html` | Chưa có banner/badge | `PracticeTopbar` badge + `ReviewBanner`; review state | 2 |
| 21 | Splash/web manifest/Android launch màu Blue Study | `style-tile.html` tokens | Màu cũ `#4F46E5`/`#F8FAFC` | Cập nhật `web/index.html`, `manifest.json`, Android colors/launch/styles/v31 | 1 |
| 22 | Motion system + reduced motion | `motion.html` | Animation rải rác, chưa có token/helper | `app_motion.dart`, `Reveal/Shake/PopIn`, `AppRing`, `AppSheet`, page transitions; tôn trọng `disableAnimations` | 1/2 |
| 23 | Edge-to-edge, system bars, haptics, predictive back | Android parity (không có HTML) | Chưa cấu hình rõ; edge-to-edge mặc định Android 15 có thể che nội dung | Phase 4: SystemChrome/SafeArea, overlay style, haptics, `enableOnBackInvokedCallback` + PopScope | 4 |
| 24 | Legal terms/privacy | `auth.html` `.auth-link` | Chưa có trang/nội dung | `LegalSheet` placeholder tiếng Việt (chờ owner duyệt nội dung) | 2 |
| 25 | Email xác minh sau đăng ký | `auth.js` demo status “kiểm tra email để xác minh” | Chưa gửi | Optional `sendEmailVerification` sau create; không chặn login | 2 |

---

## 9. Danh sách file sẽ thêm/sửa theo phase

### Phase 1 — Theme foundation
**Thêm**
```
app/lib/core/theme/blue_study_theme.dart
app/lib/core/theme/app_motion.dart
app/lib/core/theme/app_breakpoints.dart
app/lib/core/ui/app_icons.dart
app/lib/core/ui/buttons.dart
app/lib/core/ui/surfaces.dart
app/lib/core/ui/inputs.dart
app/lib/core/ui/motion_widgets.dart
app/lib/core/ui/app_ring.dart
app/lib/core/ui/app_sheet.dart
app/lib/core/ui/app_splash.dart
app/assets/icons/*.svg
app/android/app/src/main/res/values/colors.xml
app/android/app/src/main/res/values-night/colors.xml
app/android/app/src/main/res/values-v31/styles.xml
```
**Sửa**
```
app/lib/core/theme/app_theme.dart
app/lib/main.dart
app/pubspec.yaml
app/web/index.html
app/web/manifest.json
app/web/service_worker.js
app/android/app/src/main/res/drawable/launch_background.xml
app/android/app/src/main/res/drawable-v21/launch_background.xml
app/android/app/src/main/res/values/styles.xml
app/android/app/src/main/res/values-night/styles.xml
app/test/widget_test.dart
```
**Test thêm:** `app/test/blue_study_theme_test.dart`

### Phase 2 — Web mobile
**Thêm**
```
app/lib/features/home/home_providers.dart
app/lib/features/home/widgets/home_header.dart
app/lib/features/home/widgets/today_hero.dart
app/lib/features/home/widgets/resume_card.dart
app/lib/features/home/widgets/weekly_card.dart
app/lib/features/home/widgets/recent_sessions_card.dart
app/lib/features/home/widgets/exam_tab.dart
app/lib/features/home/widgets/practice_tab.dart
app/lib/features/home/widgets/groups_tab.dart
app/lib/features/home/widgets/library_tab.dart
app/lib/features/home/widgets/account_sheet.dart
app/lib/features/home/widgets/legal_sheet.dart
app/lib/features/home/session_history_screen.dart
app/lib/features/home/session_detail_screen.dart
app/lib/core/ui/app_bottom_nav.dart
app/lib/core/ui/app_sidebar.dart
app/lib/core/utils/date_format.dart
app/lib/core/utils/units.dart
app/lib/features/auth/auth_validators.dart
app/lib/features/auth/widgets/auth_brand_panel.dart
app/lib/features/practice/widgets/practice_topbar.dart
app/lib/features/practice/widgets/practice_footer.dart
app/lib/features/practice/widgets/question_card.dart
app/lib/features/practice/widgets/transcript_card.dart
app/lib/features/practice/widgets/media_card.dart
app/lib/features/practice/widgets/question_map_sheet.dart
app/lib/features/practice/widgets/result_view.dart
app/lib/features/practice/widgets/score_ring.dart
app/lib/features/practice/widgets/review_banner.dart
app/lib/features/practice/widgets/setup_controls.dart
app/lib/features/leaderboard/leaderboard_providers.dart
app/lib/features/leaderboard/widgets/leaderboard_summary_card.dart
```
**Sửa**
```
app/lib/features/home/home_screen.dart
app/lib/features/auth/login_screen.dart
app/lib/core/firebase/auth_repository.dart
app/lib/core/firebase/progress_repository.dart
app/lib/core/firebase/leaderboard_repository.dart
app/lib/core/firebase/providers.dart
app/lib/core/router/app_router.dart
app/lib/features/practice/setup_sheet.dart
app/lib/features/practice/practice_screen.dart
app/lib/features/practice/group_view.dart
app/lib/features/practice/audio_player_widget.dart
app/lib/features/practice/passage_widgets.dart
app/lib/features/practice/session_controller.dart
app/lib/features/practice/result_screen.dart
app/lib/features/exam/exam_setup.dart
app/lib/features/groups/groups_screen.dart
app/lib/features/groups/group_round_screen.dart
app/lib/features/groups/join_group_screen.dart
app/lib/features/groups/round_setup_sheet.dart
app/lib/features/offline/offline_packs_screen.dart
app/lib/features/leaderboard/leaderboard_screen.dart
app/lib/features/home/install_guide.dart
app/lib/core/update/update_checker.dart
```
**Test sửa/thêm:** xem §7.1–7.2.

### Phase 3 — Web 16:9
Chủ yếu sửa các file UI đã thêm ở Phase 2 (Home shell/widgets, Practice topbar/group_view/widgets, ResultView, LoginScreen, AppSheet/Exam/Account) + `app_breakpoints.dart`; không cần file mới bắt buộc (có thể tách `home_wide_grid.dart` nếu muốn).

### Phase 4 — Android parity
**Thêm**
```
app/lib/core/ui/haptics.dart
app/test/safe_area_test.dart
app/test/predictive_back_test.dart
app/test/haptics_test.dart
```
**Sửa**
```
app/lib/main.dart
app/lib/core/theme/blue_study_theme.dart
app/lib/core/ui/app_bottom_nav.dart
app/lib/core/ui/app_sheet.dart
app/lib/features/home/home_screen.dart
app/lib/features/practice/practice_screen.dart
app/lib/features/practice/widgets/practice_topbar.dart
app/lib/features/practice/widgets/practice_footer.dart
app/lib/features/auth/login_screen.dart
app/lib/features/practice/setup_sheet.dart
app/lib/features/exam/exam_setup.dart
app/lib/features/groups/round_setup_sheet.dart
app/lib/features/home/widgets/account_sheet.dart
app/android/app/src/main/AndroidManifest.xml
app/android/app/src/main/res/values/styles.xml
app/android/app/src/main/res/values-night/styles.xml
app/android/app/src/main/res/values-v31/styles.xml
app/android/app/src/main/kotlin/com/toeicpractice/toeic_app/MainActivity.kt (nếu cần)
```

### Phase 5 — QA / docs / release
**Sửa/thêm**
```
app/test/* (cập nhật + test mới §7.1–7.2)
docs/DESIGN.md (thêm mục Blue Study UI port)
AGENTS.md (cập nhật trạng thái — không commit secrets)
app/pubspec.yaml (version bump khi release)
```

---

## 10. Thứ tự thực hiện & commit plan

| Bước | Nội dung | Commit message gợi ý | Verify gate |
|---|---|---|---|
| 0 | Audit (bước này) | — (chỉ `plan.md`) | Plan được duyệt |
| 1 | Theme foundation + splash + admin isolation | `Add Blue Study theme foundation and motion tokens` | `flutter analyze`, theme test, admin test/build, web build |
| 2.1 | Home shell 5 tab + bottom nav + tabs content + account sheet + history providers | `Port Blue Study home shell with tabbed navigation` | home tests, widget tests, web mobile manual |
| 2.2 | Auth rewrite + reset password + legal | `Port Blue Study auth screen with validation` | auth tests, web login/signup/forgot |
| 2.3 | Setup sheet | `Restyle session setup sheet with Blue Study` | setup tests |
| 2.4 | Practice P1–P7 + pinned media + widgets | `Port Blue Study practice screens and pinned media layout` | practice/reading/landscape/exam tests, web manual |
| 2.5 | Result/Review | `Restyle result and review screens` | result/review tests |
| 2.6 | Groups/Offline/Leaderboard/Exam/Group round | `Apply Blue Study components to groups, offline and leaderboard` | full `flutter test`, offline_ui tests, web manual |
| 3 | Wide 16:9 | `Add Blue Study wide layout for web` | wide manual matrix, tests |
| 4 | Android parity | `Add Android edge-to-edge, haptics and predictive back parity` | emulator manual, tests, release APK build |
| 5 | QA + docs + deploy + release | `Verify Blue Study port on web and Android` + release commit | full QA checklist, admin regression, deploy, APK + latestAndroidVersion |

---

## 11. Quyết định cần duyệt trước khi code

1. **Contrast**: có được phép chỉnh `text3` light (và/hoặc gradient/primary text) để đạt WCAG AA 4.5:1 không? Các token bắt buộc (primary/bg/surface/text/listening/reading) giữ nguyên; đề xuất chỉnh `text3` light → `#5C6E8A` (đo lại) và dùng `primaryStrong` cho chữ/link; nút gradient cần kiểm tra lại tương phản chữ trắng.
2. **Tổng câu/bài mỗi part** cho card Luyện tập: (a) thêm field optional `questionCount` vào `meta/partIndex_{part}` + cập nhật CLI `sync-partindex` (admin UI không đổi) — chính xác nhất; (b) derive từ số đề × số câu chuẩn TOEIC (P1 6, P2 25, P3 39, P4 30, P5 30, P6 16, P7 54) — không đổi backend nhưng có thể lệch nếu bank có câu generated; (c) chỉ hiện “Đã làm X <unit>” khi thiếu tổng. Đề xuất (a) + fallback (c); nếu không muốn đụng tools thì chọn (b).
3. **Transcript unlock**: làm theo DESIGN §8.5 + `p3.html` (hiện card transcript sau khi trả lời ít nhất 1 câu, lần mở đầu khi còn câu chưa trả lời hiện confirm spoiler) hay giữ hiện tại (chỉ hiện sau khi trả lời hết group)? Đề xuất theo DESIGN §8.5.
4. **Lịch sử/Phiên gần đây**: mở lại phiên đã lưu ở mức nào? (a) summary + xem lại đầy đủ (cần `SessionController.loadFinished` + fetch groups theo `groupIds`; tốn reads, cần xử lý offline/thiếu group); (b) chỉ summary read-only (không review); (c) chỉ list, tap mở lại phiên nếu còn trong bộ nhớ. Đề xuất (a), fallback (b) khi offline/thiếu group; có thể tách Phase 2b nếu muốn giảm rủi ro.
5. **Icons**: thêm dependency `flutter_svg` + bundle SVG từ design-lab (đúng icon Google/headphones/nav) hay dùng Material Icons (không thêm dependency, lệch icon)? Đề xuất `flutter_svg` (bản stable ≥7 ngày), thêm asset vào `service_worker.js` CORE.
6. **Breakpoint practice split**: giữ 840 (theo M12 hiện có) hay đổi 900 (theo CSS design)? Đề xuất 840 cho practice split, 900 cho shell/auth/result/P1 wide.
7. **P1 wide split & P7 mobile tabs cho ảnh đơn**: xác nhận đổi hành vi/test hiện tại theo design (`p1.html`, `p7.html`)? Đề xuất có.
8. **Scope chips ở tab Luyện tập**: (a) chỉ seed scope cho setup lần kế tiếp (ephemeral, không ghi đè `ScopeStore` đến khi bấm trong sheet); (b) bỏ chips ở tab (chỉ giữ trong setup); (c) đồng bộ global cho mọi part (dễ sai). Đề xuất (a).
9. **Mục tiêu tuần**: hằng số 100 câu (đúng design) hay thêm setting `weeklyGoal` trong `UserSettings` + AccountSheet? Đề xuất hằng số 100 trước, thêm setting sau (tránh codegen freezed).
10. **Terms/Privacy**: owner cung cấp nội dung tiếng Việt hay chấp nhận placeholder ngắn trong `LegalSheet` (ghi rõ “bản tóm tắt, sẽ cập nhật”)? Đề xuất placeholder được duyệt trước khi release.
11. **Email verification**: có gửi `sendEmailVerification` sau đăng ký (không chặn đăng nhập) không? Đề xuất có.
12. **Theme mode**: wire `users.settings.theme` (mặc định system) cho learner; admin không đổi — xác nhận.
13. **Ngưỡng màu ring Result**: đề xuất ≥80% `correctBright`, ≥50% `readingBright`, <50% `wrongBright`; xác nhận.
14. **Pending sync card**: chuyển hẳn sang tab Thư viện (Home chỉ còn 4 mục) — xác nhận; nếu muốn luôn thấy trên Home thì cần phá quy ước “Home chỉ 4 mục”.

---

## 12. Rủi ro ảnh hưởng test / feature hiện có & cách giảm thiểu

| Rủi ro | Ảnh hưởng | Giảm thiểu |
|---|---|---|
| Sửa `AppTheme` làm đổi màu admin | Admin “giữ nguyên” bị phá | Tách `AppTheme.learnerLight/Dark`; giữ nguyên `AppTheme.light/dark`; test/build admin |
| Home restructure | `home_screen_test`, `offline_ui_test` fail; người dùng mất thói quen; pending sync/packs bị ẩn | Cập nhật test cùng commit; đưa pending sync/packs sang tab Thư viện; giữ deep link `/groups`, `/offline`; kiểm tra offline flow |
| Test cũ phụ thuộc text/layout: `LÀM THEO ĐỀ`, `LISTENING`, `(A)`, `VerticalDivider`, `image on top`, `ĐỀ ĐÃ TẢI` | Nhiều test fail dây chuyền | Cập nhật test có chủ đích (§7.1), giữ chuỗi quan trọng nơi có thể; giữ `VerticalDivider` trong split để giảm churn |
| Auth thêm method vào `AuthRepository` | Fake trong `widget_test` không compile | Cập nhật fake; thêm test validators; kiểm tra Google popup/Safari và reset password thật |
| Query sessions + leaderboard summary | Tăng reads Firestore (free quota), offline lỗi | `limit: 50`, cache provider, fallback cache/empty; không query khi locked/signed-out; đo reads; không dùng collectionGroup |
| Lịch sử mở lại phiên cần fetch groups | Tốn reads, offline thiếu group, state controller phức tạp | Chỉ fetch khi người dùng mở session; fallback summary; không đổi `pendingSession`/resume; tách feature nếu cần |
| P3/P4 pinned + landscape thấp | Overflow/che nội dung; mất audio controls | Dùng Expanded/scroll đúng; compact cho height thấp; test 800×400, 700×360, 360×640; kiểm tra emulator |
| P1 wide split / P7 tabs đơn | Đổi hành vi + test; P7 scroll/zoom | Cập nhật test; giữ pinch recognizer không chặn scroll; test multi-image scroll |
| Transcript unlock sớm (nếu chọn §8.5) | Lộ đáp án sớm hơn; đổi logic | Confirm spoiler; chỉ practice; test mode/review giữ nguyên; có thể giữ hành vi cũ nếu không duyệt |
| Bottom nav custom painter/notch | Clip badge, lệch vị trí, jank | Test 320/360/390/430 width; badge ngoài clip; AnimationController dispose đúng; reduced motion; kiểm tra web/Android |
| `flutter_svg` + asset mới | Bundle size, offline thiếu icon | Pin version cũ ≥7 ngày; thêm asset vào service worker CORE; fallback Material icon nếu asset lỗi; test offline reload |
| Contrast token | Chữ nhỏ khó đọc | Audit WCAG; chỉnh `text3`/dùng `primaryStrong`; không đổi token bắt buộc |
| Edge-to-edge/predictive back | Nội dung bị che; back behavior đổi | SafeArea toàn bộ; `PopScope` test; emulator Android 15; nếu predictive back lỗi có thể tắt flag tạm |
| Theme mode wiring | Dark mode lộ màn chưa polish; rebuild app | Chỉ learner; test light/dark các màn chính; admin không đổi |
| Deep link/`_lockedRoutes` | `/history`, `?tab=` bypass lock hoặc mất redirect | Thêm `/history` vào `_lockedRoutes`; `?setup`/`?exam` vẫn qua redirect; test exam_unlock |
| Release/deploy | Quên buildNumber, sai tên APK, cache hosting | Theo đúng AGENTS: bump version, `--no-web-resources-cdn`, rename APK, tag, release, cập nhật `latestAndroidVersion`; không commit secrets |

---

## 13. Ghi chú không nằm trong phạm vi port (giữ nguyên / theo dõi riêng)

- Logic reviewed-gate của giải thích (`explanationStatus == reviewed`) hiện chưa được enforce ở client (chỉ admin dùng); port này **không đổi** để tránh phá dữ liệu/hành vi hiện có — nên xử lý ở task riêng nếu cần.
- Phím tắt `T` (transcript) / `E` (explanation) có trong DESIGN §8.3 nhưng chưa có trong code; không thêm trong port này (tránh xung đột với input/nhập liệu), ghi nhận để làm sau.
- Admin UI/theme/route: không đổi.
- `tools/`, rules, index, dữ liệu Firestore: không đổi (trừ quyết định §11.2 nếu được duyệt).
- `design-lab/` giữ nguyên làm reference; không copy vào build.

---

*Hết plan — chờ duyệt trước khi bắt đầu Phase 1.*
