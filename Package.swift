// swift-tools-version:6.0
import PackageDescription

// LimitkaCore holds all the logic and only needs Foundation, so its tests also run
// on Linux. The app itself needs AppKit and SwiftUI.
var targets: [Target] = [
    .target(name: "LimitkaCore"),
    .testTarget(name: "LimitkaCoreTests", dependencies: ["LimitkaCore"]),
]

#if os(macOS)
targets.append(.executableTarget(name: "Limitka", dependencies: ["LimitkaCore"]))
#endif

let package = Package(
    name: "Limitka",
    platforms: [.macOS(.v13)],
    targets: targets
)
