import SwiftUI

/// The name of a setting with an info button, which explains it in a popover.
struct SettingLabel: View {
    let setting: Strings.Setting
    @State private var isExplained = false

    init(_ setting: Strings.Setting) { self.setting = setting }

    var body: some View {
        HStack(spacing: 5) {
            Text(setting.title)
            Button { isExplained.toggle() } label: {
                Image(systemName: "info.circle").foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Strings.info(setting.title))
            .popover(isPresented: $isExplained, arrowEdge: .bottom) {
                Text(setting.info)
                    .font(.callout)
                    .frame(width: 240, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
            }
        }
    }
}
