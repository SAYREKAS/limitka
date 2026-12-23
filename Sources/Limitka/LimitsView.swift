import AppKit
import LimitkaCore
import SwiftUI

/// The top of the menu. Only system colours and text styles are used, so contrast
/// and transparency settings apply here too.
struct LimitsView: View {
    @ObservedObject var model: Model
    let openSettings: @MainActor () -> Void
    let quit: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(WindowKind.allCases, id: \.self) { kind in
                LimitRow(kind: kind, pace: model.pace(kind), hint: model.hint(kind), now: model.now)
            }
            HStack(spacing: 4) {
                Toggle(Strings.activeHoursShort, isOn: $model.usesActiveHours)
                    .help(Strings.activeHours.title)
                Toggle(Strings.skipWeekendsShort, isOn: $model.skipsWeekends)
                    .help(Strings.skipWeekends.title)
                Spacer()
                iconButton("gearshape", Strings.openSettings, action: openSettings)
                iconButton("power", Strings.quit, action: quit)
            }
            .toggleStyle(ChipToggleStyle())
            // The symbol, not its hover circle, lines up with the right end of the bars.
            .padding(.trailing, -5)
            .padding(.top, -8)
        }
        .frame(width: PaceBar.width, alignment: .leading)
        // Makes the whole view a round 315 points, so the segments stay on whole pixels.
        .padding(.leading, 14)
        .padding(.trailing, 14.5)
        .padding(.vertical, 8)
    }

    private func iconButton(_ symbol: String, _ title: String, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(RoundButtonStyle())
            .help(title)
            .accessibilityLabel(title)
    }
}

/// A quiet symbol that gets a circle only under the pointer.
private struct RoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Label(configuration: configuration) }

    private struct Label: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 12))
                .foregroundColor(isHovered ? .primary : .secondary)
                .frame(width: 22, height: 22)
                .background(Circle().fill(.primary.opacity(
                    configuration.isPressed ? 0.2 : isHovered ? 0.1 : 0)))
                .contentShape(Circle())
                .onHover { isHovered = $0 }
        }
    }
}

/// A small capsule that is tinted while it is on.
private struct ChipToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { Chip(configuration: configuration) }

    private struct Chip: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            let tint = configuration.isOn ? Color.accentColor : .primary
            Button { configuration.isOn.toggle() } label: {
                configuration.label
                    .font(.system(size: 11))
                    .foregroundColor(configuration.isOn ? .accentColor : .secondary)
                    .padding(.horizontal, 8)
                    .frame(height: 20)
                    .background(Capsule().fill(tint.opacity(
                        (configuration.isOn ? 0.14 : 0.06) + (isHovered ? 0.06 : 0))))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
        }
    }
}

private struct LimitRow: View {
    let kind: WindowKind
    let pace: Pace?
    let hint: String
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(Strings.title(kind))
                Spacer()
                if let pace {
                    Text("\(pace.usedPercent)%")
                    Text("/ \(pace.targetPercent)%").foregroundColor(.secondary)
                    Text(Strings.delta(pace.delta)).foregroundColor(pace.isOver ? .red : .green)
                }
            }
            PaceBar(kind: kind, pace: pace)
            HStack(alignment: .firstTextBaseline) {
                Text(hint)
                Spacer()
                if let pace { Text(Strings.countdown(pace.resetsAt.timeIntervalSince(now))) }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
