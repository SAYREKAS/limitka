cask "limitka" do
  version "0.1.1"
  sha256 "d82eba797c2ef2b1be7676dc2189bf03291aa53f8c8b6febd9253f7bee0ff378"

  url "https://github.com/SAYREKAS/limitka/releases/download/v#{version}/Limitka.dmg"
  name "Limitka"
  desc "Shows Claude Code limits against an even pace"
  homepage "https://github.com/SAYREKAS/limitka"

  depends_on macos: :ventura

  app "Limitka.app"

  uninstall quit: "io.github.limitka"

  zap trash: "~/Library/Preferences/io.github.limitka.plist"

  caveats <<~EOS
    Limitka is not notarized by Apple. After the first launch is blocked, allow it in
    System Settings > Privacy & Security.
  EOS
end
