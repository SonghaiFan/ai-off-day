// swift-tools-version: 5.10
import PackageDescription
let package = Package(name: "AIOffDay", platforms: [.macOS(.v14)], targets: [
    .target(name: "Core"),
    .executableTarget(name: "AIOffDay", dependencies: ["Core"]),
    .testTarget(name: "CoreTests", dependencies: ["Core", "AIOffDay"])
])
