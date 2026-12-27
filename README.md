<div align="center">

# Limitka

**Your Claude limits in the macOS menu bar, measured against an even pace.**

[![CI](https://github.com/SAYREKAS/limitka/actions/workflows/ci.yml/badge.svg)](https://github.com/SAYREKAS/limitka/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black)
[![MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

English · [Українська](README.uk.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/menu-en-dark.png">
  <img src="docs/menu-en-light.png" width="315" alt="The Limitka menu with the 5-hour and the weekly bar">
</picture>

</div>

A percentage alone doesn't tell you whether you can keep going. Limitka compares what you have used with what an even burn would have used by now, so a week's limit lasts the whole week.

## How to read it

| | |
|---|---|
| 🟦 **Blue** | Used, within the pace |
| 🟥 **Red** | Used ahead of the pace. Limitka says until when to pause to get back to it |
| 🟩 **Green** | Headroom: you could have used this much more by now |
| **81% / 51%** | Used / what an even pace would have used |
| **+30%** | The difference between the two |

The 5-hour bar is split into hours and the weekly bar into days. The time on the right is what is left until the reset.

## Features

- **Both limits at a glance.** The menu bar icon shows the same two bars, with the difference next to it if you like.
- **Updates by itself**, every 5 to 60 minutes and when you open the menu. You don't have to send Claude a message, and it uses no tokens. To save power it doesn't ask without a network, or while the screen sleeps and notifications are off.
- **A weekly pace that fits your life.** The target only advances during your active hours, 10:00–22:00 by default, and can leave out weekends. Both switches are right in the menu.
- **Notifications, if you want them.** At usage thresholds that you choose, when the pace gets too high, when a limit resets, and when much of the week is still unused shortly before the reset.
- **Native and small.** Swift and system controls, light and dark mode, no third-party code.
- **English and Ukrainian**, after the language of your Mac.

<div align="center">
  <img src="docs/settings-en.png" width="400" alt="The Limitka settings window">
  <img src="docs/alerts-en.png" width="400" alt="The Notifications tab">
</div>

## Install

You need macOS 13 or later and [Claude Code](https://code.claude.com/docs/en/setup), signed in with a Claude subscription.

### Homebrew

```sh
brew tap sayrekas/limitka https://github.com/SAYREKAS/limitka
brew install --cask sayrekas/limitka/limitka
```

### DMG

1. Download **Limitka.dmg** from the [latest release](https://github.com/SAYREKAS/limitka/releases/latest).
2. Open it and drag Limitka to **Applications**.

### First launch

Limitka is not notarized by Apple, so macOS blocks it the first time, with Homebrew as well as with the DMG. Open the app once, then go to **System Settings → Privacy & Security** and press **Open Anyway**.

### From source

This needs the Xcode Command Line Tools with Swift 6 (`xcode-select --install`). A copy that you build yourself opens without the warning.

```sh
git clone https://github.com/SAYREKAS/limitka
cd limitka
./scripts/build-app.sh --install
```

## Where the numbers come from

Limitka runs the `/usage` command of the Claude Code on your Mac, at the interval you choose and when you open the menu. The command sends nothing to a model, so it starts no 5-hour window. The numbers cover everything that counts toward your plan, including usage outside Claude Code.

Limitka never reads your sign-in token and changes nothing in Claude Code. Claude Code itself asks Anthropic for the limits.

> [!NOTE]
> Anthropic marks the [format of the answer](https://code.claude.com/docs/en/agent-sdk/typescript#sdkusagereport) as experimental, so a Claude Code update can break Limitka until it is updated too.

## Development

```sh
swift test                  # the logic, also on Linux
./scripts/build-app.sh      # build/Limitka.app
./scripts/make-dmg.sh       # build/Limitka.dmg
```

`LimitkaCore` holds the logic, `Limitka` the AppKit and SwiftUI app. To publish a version, push a tag such as `v0.1.0`: GitHub Actions tests and builds the app, creates the release and updates the Homebrew cask.

## Credits

The pace bar follows the idea and the design of [claude-code-statusline](https://github.com/tablesguru/claude-code-statusline) by Kirill (tablesguru), MIT.

Limitka is an independent project, not made or endorsed by Anthropic. License: [MIT](LICENSE).
