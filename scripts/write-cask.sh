#!/bin/sh
# Writes Casks/limitka.rb for a release: write-cask.sh VERSION SHA256
set -eu
cd "$(dirname "$0")/.."

VERSION=$1
SHA256=$2

mkdir -p Casks
cat > Casks/limitka.rb <<CASK
cask "limitka" do
  version "$VERSION"
  sha256 "$SHA256"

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
CASK
