// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Style",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Style",
      targets: ["Style"]
    )
  ],
  dependencies: [
    .package(path: "../CSSParser"),
    .package(path: "../DOM"),
    // For the tests only: documents are read from HTML fixture files.
    .package(path: "../DocumentParser"),
    .package(path: "../Selectors"),
    .package(path: "../StyleOutput"),
  ],
  targets: [
    .target(
      name: "Style",
      dependencies: ["CSSParser", "DOM", "Selectors", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "StyleTests",
      dependencies: ["CSSParser", "DocumentParser", "DOM", "Selectors", "Style", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
