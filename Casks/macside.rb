# macside-release: {"signing": "adhoc"}
cask "macside" do
  version "0.3.8"
  sha256 "2c554c9f8aeed1e1adc266be8dcc583f04d4728ea5472247b5d89c2203d2323a"

  url "https://github.com/quoctoanphamtoan1108/homebrew-tap/releases/download/macside-v#{version}/MacSide.dmg"
  name "MacSide"
  desc "Keyboard-driven tiling and workspace manager"
  homepage "https://github.com/quoctoanphamtoan1108/homebrew-tap#macside"

  depends_on macos: :ventura

  app "MacSide.app"
  binary "#{appdir}/MacSide.app/Contents/MacOS/macside"

  uninstall quit:   "app.macside.manager",
            script: {
              executable: "#{appdir}/MacSide.app/Contents/MacOS/macside-daemon",
              args:       ["--unregister-login-item"],
              sudo:       false,
            }

  caveats <<~EOS
    MacSide is ad-hoc signed and has not been notarized by Apple.
    macOS may block the first launch. Review https://support.apple.com/102445
  EOS
end
