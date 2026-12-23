import LimitkaCore
import SwiftUI

/// The content of the main window.
struct SettingsView: View {
    let model: Model

    var body: some View {
        TabView {
            GeneralSettings(model: model).tabItem { Text(Strings.general) }
            AlertSettingsView(notifier: model.notifier).tabItem { Text(Strings.alerts) }
        }
        .padding(.top, 12)
        .fixedSize()
    }
}

private struct GeneralSettings: View {
    @ObservedObject var model: Model

    var body: some View {
        Form {
            claudeCode
            Section(Strings.display) {
                Picker(selection: $model.menuBarText) {
                    Text(Strings.nothing).tag(WindowKind?.none)
                    ForEach(WindowKind.allCases, id: \.self) { kind in
                        Text(Strings.title(kind)).tag(WindowKind?.some(kind))
                    }
                } label: {
                    SettingLabel(Strings.menuBarText)
                }
                Toggle(isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) })) {
                    SettingLabel(Strings.launchAtLogin)
                }
            }
            Section(Strings.weeklyPace) {
                Toggle(isOn: $model.usesActiveHours) { SettingLabel(Strings.activeHours) }
                if model.usesActiveHours {
                    timePicker(Strings.dayStart, \.startMinute)
                    timePicker(Strings.dayEnd, \.endMinute)
                }
                Toggle(isOn: $model.skipsWeekends) { SettingLabel(Strings.skipWeekends) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize()
    }

    private var claudeCode: some View {
        Section("Claude Code") {
            LabeledContent {
                HStack {
                    if model.isUpdating { ProgressView().controlSize(.small) }
                    Text(lastUpdate).foregroundColor(.secondary).fixedSize()
                    Button(Strings.update) { model.updateNow() }.disabled(model.isUpdating)
                }
            } label: {
                SettingLabel(Strings.lastUpdate)
            }
            Picker(selection: $model.updateMinutes) {
                ForEach(Schedule.choices, id: \.self) { Text(Strings.minutes($0)).tag($0) }
            } label: {
                SettingLabel(Strings.updateEvery)
            }
            if let problem = model.problem {
                LabeledContent {
                    if problem == .notFound { Button(Strings.choose) { model.chooseClaude() } }
                } label: {
                    Label(Strings.long(problem), systemImage: "exclamationmark.triangle")
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var lastUpdate: String {
        guard let date = model.updatedAt else { return Strings.noData }
        return Self.relativeFormatter.localizedString(for: min(date, model.now), relativeTo: model.now)
    }

    private static let relativeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Strings.locale
        formatter.dateTimeStyle = .named
        return formatter
    }()

    private func timePicker(_ setting: Strings.Setting, _ path: WritableKeyPath<ActiveHours, Int>) -> some View {
        let time = Binding<Date>(
            get: {
                let minute = model.activeHours[keyPath: path]
                return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60,
                                             second: 0, of: Date()) ?? Date()
            },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                model.activeHours[keyPath: path] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
        return HStack {
            SettingLabel(setting)
            Spacer()
            DatePicker(setting.title, selection: time, displayedComponents: .hourAndMinute).labelsHidden()
        }
    }
}
