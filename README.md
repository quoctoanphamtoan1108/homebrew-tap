# Homebrew tap

This repository distributes macOS packages and their versioned release assets.

## MacSide

[MacSide](https://macside.sonoapp.org/) · [Hướng dẫn tiếng Việt](https://macside.sonoapp.org/guide/) · [English guide](https://macside.sonoapp.org/en/guide/)

MacSide manages windows and workspaces from the menu bar and keyboard. It includes the `macside` command, background agent and Settings. The universal app runs on macOS 13 or later on Apple Silicon and Intel. Check [Homebrew platform support](https://docs.brew.sh/Support-Tiers) separately.

[MacSide downloads and release notes](https://github.com/quoctoanphamtoan1108/homebrew-tap/releases?q=macside-v). A package becomes installable once its Cask appears on the main branch. No GitHub login is needed for public downloads.

### Hướng dẫn nhanh · Quick start

1. Mở **MacSide.dmg**, kéo MacSide vào **Applications** rồi mở ứng dụng. Nếu cài qua Homebrew, mở bản đã cài.
2. Bật MacSide trong **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng** để cho phép sắp xếp cửa sổ.
3. Mở hai cửa sổ trên cùng màn hình và thử **Control + Option + 2** để xếp thành hai cột.

Open the app from **Applications**. Enable MacSide in **System Settings → Privacy & Security → Accessibility**, then try **Control + Option + 2** with two windows on one display.

| Phím mặc định · Shortcut | Thao tác · Action |
| --- | --- |
| Option + Space | Đổi bố cục · Cycle layouts |
| Option + 1–8 | Chuyển nhóm · Switch workspace |
| Option + Shift + 1–8 | Chuyển cửa sổ và đi theo · Move and follow |
| Control + Option + P | Tìm lệnh · Open the command palette |

Mở **Settings → Hotkeys** để đổi phím tắt. Edit shortcuts in **Settings → Hotkeys**.

### Before installing a development build

Releases marked **ad-hoc** have no verified publisher identity or Apple notarization. macOS may block launch. Review the release and checksum before installing. Only open a build you trust. See [Apple’s guidance for opening apps safely](https://support.apple.com/102445). Keep Gatekeeper enabled.

### Install

Save your work and quit any previously installed MacSide. If you installed manually, back up your configuration and move the old app out of Applications before switching to Homebrew. Check for an existing `macside` on PATH. Keep just one installation.

```sh
brew install --cask quoctoanphamtoan1108/tap/macside
macside --version
open -a MacSide
```

Grant Accessibility in System Settings when prompted. MacSide can move and resize windows. The workspace strip uses app icons and window geometry.

### Upgrade or remove

Save your work and quit MacSide first. Use the appropriate command.

```sh
brew update
brew upgrade --cask quoctoanphamtoan1108/tap/macside
```

```sh
brew uninstall --cask quoctoanphamtoan1108/tap/macside
```

User settings stay in `~/.config/macside`. Check Accessibility and shortcuts after upgrades. For manual installs, download MacSide.dmg and its matching MacSide.dmg.sha256 from the same release, run `shasum -a 256 -c MacSide.dmg.sha256` and replace the closed app in Applications. Do not mix manual updates with Homebrew.

Report packaging problems through Issues. Omit private data, credentials and screenshots of sensitive windows.

## Tap checks

Pull requests and pushes to main run on disposable GitHub-hosted runners with read-only repository access. The lifecycle job requires regular, non-empty `LICENSE`, `README.md` and `Casks/macside.rb` files. A Tap awaiting its first real Cask fails this check. Do not use a placeholder checksum or release URL.

Every generated Cask declares its signing mode in one JSON comment. The development declaration is `# macside-release: {"signing": "adhoc"}`. The production declaration is `# macside-release: {"signing": "developer-id"}`. The latter requires the repository variable `MACSIDE_TEAM_ID` to pin the expected public Apple Team ID. The job verifies the actual signatures of all executables for both architectures. Production additionally requires a signed DMG, stapled notarization ticket and Gatekeeper acceptance. A missing, unknown or duplicate declaration fails. A production release cannot transition back to ad-hoc in an update.

The runner checks the PR base or the previous push commit. It reports an upgrade skip for first installs and equal versions. It rejects version rollbacks. Fresh installation still runs on an unchanged version. The tests check the Brew download digest, bundle and CLI versions, CLI link, installation channel, demo daemon status, shutdown, and byte-for-byte configuration preservation after upgrade and ordinary removal. Only the test app, tap and temporary directories are cleaned up. Results appear in the workflow summary.

From the Tap root, run `shellcheck -x ci/*.sh` and `bash ci/test.sh` for portable checks with Bash, jq and shasum. The tests exercise fixture parsing, control flow and failure handling without installing a package. Run the full lifecycle only on a clean hosted macOS runner. It uses the runner's Homebrew, Python 3, Git, jq and Apple command-line tools. Desktop permissions and actual window control still need manual testing.
