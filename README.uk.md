<div align="center">

# Limitka

**Ваші ліміти Claude у рядку меню macOS, порівняно з рівним темпом.**

[![CI](https://github.com/SAYREKAS/limitka/actions/workflows/ci.yml/badge.svg)](https://github.com/SAYREKAS/limitka/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black)
[![MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.md) · Українська

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/menu-uk-dark.png">
  <img src="docs/menu-uk-light.png" width="315" alt="Меню Limitka з 5-годинною та тижневою шкалами">
</picture>

</div>

Самі відсотки не кажуть, чи можна працювати далі. Limitka порівнює використане з тим, скільки було б використано за рівного темпу, щоб тижневого ліміту вистачило на весь тиждень.

## Як це читати

| | |
|---|---|
| 🟦 **Синє** | Використано в межах темпу |
| 🟥 **Червоне** | Використано понад темп. Limitka підказує, до якого часу зробити паузу, щоб повернутися до нього |
| 🟩 **Зелене** | Запас: стільки ще можна було використати на цей момент |
| **81% / 51%** | Використано / скільки було б за рівного темпу |
| **+30%** | Різниця між ними |

5-годинна шкала поділена на години, тижнева на дні. Час праворуч показує, скільки лишилося до скидання.

## Можливості

- **Обидва ліміти одним поглядом.** Іконка в рядку меню показує ті самі дві шкали, а поруч можна ввімкнути різницю у відсотках.
- **Оновлюється сама**, раз на 5–60 хвилин і коли ви відкриваєте меню. Писати Claude для цього не треба, і токени не витрачаються. Щоб берегти заряд, вона не запитує без мережі, а також коли екран спить і сповіщення вимкнені.
- **Тижневий темп під ваш графік.** Ціль росте лише в активні години, типово 10:00–22:00, і може не враховувати вихідні. Обидва перемикачі є просто в меню.
- **Сповіщення, якщо вони потрібні.** На порогах використання, які ви задаєте самі, коли темп зависокий, коли ліміт скинувся і коли незадовго до скидання лишається великий запас тижня.
- **Нативна й маленька.** Swift і системні елементи, світла й темна теми, жодного стороннього коду.
- **Українська та англійська**, за мовою вашого Mac.

<div align="center">
  <img src="docs/settings-uk.png" width="400" alt="Вікно налаштувань Limitka">
  <img src="docs/alerts-uk.png" width="400" alt="Вкладка «Сповіщення»">
</div>

## Встановлення

Потрібні macOS 13 або новіша та [Claude Code](https://code.claude.com/docs/en/setup), у який ви ввійшли зі своєю підпискою Claude.

### Homebrew

```sh
brew tap sayrekas/limitka https://github.com/SAYREKAS/limitka
brew install --cask sayrekas/limitka/limitka
```

### DMG

1. Завантажте **Limitka.dmg** з [останнього релізу](https://github.com/SAYREKAS/limitka/releases/latest).
2. Відкрийте його й перетягніть Limitka в **Applications** (Програми).

### Перший запуск

Limitka не нотаризована в Apple, тому macOS заблокує її перший запуск, і після Homebrew, і після DMG. Відкрийте застосунок один раз, потім у **Системні параметри → Приватність і безпека** натисніть **Усе одно відкрити**.

### З коду

Потрібні Xcode Command Line Tools зі Swift 6 (`xcode-select --install`). Власноруч зібрана копія відкривається без попередження.

```sh
git clone https://github.com/SAYREKAS/limitka
cd limitka
./scripts/build-app.sh --install
```

## Звідки беруться числа

Limitka запускає команду `/usage` у Claude Code на вашому Mac: з вибраною частотою та коли ви відкриваєте меню. Команда нічого не надсилає моделі, тому не запускає 5-годинне вікно. Числа охоплюють усе, що враховується у вашому плані, зокрема використання поза Claude Code.

Limitka не читає ваш токен входу й нічого не змінює в Claude Code. Ліміти в Anthropic запитує сам Claude Code.

> [!NOTE]
> Anthropic позначає [формат відповіді](https://code.claude.com/docs/en/agent-sdk/typescript#sdkusagereport) як експериментальний, тож після оновлення Claude Code Limitka може перестати працювати, доки її теж не оновлять.

## Розробка

```sh
swift test                  # логіка, також на Linux
./scripts/build-app.sh      # build/Limitka.app
./scripts/make-dmg.sh       # build/Limitka.dmg
```

`LimitkaCore` містить логіку, `Limitka` сам застосунок на AppKit і SwiftUI. Щоб випустити версію, запуште тег, наприклад `v0.1.0`: GitHub Actions перевірить і збере застосунок, створить реліз та оновить Homebrew cask.

## Подяка

Шкала темпу повторює ідею та дизайн [claude-code-statusline](https://github.com/tablesguru/claude-code-statusline), автор Kirill (tablesguru), MIT.

Limitka є незалежним проєктом, не створеним і не схваленим Anthropic. Ліцензія: [MIT](LICENSE).
