# GitStride · 迹程

English · [简体中文](README.zh-CN.md)

A native GitHub Projects app for Mac, iPhone, and iPad. On Mac, check projects from the menu bar, organize work in Board or Table, and edit issues without switching to the browser.

[Website](https://gitstride.hyperseek.tech) · [macOS Download](https://gitstride.hyperseek.tech/download) · [iPhone & iPad — App Store](https://apps.apple.com/app/gitstride/id6815105988) · [Documentation](https://gitstride.hyperseek.tech/docs) · [GitHub Releases](https://github.com/zwyyy456/GitStride/releases)

## Features

- **Menu bar and workspace** — check projects quickly, or open a full window with Board, Table, Roadmap, search, and filters.
- **My Work and local views** — automatically find assigned issues, your pull requests, and review requests across GitHub. No project following is required for these queries. Follow projects separately for cross-project views and monitoring.
- **Issue editing** — create issues and manage assignees, labels, milestones, parent/sub-issues, and dependencies.
- **Project notifications** — get configured reminders about status, assignment, and due dates while the app runs.
- **Optional PR automation** — update matching personal Projects as linked pull requests progress, even after you quit the app.

Available in English and Simplified Chinese. GitHub project names, custom statuses, and user content keep their original text.

## Quick start (macOS)

Requires **macOS 14 (Sonoma) or later** and a GitHub.com account. Desktop browsing supports personal and organization Projects; GitHub Enterprise Server is not supported.

1. [Download GitStride](https://gitstride.hyperseek.tech/download), extract the ZIP, and move the app into Applications.
2. Open the app, sign in under **Settings → GitHub → Account**, and follow the GitHub device authorization prompts.
3. Choose your personal account or organization and open an existing Project.

The GitHub Release build can also reuse a `gh` login; see the [getting started guide](https://gitstride.hyperseek.tech/docs/getting-started). PR automation uses separate, optional authorization and is not required to browse or edit projects.

When installing the GitHub App for PR automation, choose **All repositories** or **Only select repositories**. One automation connection covers the repositories included in that installation. The selected Project defines the status mapping used across matching personal Projects. See the [automation guide](https://gitstride.hyperseek.tech/docs/automation) for setup details.

Desktop OAuth requests `repo project read:org offline_access`; `repo` includes private repository access and code read/write permissions. OAuth credentials stay in macOS Keychain; the local project cache can contain unencrypted private content. See [privacy and permissions](https://gitstride.hyperseek.tech/privacy) for details.

## Documentation and support

- [Workspace and views](https://gitstride.hyperseek.tech/docs/workspace) — Board, Table, search, quick create, and My Work.
- [PR automation](https://gitstride.hyperseek.tech/docs/automation) — authorization, status rules, and pausing or deleting a connection.
- [Self-hosting](https://gitstride.hyperseek.tech/docs/self-hosting) — connect your own automation service; deployment steps are in the [Worker guide](Automation/README.md).
- [Troubleshooting](https://gitstride.hyperseek.tech/support) · [In-repository user guide](docs/usage.md) for Roadmap, command palette, and detailed workflows.

Report problems in [GitHub Issues](https://github.com/zwyyy456/GitStride/issues) with the app version, macOS version, and reproduction steps. Remove tokens and private content from diagnostics and screenshots.

## Building from source

The build has been verified with Xcode 27.2. macOS 14 is the app's deployment target, not the required version of Xcode.

```bash
git clone https://github.com/zwyyy456/GitStride.git gitstride
cd gitstride
xcodebuild -project GitStride.xcodeproj -scheme GitStride \
  -destination 'platform=macOS' build
```

Before building, open `GitStride.xcodeproj`, select the GitStride target, and choose your own development team under Signing & Capabilities. The command above uses the project’s signing configuration, including the signature required by Sparkle’s hardened-runtime library validation.

The `GITSTRIDE_OAUTH_CLIENT_ID` build setting is a public desktop OAuth App ID. For your own distribution, register an OAuth App, enable Device Flow, and set its Client ID on both app targets. Do not embed a Client Secret. The `GitStrideAppStore` scheme supports OAuth login only and excludes Sparkle.

The `GitStrideAppStore` target and scheme support native macOS and iPhone/iPad (iOS 17+); select the corresponding run destination in Xcode. The iPhone and iPad app is available on the [App Store](https://apps.apple.com/app/gitstride/id6815105988). See the [iOS guide](docs/ios.md) for its feature scope and build instructions.

See [validation commands](docs-index.md#4-常用验证命令), [architecture](architecture.md), and the [release guide](docs/releasing.md). Worker development separately requires Node.js 22 or later; instructions are in [Automation/README.md](Automation/README.md).

## Origin and license

GitStride originated from [yogesharc/GitBoard](https://github.com/yogesharc/GitBoard) and is now independently maintained and substantially reworked by [zwyyy456](https://github.com/zwyyy456). The original copyright notice is preserved alongside the current maintainer's notice.

Released under the [MIT License](LICENSE). The license is also included in the app bundle. GitStride is not affiliated with GitHub, Inc.

## Thanks

[LinuxDo](https://linux.do)
