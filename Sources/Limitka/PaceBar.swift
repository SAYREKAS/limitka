import LimitkaCore
import SwiftUI

/// Every size is a multiple of half a point, so the segments are sharp on Retina.
/// They are drawn in one canvas instead of being sixty views.
struct PaceBar: View {
    let kind: WindowKind
    let pace: Pace?

    /// Both bars come out at this width with the group gaps below.
    static let width: CGFloat = 286.5
    private static let cell = CGSize(width: 3, height: 7)
    private static let cellGap: CGFloat = 1.5
    private var groupGap: CGFloat { kind == .fiveHour ? 6 : 7.5 }

    var body: some View {
        let cells = pace?.cells() ?? Array(repeating: .empty, count: kind.cells)
        Canvas { context, _ in
            for (index, style) in cells.enumerated() {
                let frame = CGRect(origin: CGPoint(x: x(of: index), y: 0), size: Self.cell)
                context.fill(Path(roundedRect: frame, cornerRadius: 1), with: .color(color(style)))
            }
        }
        .frame(width: Self.width, height: Self.cell.height)
        .accessibilityHidden(true)
    }

    private func x(of index: Int) -> CGFloat {
        let group = index / kind.cellsPerGroup
        return CGFloat(index) * (Self.cell.width + Self.cellGap) + CGFloat(group) * (groupGap - Self.cellGap)
    }

    private func color(_ style: CellStyle) -> Color {
        switch style {
        case .used: .blue
        case .over: .red
        case .headroom: .green
        case .empty: .primary.opacity(0.18)
        }
    }
}
