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
    .package(path: "../HTMLParser")
  ],
  targets: [
    .target(
      name: "WPTSubtests",
      dependencies: ["HTMLParser"],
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
