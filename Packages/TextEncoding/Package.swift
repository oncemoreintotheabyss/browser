// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "TextEncoding",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "TextEncoding",
      targets: ["TextEncoding"]
    )
  ],
  dependencies: [
    .package(path: "../WPTSubtests")
  ],
  targets: [
    .target(
      name: "TextEncoding",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TextEncodingTests",
      dependencies: ["TextEncoding", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
