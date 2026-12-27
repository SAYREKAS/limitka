cask "limitka" do
  version "0.1.2"
  sha256 "254168ac0f488540072869b5fdea53d58c310b3d1c1e4fa98d02958e09f193df"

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
