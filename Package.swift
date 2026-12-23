// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TimeDog",
    platforms: [.macOS(.v13)],
    targets: [
        // Data model, storage and time arithmetic. No UI, so it can be unit tested.
        .target(name: "TimeDogCore"),
        // The menu bar app itself.
        .executableTarget(name: "TimeDog", dependencies: ["TimeDogCore"]),
        .testTarget(name: "TimeDogCoreTests", dependencies: ["TimeDogCore"]),
    ]
)
