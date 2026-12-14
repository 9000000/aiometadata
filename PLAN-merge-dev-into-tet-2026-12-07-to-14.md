# Kế hoạch Tích hợp Commit từ nhánh `dev` sang `tet` (07/12/2026 – 14/12/2026)

> **Ngày lập kế hoạch**: 2026-12-14  
> **Nhánh đích**: `tet` (local `HEAD` đồng bộ `origin/tet` tại `16239fb1`, ngày 2026-12-13)  
> **Nhánh nguồn**: `origin/dev` và `upstream/dev` (đồng bộ 1:1 tại `ba7ab3ba`, ngày 2026-12-13; đã kiểm tra `git ls-remote` ngày 2026-12-14 chưa có commit mới hơn)  
> **Mốc tách (merge-base)**: `6108b26b` (2026-12-07, đã được tích hợp vào `tet` qua commit merge `a6b2d209`)  
> **Nguyên tắc**: Giữ nguyên 100% các tùy chỉnh riêng trên nhánh `tet`; kết hợp đầy đủ tính năng/sửa lỗi mới từ `dev`; chỉ thay thế logic cũ của `tet` khi code mới từ `dev` tốt hơn rõ ràng và bắt buộc báo cáo chi tiết từng thay đổi.

---

## 1. Mục tiêu & Hiện trạng Git (07/12/2026 – 14/12/2026)

### Tổng quan 2 đợt commit trong giai đoạn 07/12/2026 – 14/12/2026

| Đợt | Khoảng thời gian | Dải commit | Số lượng | Trạng thái trên `tet` |
| :--- | :--- | :--- | :---: | :--- |
| **Đợt trước (Đã merge)** | 06/12 – 07/12/2026 | `8bc67cf8..6108b26b` | 11 commit (10 commit ngày 07/12) | **ĐÃ CÓ** tại `a6b2d209` (đã push lên `origin/tet`) |
| **Đợt mới (Cần merge)** | 09/12 – 13/12/2026 | `6108b26b..ba7ab3ba` | **26 commit** | **CHƯA CÓ** trên `tet` và local `dev` (local `dev` đang chậm hơn `origin/dev` 26 commit) |

- Ngày **2026-12-08**: không có commit mới trên `dev`.
- Ngày **2026-12-14** (hôm nay): `git ls-remote` xác nhận cả `origin/dev` lẫn `upstream/dev` đều đang dừng tại `ba7ab3bae17662dc5959ab343f430e3d36879184`.
- **Phạm vi thay đổi đợt mới**: **54 file** (`+1346 / -220` dòng), đã mô phỏng chính xác bằng `git merge-tree --write-tree --name-only --messages HEAD origin/dev`:
  - **3 file mới hoàn toàn** (`A`): merge sạch.
  - **36 file chỉ sửa trên `origin/dev`**: merge sạch.
  - **12 file giao nhau (Git auto-merge thành công)**: cần hậu kiểm ngữ nghĩa và bảo toàn tùy chỉnh của `tet`.
  - **3 file xung đột thực sự (Conflict)**: `addon/index.ts`, `addon/lib/getTmdb.ts`, `addon/lib/mal.ts`.
  - **Không có gói npm dependency mới** nào được thêm hoặc nâng cấp (chỉ cập nhật version của chính `aio-metadata` trong `package.json` và `package-lock.json`).

### Mục tiêu cụ thể
1. Tích hợp trọn vẹn **26 commit mới nhất** (`6108b26b..ba7ab3ba`, phát hành `v4.3.0` và `v4.3.1` từ upstream) vào nhánh `tet`.
2. Giải quyết chính xác **3 file conflict** (`addon/index.ts`, `addon/lib/getTmdb.ts`, `addon/lib/mal.ts`) theo hướng **kết hợp điểm mạnh của cả hai nhánh**, không đánh mất tùy chỉnh nào của `tet`.
3. Hậu kiểm toàn bộ **12 file auto-merge** (bao gồm `databaseCore.ts`, `getCatalog.ts`, `posterCache/*`, `settingsRegistry.ts`, `types/index.ts`, `mdbList.ts`, `parseProps.js`, `Dashboard.tsx`, `config.ts`, `package.json`, `package-lock.json`) và xác nhận tương thích với `LITE_MODE`, `overviewLanguage`, `KEEP_ALIVE`, Redis diagnostics, Franchise/RT catalogs, và tối ưu clone/cache.
4. Kiểm chứng toàn diện (`build:backend`, `build`, `check:env`, `check:licenses`, `lint:backend`, `lint:frontend`) và xuất báo cáo chi tiết mọi thay đổi giữ lại / kết hợp / thay thế.

### Cảnh báo & Rủi ro quan trọng

> [!IMPORTANT]
> **Xung đột ngữ nghĩa ẩn trong `addon/index.ts` (bảo toàn clone-safety)**: Nhánh `tet` đã tùy chỉnh `respond()` để shallow-clone `payload`/`meta`/`metas` trước khi gọi `applyImageCachePrefix` và `stripReleaseAvailabilityForResponse` nhằm tránh mutate object nằm trong cache. Bản `origin/dev` thêm điều kiện `if (req.params?.forJellyfin !== '1')` nhưng vẫn gọi trên `data` (chưa clone). Khi resolve conflict **bắt buộc** giữ logic clone của `tet` và đặt điều kiện `if (req.params?.forJellyfin !== '1')` bao quanh `stripReleaseAvailabilityForResponse(payload)` — **tuyệt đối không** dùng `--theirs` hay gửi lại `data` gốc.

> [!WARNING]
> **Bắt buộc tạo nhánh backup trước khi merge**: Tạo nhánh `backup/tet-before-dev-merge-20261214` trỏ vào `16239fb1` trước khi thực thi `git merge` để đảm bảo khả năng rollback tức thì (giữ đúng thông lệ repo).

> [!WARNING]
> **Đồng bộ version Release Please (`4.2.3` → `4.3.1` vs nhánh bot `5.0.0`)**: Auto-merge `origin/dev` sẽ nâng `version` trong `package.json`, `package-lock.json`, `.release-please-manifest.json` từ `4.2.3` lên `4.3.1` và thêm 59 dòng `CHANGELOG.md` (`4.3.0` / `4.3.1`). Hiện remote có nhánh bot `origin/release-please--branches--tet--components--aio-metadata` (`29332a48`, `chore(tet): release 5.0.0`, ngày 2026-12-14) **chưa merge** vào `tet`. Mặc định kế hoạch đề xuất **nhận `4.3.1`** từ `origin/dev` (vì local `tet` đang ở `4.2.3` giống base `6108b26b`, khớp mã nguồn `v4.3.1`); nếu bạn muốn tự quản lý version riêng ở `4.2.3` (hoặc merge PR `5.0.0` sau), cần xác nhận lại trước khi thực thi.

> [!NOTE]
> **Nhánh `tet` đã có sẵn toàn bộ commit ngày 07/12/2026**: 10 commit ngày 2026-12-07 (cùng `e8c3dbf2` ngày 2026-12-06) về `acceptPushedEvent`, Media Server webhooks (Plex/Jellyfin/Emby + `busboy`), Notifications (Discord/HA/Alexa/JSON), `LICENSING.md`, "Keep me signed in" session cookie và sharp PWA home-screen icon đều đã được merge ở `a6b2d209`. Không cần cherry-pick hay merge lại.

> [!NOTE]
> **File kế hoạch untracked**: Khi tạo file `PLAN-merge-dev-into-tet-2026-12-07-to-14.md` ở trạng thái untracked, **không** `git add` file này vào commit merge mã nguồn (chỉ commit riêng nếu người dùng yêu cầu).

---

## 2. Danh sách Commit trong giai đoạn `07/12/2026` – `14/12/2026`

### A. 26 Commit MỚI cần tích hợp (`6108b26b..ba7ab3ba`)

| # | Hash | Ngày | Nhóm | Nội dung thay đổi |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `aace51cd` | 2026-12-11 | Images / Cache | `feat(images)`: ký segment `s.<sig>/` cho link image cache để truy cập art provider self-hosted (private/LAN) an toàn khi `POSTER_PROXY_ALLOW_PRIVATE` bật |
| 2 | `b9b13031` | 2026-12-09 | Jellyfin | `feat(jellyfin)`: đặt ngày phim watchlist trong Upcoming và lịch theo ngày phát hành tại nhà (`jellyfinFilmDates: 'home'`) |
| 3 | `4cc61e0d` | 2026-12-09 | Jellyfin | `fix(jellyfin)`: tính đã xem ngay khi bắt đầu end credits với người dùng bật tùy chọn tính credits |
| 4 | `703cdbd7` | 2026-12-09 | Notifications | `feat(jellyfin)`: tiếp tục gửi sự kiện pause/resume/stop đến notification links ngay cả sau khi lượt phát đã tính là đã xem |
| 5 | `1b79d815` | 2026-12-11 | TMDB / Cache | `fix(tmdb)`: nhớ tạm kết quả 404 (missing title/season) theo `TMDB_NOT_FOUND_CACHE_TTL` (mặc định 6h) thay vì gọi lại mỗi request; cache `movieCredits`/`tvCredits` và tái dùng `getTmdbImages` |
| 6 | `f273bf6a` | 2026-12-11 | Jellyfin / Live TV | `feat(jellyfin)`: hiển thị kênh Live TV đang xem trong danh sách sessions |
| 7 | `1959481b` | 2026-12-11 | Jellyfin | `fix(jellyfin)`: giữ các bản mirror của cùng một file trên host khác nhau thành các version riêng biệt |
| 8 | `11bcb5ec` | 2026-12-11 | Images | `fix(images)`: giải mã dấu ngoặc `{...}` bị URL-encode trong custom art patterns |
| 9 | `285a083b` | 2026-12-11 | Jellyfin / Live TV | `fix(jellyfin)`: tải logo kênh Live TV và ảnh chương trình trực tiếp từ client thay vì qua server |
| 10 | `24cc3881` | 2026-12-11 | Dashboard UI | `fix(dashboard)`: sửa vị trí thanh section Jellyfin sát ngay dưới header, bỏ khoảng trống phía trên |
| 11 | `0c26445e` | 2026-12-11 | Jellyfin | `fix(jellyfin)`: xếp hạng top shows của năm theo tổng số giờ xem thay vì số tập |
| 12 | `317e1b59` | 2026-12-11 | Dashboard UI | `fix(dashboard)`: căn khoảng cách số thứ tự 2 chữ số không che poster trong top 10 năm |
| 13 | `47b63c95` | 2026-12-11 | Jellyfin | `feat(jellyfin)`: API `catch-up` tính các show còn tập cần xem bù, thời lượng còn lại và nhịp độ xem (`catchUp.ts`) |
| 14 | `2917a63b` | 2026-12-11 | Dashboard UI | `feat(dashboard)`: thêm mục **Catch up** vào tab Jellyfin (`JellyfinCatchUp.tsx`) |
| 15 | `0a630bb8` | 2026-12-11 | Jellyfin | `feat(jellyfin)`: thêm API xóa một lượt xem khỏi lịch sử từ dashboard |
| 16 | `769b271b` | 2026-12-11 | Dashboard UI | `feat(dashboard)`: thêm nút `X` trên thẻ History để xóa một lượt xem |
| 17 | `3093bc2a` | 2026-12-13 | Jellyfin | `fix(jellyfin)`: loại bỏ người dùng đã xóa khỏi cấu hình ra khỏi lịch sử dashboard (`profileScope` hỗ trợ mảng profile) |
| 18 | `ec5bf9f7` | 2026-12-13 | Proxy | `feat(proxy)`: thêm `addon/utils/socksProxy.ts` hỗ trợ xoay vòng kết nối SOCKS theo tuổi (`SOCKS_PROXY_MAX_CONNECTION_AGE_MS`) và connect timeout (`SOCKS_PROXY_CONNECT_TIMEOUT_MS`) |
| 19 | `f5656ff3` | 2026-12-13 | Tags / Filters | `feat(tags)`: cho phép tag chỉ giữ lại các tựa phim thuộc những thể loại được chọn (`onlyGenres` / `inclusionGenres`) |
| 20 | `cdae3875` | 2026-12-13 | Catalogs | `fix(catalogs)`: tách page cursor theo dấu vân tay bộ lọc (`contentFilterPrint`) để không lẫn trang giữa các cấu hình khác filter |
| 21 | `386a7bcd` | 2026-12-13 | Collections UI | `fix(collections)`: đánh dấu rõ những thiết lập hiển thị mà app Jellyfin tuân theo |
| 22 | `92f18da8` | 2026-12-13 | Release | `chore(dev)`: release `4.3.0` |
| 23 | `e919166a` | 2026-12-13 | Release | `Merge pull request #966` (release-please `4.3.0`) |
| 24 | `8a188627` | 2026-12-13 | Proxy | `fix(proxy)`: ép `allowH2: false` (HTTP/1.1) khi đi qua SOCKS proxy giống mọi kết nối khác |
| 25 | `0d5e7f66` | 2026-12-13 | Release | `chore(dev)`: release `4.3.1` |
| 26 | `ba7ab3ba` | 2026-12-13 | Release | `Merge pull request #975` (release-please `4.3.1`) |

### B. 10 Commit ngày `2026-12-07` ĐÃ tích hợp sẵn tại `a6b2d209`
Bao gồm `95bdda53`, `65ad587b`, `13d5ed5f`, `ce9a4ebd`, `0e802fdb`, `4d030ae0`, `615970f1`, `97580f33`, `67e42f4f`, `6108b26b` (cùng `e8c3dbf2` ngày `2026-12-06`). Sẽ được nhắc lại ngắn gọn trong báo cáo tổng kết cuối cùng để bao quát trọn vẹn mốc `07/12/2026` – `14/12/2026`.

---

## 3. Phân loại 54 File ảnh hưởng & Chiến lược Xử lý Conflict

### Tổng hợp phân loại từ `git merge-tree`
- **3 file mới hoàn toàn** (`addon/lib/jellyfin/catchUp.ts`, `addon/utils/socksProxy.ts`, `configure/src/components/dashboard/JellyfinCatchUp.tsx`): merge sạch, 0 xung đột.
- **36 file chỉ thay đổi trên `origin/dev`** (`.env.example`, `.release-please-manifest.json`, `CHANGELOG.md`, `LICENSING.md`, `addon/lib/collectionBuilder/*`, `addon/lib/collectionExportRoutes.js`, `addon/lib/jellyfin/*`, `addon/lib/posterCache/{handler,proxyArt}.ts`, `addon/utils/{catalogFilters,releaseAvailability,tagExclusions}.ts`, các UI tag/dashboard/collection/users/hooks trong `configure/src/*`): merge sạch.
- **12 file giao nhau (Git auto-merge thành công, bắt buộc hậu kiểm ngữ nghĩa)**.
- **3 file xung đột thực sự (Conflict)**.

### A. Chiến lược xử lý 3 File Conflict

#### 1. `addon/index.ts` — **KẾT HỢP CẢ HAI (Giữ clone-safety của `tet` + thêm bypass Jellyfin của `dev`)**
- **Tùy chỉnh của `tet` (PHẢI GIỮ)**:
  - Trong `respond()`, shallow-clone `payload = { ...data }`, `payload.meta`, `payload.metas` (và `cloneForReleaseStrip`) để không bao giờ mutate object đang lưu trong cache.
  - Ngoài vùng conflict còn có `userActivityTracker`, `isLiteMode()`, các route Franchise / RT / Redis diagnostics / metrics của `tet`.
- **Thay đổi mới của `origin/dev` (`b9b13031`)**:
  - Thêm chú thích và điều kiện `if (req.params?.forJellyfin !== '1')` trước `stripReleaseAvailabilityForResponse(...)` để các lượt đọc nội bộ của Jellyfin giữ lại ngày phát hành tại nhà (`homeReleaseAt`).
- **Quyết định merge**:
  ```js
  // Jellyfin's own reads stay in the process and date films by their home release.
  if (req.params?.forJellyfin !== '1') {
    if (payload && typeof payload === 'object') {
      const cloneForReleaseStrip = (meta) => { ... };
      ...
    }
    stripReleaseAvailabilityForResponse(payload);
  }
  res.send(payload);
  ```
  *(Đặt toàn bộ block `cloneForReleaseStrip` + `stripReleaseAvailabilityForResponse(payload)` vào trong `if (req.params?.forJellyfin !== '1')` — vừa không mutate cache, vừa tiết kiệm luôn chi phí clone khi `forJellyfin === '1'`!)*

#### 2. `addon/lib/getTmdb.ts` — **KẾT HỢP CẢ HAI (Giữ negative-cache scrape & `KEEP_ALIVE` của `tet` + nhận `cachedTmdb` & `socksProxyDispatcher` của `dev`)**
- **Tùy chỉnh của `tet` (PHẢI GIỮ)**:
  - `scrapedImdbIdCache = new LRUCache<string, string | false>({ ... })` để negative-cache các lượt scrape IMDb ID thất bại trong 1 giờ.
  - `KEEP_ALIVE` + `connections: 32` cho `ProxyAgent`/`Agent` và `response.arrayBuffer().catch(() => undefined)` (drain body sạch giữ keep-alive socket).
  - Các `cacheWrapGlobal` với `{ sourceList: true }` cho `discoverMovie`, `discoverTv`, `getTmdbListDetails`, `getTmdbListItems`, `trending`.
  - Cải tiến fallback ngôn ngữ trong `getTranslations`.
- **Thay đổi mới của `origin/dev` (`1b79d815`, `ec5bf9f7`, `8a188627`)**:
  - `tmdbNotFoundTtl()`, `TMDB_NOT_FOUND`, `keepsNotFound`, `cachedTmdb()` để nhớ tạm các TMDB 404 (mặc định 6h qua `TMDB_NOT_FOUND_CACHE_TTL`).
  - Cache `movieCredits` / `tvCredits` và đổi 6 hàm `getTmdb{Movie,Series}{Poster,Background,Logo}` sang tái dùng `getTmdbImages()` (giảm request trùng lặp tới TMDB).
  - Chuyển SOCKS dispatcher sang `socksProxyDispatcher(proxyUrlObj)` (hỗ trợ HTTP/1.1 `allowH2: false`, connect timeout và xoay kết nối theo tuổi — **tốt hơn** bản `socksDispatcher` thô cũ).
- **Quyết định merge**: Giữ nguyên dòng `const scrapedImdbIdCache = new LRUCache<string, string | false>({` của `tet` và chèn toàn bộ block `tmdbNotFoundTtl` + `TMDB_NOT_FOUND` + `keepsNotFound` + `cachedTmdb` của `origin/dev` ngay phía trên nó. Điểm nâng cấp thay thế: dùng `socksProxyDispatcher` của `origin/dev` thay cho `socksDispatcher` thô (đã được Git auto-merge ở đoạn trên file — sẽ ghi rõ trong báo cáo).

#### 3. `addon/lib/mal.ts` — **KẾT HỢP + THAY THẾ PHẦN TỐT HƠN (Giữ `KEEP_ALIVE` của `tet` + thay `socksDispatcher` bằng `socksProxyDispatcher` của `dev`)**
- **Tùy chỉnh của `tet` (PHẢI GIỮ)**:
  - Import `KEEP_ALIVE` từ `../utils/httpClient` (đang được sử dụng trực tiếp ở `ProxyAgent`/`Agent` cho HTTP proxy và kết nối trực tiếp phía dưới file).
  - Bỏ ETag Redis cache cũ, thêm retry cho HTTP `500/502/503/504`, cache `searchAnime`, `getAnimeByVoiceActor`, `getCurrentSeasonRaw`, `hasPrequelOrParent`, xử lý `SKIP_CACHE` cho `429/405/JIKAN_DISABLED`.
- **Thay đổi mới của `origin/dev` (`ec5bf9f7`, `8a188627`)**:
  - Thay `socksDispatcher` bằng `const { socksProxyDispatcher } = require('../utils/socksProxy');` (hỗ trợ `allowH2: false`, `SOCKS_PROXY_CONNECT_TIMEOUT_MS`, `SOCKS_PROXY_MAX_CONNECTION_AGE_MS`).
- **Quyết định merge**:
  ```ts
  const { httpGet, KEEP_ALIVE }: any = require('../utils/httpClient');
  const { socksProxyDispatcher } = require('../utils/socksProxy');
  ```
  *(Bỏ `socksDispatcher` cũ, thay bằng `socksProxyDispatcher` tốt hơn của `origin/dev`, giữ nguyên `KEEP_ALIVE` của `tet`.)*

---

### B. Danh sách 12 File Giao Nhau (Auto-Merge) cần Hậu kiểm Logic

| # | File | Tùy chỉnh của `tet` cần bảo vệ | Thay đổi mới từ `origin/dev` | Tiêu chí hậu kiểm |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `addon/lib/databaseCore.ts` | `stmtCache`/`prepareCached`, `journal_size_limit`, periodic WAL checkpoint, PG pool config, bảng `user_stats` | Thêm helper `profileScope(profile, column)`; mở rộng `listPlaystateInProgressFor` & `listViewingHistory` nhận `string \| string[] \| null` | Xác nhận tất cả câu SQL qua `allQuery`/`getQuery` (tận dụng `prepareCached`), không mất `user_stats` / WAL / PG pool, placeholder `$1`/`$2`/`$3+` khớp Postgres & `?` khớp SQLite. |
| 2 | `addon/lib/getCatalog.ts` | `TMDB_IMAGE_BASE` `w342`, handlers `franchise.*` & `rt.*`, `{ sourceList: true }`, fix sort `tmdb.top` series | Thêm hậu tố `:f=${filterPrint}` vào `cursorKey` trong `getExternalAddonCatalog` bằng `contentFilterPrint(config)` | Xác nhận `franchise.*`, `rt.*`, `{ sourceList: true }` còn nguyên và `contentFilterPrint` được export từ `addon/utils/catalogFilters.ts`. |
| 3 | `addon/lib/posterCache/config.ts` | `DEFAULT_PROXY_MAX_AGE_DAYS = 3`, `getTlsSessionCacheMax()` mặc định `100` | Thêm `CACHE_SIGNATURE_SEGMENT`, `cacheSignatureSegment(url)`, chèn chữ ký vào `buildCachedUrl` | Xác nhận 2 giá trị tối ưu của `tet` không bị ghi đè; kiểm tra chữ ký `s.<sig>/` hoạt động khớp với `applyImageCachePrefix` trong `addon/index.ts`. |
| 4 | `addon/lib/posterCache/warmQueue.ts` | `counted = new LRUCache<string, true>({ max: 100000 })` (chống leak RAM) | Truyền `{ validators, allowPrivateHost: true }` khi `runOne` gọi `fetchImage` | Xác nhận `LRUCache` của `tet` nguyên vẹn và `allowPrivateHost: true` tương thích `fetchImage`. |
| 5 | `addon/lib/settingsRegistry.ts` | 5 setting tùy chỉnh: `LITE_MODE`, `ENABLE_REDIS_DIAGNOSTICS`, `ENABLE_REDIS_LOG`, `ENABLE_USER_REQUEST_TRACKING`, `ENABLE_REDIS_PERIODIC_REPORT` | Thêm 5 setting mới (`JELLYFIN_CATCH_UP_STALE_DAYS`, `JELLYFIN_CATCH_UP_PACE_WEEKS`, `SOCKS_PROXY_CONNECT_TIMEOUT_MS`, `SOCKS_PROXY_MAX_CONNECTION_AGE_MS`, `TMDB_NOT_FOUND_CACHE_TTL`) và cập nhật mô tả `POSTER_PROXY_ALLOW_PRIVATE`, `POSTER_CACHE_ALLOWED_HOSTS` | Kiểm tra không trùng key và pass `npm run check:env`. |
| 6 | `addon/types/index.ts` | `overviewLanguage?: string` | Thêm `jellyfinFilmDates?: 'home'` và `inclusionGenres?: string[]` | Xác nhận `overviewLanguage` nguyên vẹn, `tsc` 0 lỗi. |
| 7 | `addon/utils/mdbList.ts` | `KEEP_ALIVE`, `connections: 25`, `LRUCache` cho `rateLimitStates` | Thay `socksDispatcher` bằng `socksProxyDispatcher` (tốt hơn: HTTP/1.1 + connect timeout + xoay vòng theo tuổi) | Xác nhận `KEEP_ALIVE` + `LRUCache` nguyên vẹn và ghi nhận mục thay thế `socksProxyDispatcher` trong báo cáo. |
| 8 | `addon/utils/parseProps.js` | `overviewLanguage`, optional chaining `process.env.HOST_NAME?.startsWith('http')` | Thêm `decodeArtPlaceholders(pattern)` trong `resolveCustomArtUrl` và `hasShapePlaceholder` | Xác nhận logic `overviewLanguage` và `HOST_NAME?.` nguyên vẹn. |
| 9 | `configure/src/components/dashboard/Dashboard.tsx` | `loading={usersQuery.isLoading && !usersQuery.data}`, UI `Keep me signed in` | Chuyển `{openConfig}` vào bên trong `<Tabs>` (sửa layout khoảng trống tab Jellyfin) | Xác nhận 2 chỗ `loading=` còn nguyên, không lỗi JSX/TSX, không ảnh hưởng modal `UserManagementModal`. |
| 10 | `configure/src/contexts/config.ts` | `overviewLanguage?: string` | Thêm `onlyGenres?: string[]` trong `TagDef` và `jellyfinFilmDates?: 'home'` trong `AppConfig` | Xác nhận `overviewLanguage` nguyên vẹn, `vite build` 0 lỗi. |
| 11 | `package.json` | `scripts.check:env` (Windows-safe), tách `dependencies` (backend runtime) / `devDependencies` (frontend build) | Chỉ nâng `"version": "4.2.3"` → `"4.3.1"` | Xác nhận cấu trúc `dependencies`/`devDependencies` và `check:env` còn nguyên 100% (đã kiểm sơ bộ qua `git show 3bf98db5:package.json`). |
| 12 | `package-lock.json` | Đánh dấu `"dev": true` khớp `package.json` của `tet` | Chỉ nâng `"version": "4.2.3"` → `"4.3.1"` (ở root và `packages[""]`) | Kiểm tra `git diff HEAD -- package-lock.json` sau merge chỉ đổi đúng 2 dòng version (không thay đổi deps hay cờ `"dev": true`). |

> [!TIP]
> **Tương thích `LITE_MODE` (tùy chỉnh của `tet`)**: Đã kiểm tra sơ bộ `addon/lib/jellyfin/catchUp.ts` — module này chỉ đọc lazy khi người dùng mở mục Catch up trên dashboard (memo qua `LRUCache` max 100, không tạo timer/background job chạy ngầm), nên hoàn toàn thân thiện với `LITE_MODE`. Trong Phase 3 sẽ kiểm tra nhanh xem `catchUp.ts` hoặc `dashboardRoutes.ts` có khởi chạy bất kỳ interval mới nào không.

---

## 4. Chuỗi Phụ thuộc & Phân công Tác chiến

```mermaid
flowchart LR
    P1["Phase 1: Backup & Sync Refs\n(Git Specialist)"] --> P2["Phase 2: Merge & Resolve 3 Conflicts\n(Backend Specialist)"]
    P2 --> P3["Phase 3: Hậu kiểm 12 Auto-Merge & Docs/License\n(Backend + Frontend Specialists)"]
    P3 --> P4["Phase 4: Build, Env, License & Lint\n(QA / Verification Specialist)"]
    P4 --> P5["Phase 5: Commit Merge & Báo cáo chi tiết\n(Git / Release Specialist)"]
```

### Chuỗi phụ thuộc bắt buộc
1. `T-01` (Check trạng thái sạch) → `T-02` (Tạo nhánh backup) → `T-03` (Cập nhật local `dev` theo `origin/dev`) → `T-04` (`git merge --no-commit --no-ff origin/dev`).
2. `T-05` (`addon/index.ts`), `T-06` (`addon/lib/getTmdb.ts`), `T-07` (`addon/lib/mal.ts`) → hoàn tất resolve & `git add` cả 3 file conflict.
3. `T-08` (Hậu kiểm 8 file backend auto-merge + `socksProxy.ts` + `catchUp.ts`), `T-09` (Hậu kiểm 2 file frontend auto-merge + `DashboardJellyfin.tsx`/`JellyfinCatchUp.tsx`), `T-10` (Hậu kiểm `package.json`, `package-lock.json`, `.release-please-manifest.json`, `LICENSING.md`, `.env.example`).
4. `T-11`..`T-15` (Bộ kiểm chứng tự động) phải PASS toàn bộ trước khi `T-16` (Review staged diff) → `T-17` (Commit merge) → `T-18` (Báo cáo chi tiết).

---

## 5. Lộ trình Thực thi Chi tiết (Phase-by-Phase)

### Phase 1: Chuẩn bị, Backup & Đồng bộ Refs (`Git Specialist`)
- **T-01**: Chạy `git status` kiểm tra working tree sạch trước khi merge (chỉ cho phép file kế hoạch `PLAN-merge-dev-into-tet-2026-12-07-to-14.md` ở trạng thái untracked).
- **T-02**: Tạo nhánh dự phòng `backup/tet-before-dev-merge-20261214` từ `HEAD` (`16239fb1`).
- **T-03**: Chạy `git fetch --all --prune` (đảm bảo không sót commit phát sinh trong lúc thực thi) và fast-forward nhánh local `dev` theo `origin/dev` (`git branch -f dev origin/dev`). Nếu phát hiện commit mới hơn `ba7ab3ba`, dừng kiểm tra delta trước khi merge.

### Phase 2: Merge `origin/dev` & Giải quyết 3 Conflict (`Backend Specialist`)
- **T-04**: Chạy `git merge --no-commit --no-ff origin/dev` để giữ trạng thái staged phục vụ hậu kiểm và build test trước khi commit.
- **T-05**: Resolve `addon/index.ts` — giữ nguyên logic shallow-clone `payload`/`meta`/`metas` của `tet`, bọc `cloneForReleaseStrip` và `stripReleaseAvailabilityForResponse(payload)` trong `if (req.params?.forJellyfin !== '1')` kèm comment giải thích của `origin/dev`.
- **T-06**: Resolve `addon/lib/getTmdb.ts` — giữ `scrapedImdbIdCache = new LRUCache<string, string | false>({`, giữ `KEEP_ALIVE` + `connections: 32` + `arrayBuffer()` của `tet`, đồng thời nhận toàn bộ `tmdbNotFoundTtl`, `TMDB_NOT_FOUND`, `keepsNotFound`, `cachedTmdb` và `socksProxyDispatcher` của `origin/dev`.
- **T-07**: Resolve `addon/lib/mal.ts` — giữ `KEEP_ALIVE` từ `../utils/httpClient` và thay `socksDispatcher` bằng `socksProxyDispatcher` từ `../utils/socksProxy`.

### Phase 3: Hậu kiểm 12 File Auto-Merge & Kiểm tra Tương thích (`Backend + Frontend Specialists`)
- **T-08 (Backend Audit)**: Kiểm tra diff sau merge của `addon/lib/databaseCore.ts`, `addon/lib/getCatalog.ts`, `addon/lib/posterCache/config.ts`, `addon/lib/posterCache/warmQueue.ts`, `addon/lib/settingsRegistry.ts`, `addon/types/index.ts`, `addon/utils/mdbList.ts`, `addon/utils/parseProps.js`, cộng kiểm tra nhanh `addon/lib/jellyfin/catchUp.ts` (không có background timer phá `LITE_MODE`), `addon/lib/posterCache/handler.ts` + `proxyArt.ts`, và `addon/utils/socksProxy.ts` (kiểm tra `AgingDispatcher` đóng agent cũ an toàn). Xác nhận `applyImageCachePrefix` trên `tet` tương thích chữ ký `s.<sig>/` mới.
- **T-09 (Frontend Audit)**: Kiểm tra diff sau merge của `configure/src/components/dashboard/Dashboard.tsx`, `configure/src/contexts/config.ts` và xác nhận build/type của `JellyfinCatchUp.tsx`, `DashboardJellyfin.tsx`, `TagRulesPanel.tsx`, `JellyfinPlays.tsx`.
- **T-10 (Metadata / Manifest / License Audit)**: Kiểm tra `git diff HEAD -- package.json package-lock.json .release-please-manifest.json LICENSING.md .env.example` đảm bảo:
  - `package.json` giữ nguyên `scripts.check:env` Windows-safe và cấu trúc tách `dependencies` / `devDependencies` của `tet`.
  - `package-lock.json` chỉ đổi version `4.2.3` → `4.3.1` (hoặc giữ `4.2.3` nếu người dùng yêu cầu).
  - `LICENSING.md` đã thêm `addon/utils/socksProxy.ts`.
  - Kiểm tra **không** cần chạy `npm install` (vì không có dependency mới hay thay đổi version dependency nào).

### Phase 4: Kế hoạch Kiểm chứng (`QA / Verification Specialist`)
- **T-11 (Tự động — Backend TypeScript Build)**: Chạy `npm run build:backend` (`tsc -p tsconfig.backend.json`) — yêu cầu 0 lỗi.
- **T-12 (Tự động — Frontend Vite Build)**: Chạy `npm run build` (`vite build`, kèm `prebuild`: `generate:build-info` & `notices`) — yêu cầu 0 lỗi đóng gói UI (`JellyfinCatchUp`, `TagRulesPanel`, `History X`, `CollectionEditor`).
- **T-13 (Tự động — Env Registry Check)**: Chạy `npm run check:env` — xác nhận 5 biến mới từ `dev` và 5 biến tùy chỉnh của `tet` đều khớp `settingsRegistry.ts`.
- **T-14 (Tự động — License Check)**: Chạy `npm run check:licenses` — xác nhận `addon/utils/socksProxy.ts`, `LICENSING.md` và toàn bộ production deps hợp lệ.
- **T-15 (Tự động — ESLint)**: Chạy `npm run lint:backend` và `npm run lint:frontend` — xác nhận 0 lỗi lint mới trên các file merge/conflict.
- **T-16 (Thủ công — Diff Review)**: Kiểm tra `git status` và `git diff --cached --stat`, đảm bảo không stage nhầm file kế hoạch untracked hay file build sinh tạm ngoài phạm vi.

### Phase 5: Hoàn tất & Báo cáo Chi tiết (`Git / Release Specialist`)
- **T-17**: Tạo commit merge theo đúng quy ước repo:  
  `chore(merge): integrate latest commits from dev into tet (2026-12-09 to 2026-12-13, v4.3.0-v4.3.1)`
- **T-18**: Xuất báo cáo chi tiết cho người dùng gồm:
  1. Tổng hợp đầy đủ giai đoạn `07/12/2026` – `14/12/2026` (10 commit ngày 07/12 đã tích hợp sẵn ở `a6b2d209` + 26 commit mới vừa merge từ `6108b26b..ba7ab3ba`).
  2. Bảng đối chiếu chi tiết từng file conflict (3 file) và từng file auto-merge (12 file): giữ gì của `tet`, ghép gì từ `dev`, và **mọi chỗ thay thế bằng code tốt hơn của `dev`** (`socksProxyDispatcher` thay `socksDispatcher` trong `getTmdb.ts`, `mal.ts`, `mdbList.ts`; nâng cấp `getTmdbImages` & `cachedTmdb`; nâng version `4.3.1` nếu chọn giữ; ký URL image cache `s.<sig>/`) kèm lý do kỹ thuật rõ ràng.
  3. Kết quả thực tế của từng lệnh kiểm chứng (`build:backend`, `build`, `check:env`, `check:licenses`, `lint:backend`, `lint:frontend`).
  4. Ghi chú về nhánh PR bot `origin/release-please--branches--tet--components--aio-metadata` (`5.0.0`) và xác nhận trước khi `git push origin tet`.
