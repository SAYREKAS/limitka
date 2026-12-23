import LimitkaCore
import SwiftUI

/// The Notifications tab.
struct AlertSettingsView: View {
    @ObservedObject var notifier: Notifier

    var body: some View {
        Form {
            if notifier.isBlocked && notifier.settings.isAnyOn {
                LabeledContent {
                    Button(Strings.allow) { notifier.openSystemSettings() }
                } label: {
                    Label(Strings.alertsBlocked, systemImage: "bell.slash")
                }
            }
            Section(Strings.usageAlerts) {
                usage(Strings.fiveHourUsage, $notifier.settings.fiveHour)
                usage(Strings.weeklyUsage, $notifier.settings.sevenDay)
            }
            Section(Strings.paceAndReset) {
                Toggle(isOn: $notifier.settings.pace) { SettingLabel(Strings.paceAlert) }
                if notifier.settings.pace {
                    percent(Strings.paceExcess, $notifier.settings.paceExcess, upTo: 50)
                }
                Toggle(isOn: $notifier.settings.reset) { SettingLabel(Strings.resetAlert) }
                if notifier.settings.reset {
                    percent(Strings.resetMinimum, $notifier.settings.resetMinimumUsage)
                }
            }
            Section(Strings.weeklyHeadroom) {
                Toggle(isOn: $notifier.settings.spare) { SettingLabel(Strings.spareAlert) }
                if notifier.settings.spare {
                    percent(Strings.spareMinimum, $notifier.settings.spareMinimum)
                    Picker(selection: $notifier.settings.spareHours) {
                        ForEach([3, 6, 12, 24, 36, 48, 72], id: \.self) { Text(Strings.hours($0)).tag($0) }
                    } label: {
                        SettingLabel(Strings.spareHours)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize()
        .task { await notifier.refreshPermission() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await notifier.refreshPermission() }
        }
    }

    @ViewBuilder
    private func usage(_ setting: Strings.Setting, _ usage: Binding<AlertSettings.Usage>) -> some View {
        Toggle(isOn: usage.isOn) { SettingLabel(setting) }
        if usage.wrappedValue.isOn { ThresholdsEditor(usage: usage) }
    }

    private func percent(_ setting: Strings.Setting, _ value: Binding<Int>, upTo limit: Int = 100) -> some View {
        Picker(selection: value) {
            ForEach(Array(stride(from: 5, through: limit, by: 5)), id: \.self) { Text("\($0)%").tag($0) }
        } label: {
            SettingLabel(setting)
        }
    }
}

/// One button per threshold. A click opens a slider to change it and a button to remove it.
private struct ThresholdsEditor: View {
    @Binding var usage: AlertSettings.Usage
    /// The position of the threshold whose popover is open.
    @State private var edited: Int?

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(usage.thresholds.indices, id: \.self) { index in
                Button { edited = index } label: {
                    Text("\(value(index).wrappedValue)%").monospacedDigit().frame(maxWidth: .infinity)
                }
                .popover(isPresented: isEdited(index), arrowEdge: .bottom) { editor(index) }
            }
            Button(action: add) { Text(Image(systemName: "plus")).frame(maxWidth: .infinity) }
                .disabled(usage.suggestedThreshold == nil)
                .help(Strings.addThreshold)
                .accessibilityLabel(Strings.addThreshold)
        }
    }

    @ViewBuilder
    private func editor(_ index: Int) -> some View {
        // The popover is still on the screen for a moment after its threshold is removed.
        if usage.thresholds.indices.contains(index) {
            HStack(spacing: 10) {
                Slider(value: Binding(
                    get: { Double(value(index).wrappedValue) },
                    set: { value(index).wrappedValue = Int($0.rounded()) }), in: 1...100)
                    .frame(width: 180)
                Text("\(value(index).wrappedValue)%").monospacedDigit().frame(width: 40, alignment: .trailing)
                Stepper(Strings.usageAlerts, value: value(index), in: 1...100).labelsHidden()
                Button { remove(index) } label: { Image(systemName: "trash") }
                    .help(Strings.removeThreshold)
                    .accessibilityLabel(Strings.removeThreshold)
            }
            .padding(12)
        }
    }

    /// SwiftUI can ask once more for a threshold that has just been removed.
    private func value(_ index: Int) -> Binding<Int> {
        Binding(get: { usage.thresholds.indices.contains(index) ? usage.thresholds[index] : 1 },
                set: { if usage.thresholds.indices.contains(index) { usage.thresholds[index] = $0 } })
    }

    /// The order only changes when the popover closes, so a button doesn't move while
    /// its slider is being dragged.
    private func isEdited(_ index: Int) -> Binding<Bool> {
        Binding(get: { edited == index }, set: { isOpen in
            guard !isOpen, edited == index else { return }
            edited = nil
            usage.tidy()
        })
    }

    private func add() {
        guard let threshold = usage.suggestedThreshold else { return }
        usage.thresholds.append(threshold)
        usage.tidy()
        edited = usage.thresholds.firstIndex(of: threshold)
    }

    private func remove(_ index: Int) {
        edited = nil
        guard usage.thresholds.indices.contains(index) else { return }
        usage.thresholds.remove(at: index)
        usage.tidy()
    }
}
