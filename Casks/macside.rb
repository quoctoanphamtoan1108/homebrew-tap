# macside-release: {"signing": "adhoc"}
cask "macside" do
  version "0.3.5"
  sha256 "c1b740a89ccd91d589f5e8f10ea79e17cd3a63204133187f570538065509225a"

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
