// swift-tools-version: 6.0

import PackageDescription

// xtool turns each library product into a bundle: RestTimer is the app,
// RestTimerWidget the WidgetKit extension that draws the Live Activity.
// RestShared holds what both need: the ActivityAttributes and the intents
// behind the Live Activity buttons.
let package = Package(
    name: "RestTimer",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "RestTimer", targets: ["RestTimer"]),
        .library(name: "RestTimerWidget", targets: ["RestTimerWidget"]),
    ],
    targets: [
        .target(name: "RestTimer", dependencies: ["RestShared"]),
        .target(name: "RestTimerWidget", dependencies: ["RestShared"]),
        .target(name: "RestShared"),
    ],
    swiftLanguageModes: [.v5]
)
