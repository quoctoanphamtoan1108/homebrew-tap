# Homebrew tap

This repository distributes macOS packages and their versioned release assets.

## MacSide

MacSide manages windows and workspaces from the menu bar and keyboard. It includes the `macside` command, background agent and Settings. The universal app runs on macOS 13 or later on Apple Silicon and Intel. Check [Homebrew platform support](https://docs.brew.sh/Support-Tiers) separately.

[MacSide downloads and release notes](https://github.com/quoctoanphamtoan1108/homebrew-tap/releases?q=macside-v). A package becomes installable once its Cask appears on the main branch. No GitHub login is needed for public downloads.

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
