// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ApertureCore",
    platforms: [.macOS(.v13), .iOS("26.0"), .tvOS("26.0")],
    products: [.library(name: "ApertureCore", targets: ["ApertureCore"])],
    targets: [
        .target(name: "ApertureCore"),
        .testTarget(name: "ApertureCoreTests", dependencies: ["ApertureCore"])
    ]
)
