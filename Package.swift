// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "ZabutonCore", products: [.library(name: "ZabutonCore", targets: ["ZabutonCore"])], targets: [.target(name: "ZabutonCore", path: "Core"), .testTarget(name: "ZabutonCoreTests", dependencies: ["ZabutonCore"], path: "Tests/ZabutonCoreTests")])
