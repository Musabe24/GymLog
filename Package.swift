// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GymLog",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "GymLogCore", targets: ["GymLogCore"])],
    targets: [
        .target(name: "GymLogCore"),
        .testTarget(name: "GymLogCoreTests", dependencies: ["GymLogCore"])
    ]
)
