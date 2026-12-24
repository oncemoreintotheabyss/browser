// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Typesetting",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Typesetting",
      targets: ["Typesetting"]
    )
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../DisplayList"),
    // For the tests only: counting the web-platform-tests directories not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "Typesetting",
      dependencies: ["DisplayList"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TypesettingTests",
      dependencies: ["ConformanceRunner", "DisplayList", "Typesetting", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
