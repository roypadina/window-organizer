// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "WindowOrganizer",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "WindowOrganizerCore",
            targets: ["WindowOrganizerCore"]
        ),
        .executable(
            name: "WindowOrganizerApp",
            targets: ["WindowOrganizerApp"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.0"),
        .package(url: "https://github.com/roypadina/PadinaDesignSystem", exact: "0.1.9")
    ],
    targets: [
        .target(
            name: "WindowOrganizerCore"
        ),
        .executableTarget(
            name: "WindowOrganizerApp",
            dependencies: ["WindowOrganizerCore", .product(name: "Sparkle", package: "Sparkle"),
                           .product(name: "PadinaDesignSystem", package: "PadinaDesignSystem")],
            swiftSettings: [.swiftLanguageMode(.v5)],  // the feedback kit files are shared with the other apps, which build in Swift 5 mode
            // Sparkle.framework is embedded in Contents/Frameworks (Scripts/package_app.sh).
            // The second flag marks the binary as built with the macOS 27 SDK (a package build marks it 14.0, and macOS then
            // draws the old switches and buttons). The oldest supported macOS stays 14.0.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks",
                                           "-Xlinker", "-platform_version", "-Xlinker", "macos", "-Xlinker", "14.0", "-Xlinker", "27.0"])]
        ),
        .testTarget(
            name: "WindowOrganizerCoreTests",
            dependencies: ["WindowOrganizerCore"]
        ),
        .testTarget(
            name: "WindowOrganizerAppTests",
            dependencies: ["WindowOrganizerApp", "WindowOrganizerCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "WindowOrganizerScreenshotTests",
            dependencies: ["WindowOrganizerApp", "WindowOrganizerCore"]
        )
    ]
)
