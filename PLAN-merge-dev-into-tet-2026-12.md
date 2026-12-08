# Kế hoạch Tích hợp Commit từ nhánh `dev` sang `tet` (01/12/2026 – 08/12/2026)

> **Ngày lập kế hoạch**: 2026-12-08  
> **Nhánh đích**: `tet` (local `HEAD` tại `2cd16327`; `origin/tet` tại `c8c5a77f` — local đang đi trước 13 commit chưa push)  
> **Nhánh nguồn**: `origin/dev` / `upstream/dev` (đồng bộ 1:1 tại `6108b26b`, cập nhật ngày 2026-12-07; ngày 2026-12-08 chưa có commit mới)  
> **Nguyên tắc**: Giữ nguyên 100% các tùy chỉnh riêng trên nhánh `tet`; ưu tiên kết hợp tính năng mới từ `dev`; chỉ thay thế bản `tet` khi code mới từ `dev` vượt trội rõ ràng và phải báo cáo chi tiết từng điểm thay đổi.

---

## 1. Mục tiêu & Hiện trạng Git (01/12/2026 – 08/12/2026)

### Tổng quan 2 đợt commit từ 01/12/2026 đến hôm nay
Toàn bộ thay đổi trên `origin/dev` / `upstream/dev` từ sau mốc `6b4b8bd2` (01/12/2026) đến `6108b26b` (08/12/2026) gồm **23 commit**, chia thành 2 đợt:

1. **Đợt 1 — ĐÃ tích hợp tại local (`01/12/2026` – `06/12/2026`, 12 commit `6b4b8bd2..8bc67cf8`)**:
   - Đã được merge vào nhánh local `tet` trong commit `2cd16327` (`chore(merge): integrate latest commits from dev into tet (2026-12-01 to 2026-12-06)`).
   - Chưa được push lên `origin/tet` (nên `origin/tet` vẫn ở `c8c5a77f`).
2. **Đợt 2 — CẦN tích hợp mới (`06/12/2026` – `08/12/2026`, 11 commit `8bc67cf8..6108b26b`)**:
   - Chưa có trên nhánh `tet` và chưa có trên nhánh local `dev` (local `dev` đang ở `8bc67cf8`, chậm hơn `origin/dev` 11 commit).
   - Phạm vi ảnh hưởng: **71 file** (`+4513 / -262` dòng), gồm **34 file mới**, **26 file chỉ sửa trên `dev`**, **8 file giao nhau (Git auto-merge)** và **3 file xung đột thực sự (conflict)**.

### Mục tiêu cụ thể
1. Tích hợp trọn vẹn **11 commit mới nhất** (`8bc67cf8..6108b26b`) từ `origin/dev` vào nhánh `tet` (hoàn thiện toàn bộ mốc `01/12/2026` – `08/12/2026`).
2. Giải quyết chính xác **3 file conflict** (`index.html`, `package.json`, `package-lock.json`) và hậu kiểm ngữ nghĩa **8 file giao nhau (auto-merge)** để bảo toàn toàn bộ tùy chỉnh của `tet`.
3. Cài đặt dependency mới (`busboy`, `@types/busboy`) đồng bộ với `package-lock.json` mà không phá vỡ cấu trúc tách `dependencies` / `devDependencies` của nhánh `tet`.
4. Kiểm chứng toàn diện (TypeScript backend, Vite frontend, `check:env`, `check:licenses`, ESLint backend/frontend) và lập báo cáo chi tiết trước khi push.

### Cảnh báo & Rủi ro quan trọng

> [!IMPORTANT]
> **Trạng thái `origin/tet` và nhánh local `tet`**: Local `tet` đang có sẵn commit merge Đợt 1 (`2cd16327`, đi trước `origin/tet` 13 commit) và chưa push. Khi thực thi Đợt 2, tiếp tục merge trực tiếp trên `HEAD` (`2cd16327`) để giữ nguyên lịch sử tích hợp từ `01/12/2026` đến `08/12/2026`; KHÔNG reset hay rebase mất `2cd16327`.

> [!WARNING]
> **Bắt buộc tạo nhánh backup trước khi merge**: Tạo nhánh `backup/tet-before-dev-merge-20261208` trỏ vào `2cd16327` trước khi chạy `git merge` để đảm bảo khả năng rollback tức thì.

> [!WARNING]
> **Dependency mới & License Check (`busboy` / `package-lock.json`)**: Đợt 2 thêm thư viện runtime `busboy` (`^1.6.0`, kéo theo `streamsearch@1.1.0`) và `@types/busboy` (`^1.5.5`) để parse multipart webhook của Plex/Emby. Vì nhánh `tet` đã tùy chỉnh chuyển toàn bộ gói frontend sang `devDependencies` (để Docker production image nhẹ hơn), **tuyệt đối không** dùng `--theirs` cho `package.json` hay `package-lock.json`, và bắt buộc chạy `npm install` + `npm run check:licenses` sau khi resolve conflict.

> [!NOTE]
> **File kế hoạch untracked**: File `PLAN-merge-dev-into-tet-2026-12.md` đang ở trạng thái untracked trong thư mục gốc. Không `git add` file này vào commit merge mã nguồn (trừ khi người dùng yêu cầu lưu lại).

---

## 2. Danh sách Commit trong giai đoạn `01/12/2026` – `08/12/2026`

### A. 11 Commit MỚI cần tích hợp (`8bc67cf8..6108b26b`)

| # | Hash | Ngày | Nhóm | Nội dung thay đổi |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `e8c3dbf2` | 2026-12-06 | Jellyfin | `feat(jellyfin)`: cho phép tính dừng xem trong đoạn end credits là đã xem (cấu hình theo từng user) |
| 2 | `95bdda53` | 2026-12-07 | Watch-state | `refactor(watch-state)`: gom toàn bộ luồng pushed events qua một đầu vào thống nhất (`acceptPushedEvent`) |
| 3 | `65ad587b` | 2026-12-07 | Watch-tracking | `feat(watch-tracking)`: nhận lịch sử xem từ webhook của Plex, Jellyfin và Emby (`addon/lib/mediaServers/*`, thêm `busboy`) |
| 4 | `13d5ed5f` | 2026-12-07 | Notifications | `feat(notifications)`: gửi thông báo lượt phát, đánh dấu và tập mới đến Discord, Home Assistant, Alexa (Voice Monkey) và JSON webhook (`addon/lib/notifications/*`) |
| 5 | `ce9a4ebd` | 2026-12-07 | Frontend UI | `feat(notifications)`: thêm tab cài đặt Notifications trên giao diện cấu hình |
| 6 | `0e802fdb` | 2026-12-07 | Frontend UI | `feat(notifications)`: hướng dẫn cấu hình Home Assistant từng bước ngay trong `LinkEditor` |
| 7 | `4d030ae0` | 2026-12-07 | Licensing | `fix(license)`: đưa module `notifications` và `mediaServers` vào phạm vi FSL (`LICENSING.md`) và cập nhật `scripts/check-licenses.mjs` (`MPL-2.0`, `DECLARED` cho `busboy`/`streamsearch`) |
| 8 | `615970f1` | 2026-12-07 | Notifications | Gửi kèm danh sách thể loại (`genres`) và cờ `anime` trong mọi payload thông báo |
| 9 | `97580f33` | 2026-12-07 | Notifications | `feat(notifications)`: nhận cấu hình thời gian chờ pause theo mili-giây (`NOTIFICATION_PAUSE_SETTLE_MS`) |
| 10 | `67e42f4f` | 2026-12-07 | Sign-in / Auth | `feat(sign-in)`: hỗ trợ "Keep me signed in" bằng session cookie trên thiết bị cho cả Dashboard (admin key) và trang cấu hình (password), kèm tùy chọn "Sign out on all devices" (`configSession.ts`, `dashboardKeySession.ts`) |
| 11 | `6108b26b` | 2026-12-07 | Configure / PWA | `fix(configure)`: dùng icon độ phân giải cao (`/pwa/icon-192.png`, `/pwa/apple-touch-icon.png`) cho trang cấu hình khi ghim ra màn hình chính |

### B. 12 Commit ĐÃ tích hợp sẵn tại local commit `2cd16327` (`6b4b8bd2..8bc67cf8`)
Đã có đủ trong nhánh `tet` (từ `409b3fae` ngày 02/12 đến `8bc67cf8` ngày 06/12: MovieLens refused ratings, MAL past season filter, HTTP status error caching, Jellyfin favourites sort / WebSocket sessions / Node 24.23 poster cache / original-language audio / torrent & usenet versions / IntroDB end credits, configurable TMDB/TVDB/TVmaze TTL, watch-state dismiss & pushedPlays). Sẽ được liệt kê lại trong báo cáo tổng kết cuối cùng để người dùng theo dõi đầy đủ mốc `01/12` – `08/12`.

---

## 3. Phân loại 71 File ảnh hưởng & Chiến lược Xử lý Conflict

Mô phỏng bằng `git merge-tree --write-tree --name-only --messages HEAD origin/dev` xác nhận chính xác phân loại sau:

- **34 file mới hoàn toàn** (`addon/lib/configSession.ts`, `addon/lib/dashboardKeySession.ts`, 9 file `addon/lib/mediaServers/*`, 14 file `addon/lib/notifications/*`, 9 file UI/hooks `configure/src/*`): **Merge sạch, 0 xung đột**.
- **26 file chỉ thay đổi trên `origin/dev`** (`LICENSING.md`, `addon/lib/configAccess.ts`, `addon/lib/jellyfin/*`, `addon/lib/playSources.ts`, `addon/lib/signinGate.ts`, `addon/lib/watchTracking.ts`, `configure/src/contexts/AdminContext.tsx`, `configure/src/components/layout/Header.tsx`, `configure/src/components/SettingsLayout.tsx`, `configure/src/components/sections/WatchTrackingSettings.tsx`, `scripts/check-licenses.mjs`, v.v.): **Merge sạch, không chạm tùy chỉnh `tet`**.
- **8 file giao nhau (Git auto-merge thành công, bắt buộc hậu kiểm logic)**.
- **3 file xung đột thực sự (Conflict)**.

### A. Chiến lược xử lý 3 File Conflict

#### 1. `index.html` — **Đề xuất: THAY THẾ BẰNG BẢN MỚI CỦA `origin/dev` (Báo cáo chi tiết)**
- **Tùy chỉnh hiện tại trên `tet`**: Chỉ khác về định dạng thụt lề (`<head>`/`<body>` không indent, gộp thẻ `<meta name="description" ... />` thành 1 dòng, line ending CRLF). **Không có tùy chỉnh tính năng hay nội dung nào.**
- **Code mới của `origin/dev` (`6108b26b`)**:
  - Thay `<link rel="apple-touch-icon" href="/favicon.png" />` bằng:
    - `<link rel="icon" href="/pwa/icon-192.png" type="image/png" sizes="192x192" />`
    - `<link rel="apple-touch-icon" href="/pwa/apple-touch-icon.png" sizes="180x180" />`
  - Đã kiểm tra thực tế: cả `public/pwa/icon-192.png` và `public/pwa/apple-touch-icon.png` đều đã tồn tại sẵn trong repo nhánh `tet`.
- **Quyết định**: Nhận bản `origin/dev` vì hiển thị icon sắc nét hơn khi thêm trang cấu hình ra Home Screen (iOS/Android/PWA) và triệt tiêu khác biệt format gây conflict giả cho các lần merge sau.

#### 2. `package.json` — **Đề xuất: KẾT HỢP CẢ HAI (Giữ 100% tùy chỉnh `tet` + thêm 2 gói từ `dev`)**
- **Tùy chỉnh hiện tại trên `tet` (PHẢI GIỮ NGUYÊN)**:
  1. `scripts.check:env`: Dùng cú pháp escape ngoặc kép `\"` để chạy được trên Windows PowerShell/CMD (bản `dev` dùng nháy đơn `'...'` sẽ lỗi trên Windows).
  2. Tách biệt rạch ròi `dependencies` (chỉ gồm runtime backend) và `devDependencies` (đưa toàn bộ thư viện chỉ build frontend như `react`, `@radix-ui/*`, `@dnd-kit/*`, `@tanstack/*`, `recharts`, `framer-motion`, `lucide-react`, `d3-geo`, `world-atlas`... sang `devDependencies` để tối ưu Docker production image).
- **Code mới của `origin/dev` (`65ad587b`)**:
  - Thêm `"busboy": "^1.6.0"` vào `dependencies` (runtime backend dùng trực tiếp tại `addon/lib/mediaServers/multipart.ts`).
  - Thêm `"@types/busboy": "^1.5.5"` vào `devDependencies`.
- **Quyết định**: Giữ nguyên toàn bộ cấu trúc `package.json` của `tet` và chỉ bổ sung đúng 2 dòng `"busboy": "^1.6.0"` (vào `dependencies`) và `"@types/busboy": "^1.5.5"` (vào `devDependencies`).

#### 3. `package-lock.json` — **Đề xuất: GIỮ NỀN `tet` + TÁI TẠO BẰNG `npm install`**
- **Nguyên nhân xung đột**: Do chênh lệch vị trí các gói frontend giữa `dependencies` và `devDependencies` (`"dev": true`) giữa `tet` và `dev`, trong khi `dev` thêm 3 entry mới (`busboy@1.6.0`, `streamsearch@1.1.0`, `@types/busboy@1.5.5`).
- **Quyết định**: Không chỉnh sửa thủ công file lock. Lấy lại `package-lock.json` của `tet` (`git checkout --ours package-lock.json`) sau khi đã resolve xong `package.json`, rồi chạy `npm install` để npm tự đồng bộ lockfile và cài `busboy` + `@types/busboy` vào `node_modules`. Hậu kiểm bằng `npm run check:licenses`.

---

### B. Danh sách 8 File Giao Nhau (Auto-Merge) cần Hậu kiểm Logic

| # | File | Tùy chỉnh của `tet` cần bảo vệ | Thay đổi mới từ `origin/dev` | Tiêu chí hậu kiểm |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `addon/index.ts` | Các route/middleware tùy chỉnh (Franchise, RT, user activity tracking, cold-store, Redis diagnostics, dashboard API riêng) | Gắn `dashboardKeySession.attachKeySession`; thêm routes `/webhooks/media-server/:userUUID/:key`, `/api/media-server/:userUUID/status`, `/api/notifications/:userUUID/{status,test}`, `/api/config/session/:userUUID`, `/api/dashboard/auth/session`, `/api/dashboard/auth/sessions/close-all`; refactor `/watch_state/push` sang `acceptPushedEvent`; mở rộng `requireDashboardAdmin` hỗ trợ `req.adminKeySession` | Kiểm tra không trùng route, không mất middleware tracking/metrics của `tet`, `requireDashboardAdmin` bảo vệ đúng các route admin tùy chỉnh của `tet`. |
| 2 | `addon/lib/configApi.js` | Cấu hình `KEEP_ALIVE` và `connections: 25` trên `ProxyAgent`/`Agent` cho Gemini dispatcher | Tích hợp `configSession` (`holdsConfigSession`, `renewConfigSession`, `openConfigSession`) và `configAccess.holdsConfig` khi load/save config | Xác nhận `KEEP_ALIVE` & dispatcher `tet` nguyên vẹn; flow mở/lưu config có session cookie hoạt động đúng. |
| 3 | `addon/lib/databaseCore.ts` | `stmtCache` (`prepareCached`), SQLite `journal_size_limit` + periodic WAL checkpoint timer, PostgreSQL pool config (`DATABASE_POOL_MAX`, idle/connect timeouts) | Thêm `stampLinks` + `rememberEpisodeLinks` trong `saveUserConfig`; thêm `deletePreferences` & `listPreferenceOwners`; gọi `endConfigSessions` trong `setUserPassword` | Xác nhận `deletePreferences` và `listPreferenceOwners` chạy qua `runQuery`/`allQuery` (tự tận dụng `prepareCached` của `tet`), không mất WAL checkpoint hay PG pool config. |
| 4 | `addon/lib/settingsRegistry.ts` | 5 setting tùy chỉnh: `LITE_MODE`, `ENABLE_REDIS_DIAGNOSTICS`, `ENABLE_REDIS_LOG`, `ENABLE_USER_REQUEST_TRACKING`, `ENABLE_REDIS_PERIODIC_REPORT` | Thêm 10 setting mới: `MEDIA_SERVER_WEBHOOKS`, `MEDIA_SERVER_STATUS_WRITE_SECONDS`, `NOTIFICATION_LINKS*` (7 biến), `SIGN_IN_REMEMBER_DAYS` | Kiểm tra không trùng key, đủ trường metadata, pass `npm run check:env`. |
| 5 | `addon/types/index.ts` | Trường tùy chỉnh `overviewLanguage?: string` trong `UserConfig` | Thêm `mediaServerScrobbling`, `mediaServerWebhookKey`, `jellyfinCreditsWatched`, `creditsWatched` (trong `jellyfinUsers`) | Xác nhận `overviewLanguage` vẫn nguyên vẹn và biên dịch `tsc` 0 lỗi. |
| 6 | `configure/src/components/dashboard/Dashboard.tsx` | Tối ưu `loading={usersQuery.isLoading && !usersQuery.data}` cho `DashboardUsers` (tránh flicker khi refetch) | Thêm switch "Keep me signed in on this device" trong `AdminLoginModal` và dropdown "Sign out on this device / Sign out on all devices" trong `AdminStatusBadge` | Xác nhận 2 chỗ `loading={usersQuery.isLoading && !usersQuery.data}` còn nguyên; UI login/logout mới tương thích với `UserManagementModal.tsx` (tùy chỉnh `Last Active` của `tet` gửi same-origin cookie tự động). |
| 7 | `configure/src/contexts/config.ts` | Trường `overviewLanguage?: string` trong `AppConfig` | Thêm `creditsWatched?: boolean` trong `JellyfinUser`; thêm types `NotificationEvent`, `NotificationKind`, `NotificationLink` và các trường liên quan | Xác nhận `overviewLanguage` không bị mất và type frontend sạch lỗi. |
| 8 | `configure/src/lib/settingsSearchIndex.ts` | Tách mô tả `general.language` ("Language for titles.") và thêm mục tìm kiếm `general.overviewLanguage` ("Description Language") | Thêm các mục tìm kiếm cho `Media Server Webhooks` và tab `Notifications` | Xác nhận mục `general.overviewLanguage` nguyên vẹn và không trùng `id` tìm kiếm. |

> [!TIP]
> **Ghi chú về `LITE_MODE` (tùy chỉnh của `tet`)**: Đã kiểm tra module mới `addon/lib/notifications/episodes.ts` — module này chỉ đọc các cấu hình thực sự có bật thông báo tập mới (`listPreferenceOwners('notification-episodes')`) và gắn vào vòng chạy `episodeAlerts` sẵn có, không tạo background warmer nặng mới. Khi triển khai thực tế vẫn kiểm tra nhanh luồng gọi từ `episodeAlerts.ts` để đảm bảo không ảnh hưởng `LITE_MODE`.

---

## 4. Chuỗi Phụ thuộc & Phân công Tác chiến

```mermaid
flowchart LR
    P1["Phase 1: Backup & Sync Refs\n(Git Specialist)"] --> P2["Phase 2: Merge & Resolve 3 Conflicts\n(Backend + Build Specialist)"]
    P2 --> P3["Phase 3: npm install & Hậu kiểm 8 Auto-Merge\n(Backend + Frontend Specialists)"]
    P3 --> P4["Phase 4: Build, Env, License & Lint\n(QA / Verification Specialist)"]
    P4 --> P5["Phase 5: Commit Merge & Báo cáo chi tiết\n(Git / Release Specialist)"]
```

### Chuỗi phụ thuộc bắt buộc
1. `T-01` (Check trạng thái) → `T-02` (Tạo nhánh backup) → `T-03` (Cập nhật local `dev` & chạy `git merge --no-commit --no-ff origin/dev`).
2. `T-04` (`index.html`), `T-05` (`package.json`) → `T-06` (`package-lock.json` + `npm install`) — **phải hoàn tất cài `busboy` & `@types/busboy` trước khi build/check-licenses**.
3. `T-07`, `T-08` (Hậu kiểm 8 file auto-merge backend & frontend) → `T-09`..`T-14` (Toàn bộ bộ kiểm chứng tự động).
4. Toàn bộ kiểm chứng PASS 100% → `T-15` (Review staged diff) → `T-16` (Tạo commit merge) → `T-17` (Báo cáo chi tiết).

---

## 5. Lộ trình Thực thi Chi tiết (Phase-by-Phase)

### Phase 1: Chuẩn bị, Backup & Đồng bộ Refs (`Git Specialist`)
- **T-01**: Kiểm tra trạng thái working tree (`git status`), đảm bảo không có sửa đổi code dở dang (chỉ có file kế hoạch untracked).
- **T-02**: Tạo nhánh dự phòng `backup/tet-before-dev-merge-20261208` từ `HEAD` (`2cd16327`).
- **T-03**: Cập nhật fast-forward nhánh local `dev` theo `origin/dev` (`git fetch --all --prune` và `git branch -f dev origin/dev`) để đồng bộ tham chiếu cục bộ.

### Phase 2: Merge `origin/dev` & Giải quyết 3 Conflict (`Backend + Build Specialist`)
- **T-04**: Chạy `git merge --no-commit --no-ff origin/dev` để giữ trạng thái chưa commit phục vụ kiểm chứng.
- **T-05**: Xử lý conflict `index.html`: áp dụng bản `origin/dev` (thêm `/pwa/icon-192.png` và `/pwa/apple-touch-icon.png`), ghi nhận vào danh sách mục thay thế tốt hơn.
- **T-06**: Xử lý conflict `package.json`: giữ nguyên 100% `scripts.check:env` (Windows-safe) và cấu trúc tách `dependencies`/`devDependencies` của `tet`; thêm `"busboy": "^1.6.0"` vào `dependencies` và `"@types/busboy": "^1.5.5"` vào `devDependencies`.
- **T-07**: Xử lý conflict `package-lock.json`: chạy `git checkout --ours package-lock.json` rồi chạy `npm install` để cập nhật lockfile chuẩn và cài đặt `busboy`, `streamsearch`, `@types/busboy`.

### Phase 3: Hậu kiểm 8 File Auto-Merge & Kiểm tra Tương thích (`Backend + Frontend Specialists`)
- **T-08 (Backend Audit)**: Kiểm tra diff sau merge của 5 file backend (`addon/index.ts`, `addon/lib/configApi.js`, `addon/lib/databaseCore.ts`, `addon/lib/settingsRegistry.ts`, `addon/types/index.ts`) — xác nhận mọi tùy chỉnh `tet` (`overviewLanguage`, `LITE_MODE`, Redis diagnostics, `KEEP_ALIVE`, `prepareCached`, WAL checkpoint, PG pool, routes tùy chỉnh) đều nguyên vẹn và tương thích với code mới.
- **T-09 (Frontend Audit)**: Kiểm tra diff sau merge của 3 file frontend (`configure/src/components/dashboard/Dashboard.tsx`, `configure/src/contexts/config.ts`, `configure/src/lib/settingsSearchIndex.ts`) và xác nhận tương thích với `configure/src/components/UserManagementModal.tsx` (tính năng `Last Active` của `tet` hoạt động bình thường với cookie `keySession`).

### Phase 4: Kế hoạch Kiểm chứng (`QA / Verification Specialist`)
- **T-10 (Tự động — Backend TypeScript Build)**: Chạy `npm run build:backend` (`tsc -p tsconfig.backend.json`) — yêu cầu 0 lỗi.
- **T-11 (Tự động — Frontend Vite Build)**: Chạy `npm run build` (`vite build`, chạy kèm `prebuild`: `generate:build-info` & `notices`) — yêu cầu 0 lỗi biên dịch và đóng gói UI mới (Notifications tab, MediaServerSetup, Keep me signed in).
- **T-12 (Tự động — Env Registry Check)**: Chạy `npm run check:env` — xác nhận toàn bộ 10 biến môi trường mới từ `dev` và 5 biến tùy chỉnh của `tet` đều khớp `settingsRegistry.ts`.
- **T-13 (Tự động — License Check)**: Chạy `npm run check:licenses` — xác nhận `busboy`, `streamsearch`, `LICENSING.md` và toàn bộ production dependencies của `tet` vượt qua kiểm tra giấy phép.
- **T-14 (Tự động — ESLint)**: Chạy `npm run lint:backend` và `npm run lint:frontend` — xác nhận không phát sinh lỗi lint mới trên các file merge/conflict.
- **T-15 (Thủ công — Diff Review)**: Chạy `git status` và `git diff --cached --stat`, đảm bảo không stage nhầm file untracked (`PLAN-merge-dev-into-tet-2026-12.md`) hay file build tạm ngoài phạm vi.

### Phase 5: Hoàn tất & Báo cáo Chi tiết (`Git / Release Specialist`)
- **T-16**: Tạo commit merge chuẩn quy ước repo:  
  `chore(merge): integrate latest commits from dev into tet (2026-12-06 to 2026-12-07)`
- **T-17**: Xuất báo cáo chi tiết cho người dùng gồm:
  1. Tổng hợp đầy đủ cả 23 commit giai đoạn `01/12/2026` – `08/12/2026` (12 commit Đợt 1 đã có ở `2cd16327` + 11 commit Đợt 2 vừa merge).
  2. Bảng đối chiếu chi tiết từng conflict và từng file giao nhau (giữ gì của `tet`, ghép gì từ `dev`, thay thế gì tốt hơn — cụ thể `index.html` — kèm lý do rõ ràng).
  3. Kết quả thực tế của từng lệnh kiểm chứng (`build:backend`, `build`, `check:env`, `check:licenses`, `lint:backend`, `lint:frontend`).
  4. Hướng dẫn kiểm tra và xác nhận khi người dùng muốn `git push origin tet` (lưu ý đẩy cả 2 đợt merge từ `c8c5a77f`).
