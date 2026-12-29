// swift-tools-version: 5.10
import PackageDescription
let package = Package(name: "PromptOffday", platforms: [.macOS(.v14)], targets: [
    .target(name: "Core"),
    .executableTarget(name: "PromptOffday", dependencies: ["Core"]),
    .testTarget(name: "CoreTests", dependencies: ["Core", "PromptOffday"])
])
