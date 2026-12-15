# GitStride 社区发布与宣传文案

本文档汇总面向中英文开发者社区的发布文案，内容以当前 macOS 与 iOS 客户端实际能力为准，便于发布前直接复制与按需微调。

---

## 1. 阮一峰科技爱好者周刊（GitHub Issue 自荐）

**标题：**

```text
GitStride：原生 macOS / iOS 的 GitHub Projects 客户端
```

**正文：**

```markdown
**GitStride（迹程）** 是一款开源（MIT）的原生 GitHub Projects 客户端，基于 Swift 6 与 Apple 原生框架开发，支持 macOS 14+ 和 iOS。

之前一直用 Linear 管理个人项目，触及免费版配额上限后迁回了 GitHub Projects，但网页端操作偏重、多仓库待办分散，且自带的 PR 自动化不支持「关联多个 PR 全部合并后才关闭 Issue」。于是基于开源项目 GitBoard 重构并扩展了这款客户端，数据完全以 GitHub Projects 为准：

- **常驻菜单栏 + 三种原生视图**：菜单栏可随时速查和快速创建 Issue；主界面支持看板、表格和路线图（支持拖拽调整排期并写回 GitHub）。
- **退出客户端也生效的 PR 自动化**：提供可自部署的 Cloudflare Worker 服务，支持根据 Draft / Ready / 全部关联 PR 合并等状态自动流转 Issue。
- **跨仓库「我的工作」**：聚合所有分配给自己的 Issue、发起的 PR 和待 Review 的 PR，与「关注项目」分开管理。
- **本地快照 + 完整键盘流**：借鉴 local-first 思路缓存项目快照，操作即时响应，支持完整方向键导航、`⌘K` 命令面板、单键操作与多选。

- 开源仓库：https://github.com/zwyyy456/gitstride
- 官方网站：https://gitstride.hyperseek.tech/zh-cn
- macOS 下载：https://github.com/zwyyy456/gitstride/releases
- iOS 下载（非国区）：https://apps.apple.com/app/gitstride/id6815105988
```

---

## 2. Hacker News（Show HN）

> 注意：HN 标题上限 80 字符；正文仅在**空行**处分段。

**Title（77 chars）：**

```text
Show HN: GitStride – Native macOS/iOS client for GitHub Projects (Swift, MIT)
```

**URL：**

```text
https://github.com/zwyyy456/gitstride
```

**Text：**

```text
Hi HN,

I used Linear for personal projects for about six months and really liked its speed and keyboard workflow, but once I started juggling multiple repos I hit the free tier issue limit. Since my code was already on GitHub, I moved back to GitHub Projects.

Using the web UI every day was rough—too many tabs, slow round-trips, scattered cross-repo work, and built-in PR automation couldn't handle "only mark Done when all linked closing PRs are merged."

So I took yogesharc/GitBoard as a starting point and heavily refactored and extended it in Swift 6 into GitStride. GitHub Projects stays the single source of truth; the app just puts a fast native client on top:

- Menu bar + main window (macOS 14+): Quick lookup and issue creation from the menu bar (> title repo:owner/repo @me #bug), plus native Board, Table, and Roadmap views with drag-to-reschedule.

- End-to-end keyboard navigation: Navigate the sidebar with arrows, press → to jump straight into a project, move across Board/Table/Roadmap items, hit ↩ to open details and Esc to return with focus restored. Includes ⌘K command palette, single-key actions (C/S/A/L/P/E), multi-select (X, ⇧↑/↓, ⌘A), and inline Markdown editing (⌘P preview, ⌘S save).

- PR status automation (optional Cloudflare Worker): Runs even when the app is closed. Keeps issues In Progress while a draft PR is open, moves to In Review (configurable) when ready, and only marks Done once all linked closing PRs are merged. You can self-host the worker on your own Cloudflare account.

- "My Work" vs. "Followed Projects": Aggregates assigned issues, authored PRs, and review requests across repos (even if they aren't in any project), separately from your active projects.

- iOS app (iOS 17+): Built on the same codebase for checking projects, reading Markdown descriptions, and updating issues on mobile.

Current caveats: supports GitHub.com personal and org projects (no GHES yet), and PR automation currently targets personal projects. On macOS it supports OAuth Device Flow or reusing existing gh CLI credentials.

MIT licensed. Happy to answer questions or hear how others handle multi-repo work on GitHub.

Website: https://gitstride.hyperseek.tech

macOS Releases: https://github.com/zwyyy456/gitstride/releases

iOS App Store: https://apps.apple.com/app/gitstride/id6815105988
```

**中文对照：**

> 大家好，
>
> 过去半年我一直用 Linear 管理个人项目，很喜欢它的响应速度和键盘流，但同时推进多个仓库后很快就碰到了免费版的 Issue 数量上限。既然代码本来就在 GitHub 上，我决定迁回 GitHub Projects。
>
> 不过网页端当主力用起来挺别扭——标签页太多、每次点击都要等网络往返、跨仓库待办分散，内置的 PR 自动化也处理不了「关联多个 closing PR 时全部合并才算完成」的场景。
>
> 于是我以 `yogesharc/GitBoard` 为起点，用 Swift 6 做了大幅重构和扩展，做出了 GitStride。数据完全以 GitHub Projects 为准，客户端只负责提供顺手的原生体验：
>
> - **菜单栏 + 主窗口（macOS 14+）：** 菜单栏弹窗可随时速查或快速创建 Issue（`> title repo:owner/repo @me #bug`）；主窗口支持原生看板、表格和路线图，路线图可直接拖拽调整排期。
> - **完整的键盘导航：** 侧栏用方向键切换项目，按 `→` 直接进入当前项目；在看板、表格、路线图间用键盘移动，`↩` 打开详情，`Esc` 返回并恢复原条目焦点。内置 `⌘K` 命令面板、单键操作（`C/S/A/L/P/E`）、多选（`X`、`⇧↑/↓`、`⌘A`）和原地 Markdown 编辑（`⌘P` 预览、`⌘S` 保存）。
> - **PR 状态自动化（可选 Cloudflare Worker）：** 退出客户端也照常运行。有 Draft PR 时保持 In Progress，Ready PR 按配置进入 In Review，只有全部关联的 closing PR 合并后才进入 Done。支持部署到你自己的 Cloudflare 账号。
> - **「我的工作」与「关注项目」分离：** 跨仓库聚合分配给我的 Issue、我发起的 PR 和待我 Review 的 PR（哪怕不在任何 Project 里），与正在推进的核心项目分开管理。
> - **iOS 客户端（iOS 17+）：** 基于同一套底层代码，方便在手机上查看项目、阅读 Markdown 正文和更新 Issue。
>
> 目前的限制：支持 GitHub.com 个人和组织 Projects（暂不支持 GHES），PR 自动化目前仅针对个人 Projects。macOS 端支持 OAuth 设备码登录，也可以直接复用本机已有的 `gh` CLI 凭据。
>
> MIT 协议开源。欢迎交流问题，也想听听大家在 GitHub 上是怎么管理多仓库开发的。

---

## 3. Reddit（`r/macapps` / `r/github` / `r/opensource`）

### 3.1 `r/macapps`（符合 `[OS]` 前缀 + PCP 规范）

> 注意：`r/macapps` 要求开源 App 标题以 `[OS]` 开头，正文遵循 **PCP（Problem / Comparison / Pricing）** 结构，并提供隐私政策等透明度链接。

**Title：**

```text
[OS] GitStride – Free, native SwiftUI macOS client for GitHub Projects
```

**Body：**

```markdown
**Problem:**
Using GitHub Projects in the browser every day feels slow and fragmented—too many tabs, slow round-trips, scattered cross-repo work, and built-in PR automation can't wait until *all* linked closing PRs are merged before marking an issue Done.

**Comparison:**
- **vs. GitHub Projects (Web):** GitStride keeps GitHub Projects as the single source of truth, but adds a menu bar popover for quick capture (`> title repo:owner/repo @me #bug`), local snapshot caching, full keyboard navigation (`⌘K`, single-key actions, multi-select, `Esc` focus restoration), a cross-repo "My Work" inbox, and an optional self-hostable Cloudflare Worker for multi-PR status automation. GitHub's web UI still wins on admin settings, GitHub Enterprise Server support, and full parity with newer GitHub web features.
- **vs. Linear:** Linear is still far more polished for large teams, cycles, integrations, and real-time collaboration. GitStride is for developers who want a fast, native macOS keyboard workflow without leaving GitHub or hitting free-tier issue caps.

**Pricing & Links:**
100% free and open source (MIT). Runs on macOS 14+ (supports OAuth Device Flow or reusing existing `gh` CLI credentials; credentials are stored in macOS Keychain, no telemetry or third-party tracking). Companion iOS app is also available.

- GitHub: https://github.com/zwyyy456/gitstride
- macOS Releases: https://github.com/zwyyy456/gitstride/releases
- Website: https://gitstride.hyperseek.tech
- Privacy Policy: https://gitstride.hyperseek.tech/privacy
- iOS App Store: https://apps.apple.com/app/gitstride/id6815105988
```

**中文对照：**

> **问题（Problem）：**
> 每天在浏览器里用 GitHub Projects 很割裂也偏慢——标签页一堆、每次操作都要等网络往返、跨仓库待办分散，内置 PR 自动化也做不到「等所有关联 closing PR 合并后才标记为 Done」。
>
> **竞品对比（Comparison）：**
> - **对比 GitHub Projects 网页版：** GitStride 以 GitHub Projects 为唯一数据源，但补上了菜单栏快速创建弹窗（`> title repo:owner/repo @me #bug`）、本地快照缓存、完整键盘导航（`⌘K`、单键操作、多选、`Esc` 返回恢复焦点）、跨仓库「我的工作」收件箱，以及可选可自部署的 Cloudflare Worker 多 PR 状态自动化。GitHub 网页版在后台管理设置、GHES 支持以及第一时间跟进最新网页特性方面依然更强。
> - **对比 Linear：** Linear 在大型团队协作、Cycles、第三方集成和实时协作体验上依然更成熟。GitStride 适合想留在 GitHub 生态、不受免费版 Issue 配额限制、又希望有顺手原生 macOS 键盘流的开发者。
>
> **价格与链接（Pricing & Links）：**
> 完全免费且采用 MIT 开源。支持 macOS 14+（OAuth 设备码登录或复用本机 `gh` CLI 凭据；凭据存于 macOS 钥匙串，无遥测或第三方追踪），同时提供配套 iOS 客户端。

---

### 3.2 `r/github` / `r/opensource`

**标题选项：**

- `r/github`: `I moved from Linear back to GitHub Projects, got tired of the web UI, and built an open-source native client`
- `r/opensource`: `GitStride (MIT) – Native SwiftUI macOS & iOS client for GitHub Projects with optional Cloudflare Worker PR automation`

**Body：**

```markdown
I moved from Linear back to GitHub Projects after hitting the free issue cap, but using GitHub Projects in the browser every day felt clunky—lots of tabs, slow round-trips, and missing multi-PR automation.

I ended up building **GitStride** in Swift 6 (heavily refactored and expanded from `yogesharc/GitBoard`). Everything still lives in GitHub Projects; it's just a faster native client with a few workflow fixes:

- **Menu bar popover:** Check progress or quick-create issues (`> title repo:owner/repo status:Todo @me #bug`) without opening the main window.
- **Board, Table, and Roadmap views:** Drag cards or timeline bars directly and sync back to GitHub.
- **Keyboard-first workflow:** Local snapshot caching, `→` from sidebar into a project, full arrow navigation with focus restoration on `Esc`, `⌘K` command palette, single-key actions (`C/S/A/L/P/E`), and multi-select (`X`, `⇧↑/↓`, `⌘A`).
- **Background PR automation:** Optional self-hosted Cloudflare Worker that keeps working when the app is closed, including waiting until *all* linked closing PRs are merged before marking an issue Done.
- **Cross-repo "My Work":** Pulls together assigned issues, open PRs, and review requests across all repos, separate from your followed projects.

It's MIT licensed and free. Runs on macOS 14+ (OAuth Device Flow or existing `gh` CLI login) and iOS 17+.

- GitHub: https://github.com/zwyyy456/gitstride
- macOS Releases: https://github.com/zwyyy456/gitstride/releases
- iOS App Store: https://apps.apple.com/app/gitstride/id6815105988
- Website: https://gitstride.hyperseek.tech
- Privacy Policy: https://gitstride.hyperseek.tech/privacy

Feedback and workflow suggestions are welcome.
```

**中文对照：**

> 碰到 Linear 免费版 Issue 上限后我迁回了 GitHub Projects，但每天在浏览器里用实在有点笨重——标签页一堆、每次操作都要等网络往返，也缺多 PR 合并自动化。
>
> 最后我用 Swift 6 做了 GitStride（在 `yogesharc/GitBoard` 基础上大幅重构和扩展）。所有数据依然留在 GitHub Projects，它只是一个更快的原生客户端，顺带补齐了几个工作流短板：
>
> - **菜单栏弹窗：** 不用打开主窗口就能看进度或快速建 Issue（`> title repo:owner/repo status:Todo @me #bug`）。
> - **看板、表格和路线图：** 直接拖拽卡片或时间条，松手同步回 GitHub。
> - **键盘优先体验：** 本地快照缓存，侧栏按 `→` 直接进项目，完整方向键导航并在 `Esc` 返回时恢复焦点，支持 `⌘K` 命令面板、单键操作（`C/S/A/L/P/E`）和多选（`X`、`⇧↑/↓`、`⌘A`）。
> - **后台 PR 自动化：** 可选、可自部署的 Cloudflare Worker，退出客户端依然生效，支持等**所有**关联的 closing PR 都合并后再标记为 Done。
> - **跨仓库「我的工作」：** 汇总所有仓库分配给我的 Issue、我发起的 PR 和待我 Review 的 PR，与关注项目分开。
>
> MIT 开源免费。支持 macOS 14+（OAuth 设备码或直接复用本机 `gh` CLI 登录）和 iOS 17+。欢迎提反馈和工作流建议。

---

## 4. Console.dev

- **Name:** `GitStride`
- **URL:** `https://github.com/zwyyy456/gitstride`

**Description：**

```text
GitStride is an open-source (MIT) native SwiftUI client for GitHub Projects on macOS and iOS. It pairs a menu bar quick-capture popover with native Board, Table, and Roadmap views backed by local snapshot caching and full keyboard navigation (⌘K, single-key actions, and multi-select). It also includes an optional, self-hostable Cloudflare Worker for PR-to-issue status automation (including waiting for all linked closing PRs to merge) that runs even when the app is closed.
```

**中文对照：**

> GitStride 是一款开源（MIT）的原生 SwiftUI GitHub Projects 客户端，支持 macOS 和 iOS。它将菜单栏快速捕获弹窗与原生看板、表格、路线图结合，采用本地快照缓存与完整键盘导航（`⌘K` 命令面板、单键操作与多选）。同时提供可选、可自部署的 Cloudflare Worker 服务，实现退出客户端也能持续运行的 PR 到 Issue 状态自动化（支持等待全部关联 closing PR 合并）。

---

## 5. Product Hunt

**Tagline（57 chars）：**

```text
Native macOS & iOS client for GitHub Projects (Open Source)
```

**Description：**

```text
GitStride is a native SwiftUI client for GitHub Projects—built for developers who want a fast, keyboard-driven workflow while keeping all issues, PRs, and project data in GitHub.

Features a menu bar popover, native Board/Table/Roadmap views, local snapshot caching with full keyboard navigation (⌘K and single-key actions), a cross-repo "My Work" inbox, and optional Cloudflare Worker PR automation that runs even when the app is closed. Free & MIT open source.
```

**Maker Comment：**

```text
Hey everyone!

I built GitStride after moving my personal projects from Linear back to GitHub Projects. I wanted everything to stay in GitHub, but missed the speed, keyboard flow, and reliable PR automation of a dedicated native app.

Built with Swift 6 (evolving from the open-source yogesharc/GitBoard project), GitStride keeps GitHub Projects as the single source of truth and focuses on four things:
1. Menu bar + 3 native views: Quick-create from the menu bar, or work in Board, Table, and Roadmap views with drag-to-reschedule.
2. Full keyboard navigation: Local snapshot caching, → from sidebar into a project, Esc focus restoration, ⌘K command palette, single-key actions, and multi-select.
3. Self-hostable Cloudflare Worker PR automation: Handles draft PRs and multiple linked closing PRs even when the app is quit.
4. Separate "My Work" & "Followed Projects": Keeps cross-repo PR reviews and stray issues from getting lost.

It's completely open source (MIT), runs on macOS 14+ (supports OAuth or existing gh CLI credentials) and iOS 17+. Would love to hear what you think!
```

**中文对照：**

> **Tagline：** 原生 macOS / iOS 的 GitHub Projects 客户端（开源）
>
> **简介：** GitStride 是一款原生 SwiftUI GitHub Projects 客户端，适合想要快速键盘工作流、同时希望把所有 Issue、PR 和项目数据都留在 GitHub 的开发者。支持菜单栏弹窗、原生看板/表格/路线图、本地快照缓存与完整键盘导航（`⌘K` 与单键操作）、跨仓库「我的工作」收件箱，以及退出客户端也能持续运行的可选 Cloudflare Worker PR 自动化。免费且采用 MIT 开源。
>
> **Maker 首评：** 大家好！把个人项目从 Linear 迁回 GitHub Projects 后，我做了 GitStride。我希望所有数据都留在 GitHub，但又很怀念原生客户端的速度、键盘流和靠谱的 PR 自动化。基于 Swift 6 开发（从开源项目 `yogesharc/GitBoard` 重构演进而来），GitStride 以 GitHub Projects 为唯一数据源，重点做了四件事：1. 菜单栏 + 三种原生视图；2. 完整键盘导航（本地快照缓存、侧栏按 `→` 进项目、详情 `Esc` 返回恢复焦点、`⌘K` 命令面板、单键操作和多选）；3. 可自部署的 Cloudflare Worker PR 自动化；4. 分离「我的工作」和「关注项目」。完全开源（MIT），支持 macOS 14+（OAuth 或复用现有 `gh` CLI 凭据）以及 iOS 17+。很想听听大家的想法！

---

## 6. X (Twitter) / Bluesky

> 建议搭配一段 20～30 秒的操作录屏（菜单栏速建 + 看板/路线图拖拽 + 键盘导航）。

```text
Moved from Linear back to GitHub Projects, got tired of the web UI, so I built a native macOS & iOS client in Swift 6.

GitStride (open source, MIT):
- Menu bar quick view & issue creation
- Native Board, Table & Roadmap views
- Local snapshot cache + full keyboard navigation (⌘K, single-key actions, multi-select)
- Optional Cloudflare Worker for multi-PR status automation

All data stays in GitHub Projects.

GitHub: https://github.com/zwyyy456/gitstride
Downloads: https://gitstride.hyperseek.tech

#macOS #SwiftUI #opensource #GitHub
```

**中文对照：**

> 从 Linear 迁回 GitHub Projects 后受不了网页端，用 Swift 6 做了个原生 macOS / iOS 客户端。
>
> GitStride（MIT 开源）：
> - 菜单栏速查与快速创建 Issue
> - 原生看板、表格和路线图视图
> - 本地快照缓存 + 完整键盘导航（`⌘K`、单键操作、多选）
> - 可选 Cloudflare Worker 实现多 PR 状态自动化
>
> 所有数据都留在 GitHub Projects。
