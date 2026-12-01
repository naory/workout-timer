// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WorkoutTimer",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        // WorkoutUI ships in the same product so the iOS app (which links "WorkoutCore")
        // gets it without changing the generated Xcode project.
        .library(name: "WorkoutCore", targets: ["WorkoutCore", "WorkoutUI"]),
        .executable(name: "WorkoutTimer", targets: ["WorkoutTimer"]),
    ],
    targets: [
        .target(name: "WorkoutCore"),
        .target(name: "WorkoutUI", dependencies: ["WorkoutCore"]),
        .executableTarget(name: "WorkoutTimer", dependencies: ["WorkoutCore", "WorkoutUI"]),
        .testTarget(name: "WorkoutCoreTests", dependencies: ["WorkoutCore", "WorkoutUI"]),
    ]
)
