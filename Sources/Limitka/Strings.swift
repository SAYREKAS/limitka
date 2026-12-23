import Foundation
import LimitkaCore

/// The interface is in Ukrainian or English, after the system language.
enum Strings {
    static let isUkrainian = Locale.preferredLanguages.first?.hasPrefix("uk") ?? false

    static func pick(_ uk: String, _ en: String) -> String { isUkrainian ? uk : en }

    static let locale = Locale(identifier: isUkrainian ? "uk_UA" : "en_US")

    static let openSettings = pick("Налаштування", "Settings")
    static let quit = pick("Завершити Limitka", "Quit Limitka")
    static let about = pick("Про Limitka", "About Limitka")
    static let windowMenu = pick("Вікно", "Window")
    static let closeWindow = pick("Закрити", "Close")
    static let minimize = pick("Згорнути", "Minimize")
    static let noData = pick("Ще немає даних", "No data yet")
    static let display = pick("Відображення", "Display")
    static let update = pick("Оновити", "Update")
    static let updating = pick("Оновлюю…", "Updating…")
    static let choose = pick("Вибрати…", "Choose…")
    static let chooseMessage = pick("Виберіть файл claude", "Choose the claude executable")
    static let noWindow = pick("Немає активного вікна", "No active window")
    static let onPace = pick("Рівно за темпом", "Exactly on pace")
    static let exhausted = pick("Ліміт вичерпано", "Limit reached")
    static let nothing = pick("Немає", "None")
    /// For the switches in the menu.
    static let activeHoursShort = pick("Активні години", "Active hours")
    static let skipWeekendsShort = pick("Без вихідних", "No weekends")
    static let weeklyPace = pick("Темп тижня", "Weekly pace")

    static func loginItemRefused(on: Bool) -> String {
        on ? pick("macOS не дозволила запуск під час входу", "macOS did not allow launch at login")
            : pick("macOS не вимкнула запуск під час входу", "macOS did not turn off launch at login")
    }
    static let loginItemNeedsApproval = pick(
        "Його вимкнено в системі. Увімкніть Limitka в елементах входу.",
        "It is turned off in the system. Turn on Limitka in Login Items.")
    static let loginItemIsOld = pick(
        "Найчастіше macOS пам'ятає іншу копію Limitka. Приберіть Limitka зі списку елементів входу кнопкою «−» і додайте її з папки «Програми» кнопкою «+».",
        "Most often macOS remembers another copy of Limitka. Remove Limitka from the login items with “−”, then add it from Applications with “+”.")
    static let loginItemStays = pick(
        "Приберіть Limitka зі списку елементів входу кнопкою «−».",
        "Remove Limitka from the login items with “−”.")
    static let openLoginItems = pick("Відкрити елементи входу", "Open Login Items")
    static let cancel = pick("Скасувати", "Cancel")

    static let general = pick("Загальні", "General")
    static let alerts = pick("Сповіщення", "Notifications")
    static let alertsBlocked = pick("Сповіщення Limitka вимкнено в macOS.",
                                    "Notifications from Limitka are turned off in macOS.")
    static let allow = pick("Дозволити…", "Allow…")
    static let usageAlerts = pick("Використання", "Usage")
    static let fiveHourLimit = pick("Ліміт на 5 годин", "5-hour limit")
    static let weeklyLimit = pick("Тижневий ліміт", "Weekly limit")
    static let addThreshold = pick("Додати поріг", "Add a threshold")
    static let removeThreshold = pick("Видалити поріг", "Remove the threshold")
    static let paceAndReset = pick("Темп і скидання", "Pace and reset")
    static let weeklyHeadroom = pick("Запас тижня", "Weekly headroom")

    static func hours(_ count: Int) -> String { pick("\(count) год", "\(count) h") }

    static func text(_ alert: Alert, now: Date) -> (title: String, body: String) {
        switch alert {
        case .used(let kind, let percent, let resetsAt):
            (percent >= 100 ? pick("\(limit(kind)) вичерпано", "\(limit(kind)) reached")
                 : pick("\(limit(kind)): використано \(percent)%", "\(limit(kind)): \(percent)% used"),
             pick("Скидання: \(time(resetsAt, now: now)).", "Resets \(time(resetsAt, now: now))."))
        case .overPace(let kind, let excess, let backAt):
            (pick("\(limit(kind)): темп зависокий, \(delta(excess))",
                  "\(limit(kind)): pace is too high, \(delta(excess))"),
             backAt.map { pick("Щоб повернутися в темп, зробіть паузу до \(time($0, now: now)).",
                               "To get back on pace, pause until \(time($0, now: now)).") } ?? "")
        case .reset(let kind):
            (pick("\(limit(kind)) скинувся", "\(limit(kind)) has reset"),
             pick("Можна знову працювати.", "You can carry on."))
        case .spare(let percent, let resetsAt):
            (pick("Ще не використано \(percent)% тижневого ліміту", "\(percent)% of the weekly limit is unused"),
             pick("Скидання: \(time(resetsAt, now: now)).", "Resets \(time(resetsAt, now: now))."))
        }
    }

    private static func limit(_ kind: WindowKind) -> String {
        kind == .fiveHour ? fiveHourLimit : weeklyLimit
    }

    static func title(_ kind: WindowKind) -> String {
        switch kind {
        case .fiveHour: pick("5 годин", "5 hours")
        case .sevenDay: pick("Тиждень", "Week")
        }
    }

    // MARK: - Settings

    /// A setting and the short explanation behind its info button.
    struct Setting {
        let title: String
        let info: String

        init(_ title: String, _ info: String) {
            self.title = title
            self.info = info
        }
    }

    static func info(_ title: String) -> String { pick("Пояснення: \(title)", "About: \(title)") }

    static let lastUpdate = Setting(
        pick("Останнє оновлення", "Last update"),
        pick("Коли Limitka востаннє отримала ліміти від Claude Code на цьому Mac. Це не витрачає токенів.",
             "When Limitka last got the limits from Claude Code on this Mac. This uses no tokens."))
    static let updateEvery = Setting(
        pick("Оновлювати кожні", "Update every"),
        pick("Як часто питати ліміти. Вони також оновлюються, коли ви відкриваєте меню. Частіше не можна, бо Anthropic обмежує такі запити.",
             "How often to ask for the limits. They are also updated when you open the menu. Anthropic limits these requests, so there is no shorter interval."))
    static let menuBarText = Setting(
        pick("Текст біля іконки", "Text next to the icon"),
        pick("Різниця з рівним темпом для вибраного ліміту. Плюс означає перевитрату, мінус означає запас.",
             "The difference from an even pace for this limit. Plus means overuse, minus means headroom."))
    static let launchAtLogin = Setting(
        pick("Запускати під час входу", "Launch at login"),
        pick("Limitka відкриється сама, коли ви ввійдете в macOS.",
             "Limitka opens by itself when you log in to macOS."))
    static let activeHours = Setting(
        pick("Рахувати лише активні години", "Count active hours only"),
        pick("Тижнева ціль росте лише в години, коли ви працюєте. В інший час вона стоїть на місці.",
             "The weekly target only advances in the hours when you work. It stands still the rest of the time."))
    static let dayStart = Setting(
        pick("Початок", "Start"),
        pick("З котрої години тижнева ціль починає рости.", "When the weekly target starts to advance each day."))
    static let dayEnd = Setting(
        pick("Кінець", "End"),
        pick("О котрій годині вона зупиняється. Час, раніший за початок, означає наступну добу.",
             "When it stops. A time before the start means the next day."))
    static let skipWeekends = Setting(
        pick("Не враховувати вихідні", "Don't count weekends"),
        pick("У вихідні тижнева ціль стоїть на місці, тож весь ліміт розподіляється на робочі дні.",
             "The weekly target stands still on weekends, so the whole limit is spread over the working days."))

    static let fiveHourUsage = Setting(
        fiveHourLimit,
        pick("Сповіщення, коли використання 5-годинного ліміту дійде до порога. Натисніть поріг, щоб змінити або видалити його.",
             "A notification when the usage of the 5-hour limit reaches a threshold. Click a threshold to change or remove it."))
    static let weeklyUsage = Setting(
        weeklyLimit,
        pick("Сповіщення, коли використання тижневого ліміту дійде до порога. Пороги тут свої, окремо від 5-годинних.",
             "A notification when the usage of the weekly limit reaches a threshold. It has its own thresholds."))
    static let paceAlert = Setting(
        pick("Темп зависокий", "Pace is too high"),
        pick("Сповіщення, коли ви витрачаєте помітно швидше за рівний темп. Воно підкаже, до якого часу зробити паузу.",
             "A notification when you are well ahead of an even pace. It says until when to pause."))
    static let paceExcess = Setting(
        pick("Випередження від", "Ahead by at least"),
        pick("На скільки відсотків ліміту треба випередити темп, щоб надійшло сповіщення.",
             "How far ahead of the pace you have to be, in percent of the limit."))
    static let resetAlert = Setting(
        pick("Ліміт скинувся", "Limit has reset"),
        pick("Сповіщення, коли 5-годинний або тижневий ліміт знову повний.",
             "A notification when the 5-hour or the weekly limit is full again."))
    static let resetMinimum = Setting(
        pick("Якщо було використано від", "If the usage was at least"),
        pick("Якщо до скидання ви використали менше, сповіщення не буде.",
             "There is no notification if you had used less before the reset."))
    static let spareAlert = Setting(
        pick("Нагадати про невикористаний запас", "Remind me of unused headroom"),
        pick("Нагадування перед скиданням тижневого ліміту, якщо багато ще не використано.",
             "A reminder before the weekly limit resets, if much of it is still unused."))
    static let spareMinimum = Setting(
        pick("Якщо лишилося від", "If at least this much is left"),
        pick("Яка частина тижневого ліміту має лишатися, щоб надійшло нагадування.",
             "How much of the weekly limit has to be unused for the reminder."))
    static let spareHours = Setting(
        pick("До скидання лишилося", "Time before the reset"),
        pick("За скільки годин до скидання нагадати.", "How many hours before the reset to remind you."))

    /// The difference from the pace, with a real minus sign.
    static func delta(_ percent: Int) -> String {
        percent < 0 ? "−\(-percent)%" : percent > 0 ? "+\(percent)%" : "0%"
    }

    static func headroom(_ percent: Int) -> String {
        pick("Запас \(percent)%", "\(percent)% to spare")
    }

    static func over(backAt date: String) -> String {
        pick("Пауза до \(date)", "Pause until \(date)")
    }

    static func asOf(_ date: String) -> String { pick("дані за \(date)", "as of \(date)") }

    static func wasReset(at date: String) -> String { pick("Скинувся: \(date)", "Reset: \(date)") }

    /// Only the time today, and the weekday with it on other days.
    static func time(_ date: Date, now: Date) -> String {
        let isToday = Calendar.current.isDate(date, inSameDayAs: now)
        return (isToday ? timeFormatter : dayFormatter).string(from: date)
    }

    private static let timeFormatter = formatter("HH:mm")
    private static let dayFormatter = formatter("EEE HH:mm")

    private static func formatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    /// For the menu, where the text has one line.
    static func short(_ failure: ClaudeCode.Failure) -> String {
        switch failure {
        case .notFound: pick("Claude Code не знайдено", "Claude Code was not found")
        case .noLimits: pick("Claude Code не повідомив ліміти", "Claude Code gave no limits")
        case .unavailable, .failed: pick("Не вдалося оновити ліміти", "The limits could not be updated")
        }
    }

    static func long(_ failure: ClaudeCode.Failure) -> String {
        switch failure {
        case .notFound:
            pick("Claude Code не знайдено. Установіть його або вкажіть файл claude.",
                 "Claude Code was not found. Install it or choose the claude executable.")
        case .noLimits:
            pick("Claude Code не повідомив ліміти. Оновіть його та ввійдіть зі своєю підпискою.",
                 "Claude Code gave no limits. Update it and sign in with your subscription.")
        case .unavailable: short(failure)
        case .failed(let reason):
            short(failure) + " (\(reason))"
        }
    }

    static func minutes(_ count: Int) -> String {
        count == 60 ? pick("1 год", "1 hour") : pick("\(count) хв", "\(count) min")
    }

    static func countdown(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let (d, h, m) = (minutes / 1440, minutes % 1440 / 60, minutes % 60)
        if d > 0 { return pick("\(d) д \(h) год", "\(d)d \(h)h") }
        return "\(h):" + String(format: "%02d", m)
    }
}
