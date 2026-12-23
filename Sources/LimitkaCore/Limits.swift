import Foundation

public enum WindowKind: String, Codable, CaseIterable, Sendable {
    case fiveHour
    case sevenDay

    public var duration: TimeInterval {
        switch self {
        case .fiveHour: 5 * 3600
        case .sevenDay: 7 * 86400
        }
    }

    /// The bar is split into groups: one per hour, or one per day.
    public var groups: Int { self == .fiveHour ? 5 : 7 }
    public var cellsPerGroup: Int { self == .fiveHour ? 12 : 8 }
    public var cells: Int { groups * cellsPerGroup }
}

public struct LimitWindow: Codable, Equatable, Sendable {
    public var usedPercent: Double
    public var resetsAt: Date

    public init(usedPercent: Double, resetsAt: Date) {
        self.usedPercent = usedPercent
        self.resetsAt = resetsAt
    }
}

public struct Limits: Codable, Equatable, Sendable {
    public var fiveHour: LimitWindow?
    public var sevenDay: LimitWindow?

    public init(fiveHour: LimitWindow? = nil, sevenDay: LimitWindow? = nil) {
        self.fiveHour = fiveHour
        self.sevenDay = sevenDay
    }

    public subscript(kind: WindowKind) -> LimitWindow? {
        get { kind == .fiveHour ? fiveHour : sevenDay }
        set {
            if kind == .fiveHour { fiveHour = newValue } else { sevenDay = newValue }
        }
    }
}
