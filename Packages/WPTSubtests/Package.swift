// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WPTSubtests",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WPTSubtests",
      targets: ["WPTSubtests"]
    )
  ],
  dependencies: [
    // For `WPTSubtestCases`, the adapter ratchets run WPT files through.
    .package(path: "../ConformanceRunner"),
    .package(path: "../HTMLParser"),
  ],
  targets: [
    .target(
      name: "WPTSubtests",
      dependencies: ["ConformanceRunner", "HTMLParser"],
      resources: [
        .process("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WPTSubtestsTests",
      dependencies: ["WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
