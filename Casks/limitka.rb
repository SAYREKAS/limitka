cask "limitka" do
  version "0.1.0"
  sha256 "6d3265686ddcafc925d334787b7af66cacecbbb54f506c088178a61aceb5f9c6"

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
